class_name SaltmereCourses
extends RefCounted
## Saltmere's jump course (step 567; GDD 09 "The Broken Aqueduct"): the first one a player meets, optional, over
## the river just west of its bridge. A JumpCourse in its own local space, as `GloamfenCourses`: the origin is
## the south-west corner of its river cells (`k` in the map), x east, z south, y 0 the banks. One idea, a causeway
## of broken piers that climbs, in four beats on a path that keeps turning:
##   introduce  up a ramp from the track, a hop along the bank (over grass: a fall costs nothing), a step out
##              onto the first pier in the river
##   develop    two fallen column drums that sink under you, north then west, and back to a pier
##   twist      down onto a raft that carries you through the last standing arch
##   conclude   three rising steps to the span that still stands, its chest, and a drop to the north bank
## Every pier you reach wakes (`Waterway`): its runnel lights and water spills off it; the last one lets the
## whole spring go and the camera draws back over what you crossed. Too high to climb from the north bank.

const SITE := {"cols": [32, 37], "rows": [17, 18]}
## Where a walker stands to take the start ramp straight on (local; the bot's approach point).
const RAMP_BASE := Vector3(27, 0, 11.4)
const SIZE := Vector2(30.0, 10.0)
const RIVER := -0.45              ## the river's surface (FieldArea._build_water)
const RIVER_BED := -1.4
const D := 0.9
const LOW := 1.3
const TOP := 3.4                  ## the standing span: over any jump from the bank (JUMP_RISE_MAX is 1.1)
const SPAN := Rect2(-0.2, -11.2, 4.0, 5.2)       ## the span behind the goal, out over the north bank (x, z)
const CHEST := Vector3(1.8, TOP, -8.8)
const OPENING := Vector2(19.0, 24.0)            ## x of the gap in the south bank's wall, behind a low kerb
const KERB_H := 0.8
const ARCH := Vector3(10.8, 0.0, -5.0)          ## the middle of the arch the raft goes through
## Ground the course takes on the banks: the ramp and ledge, the pad, the span (kept clear of waysides).
const GROUND := Rect2(0.0, -14.0, 32.0, 26.0)

const PALE := Color(0.7, 0.72, 0.66)
const WET := Color(0.2, 0.26, 0.25)
const PLANK := Color(0.4, 0.3, 0.2)
const DRY := Color(0.13, 0.16, 0.18)
const AETHER := Color(0.35, 0.78, 1.0)


static func aqueduct() -> JumpCourse:
	var c := JumpCourse.new()
	var S := JumpPlatform.Kind.STATIC
	var K := JumpPlatform.Kind.SINKING
	var start := _p(c, S, Vector3(27.0, D, 3.5), Vector2(4, 4), D - 0.5)
	var bank := _p(c, S, Vector3(21.8, D, 3.0), Vector2(2.4, 2.4), D - 0.5)
	var first := _pier(c, Vector3(21.0, LOW, -1.8), 3.0)
	var drum_a := _p(c, K, Vector3(21.0, LOW, -7.0), Vector2(2.6, 2.6), 0.9)
	var drum_b := _p(c, K, Vector3(15.6, LOW, -7.0), Vector2(2.6, 2.6), 0.9)
	var rest := _pier(c, Vector3(15.6, LOW, -1.8), 3.0)
	var raft := c.add(JumpPlatform.make_log(Vector3(ARCH.x, 0.4, -1.9), Vector3(ARCH.x, 0.4, -8.3), Vector2(2.4, 2.6)))
	var step_a := _pier(c, Vector3(6.6, 1.4, -8.3), 2.4)
	var step_b := _pier(c, Vector3(6.8, 2.45, -3.9), 2.2)
	var goal := _pier(c, Vector3(1.8, TOP, -4.0), 4.0)
	for pair in [[start, bank], [bank, first], [first, drum_a], [drum_a, drum_b], [drum_b, rest], [rest, raft],
			[raft, step_a], [step_a, step_b], [step_b, goal]]:
		c.link(pair[0], pair[1])
	c.add_ramp(Vector3(27, 0, 9.8), Vector3(27, D, 5.5))
	c._ramps[0].material_override = _stone()
	c.platforms[raft].dress = _dress_raft
	for i in [drum_a, drum_b]:
		c.platforms[i].dress = _dress_drum
	for i in [start, bank, first, rest, step_a, step_b, goal]:
		c.platforms[i].dress = _dress_pier
	# The pool is the river itself: its own water shows, so only the bed you fall to is built. A fall in clean
	# water costs the usual HP share and no Poison ("pit").
	c.fall_kind = "pit"
	c.pool = Rect2(0.0, -SIZE.y, SIZE.x, SIZE.y)
	c.pool_y = RIVER - JumpCourse.WATER_LEVEL
	_box(c, Vector3(SIZE.x * 0.5, c.pool_y - 0.2, -SIZE.y * 0.5), Vector3(SIZE.x, 0.4, SIZE.y), null, true)
	_walls(c)
	_span(c)
	_arch(c)
	_ruins(c)
	var w := Waterway.new()
	w.course = c
	w.goal = goal
	c.add_child(w)
	return c


static func _p(c: JumpCourse, kind: JumpPlatform.Kind, at: Vector3, size: Vector2, pillar: float) -> int:
	return c.add(JumpPlatform.make(kind, at, size, pillar))


## A pier standing on the river's bed.
static func _pier(c: JumpCourse, at: Vector3, size: float) -> int:
	return _p(c, JumpPlatform.Kind.STATIC, at, Vector2(size, size), at.y - RIVER_BED - 0.5)


# --- The bank, the span and the arch ---------------------------------------------------------------------

## The river stays shut as it is everywhere else: walls along both banks, open only where the first pier stands,
## behind a kerb that stops a walk into the water but not a jump.
static func _walls(c: JumpCourse) -> void:
	var y := FieldArea.WALL_H * 0.5 - 1.0
	_box(c, Vector3(OPENING.x * 0.5, y, 0.1), Vector3(OPENING.x, FieldArea.WALL_H, 0.2), null, true)
	_box(c, Vector3((OPENING.y + SIZE.x) * 0.5, y, 0.1), Vector3(SIZE.x - OPENING.y, FieldArea.WALL_H, 0.2), null, true)
	_box(c, Vector3((SPAN.end.x + SIZE.x) * 0.5, y, -SIZE.y + 0.1), Vector3(SIZE.x - SPAN.end.x, FieldArea.WALL_H, 0.2), null, true)
	var stone := _stone()
	_box(c, Vector3((OPENING.x + OPENING.y) * 0.5, KERB_H * 0.5 - 0.2, 0.25), Vector3(OPENING.y - OPENING.x, KERB_H + 0.4, 0.5), stone)
	_mesh(c, _cube(Vector3(OPENING.y - OPENING.x + 0.2, 0.1, 0.62)), EnvMaterials.flat(PALE), Vector3((OPENING.x + OPENING.y) * 0.5, KERB_H - 0.04, 0.25))


## The span behind the goal: solid down to the bed, its north end over the bank.
static func _span(c: JumpCourse) -> void:
	var mid := SPAN.get_center()
	var h := TOP - RIVER_BED
	_box(c, Vector3(mid.x, TOP - h * 0.5, mid.y), Vector3(SPAN.size.x, h, SPAN.size.y), _stone())
	_mesh(c, _cube(Vector3(SPAN.size.x + 0.3, 0.35, SPAN.size.y)), EnvMaterials.flat(PALE.darkened(0.25)), Vector3(mid.x, TOP - 0.55, mid.y))
	# Its broken parapets: one long, one short, so the way off the end reads as open.
	_box(c, Vector3(0.0, TOP + 0.2, -8.0), Vector3(0.4, 0.4, 4.0), _stone())
	_box(c, Vector3(3.6, TOP + 0.2, -7.4), Vector3(0.4, 0.4, 2.8), _stone())


## The last standing arch, across the raft's way: two piers, a ring of blocks and the channel on top.
static func _arch(c: JumpCourse) -> void:
	var stone := _stone()
	var pale := EnvMaterials.flat(PALE.darkened(0.12))
	var half := 2.35
	var spring := 2.5
	for s in [-1.0, 1.0]:
		_box(c, Vector3(ARCH.x + s * half, (spring + RIVER_BED) * 0.5, ARCH.z), Vector3(0.9, spring - RIVER_BED, 1.5), stone)
		_mesh(c, _cube(Vector3(1.15, 0.25, 1.75)), pale, Vector3(ARCH.x + s * half, spring, ARCH.z))
	var n := 9
	for i in n:
		var a := PI * (i + 0.5) / n
		var m := _mesh(c, _cube(Vector3(0.62, 0.86, 1.4)), stone if i % 2 == 0 else pale,
				Vector3(ARCH.x + cos(a) * half, spring + sin(a) * half, ARCH.z))
		m.rotation.z = a
	# The channel it carried, broken off at both ends (one end longer), with its spandrels.
	_box(c, Vector3(ARCH.x - 0.3, spring + half + 0.75, ARCH.z), Vector3(6.4, 0.6, 1.7), stone)
	for s in [-1.0, 1.0]:
		_mesh(c, _cube(Vector3(1.1, 1.9, 1.2)), stone, Vector3(ARCH.x + s * 2.35, spring + 1.65, ARCH.z))
	for k in [[-3.7, 0.15, 0.7, 14.0], [3.2, 0.1, 0.5, -20.0]]:
		var m := _mesh(c, _cube(Vector3(k[2], 0.5, 1.5)), stone, Vector3(ARCH.x + k[0], spring + half + 0.75 - k[1], ARCH.z))
		m.rotation_degrees.z = k[3]


## Two dead piers further down the river, in line with the span: the aqueduct ran on. Out of reach, no course.
static func _ruins(c: JumpCourse) -> void:
	for r in [[-6.5, 2.6, 4.0], [-15.0, 1.2, -6.0]]:
		var h: float = r[1] - RIVER_BED
		var m := _mesh(c, _cube(Vector3(2.0, h, 2.0)), _stone(), Vector3(r[0], r[1] - h * 0.5, -5.0))
		m.rotation_degrees = Vector3(0, r[2] * 2.0, r[2])
		var lip := _mesh(c, _cube(Vector3(2.5, 0.35, 2.4)), EnvMaterials.flat(PALE.darkened(0.2)), Vector3(r[0] + 0.1, r[1] - 0.1, -5.0))
		lip.rotation_degrees = Vector3(0, r[2] * 2.0, r[2] * 1.4)


# --- What each platform looks like (JumpPlatform.dress; the collider is the platform's own box) -------------

## A broken pier: a shaft, a pale-edged slab, and the stubs of the arches that sprang from it.
static func _dress_pier(p: JumpPlatform) -> void:
	var depth := p.size.y + p.pillar
	var on_bank := depth < 1.2
	var shaft := p.size.x * (0.94 if on_bank or p.size.x > 3.5 else 0.78)
	p._part(_cube(Vector3(shaft, depth - 0.4, shaft)), _stone()).position.y = -(depth + 0.4) * 0.5
	p._part(_cube(Vector3(p.size.x, 0.42, p.size.z)), _stone()).position.y = -0.22
	_rim(p, PALE)
	if on_bank:
		return
	for s in [-1.0, 1.0]:
		var stub := p._part(_cube(Vector3(0.75, 0.5, shaft * 0.8)), _stone())
		stub.position = Vector3(s * (shaft * 0.5 + 0.12), -0.72, 0)
		stub.rotation_degrees.z = s * 38.0


## A fallen column drum afloat: round, wet and ringed, so it reads as loose before it moves.
static func _dress_drum(p: JumpPlatform) -> void:
	var depth := p.size.y + p.pillar
	var r := p.size.x * 0.54
	var body := _tube(r, depth)
	p._part(body, _stone()).position.y = -depth * 0.5
	p._part(_tube(r + 0.03, 0.4), EnvMaterials.flat(WET)).position.y = -depth + 0.45
	for k in [[1.0, PALE, 0.0], [0.86, WET, 0.008], [0.5, PALE.darkened(0.2), 0.014], [0.4, WET, 0.02]]:
		p._part(_tube(r * k[0], 0.03), EnvMaterials.flat(k[1])).position.y = -0.012 + k[2]


## The raft: planks along the way it goes, on two cross beams.
static func _dress_raft(p: JumpPlatform) -> void:
	var n := 5
	var w := p.size.x / n
	for i in n:
		var plank := p._part(_cube(Vector3(w - 0.05, 0.22, p.size.z - 0.12 * (i % 2))), EnvMaterials.bark(PLANK.lightened(0.06 * (i % 3))))
		plank.position = Vector3(-p.size.x * 0.5 + w * (i + 0.5), -0.11, 0)
	for s in [-1.0, 1.0]:
		p._part(_cube(Vector3(p.size.x + 0.1, 0.1, 0.2)), EnvMaterials.flat(PALE)).position = Vector3(0, -0.03, s * (p.size.z * 0.5 - 0.35))
		var float_log := p._part(_tube(0.26, p.size.x + 0.3), EnvMaterials.bark(PLANK.darkened(0.3)))
		float_log.position = Vector3(0, -0.46, s * (p.size.z * 0.5 - 0.5))
		float_log.rotation.z = PI / 2


static func _rim(p: JumpPlatform, color: Color) -> void:
	for side in 4:
		var along := side < 2
		var s := -1.0 if side % 2 == 0 else 1.0
		var r := p._part(_cube(Vector3(p.size.x if along else 0.14, 0.07, 0.14 if along else p.size.z)), EnvMaterials.flat(color))
		r.position = Vector3(0.0 if along else s * (p.size.x - 0.14) * 0.5, 0.0, s * (p.size.z - 0.14) * 0.5 if along else 0.0)


# --- Small builders ------------------------------------------------------------------------------------------

static func _stone() -> ShaderMaterial:
	var t: Dictionary = SaltmereFlats.THEME
	return EnvMaterials.stone_wall((t.ruin as Color).lightened(0.12), t.cliff_grass, t.vein, 3.5, 0.05)


static func _cube(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func _tube(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	return m


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m


## A solid box; without a material it is only a wall (shots pass, as over the rest of the river).
static func _box(c: JumpCourse, at: Vector3, size: Vector3, mat: Material, shots_pass := false) -> void:
	var body := StaticBody3D.new()
	if shots_pass:
		body.set_meta(Projectile.SHOTS_PASS, true)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	if mat != null:
		_mesh(body, _cube(size), mat, Vector3.ZERO)
	c.add_child(body)


## The water that comes back as you go: each pier you stand on lights its runnel and spills; the goal lets
## the spring go, and while you are up on the span the camera draws back over the river. It also draws back once
## as you come along the track, so the chest on the span is seen before the climb to it.
class Waterway extends Node3D:
	const FALL_SHADER := "res://scripts/visuals/shaders/falling_water.gdshader"
	const POUR := 0.9
	const VIEW_AT := Vector3(9.0, 1.0, -5.0)
	const VIEW_SIZE := Vector2(24.0, 24.0)
	const VIEW_PITCH := 44.0
	const GLIMPSE_FROM := Rect2(12.0, 8.0, 21.0, 9.0)    # the track beside the course (local x, z)
	const GLIMPSE_AT := Vector3(2.0, 1.0, -9.0)          # leans to the chest
	const GLIMPSE_BACK := 30.0
	const GLIMPSE_FOR := 3.0
	const GLIMPSE_QUIET := 14.0                          # not with an enemy this near

	var course: JumpCourse
	var goal := 0
	var woken := {}              # platform index -> true
	var viewing := false
	var glimpse := -1.0          # seconds of the first look left; -1 not had yet, 0 over
	var _runnels := {}           # platform index -> [MeshInstance3D]
	var _falls := {}             # platform index -> ShaderMaterial
	var _foam := {}

	func _ready() -> void:
		for i in course.platforms.size():
			var p := course.platforms[i]
			if p.kind != JumpPlatform.Kind.STATIC:
				continue
			var at := p.position
			_runnels[i] = [SaltmereCourses._mesh(self, SaltmereCourses._cube(Vector3(0.42, 0.03, p.size.z - 0.3)), EnvMaterials.flat(DRY), at + Vector3(0, 0.005, 0))]
			if i == goal:
				var span := SaltmereCourses.SPAN
				_runnels[i].append(SaltmereCourses._mesh(self, SaltmereCourses._cube(Vector3(0.42, 0.03, span.size.y - 0.2)), EnvMaterials.flat(DRY),
						Vector3(at.x, at.y + 0.005, span.get_center().y)))
			if course.pool.has_point(Vector2(at.x, at.z)):
				_add_fall(i, p, 2.4 if i == goal else 0.8)

	func _add_fall(i: int, p: JumpPlatform, width: float) -> void:
		var h := p.position.y - SaltmereCourses.RIVER
		var quad := QuadMesh.new()
		quad.size = Vector2(width, h)
		var mat := ShaderMaterial.new()
		mat.shader = load(FALL_SHADER)
		mat.set_shader_parameter("size", quad.size)
		mat.set_shader_parameter("flow", 0.0)
		var z := p.position.z + p.size.z * 0.5
		var m := SaltmereCourses._mesh(self, quad, mat, Vector3(p.position.x, p.position.y - h * 0.5 + 0.03, z + 0.16))
		m.rotation_degrees.x = -3.0
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_falls[i] = mat
		var foam := SaltmereCourses._mesh(self, SaltmereCourses._tube(1.0, 0.02), EnvMaterials.flat(Color(0.5, 0.7, 0.75)),
				Vector3(p.position.x, SaltmereCourses.RIVER + 0.02, z + 0.3))
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foam.visible = false
		foam.set_meta("scale", Vector3(width * 0.6, 1.0, 0.3))
		_foam[i] = foam

	func _physics_process(delta: float) -> void:
		for i in course.safe.values():
			if not woken.has(i):
				wake(i)
		_look(delta)

	## Pier `i` comes alive (the goal: the spring itself).
	func wake(i: int) -> void:
		woken[i] = true
		for m in _runnels.get(i, []):
			m.material_override = EnvMaterials.flat(AETHER.darkened(0.35), AETHER, 0.45)
		var at := course.mark(i)
		var last := i == goal
		Sfx.play("moon_chime", at, -2.0 if last else -7.0, 0.7 if last else 0.85 + 0.06 * woken.size())
		if last:
			Sfx.play("slam_water", at, -5.0, 0.8)
		if _falls.has(i):
			var mat: ShaderMaterial = _falls[i]
			var foam: MeshInstance3D = _foam[i]
			var tw := create_tween()
			tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("flow", v), 0.02, 1.1, POUR if last else POUR * 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_callback(foam.show)
			tw.tween_property(foam, "scale", foam.get_meta("scale"), 0.4).from(Vector3(0.05, 1.0, 0.05))

	## The view from the top: framed while a player stands on the goal or the span, given back when they leave.
	func _look(delta: float) -> void:
		var up := false
		if glimpse > 0.0:
			glimpse = maxf(glimpse - delta, 0.0)
			up = glimpse > 0.0
		for p in course._bodies():
			var q: Vector3 = p.global_position - course._origin()
			if q.y > SaltmereCourses.TOP - 0.3 and q.x > -0.5 and q.x < 4.5 and q.z > SaltmereCourses.SPAN.position.y - 0.4 and q.z < -1.6:
				up = true
			elif glimpse < 0.0 and q.y < 1.0 and GLIMPSE_FROM.has_point(Vector2(q.x, q.z)) and _quiet(p.global_position):
				glimpse = GLIMPSE_FOR
				up = true
		if up == viewing:
			return
		viewing = up
		if up:
			get_tree().call_group("camera_rig", "frame_room", course._origin() + (GLIMPSE_AT if glimpse > 0.0 else VIEW_AT),
					Vector2.ONE * GLIMPSE_BACK if glimpse > 0.0 else VIEW_SIZE, 1.0, VIEW_PITCH)
		else:
			get_tree().call_group("camera_rig", "clear_frame")

	func _quiet(at: Vector3) -> bool:
		return get_tree().get_nodes_in_group("enemies").all(func(e): return e.global_position.distance_to(at) > GLIMPSE_QUIET)

	func _exit_tree() -> void:
		if viewing:
			get_tree().call_group("camera_rig", "clear_frame")
