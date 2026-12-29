class_name GloomPool
extends FloorHazard
## The Gloam Matriarch's gloom (step 577; GDD 18): every pool on her floor, held by one node and drawn as one sheet
## (gloom.gdshader), so a new pool builds nothing. It is a toxic pool to stand in (the same half speed, bubbling warning and
## poison: FloorHazard's own rules over this node's `covers`). What is its own:
##   CREEP   a pool widens slowly and puts out a strand to the nearest pool within `reach`; when it arrives, the two are joined.
##   FIRE    a fire spell, anything burning that stands in it, a fire weapon's blow or an ember bloom lights it. A red circle fills
##           (GroupTactics.REACT_WARN, a Flashfire's own warning, look, sound and name), it goes up, and the fire runs to every pool joined to it.
##   PUSH    a heavy blow (a finisher, a charged one, a blast, any blunt or crushing swing) beats a small pool back.
##   DRY     it dries up by itself after its life, unless the Rot Tide feeds it.
## There is always a clear way across, by how it grows: joined pools never make a ring (the pools, the strands and the tide's edge
## are a forest, `_web_roots`), and two that may not join keep a DOOR between them, as every pool does to the arena's walls.
## Who is hurt by the fire is the boss's business: `on_blaze`. Rounds, blasts and spells reach it through ShotBreak.

signal lit(web: int)                 # a web of so many pools has caught
signal spent(at: Vector3, radius: float)

const GLOOM := &"gloom"
const MOST := 12                     # what the shader holds: the cap, and those still drying up
const SMALLEST := 0.8
const STRAND_HALF := 0.5
const DOOR := 1.7                    # the least gap left where two pieces may not join
const SPREAD_TIME := 0.3
const DRY_SPEED := 0.9               # m of radius a second as it dries up
const WET := 2.5                     # a new pool is too wet for a burning body to light, so far (a spell or a blow still can)
const FIRE_SPEED := 9.0              # how fast the fire runs along the web, m a second
const FIRE_EDGE := 0.3               # the red circle's reach past the pool
const ASH_TIME := 0.45
const SEEK_EVERY := 0.3
const HANDS_FOR := 1.7               # how long after a fire spell is cast a bolt or a burst counts as fire
const PUSH_CD := 0.3
const TIDE := -9                     # a strand's far end that is the tide, not a pool
const SHADER := preload("res://scripts/visuals/shaders/gloom.gdshader")

## Set by the boss.
var half := 17.5                     # the arena's half width; the node stands in its middle
var cap := 3
var reach := 3.0                     # the widest gap a strand crosses
var creep := 0.1                     # m of radius a second
var wide := 1.35                     # how much wider than it fell a pool grows
var strand_speed := 0.5
var frozen := false                  # under the Bog Flood: nothing grows, nothing lights
var tide_edge := 0.0                 # from the middle to the tide's edge
var tide_up := [false, false, false, false]   # north, south, west, east (GloamMatriarch.TIDE_SIDES)
var keep_off: Array = []             # [Vector2, metres]: valves
var on_blaze := Callable()           # (center: Vector3, radius: float, blaze: Dictionary)
var on_tide_lit := Callable()        # (side: int)

var pools: Array = []                # [{id, p, r, goal, age, life, fire (< 0 cold), wait (< 0: the fire isn't coming), dry, blaze, push}]
var strands: Array = []              # [{a, b, k, at (its far end when b is TIDE), side, fire}]
var fed := 0                         # counters (tests, the bot)
var blazes := 0
var burned := 0
var joined := 0
var pushed := 0
var _next := 1
var _seek := 0.0
var _look_t := 0.0
var _sheet: ShaderMaterial
var _flames: Array = []
var _flame_i := 0
var _known := {}                     # player instance id -> when their fire spell stops counting (ms)


static func lay(at: Vector3, p_half: float, p_mode: Enums.Mode = Enums.Mode.NORMAL) -> GloomPool:
	var g := GloomPool.new()
	g.kind = Kind.TOXIC
	g.mode = p_mode
	g.half = p_half
	g.size = Vector2.ONE * p_half * 2.0
	g.position = Vector3(at.x, 0.0, at.z)
	g.safe_above = 0.4               # a jump clears a strand, and a lily pad stands above it
	return g


func _ready() -> void:
	super()
	add_to_group(GLOOM)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


# --- Asking ---------------------------------------------------------------------------------------------

func _flat(p: Vector3) -> Vector2:
	var me := _pos(self)
	return Vector2(p.x - me.x, p.z - me.z)


func world(p: Vector2) -> Vector3:
	return _pos(self) + Vector3(p.x, 0.0, p.y)


## Metres from `p` to the nearest gloom (below 0 inside it).
func gap_to(p: Vector3) -> float:
	var at := _flat(p)
	var best := INF
	for q in pools:
		best = minf(best, at.distance_to(q.p) - float(q.r))
	for s in strands:
		var seg := _segment(s)
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, seg[0], seg[1])) - STRAND_HALF)
	return best


func covers(p: Vector3) -> bool:
	return p.y <= safe_above and not frozen and gap_to(p) <= 0.0


func pool(id: int) -> Dictionary:
	for q in pools:
		if q.id == id:
			return q
	return {}


## Pools that count toward the cap: not drying up, not burning.
func live() -> Array:
	return pools.filter(func(q): return not q.dry and q.fire < 0.0)


func is_burning() -> bool:
	return pools.any(func(q): return q.fire >= 0.0 or q.wait >= 0.0)


## The strand as drawn and felt: from its pool as far as it has crept.
func _segment(s: Dictionary) -> Array:
	var a: Dictionary = pool(s.a)
	var end: Vector2 = s.at if s.b == TIDE else pool(s.b).p
	return [a.p, (a.p as Vector2).lerp(end, s.k)]


## Who touches `id`: by overlapping it, or by a strand that has arrived.
func neighbours(id: int) -> Array:
	var me := pool(id)
	var out := []
	for q in pools:
		if q.id != id and (me.p as Vector2).distance_to(q.p) <= float(me.r) + float(q.r):
			out.append(q.id)
	for s in strands:
		if s.k >= 1.0 and s.b != TIDE and id in [s.a, s.b]:
			var other: int = s.b if s.a == id else s.a
			if other not in out:
				out.append(other)
	return out


## Every pool joined to `id`, itself included.
func web(id: int) -> Array:
	var out := [id]
	var i := 0
	while i < out.size():
		for n in neighbours(out[i]):
			if n not in out:
				out.append(n)
		i += 1
	return out


func biggest_web() -> int:
	var best := 0
	for q in live():
		best = maxi(best, web(q.id).size())
	return best


## The webs as they are or will be once strands on their way arrive: pool id -> its root (TIDE for one the tide holds). No two pieces with one root
## may join again: that would close a ring.
func _web_roots() -> Dictionary:
	var up := {TIDE: TIDE}
	for q in pools:
		up[q.id] = q.id
	var find := func(x):
		while up[x] != x:
			x = up[x]
		return x
	for i in pools.size():
		for j in range(i + 1, pools.size()):
			if (pools[i].p as Vector2).distance_to(pools[j].p) <= float(pools[i].r) + float(pools[j].r):
				up[find.call(pools[i].id)] = find.call(pools[j].id)
	for s in strands:
		up[find.call(s.a)] = find.call(s.b)
	var out := {}
	for k in up:
		out[k] = find.call(k)
	return out


## How wide a pool at `at` may be: a DOOR short of the walls and of the tide's edge, and clear of the valves. `me`: the pool it is for.
func room_at(at: Vector2, me: int = 0) -> float:
	var out := INF
	for side in 4:
		out = minf(out, _edge(side) - _toward(side, at) - DOOR)
	for k in keep_off:
		out = minf(out, at.distance_to(k[0]) - float(k[1]))
	if me != 0:
		var mine := pool(me)
		for q in pools:
			if q.id == me or (mine.p as Vector2).distance_to(q.p) <= float(mine.r) + float(q.r):
				continue
			# It joins by a strand, never by swelling: both could be joined another way round already, or be later.
			if not strands.any(func(s): return (s.a == me and s.b == q.id) or (s.a == q.id and s.b == me)):
				out = minf(out, at.distance_to(q.p) - float(q.r) - DOOR)
		for s in strands:   # nor may it swell over another's strand
			if me not in [s.a, s.b]:
				var far: Vector2 = s.at if s.b == TIDE else pool(s.b).p
				out = minf(out, at.distance_to(Geometry2D.get_closest_point_to_segment(at, pool(s.a).p, far)) - STRAND_HALF - DOOR)
	return out


static func _toward(side: int, at: Vector2) -> float:
	return [-at.y, at.y, -at.x, at.x][side]


func _edge(side: int) -> float:
	return tide_edge if tide_up[side] else half


# --- Growing --------------------------------------------------------------------------------------------

## Gloom falls at `at` (world): a new pool, or more for the one it falls in. Returns the pool's id (0: no room for it). `push_out`: with
## the cap reached, the oldest dries up to make room; without it nothing falls.
func feed(at: Vector3, radius: float, life: float, push_out: bool = true) -> int:
	if frozen or not active:
		return 0
	var p := _flat(at)
	var r := minf(radius, room_at(p))
	if r < SMALLEST:
		return 0
	for q in live():
		if p.distance_to(q.p) < float(q.r) * 0.9:   # into one that is there: it swells, and is fresh again
			_freshen(q, radius, life)
			return q.id
	if live().size() >= cap:
		if not push_out:
			return 0
		_dry(live()[0])
	if pools.size() >= MOST:
		return 0
	# It touches a pool or keeps a DOOR from it, and never touches two of one web: that would close a ring.
	var roots := _web_roots()
	var met := {}
	var gaps := pools.map(func(q): return [p.distance_to(q.p) - float(q.r), q])
	gaps.sort_custom(func(a, b): return a[0] < b[0])
	for g in gaps:
		if g[0] >= r + DOOR:
			break
		if met.is_empty() and g[0] >= r and g[0] - DOOR < SMALLEST:
			r = g[0] + 0.15   # too near to stand apart: it touches
		elif g[0] >= r or met.has(roots[g[1].id]):
			r = g[0] - DOOR
		met[roots[g[1].id]] = true
	if r < SMALLEST or gaps.any(func(g): return g[0] >= r and g[0] < r + DOOR - 0.01):
		_freshen(gaps[0][1], radius, life)   # no room of its own: the nearest swells
		return gaps[0][1].id
	var id := _next
	_next += 1
	pools.append({"id": id, "p": p, "r": 0.05, "goal": r, "spread": r, "age": 0.0, "life": life, "fire": -1.0, "wait": -1.0, "dry": false,
		"blaze": {}, "push": 0.0, "limit": r * wide})
	fed += 1
	for s in strands.duplicate():   # one it falls across is swallowed: the web finds its way again
		if id not in [s.a, s.b]:
			var seg := _segment(s)
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])) < r + DOOR:
				strands.erase(s)
	return id


func _freshen(q: Dictionary, radius: float, life: float) -> void:
	q.goal = maxf(q.goal, minf(maxf(q.goal, minf(radius, q.limit)) + 0.3, radius * wide + 0.6))
	q.age = minf(q.age, 1.0)
	q.life = maxf(q.life, life)
	fed += 1


func _dry(q: Dictionary) -> void:
	q.dry = true
	q.wait = -1.0
	strands = strands.filter(func(s): return s.a != q.id and s.b != q.id)


## Everything dries up at once (the Bog Flood drowns it).
func drown() -> void:
	for q in pools:
		if q.fire < 0.0:
			_dry(q)


## The tide is up on `side` (its edge `tide_edge` from the middle): gloom beyond or against that edge is part of it now.
func raise_tide(side: int) -> void:
	tide_up[side] = true
	for q in live():
		if room_at(q.p) < SMALLEST:
			_dry(q)


## The tide is gone from `side`, and takes with it what it fed and whatever lies near that edge.
func drain_side(side: int, near: float) -> int:
	var n := 0
	tide_up[side] = false
	for q in live():
		var held := strands.any(func(s): return s.b == TIDE and s.a == q.id and s.side == side)
		if held or (tide_edge - _toward(side, q.p) - float(q.r) < near):
			_dry(q)
			n += 1
	return n


func clear() -> void:
	pools.clear()
	strands.clear()
	_known.clear()
	for f in _flames:
		f.emitting = false
	_draw()


func advance(delta: float, players = null) -> void:
	super(delta, players)
	_grow(delta)
	_burn(delta)


func _grow(delta: float) -> void:
	for q in pools:
		q.age += delta
		q.push = maxf(q.push - delta, 0.0)
		if q.fire >= 0.0:
			continue
		if q.dry:
			q.r -= DRY_SPEED * delta
			continue
		if q.age < SPREAD_TIME:
			q.r = maxf(q.r, float(q.spread) * q.age / SPREAD_TIME)
			continue
		if frozen:
			continue
		q.goal = minf(q.goal + creep * delta, maxf(q.limit, q.goal))
		if _seek <= delta or not q.has("room"):   # looked at as often as strands are: it moves slowly
			q["room"] = room_at(q.p, q.id)
		q.r = minf(move_toward(q.r, q.goal, 0.3 * delta), maxf(q.room, SMALLEST))
		var held := strands.any(func(s): return s.b == TIDE and s.a == q.id and s.k >= 1.0)
		if q.age > q.life and not held and q.wait < 0.0:
			_dry(q)
	for q in pools.filter(func(x): return x.r <= 0.05 and x.age > SPREAD_TIME):
		_forget(q)
	for s in strands:
		if s.k < 1.0 and not frozen:
			var seg_len: float = (pool(s.a).p as Vector2).distance_to(s.at if s.b == TIDE else pool(s.b).p)
			s.k = minf(s.k + strand_speed * delta / maxf(seg_len, 0.1), 1.0)
			if s.b != TIDE and (1.0 - float(s.k)) * seg_len <= float(pool(s.b).r) - 0.2:   # at the other's lip it has arrived
				s.k = 1.0
			if s.k >= 1.0:
				joined += 1
	_seek -= delta
	if _seek <= 0.0 and not frozen:
		_seek = SEEK_EVERY
		_put_out()


func _forget(q: Dictionary) -> void:
	pools.erase(q)
	strands = strands.filter(func(s): return s.a != q.id and s.b != q.id)


## One new strand, across the narrowest gap that would not close a ring.
func _put_out() -> void:
	if strands.size() >= MOST:
		return
	var able := live().filter(func(q): return q.age > 1.2 and q.wait < 0.0)
	var roots := _web_roots()
	var best := reach
	var pick := {}
	for i in able.size():
		var a: Dictionary = able[i]
		for j in range(i + 1, able.size()):
			var b: Dictionary = able[j]
			var gap: float = (a.p as Vector2).distance_to(b.p) - float(a.r) - float(b.r)
			if gap > 0.0 and gap < best and roots[a.id] != roots[b.id] and _open_run(a.p, b.p, [a.id, b.id]):
				best = gap
				pick = {"a": a.id, "b": b.id, "k": _start(a, b.p), "at": Vector2.ZERO, "side": -1, "fire": -1.0}
		if roots[a.id] == roots[TIDE]:
			continue
		for side in 4:
			if not tide_up[side]:
				continue
			var gap: float = tide_edge - _toward(side, a.p) - float(a.r)
			if gap < best:
				var end: Vector2 = (a.p as Vector2) + [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)][side] * (gap + float(a.r) + 0.6)
				if _open_run(a.p, end, [a.id]):
					best = gap
					pick = {"a": a.id, "b": TIDE, "k": _start(a, end), "at": end, "side": side, "fire": -1.0}
	if not pick.is_empty():
		strands.append(pick)


## A strand starts at its pool's lip, not in its middle.
func _start(a: Dictionary, to: Vector2) -> float:
	return clampf((float(a.r) - 0.3) / maxf((a.p as Vector2).distance_to(to), 0.1), 0.0, 0.95)


## Whether a strand from `a` to `b` stays a DOOR clear of every other piece, and off the valves.
func _open_run(a: Vector2, b: Vector2, ends: Array) -> bool:
	for q in pools:
		if q.id not in ends and Geometry2D.get_closest_point_to_segment(q.p, a, b).distance_to(q.p) < float(q.r) + STRAND_HALF + DOOR:
			return false
	for k in keep_off:
		if Geometry2D.get_closest_point_to_segment(k[0], a, b).distance_to(k[0]) < float(k[1]) + STRAND_HALF:
			return false
	for s in strands:
		if s.a in ends or s.b in ends:
			continue
		var far: Vector2 = s.at if s.b == TIDE else pool(s.b).p
		var pts := Geometry2D.get_closest_points_between_segments(a, b, pool(s.a).p, far)
		if pts[0].distance_to(pts[1]) < STRAND_HALF * 2.0 + DOOR:
			return false
	return true


# --- Fire -----------------------------------------------------------------------------------------------

## Lights every pool within `radius` of `at`. Returns whether one caught.
func ignite_in(at: Vector3, radius: float) -> bool:
	var p := _flat(at)
	for q in live():
		if p.distance_to(q.p) <= float(q.r) + radius and ignite(q.id):
			return true
	for s in strands.duplicate():
		var seg := _segment(s)
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg[0], seg[1])) <= STRAND_HALF + radius and ignite(s.a):
			return true
	return false


## The web `id` belongs to catches, starting there.
func ignite(id: int) -> bool:
	var q := pool(id)
	if q.is_empty() or q.dry or q.fire >= 0.0 or q.wait >= 0.0 or frozen:
		return false
	var blaze := {"pools": web(id).size(), "hit": {}}
	blazes += 1
	_catch(q, blaze)
	lit.emit(blaze.pools)
	return true


func _catch(q: Dictionary, blaze: Dictionary) -> void:
	q.fire = 0.0
	q.wait = -1.0
	q.blaze = blaze
	# The fire is already on its way to everything it touches.
	for id in neighbours(q.id):
		var n := pool(id)
		if n.fire < 0.0 and n.wait < 0.0 and not n.dry:
			n.wait = maxf((q.p as Vector2).distance_to(n.p) / FIRE_SPEED, 0.1)
			n.blaze = blaze
	for s in strands:
		if q.id in [s.a, s.b]:
			s.fire = maxf(s.fire, 0.0)
	if not is_inside_tree():
		return
	Sfx.play("flash_ignite", world(q.p) + Vector3(0, 0.3, 0), -4.0)
	AttackTelegraph.circle(get_parent(), world(q.p), float(q.r) + FIRE_EDGE, GroupTactics.REACT_WARN).set_meta(&"no_parry", true)


func _burn(delta: float) -> void:
	for q in pools.duplicate():
		if q.wait >= 0.0:
			q.wait -= delta
			if q.wait < 0.0:
				_catch(q, q.blaze)
		if q.fire < 0.0:
			continue
		var was: float = q.fire
		q.fire += delta
		if was < GroupTactics.REACT_WARN and q.fire >= GroupTactics.REACT_WARN:
			_blow(q)
		if q.fire >= GroupTactics.REACT_WARN + ASH_TIME:
			_forget(q)
	for s in strands:
		if s.fire >= 0.0:
			s.fire += delta


## The circle is full: it goes up.
func _blow(q: Dictionary) -> void:
	burned += 1
	var at := world(q.p)
	var r: float = float(q.r) + FIRE_EDGE
	if is_inside_tree():
		Sfx.play("flash_blast", at + Vector3(0, 0.5, 0), -2.0)
		get_tree().call_group("camera_rig", "add_trauma", 0.18)
		_flare(q.p, r)
	if on_blaze.is_valid():
		on_blaze.call(at, r, q.blaze)
	for s in strands:
		if s.b == TIDE and s.a == q.id and s.k >= 1.0 and on_tide_lit.is_valid():
			on_tide_lit.call(int(s.side))
	spent.emit(at, r)


## A heavy blow at `at` beats back the small pools within `radius`. A big one doesn't care.
func push_in(at: Vector3, radius: float) -> int:
	var p := _flat(at)
	var n := 0
	for q in live():
		if q.push > 0.0 or float(q.r) > Tuning.MATRIARCH_GLOOM_SMALL or p.distance_to(q.p) > float(q.r) + radius:
			continue
		q.push = PUSH_CD
		q.r -= Tuning.MATRIARCH_GLOOM_PUSH
		q.goal = q.r
		q.spread = minf(q.spread, q.r)
		n += 1
		pushed += 1
		if q.r < SMALLEST:
			_dry(q)
		if is_inside_tree():
			Sfx.play("toxic_bubble", world(q.p), -2.0, 1.3)
			WaveRing.pulse(get_parent(), world(q.p), maxf(q.r, 0.4) + 0.9, maxf(q.r, 0.4), 0.3, Color(0.55, 0.8, 0.45), 0.35)
	return n


# --- What reaches it ------------------------------------------------------------------------------------

## A player's blast, burst or pillar (ShotBreak.in_radius): fire lights, anything else is a heavy blow.
static func blast(tree: SceneTree, at: Vector3, radius: float) -> void:
	for g: GloomPool in tree.get_nodes_in_group(GLOOM):
		if g.pools.is_empty():
			continue
		if g._fire_in_hand(false):
			g.ignite_in(at, radius)
		else:
			g.push_in(at, radius)


## A player's cone (ShotBreak.in_cone), `half_angle` degrees either side of `fwd`.
static func cone(tree: SceneTree, from: Vector3, fwd: Vector3, cone_reach: float, half_angle: float) -> void:
	for i in 3:
		var along := cone_reach * (0.25 + 0.3 * i)
		blast(tree, from + fwd * along, clampf(along * tan(deg_to_rad(half_angle)), 0.5, 3.0))


## A player's round or bolt on its way (ShotBreak.first_on_path): fire lights the first gloom it crosses.
static func shot(tree: SceneTree, from: Vector3, to: Vector3) -> void:
	for g: GloomPool in tree.get_nodes_in_group(GLOOM):
		if not g.pools.is_empty() and g._fire_in_hand(true):
			g.ignite_in((from + to) * 0.5, from.distance_to(to) * 0.5)


## Whether some player has just cast fire, or holds a fire weapon (`rounds`: one that shoots).
func _fire_in_hand(rounds: bool) -> bool:
	var now := Time.get_ticks_msec()
	for p in _who if _who != null else get_tree().get_nodes_in_group("players"):
		if int(_known.get(p.get_instance_id(), 0)) > now:
			return true
		if p is PlayerController and burns(p) and (not rounds or (p as PlayerController).weapon.ranged):
			return true
	return false


## A fire weapon in hand (its own element, or an element chip's).
static func burns(p: PlayerController) -> bool:
	return p.weapon != null and p.weapon_item != null and int(p.weapon_item.hit_element()[0]) == Enums.Element.FIRE


## Something `p` did (BuildEvents.fired). ATTACK comes at a swing's contact.
func _player_did(trigger: StringName, ctx: Dictionary, p: PlayerController) -> void:
	if trigger == BuildEvents.SPELL_CAST:
		var s: SpellDef = ctx.get("spell")
		if s != null and s.element == Enums.Element.FIRE:
			_known[p.get_instance_id()] = Time.get_ticks_msec() + int(HANDS_FOR * 1000.0)
	elif trigger == BuildEvents.ATTACK and p.weapon != null and not p.weapon.ranged:
		var heavy: bool = ctx.get("charged", false) or ctx.get("finisher", false) or p.weapon.type in [Enums.WeaponType.BLUNT, Enums.WeaponType.CRUSH]
		swing(p.global_position, p.forward(), p.weapon.reach * (1.15 if ctx.get("charged", false) else 1.0), p.weapon.arc_degrees, burns(p), heavy)


## A melee blow from `from`: the arc in front, sampled where it lands.
func swing(from: Vector3, fwd: Vector3, blow_reach: float, arc: float, fire: bool, heavy: bool) -> void:
	if pools.is_empty() or not (fire or heavy):
		return
	var at := from if arc >= 360.0 else from + fwd * blow_reach * 0.6
	var r := blow_reach if arc >= 360.0 else blow_reach * 0.45
	if fire:
		ignite_in(at, r)
	else:
		push_in(at, r)


var _met := {}


func _physics_process(delta: float) -> void:
	super(delta)
	_look_t -= delta
	if _look_t > 0.0:
		return
	_look_t = 0.2
	for p in get_tree().get_nodes_in_group("players"):
		if p is PlayerController and not _met.has(p.get_instance_id()) and p.build != null:
			_met[p.get_instance_id()] = true
			p.build.fired.connect(_player_did.bind(p))
	if not pools.is_empty() and not frozen:
		for grp in [&"players", &"enemies"]:
			for n in get_tree().get_nodes_in_group(grp):
				if n is Combatant and not n.is_dead() and n.statuses.has(Enums.Status.BURN):
					touch_fire(n.global_position)


## Something burning stands at `at`: the pool under it catches, once it is no longer fresh.
func touch_fire(at: Vector3) -> void:
	var p := _flat(at)
	for q in live():
		if q.age >= WET and p.distance_to(q.p) <= float(q.r) and ignite(q.id):
			return


# --- Looks ----------------------------------------------------------------------------------------------

func _build_visual() -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	m.mesh = pm
	_sheet = ShaderMaterial.new()
	_sheet.shader = SHADER
	_sheet.render_priority = -20
	_sheet.set_shader_parameter(&"danger", SignalPalette.map_signal(GroundFx.DANGER))
	_sheet.set_shader_parameter(&"strand_half", STRAND_HALF)
	m.material_override = _sheet
	m.position.y = 0.13   # over the lily pads' curled rims
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3(-half, -0.5, -half), Vector3(half * 2.0, 1.0, half * 2.0))
	_panel = m
	add_child(m)
	for i in 6:   # as many as go up together; each is used again
		var f := FinisherFx.flames(1.0, 46)
		f.one_shot = true
		f.explosiveness = 0.7
		f.emitting = false
		add_child(f)
		_flames.append(f)
	_draw()


func _flare(at: Vector2, r: float) -> void:
	if _flames.is_empty():
		return
	var f: GPUParticles3D = _flames[_flame_i % _flames.size()]
	_flame_i += 1
	f.position = Vector3(at.x, 0.1, at.y)
	(f.process_material as ParticleProcessMaterial).emission_sphere_radius = r * 0.85
	f.restart()


func _animate(_delta: float) -> void:
	_draw()


func _draw() -> void:
	if _sheet == null:
		return
	var n := mini(pools.size(), MOST)
	_panel.visible = n > 0
	if n == 0:
		return
	var at: Array = []
	var box := Rect2(pools[0].p, Vector2.ZERO)
	for i in n:
		var q: Dictionary = pools[i]
		var r: float = q.r
		var fire := clampf(float(q.fire) / GroupTactics.REACT_WARN, 0.0, 1.0) if q.fire >= 0.0 else 0.0
		if q.fire > GroupTactics.REACT_WARN:
			r *= 1.0 - 0.8 * (float(q.fire) - GroupTactics.REACT_WARN) / ASH_TIME
		at.append(Vector4(q.p.x, q.p.y, r, fire))
		box = box.merge(Rect2(q.p - Vector2.ONE * (r + 1.2), Vector2.ONE * (r + 1.2) * 2.0))
	var runs: Array = []
	var fires := PackedFloat32Array()
	for s in strands.slice(0, MOST):
		var seg := _segment(s)
		runs.append(Vector4(seg[0].x, seg[0].y, seg[1].x, seg[1].y))
		fires.append(clampf(float(s.fire) / 0.3, 0.0, 1.0) if s.fire >= 0.0 else 0.0)
		box = box.merge(Rect2(seg[1] - Vector2.ONE * 1.8, Vector2.ONE * 3.6))
	at.resize(MOST)
	runs.resize(MOST)
	fires.resize(MOST)
	for list in [at, runs]:
		for i in MOST:
			if list[i] == null:
				list[i] = Vector4.ZERO
	_sheet.set_shader_parameter(&"pool_count", n)
	_sheet.set_shader_parameter(&"strand_count", mini(strands.size(), MOST))
	_sheet.set_shader_parameter(&"pools", at)
	_sheet.set_shader_parameter(&"strands", runs)
	_sheet.set_shader_parameter(&"strand_fire", fires)
	var mid := box.get_center()
	_sheet.set_shader_parameter(&"area", Vector4(mid.x, mid.y, box.size.x * 0.5, box.size.y * 0.5))
	_sheet.set_shader_parameter(&"warn", clampf(_grace / TOXIC_WARN, 0.0, 1.0))
