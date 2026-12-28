class_name Squad
extends RefCounted
## A commander's squad (GDD 17 C): the commander, the members fighting under it, the order that
## is running and what's left of it. The commander drives it from its own brain (Enemy); members
## read `order` and do what it asks (Enemy._follow_order).
##
## Orders: one at a time, ORDER_TIME long, ORDER_GAP between. Each is chosen by the situation
## (choose_order) and shown as an icon over every member's head while it runs:
##   surround     spread round you and close the ring; skirmishers take the slots at your back
##   press        one extra melee slot on you for the squad, and Rallied
##   shield_wall  brutes line up between you and the commander, the shooters behind them
##   pincer       two skirmishers circle to opposite sides and strike on a shared beat
##   volley       every shooter fires on the drum's count, three volleys with gaps between
##   hold         the squad backs up to the banner (or the commander) and fights from there
## When the commander dies the squad is Broken: orders and its fields end, every member staggers
## for BROKEN_STAGGER seconds and then fights on its own (some skirmishers flee).

const ORDERS := ["surround", "press", "shield_wall", "pincer", "volley", "hold"]
const SAY := {"surround": "Surround!", "press": "Press!", "shield_wall": "Shield wall!",
	"pincer": "Pincer!", "volley": "Volley!", "hold": "Hold!"}
## A field pack's commander takes the enemies within this many metres; an ambush room's takes
## everything in its room.
const MUSTER_RANGE := 7.0
## The volley: shots on each beat, BEAT seconds apart (the first after one beat).
const VOLLEYS := 3
const BEAT := 1.1
## Pincer: the two close on opposite sides at this distance, then strike together; they go anyway
## after PINCER_WAIT.
const PINCER_RING := 3.2
const PINCER_WAIT := 3.0
## Surround: the ring closes from RING_START to RING_END metres over the first RING_CLOSE seconds.
const RING_START := 5.5
const RING_END := 2.2
const RING_CLOSE := 3.0

var _commander: WeakRef
var _members: Array = []          # WeakRefs to Enemy
var order := ""
var order_left := 0.0
var gap := 2.0
var broken := false
var peak := 0                     # most members it has had at once ("winning" = half are down)
var last_order := ""
var banner: WeakRef = weakref(null)
var horned := false
## Pincer: the two chosen, who has arrived, whether they've gone, seconds waited.
var pincer: Array = []
var _pincer_at := {}
var pincer_go := false
var _pincer_t := 0.0
## Volley: beats left and seconds to the next.
var volleys_left := 0
var _beat_t := 0.0
var _muster_t := 0.0


func _init(p_commander: Node) -> void:
	_commander = weakref(p_commander)


func commander() -> Enemy:
	var c: Variant = _commander.get_ref()
	return c if c is Enemy and not (c as Enemy).is_dead() else null


func members() -> Array:
	var out: Array = []
	for w in _members:
		var e: Variant = w.get_ref()
		if e is Enemy and not (e as Enemy).is_dead() and not (e as Enemy).is_queued_for_deletion():
			out.append(e)
	return out


func has(e: Enemy) -> bool:
	return members().has(e)


func add(e: Enemy) -> void:
	if e == null or has(e) or e == commander():
		return
	_members.append(weakref(e))
	var lead := commander()
	if lead != null and lead.profile.get("reboots", false):   # step 225: an Overseer's warband Elites are Prototypes on any mode
		PrototypeModule.maybe_attach(e, lead.rng, true)
	e.squad = self
	peak = maxi(peak, members().size())
	if order != "":
		e.set_order_mark(order)


## Takes in the enemies that fight under it: everything in its ambush room, or (a field pack)
## everything close by. Never a boss, another commander or another squad's member.
func muster(tree: SceneTree, delta: float = 1.0) -> void:
	_muster_t -= delta
	if broken or _muster_t > 0.0:
		return
	_muster_t = 1.0
	var c := commander()
	if c == null or not c.is_inside_tree():
		return
	var room := c.room_group()
	for n in tree.get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e == c or e.is_dead() or e.squad != null or e.boss_rank != "" or e.role == "commander" \
				or e.profile.get("no_squad", false):   # burrowers and rooted plants can't follow orders
			continue
		if room != &"" and e.is_in_group(room) or room == &"" and e.room_group() == &"" \
				and e.global_position.distance_to(c.global_position) <= MUSTER_RANGE:
			add(e)


## Runs its clock (the commander calls this each physics tick while it fights).
func tick(delta: float) -> void:
	if broken:
		return
	gap -= delta
	if order == "":
		return
	order_left -= delta
	if order == "pincer" and not pincer_go:
		_pincer_t += delta
		var ready := pincer.filter(func(w): return w.get_ref() != null and _pincer_at.has(w.get_ref().get_instance_id()))
		if _pincer_t >= PINCER_WAIT or (not pincer.is_empty() and ready.size() >= _live(pincer).size()):
			pincer_go = true
	if order == "volley" and volleys_left > 0:
		_beat_t -= delta
		if _beat_t <= 0.0:
			if fire_volley():
				_beat_t = BEAT
				volleys_left -= 1
				var c := commander()
				if c:
					c.volley_beat(VOLLEYS - volleys_left)
			else:
				_beat_t = 0.1   # another's blow is about to land: the drum waits for it
	if order_left <= 0.0:
		end_order()


## Every shooter that can fires, their shots timed to reach the player together (one parry answers the volley, step 562). False: no
## room in the crowd's rhythm just now, and nobody fired.
func fire_volley() -> bool:
	var who: Array = members().filter(func(e): return e.is_shooter() and e.can_volley())
	if who.is_empty():
		return true
	var lands := 0.0
	for e in who:
		lands = maxf(lands, e.shot_lands())
	var hold: float = who[0]._fit(who.map(func(e): return GroupTactics.part(e, lands, -1.0, Vector3.INF, true)))
	if hold < 0.0:
		return false
	for e in who:
		e.volley_shot(lands + hold)
	return true


func wants_order() -> bool:
	return not broken and order == "" and gap <= 0.0 and not members().is_empty()


## Which order fits (GDD 17 C): you near its shooters → Shield wall; you low on HP → Press; the
## squad scattered → Surround; you far off → Volley; you winning → Hold. Otherwise a Pincer if it
## has two skirmishers, else Surround. Only orders the squad can carry out, and never the same
## order twice running when another will do.
static func choose_order(s: Dictionary) -> String:
	var options: Array = []
	if s.get("winning", false):
		options.append("hold")
	if s.get("near_shooters", false) and s.get("brutes", 0) > 0:
		options.append("shield_wall")
	if s.get("player_hp", 1.0) < 0.4 and s.get("melee", 0) > 0:
		options.append("press")
	if s.get("far", false) and s.get("ranged", 0) > 0:
		options.append("volley")
	if s.get("scattered", false) and s.get("melee", 0) > 0:
		options.append("surround")
	if s.get("skirmishers", 0) >= 2:
		options.append("pincer")
	if s.get("melee", 0) > 0:
		options.append("surround")
		options.append("press")
	if s.get("ranged", 0) > 0:
		options.append("volley")
	options.append("hold")
	for o in options:
		if o != s.get("last", ""):
			return o
	return options[0]


## The situation as choose_order reads it, seen from `player`.
func situation(player: Combatant) -> Dictionary:
	var ms := members()
	var s := {"last": last_order, "brutes": 0, "ranged": 0, "melee": 0, "skirmishers": 0}
	var mid := Vector3.ZERO
	var nearest := INF
	for e in ms:
		mid += e.global_position
		nearest = minf(nearest, _flat(e.global_position - player.global_position))
		match String(e.profile.get("pattern", "")):
			"brute": s.brutes += 1
			"skirmish": s.skirmishers += 1
		if e.is_shooter():
			s.ranged += 1
			if _flat(e.global_position - player.global_position) < 5.0:
				s["near_shooters"] = true
		else:
			s.melee += 1
	if not ms.is_empty():
		mid /= ms.size()
		var spread := 0.0
		for e in ms:
			spread += _flat(e.global_position - mid)
		s["scattered"] = spread / ms.size() > 6.0
	s["far"] = nearest > 10.0
	s["player_hp"] = player.hp / maxf(player.max_hp, 1.0)
	s["winning"] = peak >= 2 and ms.size() * 2 <= peak
	return s


func start_order(name: String, player: Combatant) -> void:
	order = name
	last_order = name
	order_left = Tuning.ORDER_TIME
	pincer = []
	_pincer_at = {}
	pincer_go = false
	_pincer_t = 0.0
	var ms := members()
	match name:
		"press":
			if player:
				EnemyProfiles.set_bonus(player, "melee", 1)
			for e in ms:
				e.apply_status(Enums.Status.RALLIED)
		"pincer":
			for e in ms:
				if pincer.size() < 2 and String(e.profile.get("pattern", "")) == "skirmish":
					pincer.append(weakref(e))
			for e in ms:
				if pincer.size() < 2 and not e.is_shooter() and not _live(pincer).has(e):
					pincer.append(weakref(e))
			for i in pincer.size():
				pincer[i].get_ref().pincer_side = 1.0 if i == 0 else -1.0
		"volley":
			volleys_left = VOLLEYS
			_beat_t = BEAT
	for e in ms:
		e.set_order_mark(name)


func arrived(e: Enemy) -> void:
	_pincer_at[e.get_instance_id()] = true


func in_pincer(e: Enemy) -> bool:
	return _live(pincer).has(e)


func end_order() -> void:
	if order == "press":
		EnemyProfiles.clear_bonus()
	order = ""
	order_left = 0.0
	volleys_left = 0
	pincer = []
	gap = randf_range(Tuning.ORDER_GAP[0], Tuning.ORDER_GAP[1])
	for e in members():
		e.set_order_mark("")
		e.pincer_side = 0.0


## The commander fell (GDD 17 C, Breaking the squad).
func break_squad(fields_parent: Node = null) -> void:
	if broken:
		return
	end_order()
	broken = true
	var c: Variant = _commander.get_ref()
	if fields_parent and fields_parent.is_inside_tree():
		for f in FieldEffect.live_fields(fields_parent.get_tree()):
			if f.caster == c:
				f.end()
	var b: Variant = banner.get_ref()
	if b and is_instance_valid(b):
		b.fall()
	for e in members():
		e.squad = null
		e.broken(Tuning.BROKEN_STAGGER)
	_members.clear()


## Where a banner or the commander stands for Hold.
func anchor() -> Vector3:
	var b: Variant = banner.get_ref()
	if b and is_instance_valid(b) and not b.is_broken:
		return b.global_position
	var c := commander()
	return c.global_position if c else Vector3.INF


## The middle of the living members (INF without any).
func middle() -> Vector3:
	var ms := members()
	if ms.is_empty():
		return Vector3.INF
	var mid := Vector3.ZERO
	for e in ms:
		mid += e.global_position
	return mid / ms.size()


## Where the commander stands: `behind` metres behind the squad's middle, seen from the player.
static func rear_spot(mid: Vector3, player: Vector3, behind: float) -> Vector3:
	var away := mid - player
	away.y = 0.0
	if away.length() < 0.1:
		away = Vector3(0, 0, 1)
	return mid + away.normalized() * behind


## Surround: slot `i` of `n` round the player, starting at the player's back (`back` is the
## direction from the player to their back), at the ring's radius `t` seconds into the order.
static func ring_slot(player: Vector3, back: Vector3, i: int, n: int, t: float) -> Vector3:
	var r := lerpf(RING_START, RING_END, clampf(t / RING_CLOSE, 0.0, 1.0))
	var base := atan2(back.z, back.x)
	var a := base + TAU * i / maxf(n, 1)
	return player + Vector3(cos(a), 0, sin(a)) * r


func elapsed() -> float:
	return Tuning.ORDER_TIME - order_left


static func _live(list: Array) -> Array:
	return list.map(func(w): return w.get_ref()).filter(func(e): return e != null and not e.is_dead())


static func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()
