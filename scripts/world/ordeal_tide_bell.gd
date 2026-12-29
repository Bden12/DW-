class_name OrdealTideBell
extends Ordeal
## Saltmere's Ordeal, the Tide Bell (step 571; GDD 09 "The Tide Bell"): a drowned court in a shallow sea, six bells on broken arches round
## it and a great one behind. Echoes made of the tide come at you one blow at a time and you parry them. A chain of parries rings the
## next bell; six bells and the great one answers. Kills count for nothing: an echo that falls is back with the next wave of water.
##   chain    every blow parried adds one. A blow that reaches you ends it, and so does one your guard only holds, so holding (or
##            mashing) block never rings a bell. A blow you walk away from does neither, but the chain ebbs CHAIN_HOLD s after its last parry.
##   rhythm   the echoes don't decide when to strike: `_conduct` does. Each bell has a phrase (s before each blow), played from its
##            start whenever a chain begins, so it can be learnt; every phrase is quicker and longer than the last. The blow itself is an
##            ordinary one, booked like any other (GroupTactics), its tell only ever held longer (Enemy.beat_at).
##   teaching on the first bell a pale ring closes on your feet and meets them as the blow lands. After it you have the rhythm to go by.
##   Hard     quicker phrases, longer chains, no rings, and every third blow is a pounce: a red circle, which a parry answers too.
## The third parry of three is your own Counterburst (step 563): the whole crowd reels, and that breath is yours to hit them in.

## One row a bell: {crowd, need (the chain), phrase}. Step 583: only the first is one steady beat, so a chain is read, not counted. No gap may be under the mode's contact gap and its slack (tested).
const BELLS := [
	{"crowd": 2, "need": 3, "phrase": [1.9]},
	{"crowd": 3, "need": 4, "phrase": [1.7, 1.2]},
	{"crowd": 3, "need": 5, "phrase": [1.6, 1.0, 1.3]},
	{"crowd": 4, "need": 5, "phrase": [1.5, 1.0, 1.0]},
	{"crowd": 5, "need": 6, "phrase": [1.3, 1.0, 1.5, 0.95]},
	{"crowd": 5, "need": 7, "phrase": [1.5, 0.95, 0.95, 1.3, 0.95], "red": 4},
]
const HARD_BELLS := [
	{"crowd": 3, "need": 3, "phrase": [1.4]},
	{"crowd": 4, "need": 5, "phrase": [1.3, 0.95, 0.95]},
	{"crowd": 4, "need": 6, "phrase": [1.3, 0.92, 1.3, 0.92]},
	{"crowd": 5, "need": 6, "phrase": [1.1, 0.9, 0.9]},
	{"crowd": 5, "need": 7, "phrase": [1.3, 0.9, 0.9, 1.1, 0.9]},
	{"crowd": 6, "need": 8, "phrase": [1.2, 0.9, 0.9]},
]
const RINGS_FOR := 1              ## bells that have the closing ring (never on Hard)
const RED_EVERY := 3              ## Hard: every third blow is a red circle (a row's own "red" sets it for one bell: Normal's last)
const COURT := 8.5                ## the floor's radius
const LEAD := 1.1                 ## s an echo is called ahead of its blow: the dart in and the tell
const RED_LEAD := 1.0
const CHAIN_HOLD := 6.0
const LATE := 0.4                 ## s past its moment before a call that never came to a blow is dropped
const KIND := "Gristlehop"
const TIDE := Color(0.2, 0.62, 0.85)
const PALE := Color(0.78, 0.93, 1.0)
const GOLD := Color(1.0, 0.86, 0.5)
## The bells' notes, rising to the octave.
const NOTES := [0.75, 0.84, 0.945, 1.0, 1.125, 1.26]

var bell := 0                      ## bells rung
var chain := 0
var best := 0
var echoes: Array[Enemy] = []
var counts := {"blows": 0, "parried": 0, "held": 0, "hurt": 0, "broken": 0, "calls": 0, "red": 0}
var _seen_parries := 0
var _hold := 0.0
var _next := 0.0                   ## the next blow's moment, on GroupTactics' clock
var _step := 0                     ## its place in the phrase
var _calls: Array = []             ## {who, at, begun, red}
var _last: Enemy
var _back: Array[float] = []       ## fallen echoes: s until each is back
var _bells: Array = []             ## {pivot, mat, light, at}
var _great: Dictionary = {}
var _stones: Array = []            ## the chain's stones, in the floor round the middle
var _water: ShaderMaterial
var _sea: Node3D
var _swell := 0.0


func _init() -> void:
	id = &"saltmere"
	limit = Tuning.ORDEAL_BELL_TIME


func table() -> Array:
	return HARD_BELLS if is_hard() else BELLS


func now_bell() -> Dictionary:
	return table()[mini(bell, table().size() - 1)]


func ring_radius() -> float:
	return COURT


# --- The try -----------------------------------------------------------------------------------------

func _begin() -> void:
	bell = 0
	best = 0
	for k in counts:
		counts[k] = 0
	_seen_parries = player.parries
	if not player.damaged.is_connected(_on_struck):
		player.damaged.connect(_on_struck)
	_calls.clear()
	_back.clear()
	_last = null
	_set_chain(0)
	for b in _bells:
		_light(b, 0.0)
	if not _great.is_empty():
		_light(_great, 0.0)
	_next = GroupTactics.now() + 3.2
	_fill()
	Sfx.play("bell_toll", arena_at + Vector3(0, 3, -8), -4.0, 0.8)


func _run(delta: float) -> void:
	_heard_parries()
	if state != State.RUN:   # the last bell
		return
	if chain > 0:
		_hold -= delta
		if _hold <= 0.0:
			_break("The chain ebbs away")
	_tend(delta)
	_conduct()


func _clear(did_win_it: bool) -> void:
	if is_instance_valid(player) and player.damaged.is_connected(_on_struck):
		player.damaged.disconnect(_on_struck)
	for t in get_tree().get_nodes_in_group("telegraphs") if is_inside_tree() else []:
		if t is Node3D and t.global_position.distance_to(arena_at) < COURT * 2.0:
			t.queue_free()
	for e in echoes:
		if is_instance_valid(e) and not e.is_dead():
			GroupTactics.release(e, true)
			if e.is_inside_tree():
				_splash(e.global_position, 14)
			e.remove_from_group("enemies")
			e.queue_free()
	echoes.clear()
	_calls.clear()
	_back.clear()
	if did_win_it:
		_finale()
	elif is_inside_tree() and is_instance_valid(player):
		Sfx.play("bell_crack", player.global_position + Vector3(0, 2, 0), -5.0, 0.7)


## A press that parried counts once, however many blows it caught (PlayerController.parries).
func _heard_parries() -> void:
	var got := player.parries - _seen_parries
	_seen_parries = player.parries
	for i in got:
		counts.parried += 1
		_set_chain(chain + 1)
		if chain >= int(now_bell().need):
			_ring_bell()
			return


## A blow got to you. Held on the guard or not, it wasn't parried.
func _on_struck(_who: Combatant, result: Dictionary) -> void:
	if state != State.RUN or result.get("dot", false) or result.get("heal", false):
		return
	counts["held" if result.get("guarded", false) else "hurt"] += 1
	_heard_parries()   # what was parried on this same tick came first
	if state == State.RUN and chain > 0:
		_break("Blocked, not parried" if result.get("guarded", false) else "")
	_step = 0


func _break(why: String) -> void:
	counts.broken += 1
	_set_chain(0)
	_step = 0
	if why != "" and is_instance_valid(player):
		player.popup_text(why, Color(0.75, 0.82, 0.88))
	Sfx.play("bell_hit", player.global_position + Vector3(0, 1, 0), -9.0, 0.55)


func _set_chain(n: int) -> void:
	chain = n
	best = maxi(best, n)
	_hold = CHAIN_HOLD
	var need := int(now_bell().need)
	for i in _stones.size():
		var s: Dictionary = _stones[i]
		s.node.visible = i < need
		if i < need:   # the stones stand evenly round, as many as the chain asks
			var a := TAU * i / need
			s.node.position = Vector3(sin(a), 0, -cos(a)) * 4.4
		_stone(s, i < n)
	if n > 0:
		_answer(n, need)


func _ring_bell() -> void:
	var b := bell
	bell += 1
	_ring_look(b)
	player.heal(player.max_hp * Tuning.ORDEAL_BELL_HEAL)
	_calls.clear()
	if bell >= table().size():
		finish(true)
		return
	for e in echoes:   # the tide draws back: a breath before the next phrase
		if is_instance_valid(e) and not e.is_dead():
			e.beat_at = -1.0
			e.stun(Tuning.ORDEAL_BELL_REST * 0.6, "")
	_set_chain(0)
	_step = 0
	_next = GroupTactics.now() + Tuning.ORDEAL_BELL_REST + LEAD
	_fill()
	if bell == RINGS_FOR and not is_hard():
		said.emit("The ring is gone, and the beat will change. Watch the echo that glows.", 5.0)


# --- The echoes --------------------------------------------------------------------------------------

func living() -> Array:
	return echoes.filter(func(e): return is_instance_valid(e) and not e.is_dead() and not e.is_queued_for_deletion())


func _fill() -> void:
	for i in int(now_bell().crowd) - living().size() - _back.size():
		_back.append(0.25 * i)


func _tend(delta: float) -> void:
	echoes = echoes.filter(func(e): return is_instance_valid(e) and not e.is_dead() and not e.is_queued_for_deletion())
	for i in range(_back.size() - 1, -1, -1):
		_back[i] -= delta
		if _back[i] <= 0.0:
			_back.remove_at(i)
			_rise()
	var called := _calls.map(func(c): return c.who)
	for e in echoes:   # nobody strikes, pounces or takes a job of its own accord
		e._special_cd = maxf(e._special_cd, 5.0)
		if not e in called:
			e._retry_t = maxf(e._retry_t, 0.2)
			e.beat_at = -1.0
		var off: Vector3 = e.global_position - arena_at
		off.y = 0.0
		if off.length() > COURT - 0.4 and e._state != Enemy.State.TRAVEL:
			var back := off.normalized() * (COURT - 0.4)
			e.global_position = Vector3(arena_at.x + back.x, e.global_position.y, arena_at.z + back.z)


## An echo comes up out of the wet stone, on the side with the most room.
func _rise() -> void:
	var from := player.global_position - arena_at
	from.y = 0.0
	var spot := Vector3.ZERO
	var most := -1.0
	for i in 8:
		var a := rng.randf() * TAU
		var at := Vector3(sin(a), 0, cos(a)) * rng.randf_range(COURT * 0.55, COURT * 0.82)
		var room := at.distance_to(from)
		for e in living():
			room = minf(room, at.distance_to(e.global_position - arena_at) * 1.4)
		if room > most:
			most = room
			spot = at
	var e := make_echo()
	e.position = spot + Vector3(0, 0.05, 0)
	ring.add_child(e)
	e.emerge("rise", 0.8)
	e.died.connect(func(_w):
		if state == State.RUN:
			_splash(e.global_position, 18)
			_back.append(Tuning.ORDEAL_ECHO_BACK))
	echoes.append(e)
	_splash(arena_at + spot, 12)


## One echo: a Gristlehop with a single bite, no pack instincts and nothing to give. Its blow is a share of your own HP, so the Ordeal
## asks the same of every level.
func make_echo() -> Enemy:
	var e := Enemy.new()
	e.setup(KIND, level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
	e.reward_mult = 0.0
	e.can_leash = false
	e.conducted = true
	e.veiled = true   # no nameplate over a thing you aren't meant to kill
	var p: Dictionary = e.profile.duplicate(true)
	p.pack_roles = []
	p.relay_max = 0
	p.string = ["gh_bite"]
	p.string_time = [0.35]
	p.string_mult = [1.0]
	p.windup = 0.4 if is_hard() else 0.5
	e.profile = p
	if is_instance_valid(player):
		var plain := DamageCalc.physical(0.0, e.stats.strength, 0.0, 1.0, player.stats.defense, player.stats.get_res(e.element))
		e.dmg_mult = player.max_hp * Tuning.ORDEAL_BELL_BLOW[1 if is_hard() else 0] / maxf(plain, 0.01)
	var skin := RewardFx._additive(Color(TIDE, 0.55))
	e.set_meta(&"skin", skin)
	if e.model != null:
		for m in e.model.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_overlay = skin
	return e


# --- The rhythm --------------------------------------------------------------------------------------

## Calls the next echo when its blow is due, and follows each call to its end.
func _conduct() -> void:
	var now := GroupTactics.now()
	for i in range(_calls.size() - 1, -1, -1):
		var c: Dictionary = _calls[i]
		var e = c.who
		if not is_instance_valid(e) or e.is_dead() or e.is_stunned():
			_drop_call(i)
			continue
		if not c.begun:
			var booked := GroupTactics.booked_by(player, e)
			if e._state in [Enemy.State.WINDUP, Enemy.State.SPECIAL] and not booked.is_empty():
				c.begun = true
				var lands: float = booked[-1].hits[0][0]
				_next += maxf(lands - c.at, 0.0)   # it came late: the phrase waits for it
				c.at = lands
				counts.blows += 1
				_glow(e, true)
				if bell < RINGS_FOR and not is_hard():
					_closing_ring(lands - now)
			elif now > c.at + LATE:
				_drop_call(i)
				_next = maxf(_next, now + LEAD * 0.6)
		elif now > c.at + 0.2:
			_drop_call(i)
	if now < _next - LEAD or _calls.any(func(c): return not c.begun):
		return
	var every := int(now_bell().get("red", RED_EVERY if is_hard() else 0))
	var red := every > 0 and int(counts.calls) % every == every - 1
	var e := _choose(red)
	if e == null:
		_next = maxf(_next, now + 0.6)   # they are all reeling: the breath a Counterburst earns
		return
	_next = maxf(_next, now + LEAD * 0.75)
	counts.calls += 1
	red = red and _flat(e) >= float(e.profile.special_range[0])
	if red:
		counts.red += 1
		e._special_cd = 0.0
	e._retry_t = 0.0
	e._attack_cd = 0.0
	e.beat_at = _next   # a red one that finds no room to leap bites instead, on the same beat
	_calls.append({"who": e, "at": _next, "begun": false, "red": red})
	_last = e
	var phrase: Array = now_bell().phrase
	_step += 1
	_next += float(phrase[_step % phrase.size()])


func _drop_call(i: int) -> void:
	var e = _calls[i].who
	_calls.remove_at(i)
	if is_instance_valid(e):
		e.beat_at = -1.0
		_glow(e, false)


## The echo that strikes next: free to, near enough to arrive in time, and not the one that struck last if another can.
## A red one has room to leap.
func _choose(red: bool) -> Enemy:
	var called := _calls.map(func(c): return c.who)
	var out: Enemy = null
	var least := INF
	for e in living():
		if e in called or e._state != Enemy.State.MOVE:
			continue
		var cost := absf(_flat(e) - (5.0 if red else 3.4)) + (6.0 if e == _last else 0.0)
		if cost < least:
			least = cost
			out = e
	return out


func _flat(e: Enemy) -> float:
	var d := e.global_position - player.global_position
	return Vector2(d.x, d.z).length()


# --- The HUD -----------------------------------------------------------------------------------------

func hud_state() -> Dictionary:
	var out := super()
	out.goals = [bell, table().size()]
	out.chain = [chain, int(now_bell().need)]
	out.hold = clampf(_hold / CHAIN_HOLD, 0.0, 1.0) if chain > 0 else 0.0
	out.line = "Parry %d in a row to ring the next bell" % int(now_bell().need)
	if state == State.SHOWN:
		out.line = "The Tide Bell answers" if _did_win else _why
	return out


# --- The landmark ------------------------------------------------------------------------------------

## Up to the great bell, which has hung above the picture all along.
func win_view() -> Array:
	return [arena_at + Vector3(0, 2.0, -5.0), 24.0]


func solids() -> Array:
	return [[Vector3(6.1, 0, 2.6), 1.6, 2.5], [Vector3(-4.9, 0, 1.1), 0.8, 1.0], [Vector3(-6.0, 0, 2.2), 0.6, 0.6]]


## A broken arch of the drowned kingdom on the river's edge, a bell in it as tall as you are, and the way in under it.
func _build_landmark() -> void:
	var stone := SaltmereCourses._stone()
	for s in [-1.0, 1.0]:
		var high := 7.4 if s < 0.0 else 6.6
		BellKit.box(self, Vector3(1.3, high, 1.3), stone, Vector3(3.1 * s, high * 0.5 - 0.2, 0), Vector3(0, 0.06 * s, -0.025 * s))
		BellKit.box(self, Vector3(1.9, 0.7, 1.9), stone, Vector3(3.1 * s, 0.3, 0))
		BellKit.box(self, Vector3(1.7, 0.4, 1.7), stone, Vector3(3.05 * s, high - 0.2, 0), Vector3(0, 0.1, 0))
	BellKit.box(self, Vector3(6.6, 0.85, 1.1), stone, Vector3(0.1, 7.1, 0), Vector3(0, 0, 0.09))
	BellKit.box(self, Vector3(1.6, 0.8, 1.2), stone, Vector3(-4.9, 0.25, 1.1), Vector3(0.2, -0.7, 0.3))   # what fell off it
	BellKit.box(self, Vector3(1.0, 0.6, 0.9), stone, Vector3(-6.0, 0.15, 2.2), Vector3(0.1, -0.4, -0.2))
	for r in 3:   # worn steps down toward the track
		BellKit.box(self, Vector3(5.0 + r * 0.9, 0.12, 0.75), stone, Vector3(0, 0.14 - r * 0.05, 1.0 + r * 0.75))
	var mat := BellKit.own_bronze()
	mat.set_shader_parameter(&"glow", 2.2)
	var hang := Node3D.new()
	hang.position = Vector3(0.05, 6.7, 0)
	add_child(hang)
	BellKit.rod(hang, Vector3.ZERO, Vector3(0, -0.5, 0), 0.09, BellKit.rope())
	BellKit.part(hang, BellKit.bell(), mat, Vector3(0, -2.6, 0), Vector3.ONE * 1.45)
	# One that fell, sunk in the bank by the steps: from the track the camera sees this one whole.
	BellKit.part(self, BellKit.bell(), BellKit.bronze(1.6, 1.15), Vector3(5.9, -0.9, 2.6), Vector3.ONE * 2.0, Vector3(0.16, -0.4, -0.3))
	if is_inside_tree():
		var sway := hang.create_tween().set_loops()
		for i in 3:   # it stirs by itself, and every third swing it sounds: you hear it from the track
			sway.tween_property(hang, "rotation:z", 0.06, 2.2).set_trans(Tween.TRANS_SINE)
			if i == 0:
				sway.tween_callback(_toll)
			sway.tween_property(hang, "rotation:z", -0.06, 2.2).set_trans(Tween.TRANS_SINE)
	door = DungeonDoor.new()
	door.action_text = "face the Ordeal"
	door.title = "Ordeal: The Tide Bell"
	door.stone_frame = false
	door.width = 4.9
	door.height = 4.0
	door.depth = 1.6
	door.arch_spring = 0.55
	door.title_height = 8.4
	door.glow_color = Color(0.35, 0.8, 1.0)
	door.position = Vector3(0, 0, 0.5)
	add_child(door)
	door.talk_range = 1.8   # you have to come up the steps: nobody running along the track, or from a pack, is asked


func _toll() -> void:
	var pc := get_tree().get_first_node_in_group("players") as Node3D
	if pc != null and not running() and pc.global_position.distance_to(global_position) < 24.0:
		Sfx.play("bell_toll", global_position + Vector3(0, 4, 0), -13.0, 1.15)
		RewardFx.ring(self, door_step() - Vector3(0, 0.05, 0), TIDE, 4.5, 1.6)


# --- The court ---------------------------------------------------------------------------------------

func _build_ring() -> void:
	var stone := SaltmereCourses._stone()
	_sea = Node3D.new()
	ring.add_child(_sea)
	var sea := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(260, 260)
	sea.mesh = pm
	sea.material_override = EnvMaterials.water(Color(0.04, 0.17, 0.23), Color(0.1, 0.36, 0.42))
	sea.position.y = -0.4
	_sea.add_child(sea)
	var bed := BellKit.box(ring, Vector3(260, 0.4, 260), EnvMaterials.flat(Color(0.08, 0.15, 0.17)), Vector3(0, -2.4, 0))
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The floor: two broad steps of slate, bronze let into it like the face of a clock.
	for d in [[COURT + 2.0, -0.62, 0.7], [COURT + 0.9, -0.34, 0.6]]:
		BellKit.part(ring, _disc(d[0], d[2]), EnvMaterials.flagstone(Color(0.4, 0.43, 0.44), Color(0.2, 0.34, 0.3), 0.3), Vector3(0, d[1], 0))
	BellKit.part(ring, _disc(COURT, 0.5), EnvMaterials.flagstone(Color(0.2, 0.27, 0.31), Color(0.12, 0.3, 0.3), 0.25), Vector3(0, -0.25, 0))
	var br := BellKit.bronze(0.0, 1.25)
	for r in [COURT - 0.25, COURT - 1.0, 3.5]:
		BellKit.ring(ring, r, 0.08, br, Vector3(0, -0.04, 0))
	for i in 24:
		var a := TAU * i / 24.0
		BellKit.box(ring, Vector3(0.12, 0.03, 0.75 if i % 4 else 2.6), br, Vector3(sin(a), 0, cos(a)) * (COURT - (0.62 if i % 4 else 1.9)) + Vector3(0, 0.006, 0), Vector3(0, a, 0))
	_floor_and_wall()
	for i in 8:
		_stones.append(_make_stone())
	for i in BELLS.size():   # west to east round the far side: they light in the order you read them
		var a := deg_to_rad(lerpf(-68.0, 68.0, i / float(BELLS.size() - 1)))
		_bells.append(_standing_bell(Vector3(sin(a), 0, -cos(a)) * (COURT + 2.4), a, stone))
	_great = _great_bell(stone)
	for i in 9:   # the kingdom's broken columns, out in the water
		var a := deg_to_rad(-150.0 + 37.0 * i)
		var far := 21.0 + 5.0 * float((i * 7) % 4)
		var high := 2.0 + float((i * 5) % 4) * 1.5
		BellKit.rod(ring, Vector3(sin(a) * far, -2.0, -cos(a) * far), Vector3(sin(a) * far + 0.25 * (i % 3), high, -cos(a) * far), 0.95, stone)
		BellKit.box(ring, Vector3(2.5, 0.5, 2.5), stone, Vector3(sin(a) * far, high * 0.98 if i % 3 else 0.0, -cos(a) * far), Vector3(0.1, a, 0.14 if i % 2 else 0.0))
	way_out = WayOut.new()   # a low lit stone behind you as you come in: nothing tall stands between you and the camera
	way_out.talk_range = 1.4
	way_out.position = Vector3(0, 0, COURT - 0.9)
	ring.add_child(way_out)
	BellKit.box(way_out, Vector3(1.9, 0.35, 0.7), stone, Vector3(0, 0.12, 0.35))
	BellKit.box(way_out, Vector3(1.3, 0.06, 0.3), EnvMaterials.flat(Color(0.1, 0.2, 0.26), Color(0.35, 0.8, 1.0), 1.6), Vector3(0, 0.3, 0.35))
	way_out.used.connect(func(p): if state == State.RUN: leave_asked.emit(p))


class WayOut:
	extends Interactable

	func prompt() -> String:
		return "leave the Ordeal"


static func _disc(r: float, high: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = high
	c.radial_segments = 48
	c.rings = 1
	return c


func _floor_and_wall() -> void:
	var body := StaticBody3D.new()
	ring.add_child(body)
	var flat := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(COURT * 2.0 + 6.0, 2.0, COURT * 2.0 + 6.0)
	flat.shape = box
	flat.position.y = -1.0
	body.add_child(flat)
	for i in 20:   # sealed: nothing to see, nothing gets out or in
		var a := TAU * i / 20.0
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = Vector3(TAU * COURT / 20.0 + 1.0, 14.0, 1.0)
		c.shape = s
		c.position = Vector3(sin(a) * (COURT + 0.4), 6.0, cos(a) * (COURT + 0.4))
		c.rotation.y = a
		body.add_child(c)


## A stone of the chain: a small bronze-rimmed eye in the floor that lights with its parry.
func _make_stone() -> Dictionary:
	var n := Node3D.new()
	ring.add_child(n)
	BellKit.ring(n, 0.42, 0.07, BellKit.bronze(0.0, 1.3), Vector3(0, 0.0, 0))
	var mat := EnvMaterials.flat(Color(0.1, 0.16, 0.19), Color(0.35, 0.8, 1.0), 0.0).duplicate() as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.8, 1.0)
	mat.emission_energy_multiplier = 0.0
	BellKit.part(n, _disc(0.37, 0.05), mat, Vector3(0, 0.0, 0))
	return {"node": n, "mat": mat, "lit": false}


func _stone(s: Dictionary, on: bool) -> void:
	if s.lit == on:
		return
	s.lit = on
	var tw := (s.node as Node3D).create_tween()
	tw.tween_property(s.mat, "emission_energy_multiplier", 3.4 if on else 0.0, 0.08 if on else 0.35)
	if on:
		RewardFx.column(ring, s.node.global_position, PALE, 2.6, 0.34, 0.7)


func _standing_bell(at: Vector3, a: float, stone: Material) -> Dictionary:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = -a
	ring.add_child(n)
	for s in [-1.0, 1.0]:
		BellKit.box(n, Vector3(0.55, 4.6, 0.55), stone, Vector3(1.4 * s, 1.0, 0), Vector3(0, 0.1 * s, 0.02 * s))
		BellKit.box(n, Vector3(0.95, 0.7, 0.95), stone, Vector3(1.4 * s, -0.2, 0))
	BellKit.box(n, Vector3(3.9, 0.45, 0.7), stone, Vector3(0, 3.35, 0), Vector3(0, 0, 0.03))
	return _hung(n, Vector3(0, 3.15, 0), 1.2, 7.0)


func _great_bell(stone: Material) -> Dictionary:
	var n := Node3D.new()
	n.position = Vector3(0, 0, -(COURT + 9.0))
	ring.add_child(n)
	for s in [-1.0, 1.0]:
		BellKit.box(n, Vector3(2.0, 13.0, 2.0), stone, Vector3(5.0 * s, 3.0, 0), Vector3(0, 0.05 * s, 0.03 * s))
		BellKit.box(n, Vector3(2.9, 2.0, 2.9), stone, Vector3(5.0 * s, -0.4, 0))
	BellKit.box(n, Vector3(12.8, 1.4, 1.9), stone, Vector3(0, 9.6, 0), Vector3(0, 0, 0.035))
	return _hung(n, Vector3(0, 9.0, 0), 3.4, 20.0)


func _hung(n: Node3D, at: Vector3, k: float, light_range: float) -> Dictionary:
	var pivot := Node3D.new()
	pivot.position = at
	n.add_child(pivot)
	var mat := BellKit.own_bronze()
	mat.set_shader_parameter(&"glow", 0.15)
	BellKit.rod(pivot, Vector3.ZERO, Vector3(0, -0.35 * k, 0), 0.06 * k, BellKit.rope())
	BellKit.part(pivot, BellKit.bell(), mat, Vector3(0, -1.75 * k, 0), Vector3.ONE * k)
	var l := OmniLight3D.new()
	l.light_color = Color(0.45, 0.82, 1.0)
	l.light_energy = 0.0
	l.omni_range = light_range
	l.position = at + Vector3(0, -1.2 * k, 1.2 * k)
	n.add_child(l)
	return {"pivot": pivot, "mat": mat, "light": l, "k": k}


# --- What it answers with ----------------------------------------------------------------------------

func _light(b: Dictionary, k: float) -> void:
	b.mat.set_shader_parameter(&"glow", 0.15 + 7.0 * k)
	b.mat.set_shader_parameter(&"shade", 1.0 + 1.4 * k)
	b.light.light_energy = 5.0 * k


## A parry in the chain: its stone lights, a note climbs, and the sea answers, wider each time.
func _answer(n: int, need: int) -> void:
	if not is_inside_tree() or not is_instance_valid(player) or not player.is_inside_tree():
		return
	var k := n / float(need)
	Sfx.play("peal_bell", player.global_position + Vector3(0, 1.5, 0), lerpf(-9.0, -3.0, k), NOTES[mini(bell, 5)] * (0.8 + 0.12 * n))
	RewardFx.ring(ring, player.global_position, TIDE.lerp(PALE, k), lerpf(3.0, COURT, k), 0.5 + 0.2 * k)
	for b in _bells.slice(bell, bell + 1):   # the bell you are ringing stirs
		_swing(b, 0.1 + 0.12 * k, 1)
		b.light.light_energy = 0.9 * k


func _ring_look(i: int) -> void:
	if not is_inside_tree() or i >= _bells.size():
		return
	var b: Dictionary = _bells[i]
	var at: Vector3 = b.pivot.global_position
	_light(b, 1.0)
	_swing(b, 0.75, 4)
	Sfx.play("peal_bell", at, 4.0, NOTES[mini(i, 5)])
	Sfx.play("bell_toll", at, -7.0, 1.0 + 0.09 * i)
	RewardFx.column(ring, Vector3(at.x, arena_at.y, at.z), PALE, 13.0, 1.5, 1.5)
	RewardFx.burst(ring, at - Vector3(0, 1.4, 0), GOLD, 26, 6.0, 1.1)
	RewardFx.ring(ring, arena_at, PALE, COURT + 3.0, 0.9)
	RewardFx.ring(ring, Vector3(at.x, arena_at.y - 0.3, at.z), TIDE, 9.0, 1.4)
	get_tree().call_group("camera_rig", "add_trauma", 0.25 + 0.04 * i)
	player.popup_text("%s bell" % ["First", "Second", "Third", "Fourth", "Fifth", "Last"][mini(i, 5)], GOLD)


func _swing(b: Dictionary, wide: float, times: int) -> void:
	var tw := (b.pivot as Node3D).create_tween()
	for i in times:
		var k := wide * (1.0 - i / float(times + 1))
		tw.tween_property(b.pivot, "rotation:x", k, 0.28).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b.pivot, "rotation:x", -k * 0.8, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(b.pivot, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)


## Six bells rung: the great one swings, and the others take it up one after another.
func _finale() -> void:
	if not is_inside_tree() or _great.is_empty():
		return
	_light(_great, 1.0)
	_swing(_great, 0.5, 4)
	var tw := create_tween()
	for i in _bells.size():
		tw.tween_callback(func():
			_swing(_bells[i], 0.8, 3)
			var at: Vector3 = _bells[i].pivot.global_position
			Sfx.play("peal_bell", at, 0.0, NOTES[i])
			RewardFx.column(ring, Vector3(at.x, arena_at.y, at.z), GOLD, 16.0, 1.4, 1.8)
			RewardFx.ring(ring, arena_at, GOLD, 5.0 + 2.5 * i, 1.0))
		tw.tween_interval(0.22)
	Sfx.play("bell_toll", _great.pivot.global_position, 6.0, 0.7)
	RewardFx.column(ring, player.global_position, GOLD, 11.0, 1.8, 2.6)
	RewardFx.burst(ring, player.global_position + Vector3(0, 1.2, 0), GOLD, 60, 8.0, 1.6)
	get_tree().call_group("camera_rig", "add_trauma", 0.6)


## The echo about to strike burns pale: which one, before when.
func _glow(e: Enemy, on: bool) -> void:
	var skin: StandardMaterial3D = e.get_meta(&"skin", null)
	if skin != null:
		skin.albedo_color = Color(PALE, 0.62) if on else Color(TIDE, 0.55)


## A pale ring that closes on your feet and meets them as the blow lands.
func _closing_ring(secs: float) -> void:
	if not is_inside_tree() or secs <= 0.05:
		return
	var mat := RewardFx._additive(Color(PALE, 0.0))
	var t := TorusMesh.new()
	t.inner_radius = 0.93
	t.outer_radius = 1.0
	t.rings = 40
	t.ring_segments = 4
	var m := MeshInstance3D.new()
	m.name = "BeatRing"
	m.mesh = t
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.drawn().add_child(m)
	m.position.y = 0.08
	m.scale = Vector3(3.2, 0.2, 3.2)
	var tw := m.create_tween().set_parallel(true)
	tw.tween_property(m, "scale", Vector3(0.75, 0.2, 0.75), secs)
	tw.tween_property(mat, "albedo_color:a", 0.95, secs * 0.6)
	tw.chain().tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tw.chain().tween_callback(m.queue_free)


func _splash(at: Vector3, n: int) -> void:
	if is_inside_tree():
		RewardFx.burst(ring, at + Vector3(0, 0.2, 0), TIDE.lerp(PALE, 0.4), n, 4.0, 0.7)
