class_name ZoneFence
extends Node3D
## A fence a waiting zoner raises near you (step 566, GDD 17 H "Jobs"): a straight line on the ground, FENCE_LENGTH m long,
## drawn in red for FENCE_WARN s, then up for FENCE_TIME s. It blocks nothing: crossing it costs a small hit and a short slow
## (never Bind, no Chill: that would open you up to the crowd). Jump it, break it with FENCE_BLOWS blows or shots, or walk round.
## Players only. Stunning its zoner while the line still fills stops it. GroupTactics decides who raises one, when, and where
## (`spot_for`), and drops it early when it would leave you no way out (`drop`).
## Its look is the region's: brambles, roots, a laser fence, a line of stars; a red strip on the ground marks what hurts.

const GROUP := &"zone_fences"
const HALF_WIDTH := 0.4
## Feet above this clear it.
const HEIGHT := 0.55
const FADE := 0.35
const RED := Color(1.0, 0.14, 0.08)
## Room it keeps: from walls past its ends, from another fence, from a jump course; how uneven its ground may be.
const END_ROOM := 2.0
const APART := 4.0
const COURSE_ROOM := 3.0
const STEP_MAX := 0.5
const GAP := 1.0

enum Phase { WARN, UP, FALL }

## Tests stand in for the physics world: func(from, to) -> bool, whether there is open, level floor all along that line.
static var floor_probe := Callable()

var a := Vector3.ZERO
var b := Vector3.ZERO
var heights: Array = []      # the ground's height at evenly spread points from a to b
var phase: Phase = Phase.WARN
var look := "saltmere"
var mode: Enums.Mode = Enums.Mode.NORMAL
var touches := 0
var _t := 0.0
var _of: WeakRef             # the zoner
var _on: WeakRef             # the player it was raised against
var _next := {}
var _slow := {}
var _was := {}
var _warn: AttackTelegraph
var _handle: Handle
var _wall: Node3D


## What blows and shots strike: one node that follows the player along the line, so a swing at any part of the fence finds it.
class Handle extends StrikeProp:
	var fence: ZoneFence

	func surface_distance(from: Vector3) -> float:
		var q := Geometry3D.get_closest_point_to_segment(Vector3(from.x, 0, from.z), Vector3(fence.a.x, 0, fence.a.z), Vector3(fence.b.x, 0, fence.b.z))
		return maxf(Vector2(from.x - q.x, from.z - q.z).length() - radius, 0.0)

	func hit_by_segment(from: Vector3, to: Vector3, pad: float) -> bool:
		if not live:
			return false
		var low := Vector3(0, from.y, 0)
		var pts := Geometry3D.get_closest_points_between_segments(from, Vector3(to.x, from.y, to.z),
			Vector3(fence.a.x, 0, fence.a.z) + low, Vector3(fence.b.x, 0, fence.b.z) + low)
		return pts[0].distance_to(pts[1]) <= radius + pad and from.y <= fence.middle().y + height + pad


static func place(parent: Node, zoner: Node, target: Node, line: Dictionary) -> ZoneFence:
	var f := ZoneFence.new()
	f.a = line.a
	f.b = line.b
	f.heights = line.heights
	f._of = weakref(zoner)
	f._on = weakref(target)
	f.mode = zoner.mode if zoner is Enemy else Enums.Mode.NORMAL
	f.look = region_look(parent)
	parent.add_child(f)
	WorldPos.place(f, f.middle())
	return f


## The region a node stands in, by its key; Saltmere's where there is none (the camp, a Wager).
static func region_look(n: Node) -> String:
	while n != null:
		if n.has_method("travel_to_region"):   # the arena
			var def := RegionDef.by_id(n.region) if n.region != &"" else null
			return def.key if def != null else "saltmere"
		n = n.get_parent()
	return "saltmere"


## Every fence that is up or being raised.
static func live(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group(GROUP).filter(func(f): return f.phase != Phase.FALL and not f.is_queued_for_deletion())


## Those raised against `pc`, oldest first.
static func on(pc: Node) -> Array:
	return live(pc.get_tree()).filter(func(f): return f._on.get_ref() == pc)


# --- Where it may stand -------------------------------------------------------------------

## A line for a fence round `pc`, as near to `side` (a bearing) as there is room, or {}. `taken`: the arcs already closed.
static func spot_for(pc: PlayerController, side: float, taken: Array) -> Dictionary:
	var at := pc.global_position
	for turn in [0.0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4]:
		var out := GroupTactics.toward(side + turn)
		var along := Vector3(-out.z, 0, out.x)
		var mid := at + out * Tuning.FENCE_DIST
		var from := mid - along * Tuning.FENCE_LENGTH * 0.5
		var to := mid + along * Tuning.FENCE_LENGTH * 0.5
		if GroupTactics.leaves_way_out(taken + [GroupTactics.arc_of_line(at, from, to)]) and _room(pc, from, to, along) \
				and on_floor(pc, at, [mid]) and on_floor(pc, mid, [from - along * END_ROOM, to + along * END_ROOM]):
			var h := _heights(pc, from, to)
			from.y = h[0]
			to.y = h[h.size() - 1]
			return {"a": from, "b": to, "heights": h}
	return {}


## Clear of other fences, live red shapes and jump courses.
static func _room(pc: PlayerController, from: Vector3, to: Vector3, along: Vector3) -> bool:
	for f in live(pc.get_tree()):
		if _between(from, to, f.a, f.b) < APART:
			return false
	for c in GroupTactics.circles(pc.get_tree()):
		if _between(from, to, c[0], c[0]) < c[1] + HALF_WIDTH:
			return false
	for l in GroupTactics.lines(pc.get_tree()):
		if _between(from, to, l[0], l[1]) < l[2] + HALF_WIDTH:
			return false
	for course in pc.get_tree().get_nodes_in_group("jump_courses"):
		for i in 5:
			var p := from.lerp(to, i / 4.0)
			for off in [Vector3.ZERO, along.cross(Vector3.UP) * COURSE_ROOM, -along.cross(Vector3.UP) * COURSE_ROOM]:
				if course.over_pool(p + off):
					return false
	return true


static func _between(a1: Vector3, a2: Vector3, b1: Vector3, b2: Vector3) -> float:
	var pts := Geometry3D.get_closest_points_between_segments(Vector3(a1.x, 0, a1.z), Vector3(a2.x, 0, a2.z), Vector3(b1.x, 0, b1.z), Vector3(b2.x, 0, b2.z))
	return pts[0].distance_to(pts[1])


## Open, level floor all the way from `from` to each of `ends`: no wall (the unseen ones over water count), no step, no drop. A
## doorway or a bridge is narrower than a fence with END_ROOM past each end, so one never stands there.
static func on_floor(pc: PlayerController, from: Vector3, ends: Array) -> bool:
	if floor_probe.is_valid():
		return ends.all(func(e): return floor_probe.call(from, e))
	var space := pc.get_world_3d().direct_space_state
	for e in ends:
		var far := Vector2(e.x - from.x, e.z - from.z).length()
		var start := _ground(space, from, pc.global_position.y)
		var last := start
		for i in range(1, ceili(far) + 1):
			var h := _ground(space, from.lerp(e, minf(i / far, 1.0)), last)
			if is_nan(h) or is_nan(last) or absf(h - last) > STEP_MAX:
				return false
			last = h
		if is_nan(start) or not _ray(space, Vector3(from.x, start + 0.6, from.z), Vector3(e.x, last + 0.6, e.z)).is_empty():
			return false
	return true


## The floor's height at `p`, looked for round `y`; NAN if there is none.
static func _ground(space: PhysicsDirectSpaceState3D, p: Vector3, y: float) -> float:
	if is_nan(y):
		return NAN
	var hit := _ray(space, Vector3(p.x, y + 1.2, p.z), Vector3(p.x, y - 1.2, p.z))
	return hit.position.y if not hit.is_empty() else NAN


## The first thing on a ray that isn't a creature.
static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	var skip: Array[RID] = []
	for i in 10:
		var q := PhysicsRayQueryParameters3D.create(from, to)
		q.exclude = skip
		var hit := space.intersect_ray(q)
		if hit.is_empty() or not hit.collider is Combatant:
			return hit
		skip.append(hit.rid)
	return {}


static func _heights(pc: PlayerController, from: Vector3, to: Vector3) -> Array:
	var out: Array = []
	var y := pc.global_position.y
	for i in 6:
		if not floor_probe.is_valid():
			var h := _ground(pc.get_world_3d().direct_space_state, from.lerp(to, i / 5.0), y)
			y = y if is_nan(h) else h
		out.append(y)
	return out


# --- Its life -----------------------------------------------------------------------------

func middle() -> Vector3:
	return (a + b) * 0.5


## The ground's height under the fence at `k` (0 at a, 1 at b).
func ground(k: float) -> float:
	var x := clampf(k, 0.0, 1.0) * (heights.size() - 1)
	var i := mini(int(x), heights.size() - 2)
	return lerpf(heights[i], heights[i + 1], x - i)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_to_group(GROUP)
	_warn = AttackTelegraph.line(get_parent(), a, b - a, a.distance_to(b), HALF_WIDTH * 2.0, Tuning.FENCE_WARN)
	_warn.set_meta(&"fence", true)
	Sfx.play("field_place", middle() + Vector3(0, 0.3, 0), -6.0)


func _physics_process(delta: float) -> void:
	advance(delta, get_tree().get_nodes_in_group("players") if is_inside_tree() else [])


## Its clock, and whoever crosses it (tests call it).
func advance(delta: float, players: Array) -> void:
	_t += delta
	match phase:
		Phase.WARN:
			var z = _of.get_ref()
			if z is Enemy and (z.is_dead() or z._state == Enemy.State.DAZED):
				drop()
			elif _t >= Tuning.FENCE_WARN:
				_rise()
		Phase.UP:
			for p in players:
				if p is PlayerController and not p.is_dead():
					_mind(p, delta)
			if _t >= Tuning.FENCE_TIME:
				drop()
		Phase.FALL:
			for p in players:   # the slow of a fence just crossed runs out by itself
				if p is PlayerController:
					_drag(p, delta)
			if _t >= FADE and _slow.is_empty():
				queue_free()


func _rise() -> void:
	phase = Phase.UP
	_t = 0.0
	_handle = Handle.new()
	_handle.fence = self
	_handle.hits = Tuning.FENCE_BLOWS
	_handle.radius = HALF_WIDTH
	_handle.height = 1.0
	_handle.sound = {"aetherworks": "strike_metal", "skyreach": "strike_metal"}.get(look, "strike_wood")
	_handle.break_sound = {"aetherworks": "crystal_shatter", "skyreach": "crystal_shatter"}.get(look, "roots_snap")
	_handle.note = "broken!"
	add_child(_handle)
	_handle.broken.connect(drop)
	_handle.struck.connect(func(_left): _shake())
	_build()
	Sfx.play({"aetherworks": "fence_up", "skyreach": "aurora_chime"}.get(look, "root_burst"), middle() + Vector3(0, 0.5, 0), -5.0)


## It falls: broken, run out, stopped, or to give the player their way out.
func drop() -> void:
	if phase == Phase.FALL:
		return
	if phase == Phase.WARN and is_instance_valid(_warn):
		_warn.queue_free()
	phase = Phase.FALL
	_t = 0.0
	if _handle != null:
		_handle.set_live(false)
	if _wall != null and is_inside_tree():
		create_tween().tween_property(_wall, "position:y", _wall.position.y - 1.3, FADE).set_ease(Tween.EASE_IN)


## Whether feet at `p` touch it.
func covers(p: Vector3, margin: float = 0.0) -> bool:
	var line := b - a
	line.y = 0.0
	var k := Vector3(p.x - a.x, 0, p.z - a.z).dot(line) / line.length_squared()
	return _between(p, p, a, b) <= HALF_WIDTH + margin and p.y < ground(k) + HEIGHT


func _mind(pc: PlayerController, delta: float) -> void:
	var id := pc.get_instance_id()
	var at := pc.global_position
	if _handle != null:
		_handle.global_position = _nearest(at) if _handle.is_inside_tree() else _handle.position
	var was: Vector3 = _was.get(id, at)
	_was[id] = at
	_next[id] = float(_next.get(id, 0.0)) - delta
	var through := was.distance_to(at) < 3.0 and _between(was, at, a, b) < 0.05 and at.y < middle().y + HEIGHT   # a dash can cross it within a tick
	if _next[id] <= 0.0 and (covers(at) or through):
		_next[id] = GAP
		_slow[id] = Tuning.FENCE_SLOW_TIME
		touches += 1
		var element: Enums.Element = Enums.Element.NEUTRAL
		pc.receive({"damage": FloorHazard.damage_for(pc, Tuning.FENCE_SHARE * FloorHazard.share_mult(mode, OverloadLadder.of(self)), element),
			"crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true, "by": "Fence"})
	_drag(pc, delta)


func _drag(pc: PlayerController, delta: float) -> void:
	var id := pc.get_instance_id()
	if not _slow.has(id):
		return
	_slow[id] -= delta
	if _slow[id] <= 0.0 or pc.is_dead():
		_slow.erase(id)
	else:
		pc.apply_terrain(Tuning.FENCE_SLOW)


func _nearest(p: Vector3) -> Vector3:
	var q := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0, p.z), Vector3(a.x, 0, a.z), Vector3(b.x, 0, b.z))
	return Vector3(q.x, ground(Vector3(q.x - a.x, 0, q.z - a.z).length() / maxf(Tuning.FENCE_LENGTH, 0.1)), q.z)


# --- Its look -----------------------------------------------------------------------------

func _shake() -> void:
	if _wall == null or not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(_wall, "position:x", 0.08, 0.04)
	tw.tween_property(_wall, "position:x", 0.0, 0.12)


## Everything it is made of hangs on `_wall`, in the world's axes round the middle, and grows out of the ground.
func _build() -> void:
	_wall = Node3D.new()
	add_child(_wall)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(a)
	var red := SignalPalette.map_signal(RED)
	# What hurts: a glowing red strip that follows the ground.
	var strip: Array[Transform3D] = []
	for i in heights.size() - 1:
		var p := _at((i + 0.5) / (heights.size() - 1))
		var from := _at(float(i) / (heights.size() - 1))
		var to := _at(float(i + 1) / (heights.size() - 1))
		strip.append(Transform3D(_sized(_along(to - from), Vector3(HALF_WIDTH * 1.1, 0.05, from.distance_to(to) + 0.02)), p + Vector3(0, 0.04, 0)))
	_many(BoxMesh.new(), EnvMaterials.flat(red.darkened(0.45), red, 0.35), strip)
	match look:
		"aetherworks": _build_laser(red)
		"skyreach": _build_stars(rng, red)
		"gloamfen": _build_stems(rng, Color(0.25, 0.17, 0.11), Color(0.36, 0.42, 0.2), 9, 0.15, 1.1, red)
		_: _build_stems(rng, Color(0.32, 0.27, 0.15), Color(0.5, 0.2, 0.14), 16, 0.09, 1.0, red)
	if is_inside_tree():
		_wall.position.y = -1.2
		create_tween().tween_property(_wall, "position:y", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _at(k: float) -> Vector3:
	var p := a.lerp(b, k)
	return Vector3(p.x, ground(k), p.z) - middle()


## A basis whose z runs along `d`.
static func _along(d: Vector3) -> Basis:
	var z := d.normalized()
	var x := (Vector3.UP if absf(z.y) < 0.95 else Vector3.RIGHT).cross(z).normalized()
	return Basis(x, z.cross(x), z)


## `t` with its own axes stretched.
static func _sized(t: Basis, by: Vector3) -> Basis:
	return Basis(t.x * by.x, t.y * by.y, t.z * by.z)


func _many(mesh: Mesh, mat: Material, at: Array[Transform3D], shadow: bool = false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mat
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wall.add_child(m)


## Brambles (thin, many, thorned) and roots (thick, few): stems that leave the ground, arch along the line and go back in.
func _build_stems(rng: RandomNumberGenerator, bark: Color, tip: Color, count: int, thick: float, high: float, red: Color) -> void:
	var seg := CylinderMesh.new()
	seg.top_radius = 0.8
	seg.bottom_radius = 1.0
	seg.height = 1.0
	seg.radial_segments = 6
	seg.rings = 0
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 4
	cone.rings = 0
	var stems: Array[Transform3D] = []
	var thorns: Array[Transform3D] = []
	var side := (b - a).cross(Vector3.UP).normalized()
	var length := a.distance_to(b)
	for n in count:
		var k := (n + rng.randf_range(0.1, 0.9)) / count
		var span := rng.randf_range(0.7, 1.3) / length * (1.0 if n % 2 else -1.0)
		var top := high * rng.randf_range(0.65, 1.1)
		var lean := rng.randf_range(-0.3, 0.3)
		var last := _at(k) - Vector3(0, 0.1, 0) + side * lean
		for i in range(1, 7):
			var u := i / 6.0
			var p := _at(clampf(k + span * u, 0.0, 1.0)) + side * lean * cos(u * PI) + Vector3(0, sin(u * PI) * top - 0.1, 0)
			var d := p - last
			var up := _along(d) * Basis(Vector3.RIGHT, PI * 0.5)   # the cylinder's own axis (y) along the stem
			var w := thick * (1.0 - 0.45 * u)
			stems.append(Transform3D(_sized(up, Vector3(w, d.length() * 1.15, w)), (p + last) * 0.5))
			if i > 1 and i < 6:
				var out := (up * Vector3(cos(i * 2.4 + n), 0, sin(i * 2.4 + n))).normalized()
				thorns.append(Transform3D(_sized((_along(out) * Basis(Vector3.RIGHT, PI * 0.5)), Vector3(0.035, 0.2, 0.035)), p + out * (w + 0.06)))
			last = p
	_many(seg, EnvMaterials.flat(bark), stems, true)
	_many(cone, EnvMaterials.flat(tip.lerp(red, 0.5), red, 0.5), thorns)


## Two alloy posts and three red beams (LaneFence's look, in danger's colour).
func _build_laser(red: Color) -> void:
	var posts: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	var beams: Array[Transform3D] = []
	var turn := _along(Vector3(b.x - a.x, 0, b.z - a.z))
	for k in [0.0, 1.0]:
		posts.append(Transform3D(_sized(turn, Vector3(0.24, 1.15, 0.24)), _at(k) + Vector3(0, 0.5, 0)))
		caps.append(Transform3D(_sized(turn, Vector3(0.3, 0.1, 0.3)), _at(k) + Vector3(0, 1.1, 0)))
	for h in [0.3, 0.6, 0.9]:
		var from := _at(0.0) + Vector3(0, h, 0)
		var to := _at(1.0) + Vector3(0, h, 0)
		beams.append(Transform3D(_sized(_along(to - from), Vector3(0.06, 0.06, from.distance_to(to))), (from + to) * 0.5))
	_many(BoxMesh.new(), EnvMaterials.flat(Color(0.3, 0.33, 0.36), Color.BLACK, 0.0, 0.45, 0.6), posts, true)
	_many(BoxMesh.new(), EnvMaterials.flat(red.darkened(0.4), red, 2.0), caps)
	_many(BoxMesh.new(), EnvMaterials.flat(red.darkened(0.4), red, 2.4), beams)


## A row of small pale stars over the red strip, joined like a constellation.
func _build_stars(rng: RandomNumberGenerator, red: Color) -> void:
	var gem := SphereMesh.new()   # four sides and one ring: an octahedron
	gem.radius = 0.5
	gem.height = 1.0
	gem.radial_segments = 4
	gem.rings = 1
	var stars: Array[Transform3D] = []
	var links: Array[Transform3D] = []
	var last := Vector3.INF
	for i in 8:
		var p := _at(i / 7.0) + Vector3(0, 0.35 + 0.45 * float(i % 2) + rng.randf_range(-0.08, 0.08), 0)
		var s := rng.randf_range(0.26, 0.4)
		stars.append(Transform3D(_sized(Basis(Vector3.UP, rng.randf() * PI), Vector3(s, s * 1.5, s)), p))
		if last != Vector3.INF:
			links.append(Transform3D(_sized(_along(p - last), Vector3(0.05, 0.05, p.distance_to(last))), (p + last) * 0.5))
		last = p
	_many(gem, EnvMaterials.flat(Color(0.95, 0.9, 0.75), Color(1.0, 0.85, 0.6), 1.1), stars)
	_many(BoxMesh.new(), EnvMaterials.flat(red.darkened(0.3), red, 1.8), links)
