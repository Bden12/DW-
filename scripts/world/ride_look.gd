class_name RideLook
extends Node3D
## How the leaf skimmer looks (step 623; the rules are in MereRide): the leaves, the lane's edge of glowing buds, the
## roots, the lights and the current that runs the way you ride. What matters reads by shape as well as colour: a ring
## on the water under each light, thorns on what hurts, chevrons pointing out from each landing.

const WATER := -0.45
const BUD_EVERY := 2.4
const STREAKS := 36
const REGROW := 2.5
const SINK := 0.7
const SPLASH := [Color(0.3, 0.36, 0.2), Color(0.72, 0.8, 0.6), Color(0.62, 0.7, 0.5)]
const SIGNS := ["Leaf skimmer\nto the boardwalk", "Leaf skimmer\nto the north shore"]

var ride: MereRide
var _leaf: Node3D                     # the one you ride
var _docked: Array[Node3D] = []
var _up: Array[float] = [1.0, 1.0]    # how far each waiting leaf stands out of the water
var _back: Array[float] = [0.0, 0.0]  # s until it grows again
var _shake: Array[float] = [0.0, 0.0]
var _going := 0.0                     # s left of a leaf that sinks behind you
var _wobble := 0.0
var _t := 0.0
var _roots: Array[Node3D] = []
var _root_t: Array[float] = []
var _orbs: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _streaks: MultiMesh
var _current: MultiMeshInstance3D
var _calm: Material
var _gold: Material
var _spent: Material


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_calm = EnvMaterials.flat(Color(0.3, 0.62, 0.95), Color(0.2, 0.6, 1.0), 1.1, 0.3)
	_gold = EnvMaterials.flat(Color(1.0, 0.8, 0.35), Color(1.0, 0.65, 0.15), 1.0, 0.3)
	_spent = EnvMaterials.flat(Color(0.5, 0.66, 0.78), Wayside.BLUE, 0.35, 0.4)
	_leaf = _make_leaf(3)
	_leaf.visible = false
	for end in 2:
		var l := _make_leaf(end)
		l.position = ride.landing_at(end)
		_docked.append(l)
		var bank: Vector3 = MereRide.LANDINGS[end]
		var aside := Vector3(bank.z, 0, -bank.x) * (1.0 if end == 0 else -1.0)
		ride.beacon(l.position - aside * 2.1 + Vector3(0, WATER, 0), self)
		var sign_at := Interactable.label(self, SIGNS[end], Color(0.75, 0.92, 1.0), 2.5, 40)
		sign_at.position += l.position + aside * 2.2
	_edges()
	for k in MereRide.KNOT_ROOTS:
		_add_root(_knot_mesh(), ride.spot(k[0] * ride.length, k[1]), 0.0)
	for b in MereRide.BAR_ROOTS:
		var d := ride.along(b * ride.length)
		_add_root(_bar_mesh(), ride.spot(b * ride.length, 0.0), atan2(d.x, d.z))
	for i in ride.lights.size():
		_add_light(ride.lights[i], MereRide.LIGHTS[i][2])
	_chevrons()
	_make_current()


func _part(parent: Node3D, mesh: Mesh, mat: Material, shadow := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## A giant lily leaf: a flat top level with the bank, a curled rim, a thick hull under it, a line of blue round the rim.
func _make_leaf(p_seed: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var wide := MereRide.LEAF * 2.0
	_part(root, JumpPlatform.pad_mesh(Vector2(wide, wide), false, 40 + p_seed, 2.0), JumpPlatform.pad_material(), true).position.y = 0.01
	var hull := CylinderMesh.new()
	hull.top_radius = MereRide.LEAF * 0.98
	hull.bottom_radius = MereRide.LEAF * 0.62
	hull.height = 0.55
	hull.radial_segments = 20
	hull.rings = 1
	_part(root, hull, EnvMaterials.flat(Color(0.24, 0.32, 0.13))).position.y = -0.29
	for spec in [[0.90, 1.05, EnvMaterials.flat(Color(0.5, 0.62, 0.26))], [1.03, 1.08, EnvMaterials.flat(Wayside.BLUE, Wayside.BLUE, 1.2)]]:
		var rim := TorusMesh.new()
		rim.inner_radius = MereRide.LEAF * spec[0]
		rim.outer_radius = MereRide.LEAF * spec[1]
		rim.rings = 28
		rim.ring_segments = 6
		_part(root, rim, spec[2]).position.y = 0.05
	return root


## Two rows of glowing buds on small pads, one either side: the lane as you see it from the bank.
func _edges() -> void:
	var at: Array[Transform3D] = []
	var n := int(ride.length / BUD_EVERY)
	for i in range(1, n):
		var at_s := i * BUD_EVERY
		var half := (MereRide.LEAF + Tuning.RIDE_HALF * clampf(minf(at_s, ride.length - at_s) / 8.0, 0.0, 1.0)) + 0.35
		for side in [-1.0, 1.0]:
			var p := ride.spot(at_s, half * side)
			at.append(Transform3D(Basis(Vector3.UP, i * 1.7 + side), Vector3(p.x, WATER, p.z)))
	var bud := SphereMesh.new()
	bud.radius = 0.15
	bud.height = 0.38
	bud.radial_segments = 6
	bud.rings = 3
	var pad := CylinderMesh.new()
	pad.top_radius = 0.42
	pad.bottom_radius = 0.38
	pad.height = 0.05
	pad.radial_segments = 9
	pad.rings = 1
	_many(bud, EnvMaterials.flat(Color(0.45, 0.75, 1.0), Color(0.25, 0.65, 1.0), 1.2, 0.4), at, Vector3(0, 0.2, 0))
	_many(pad, EnvMaterials.flat(Color(0.3, 0.4, 0.17)), at, Vector3(0, 0.03, 0))


func _many(mesh: Mesh, mat: Material, at: Array[Transform3D], lift: Vector3) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i].translated(lift))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _add_root(mesh: ArrayMesh, at: Vector3, yaw: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh   # surface 0 bark, 1 thorns
	m.set_surface_override_material(0, EnvMaterials.flat(Color(0.2, 0.15, 0.1)))
	m.set_surface_override_material(1, EnvMaterials.flat(Color(0.9, 0.25, 0.16), Color(1.0, 0.2, 0.1), 1.3))
	m.position = Vector3(at.x, WATER, at.z)
	m.rotation.y = yaw
	add_child(m)
	_roots.append(m)
	_root_t.append(0.0)


## Tapered tubes [from, to, radius at from, radius at to] in one surface.
static func _tubes(into: ArrayMesh, list: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in list:
		var d: Vector3 = t[1] - t[0]
		var c := CylinderMesh.new()
		c.bottom_radius = t[2]
		c.top_radius = t[3]
		c.height = d.length()
		c.radial_segments = 6
		c.rings = 1
		var up := d.normalized()
		var axis := Vector3.UP.cross(up)
		var turned := Basis.IDENTITY if axis.length() < 0.001 else Basis(axis.normalized(), Vector3.UP.angle_to(up))
		st.append_from(c, 0, Transform3D(turned, (t[0] + t[1]) * 0.5))
	st.commit(into)


## A knot of roots standing out of the water, thorned at the tips: go round.
static func _knot_mesh() -> ArrayMesh:
	var bark: Array = []
	var thorns: Array = []
	for i in 7:
		var a := TAU * i / 7.0 + 0.4 * sin(i * 2.1)
		var out := Vector3(cos(a), 0, sin(a))
		var knee := out * 0.62 + Vector3(0, 1.2 + 0.35 * sin(i * 1.7), 0)
		var tip := out * (0.25 + 0.1 * cos(i)) + Vector3(0, 2.0 + 0.4 * cos(i * 2.3), 0)
		bark.append([out * 1.0 + Vector3(0, -0.4, 0), knee, 0.22, 0.17])
		bark.append([knee, tip, 0.17, 0.09])
		thorns.append([tip, tip + (tip - knee).normalized() * 0.4 + out * 0.1, 0.09, 0.0])
		thorns.append([knee, knee + out * 0.38 + Vector3(0, 0.12, 0), 0.08, 0.0])
	var m := ArrayMesh.new()
	_tubes(m, bark)
	_tubes(m, thorns)
	return m


## A root lying right across the lane at shin height, thorned along its top: hop it.
static func _bar_mesh() -> ArrayMesh:
	var bark: Array = []
	var thorns: Array = []
	var half := Tuning.RIDE_HALF + MereRide.LEAF + 0.4
	var last := Vector3(-half - 0.6, -0.4, 0)
	for i in 9:
		var x := lerpf(-half, half, i / 8.0)
		var p := Vector3(x, 0.62 + 0.06 * sin(i * 2.0), 0.14 * sin(i * 1.3))
		bark.append([last, p, 0.17, 0.17])
		last = p
		thorns.append([p + Vector3(0, 0.1, 0), p + Vector3(0.05, 0.5, 0.03), 0.08, 0.0])
	bark.append([last, Vector3(half + 0.6, -0.4, 0), 0.17, 0.12])
	var m := ArrayMesh.new()
	_tubes(m, bark)
	_tubes(m, thorns)
	return m


func _add_light(at: Vector3, high: bool) -> void:
	var s := SphereMesh.new()
	s.radius = 0.26
	s.height = 0.52
	s.radial_segments = 10
	s.rings = 5
	var orb := _part(self, s, _calm)
	orb.position = at
	_orbs.append(orb)
	var t := TorusMesh.new()   # where on the water it hangs; a high one has a second, small ring round it
	t.inner_radius = 0.95
	t.outer_radius = 1.08
	t.rings = 20
	t.ring_segments = 4
	var ring := _part(self, t, _calm)
	ring.position = Vector3(at.x, WATER + 0.05, at.z)
	ring.scale.y = 0.4
	_rings.append(ring)
	if high:
		var h := TorusMesh.new()
		h.inner_radius = 0.42
		h.outer_radius = 0.5
		h.rings = 16
		h.ring_segments = 4
		_part(orb, h, _calm)


## Three chevrons on the water out from each landing: this is the way.
func _chevrons() -> void:
	var bar := BoxMesh.new()
	bar.size = Vector3(0.16, 0.03, 0.95)
	var at: Array[Transform3D] = []
	for end in 2:
		var dir_way := 1.0 if end == 0 else -1.0
		for k in 3:
			var at_s := 3.4 + k * 1.5
			at_s = at_s if end == 0 else ride.length - at_s
			var dir := ride.along(at_s) * dir_way
			var yaw := atan2(dir.x, dir.z)
			var p := ride.spot(at_s, 0.0)
			for side in [-1.0, 1.0]:
				at.append(Transform3D(Basis(Vector3.UP, yaw - side * 0.75),
					Vector3(p.x, WATER + 0.06, p.z) + Vector3(dir.z, 0, -dir.x) * side * 0.31))
	_many(bar, RewardFx._additive(Color(0.6, 0.85, 1.0, 0.6)), at, Vector3.ZERO)


## The current: pale streaks that run the way you ride, and only while you do.
func _make_current() -> void:
	var streak := BoxMesh.new()
	streak.size = Vector3(0.05, 0.02, 1.5)
	var at: Array[Transform3D] = []
	at.resize(STREAKS)
	at.fill(Transform3D.IDENTITY)
	_current = _many(streak, RewardFx._additive(Color(0.7, 0.88, 0.95, 0.4)), at, Vector3.ZERO)
	_current.custom_aabb = AABB(Vector3(-45, -2, 325), Vector3(35, 4, 55))
	_streaks = _current.multimesh
	_current.visible = false


# --- What happens (MereRide tells it) --------------------------------------------------------------------

func tremble(end: int, share: float) -> void:
	_shake[end] = clampf(share, 0.0, 1.0)


func cast_off(end: int) -> void:
	_up[end] = 0.0
	_back[end] = REGROW
	_leaf.visible = true
	_going = 0.0
	_wobble = 0.5
	for i in _orbs.size():
		_orbs[i].visible = true
		_orbs[i].material_override = _spent if ride.paid_light[i] else _calm
		_rings[i].material_override = _orbs[i].material_override


func left(how: String) -> void:
	if how == "landed":
		var end := 1 if ride.way > 0 else 0
		_up[end] = 1.0
		_back[end] = 0.0
		_leaf.visible = false
	else:
		_going = SINK


func light_up(i: int) -> void:
	_orbs[i].material_override = _gold
	_rings[i].material_override = _gold


func shudder(which: int) -> void:
	_root_t[which] = 0.6
	_wobble = 1.0


func _process(delta: float) -> void:
	_t += delta
	_wobble = move_toward(_wobble, 0.0, delta * 1.2)
	var riding := ride.rider != null
	for end in 2:
		var l := _docked[end]
		if riding and (1 if ride.way > 0 else 0) == end:
			# Your own leaf is coming in: the one waiting there makes room.
			var to_go := ride.length - ride.s if ride.way > 0 else ride.s
			if to_go < 16.0:
				_back[end] = REGROW
		if _back[end] > 0.0:
			_back[end] -= delta
			_up[end] = move_toward(_up[end], 0.0, delta * 2.0)
		else:
			_up[end] = move_toward(_up[end], 1.0, delta * 1.5)
		l.visible = _up[end] > 0.01
		l.position.y = MereRide.TOP - (1.0 - _up[end]) * 0.9
		l.scale = Vector3.ONE * lerpf(0.5, 1.0, _up[end])
		l.rotation = Vector3(sin(_t * 41.0), 0.0, cos(_t * 37.0)) * 0.03 * _shake[end]
		_shake[end] = move_toward(_shake[end], 0.0, delta * 3.0)
	if _leaf.visible:
		_leaf.position = ride.drawn_at()
		if riding:
			# It banks into a turn and rocks after a knock.
			var h := ride.heading()
			var lean := -ride._side * 0.014
			_leaf.rotation = Vector3(h.x * lean, _leaf.rotation.y, h.z * lean) \
				+ Vector3(sin(_t * 19.0), 0.0, cos(_t * 16.0)) * 0.1 * _wobble
		else:
			_going -= delta
			_leaf.position.y = -(1.0 - clampf(_going / SINK, 0.0, 1.0)) * 0.9
			if _going <= 0.0:
				_leaf.visible = false
	for i in _roots.size():
		if _root_t[i] > 0.0:
			_root_t[i] = maxf(_root_t[i] - delta, 0.0)
			var k := _root_t[i] / 0.6
			_roots[i].position.y = WATER - (0.45 * k if i >= MereRide.KNOT_ROOTS.size() else 0.0)
			_roots[i].rotation.x = sin(_t * 34.0) * 0.09 * k
	for i in _orbs.size():
		_orbs[i].position.y = ride.lights[i].y + 0.08 * sin(_t * 2.2 + i)
	_current.visible = riding
	if riding:
		_run_current()


func _run_current() -> void:
	for k in STREAKS:
		var ahead := fposmod(k * 7.31 + _t * 7.0, 34.0) - 6.0
		var at_s := ride.s + ahead * ride.way
		var inside := at_s > 1.0 and at_s < ride.length - 1.0
		var size := clampf(minf(ahead + 6.0, 28.0 - ahead) / 4.0, 0.02, 1.0) if inside else 0.001
		var p := ride.spot(at_s, sin(k * 12.9898) * (Tuning.RIDE_HALF + 0.8))
		var d := ride.along(at_s)
		_streaks.set_instance_transform(k, Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)) * Basis.from_scale(Vector3(1.0, 1.0, size)),
			Vector3(p.x, WATER + 0.05, p.z)))
