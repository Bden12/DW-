class_name CitadelGate
extends Node3D
## The Orrery Citadel's gate on the Skyreach hub (step 673, GDD 09): an upright ring of star-stone round a tall door, the three Royal seals'
## sockets on its crown (Sun left, Star on top, Moon right: a rayed disc, a four-point star, a crescent), the same three rings laid in the
## ground before it, and behind it the great orrery (SkyOrrery). Every seal you win fills its socket. Once the citadel is open the leaves stand
## back, a stair of light climbs from the threshold to the orrery and the rings turn as one.
## The field and the opening film share it: the field sets the state (`set_seals`, `set_open`), the film poses it (`lift`, `swing`, `stair`).
## The node stands where the door's node stands (DungeonDoor draws only the way through), facing +z.

const SEALS := [SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL]
const PLANE := -1.7              # the leaves; DungeonDoor's depth for this door is a little more
const DOOR_HALF := 2.5
const DOOR_HIGH := 6.6
const SPRING := 0.52             # where the arch begins, as a share of DOOR_HIGH (DungeonDoor.arch_spring)
const HUB := Vector2(0, 4.7)     # the middle of the ring
const RING_IN := 4.9
const RING_OUT := 5.9
const SOCKET_AT := [146.0, 34.0, 90.0]     # degrees on the ring: Sun, Moon, Star
const SOCKET_R := 1.15
const ORRERY_AT := Vector3(0, 9.5, -23.0)
const STEPS := 15
const GOLD := Color(0.88, 0.66, 0.3)
const OPEN_YAW := 1.75
## The camera's vista (CameraRig.vista) on the way up to the gate: full within NEAR metres of it, none past FAR.
const VISTA := Vector2(26.0, 17.0)    # metres back, degrees down
const NEAR := 9.0
const FAR := 19.0

var orrery: SkyOrrery
var seals := [false, false, false]
var is_open := false
var emblems: Array[Node3D] = []       # the filled seals, in their sockets

var _emblem_mats: Array[StandardMaterial3D] = []
var _ring_mats: Array[StandardMaterial3D] = []
var _leaves: Array[Node3D] = []
var _steps: Array[MeshInstance3D] = []
var _step_mat: StandardMaterial3D
var _seam: StandardMaterial3D
var _lamp_mat: StandardMaterial3D
var _halo: OmniLight3D


func _init() -> void:
	name = "CitadelGate"
	_build_ring()
	_build_sockets()
	_build_leaves()
	_build_floor()
	_build_stair()
	orrery = SkyOrrery.new()
	orrery.position = ORRERY_AT
	add_child(orrery)
	set_seals([false, false, false])
	set_open(false)


# --- State -------------------------------------------------------------------------------------------

## Which of the three Royal seals (SEALS' order) you hold.
func set_seals(held: Array) -> void:
	seals = held.duplicate()
	for i in 3:
		emblems[i].visible = held[i]
		glow(i, 1.0 if held[i] else 0.0)


## The state it stands in from now on: shut and asleep, or open with everything alight.
func set_open(yes: bool) -> void:
	is_open = yes
	var k := 1.0 if yes else 0.0
	swing(k)
	stair(k)
	orrery.wake = [k, k, k]
	orrery.align = k
	orrery.heart = k
	orrery.pose()


static func held_by(p: PlayerProgress) -> Array:
	return SEALS.map(func(s): return p != null and p.quests_done.has(s))


# --- What the film poses -----------------------------------------------------------------------------

## A seal's light, on its emblem and on its ring in the ground.
func glow(i: int, k: float) -> void:
	_emblem_mats[i].emission_energy_multiplier = 1.5 * k
	_ring_mats[i].emission_energy_multiplier = 1.1 * k


## The leaves: 0 shut, 1 standing back. The seam between them is lit while they move.
func swing(k: float) -> void:
	for i in 2:
		_leaves[i].rotation.y = OPEN_YAW * k * (1.0 if i == 0 else -1.0)
	_lamp_mat.emission_energy_multiplier = 0.15 + 1.8 * k
	_halo.light_energy = 2.2 * k


func seam(k: float) -> void:
	_seam.emission_energy_multiplier = 3.0 * k


## The stair of light: step after step rises out of the clouds into its place.
func stair(k: float) -> void:
	_step_mat.emission_energy_multiplier = 0.8
	for i in STEPS:
		var u := clampf(k * (STEPS + 5.0) - i, 0.0, 5.0) / 5.0
		var s := _steps[i]
		s.visible = u > 0.0
		var up := 1.0 - pow(1.0 - u, 3.0)
		s.position = step_at(i) - Vector3(0, 7.0 * (1.0 - up), 0)


static func step_at(i: int) -> Vector3:
	var u := (i + 0.5) / STEPS
	return Vector3(0, lerpf(0.1, ORRERY_AT.y - 1.6, pow(u, 1.25)), lerpf(PLANE - 1.6, ORRERY_AT.z + 3.0, u))


## Where a seal's emblem sits, from this node.
static func socket(i: int) -> Vector3:
	var a := deg_to_rad(SOCKET_AT[i])
	return Vector3(HUB.x + cos(a) * (RING_IN + RING_OUT) * 0.5, HUB.y + sin(a) * (RING_IN + RING_OUT) * 0.5, PLANE + 1.05)


func _process(delta: float) -> void:
	if is_open:
		orrery.tick(delta)
	_vista()


## A gate this tall is above the usual view: the camera sinks and draws back as you walk up to it, and returns as you leave.
func _vista() -> void:
	for p in get_tree().get_nodes_in_group("players"):
		var rig: CameraRig = p.camera_rig if "camera_rig" in p else null
		if not is_instance_valid(rig):
			continue
		var d := global_position.distance_to(p.global_position)
		rig.vista = VISTA
		rig.vista_k = 1.0 - smoothstep(NEAR, FAR, d)


func _exit_tree() -> void:
	if not is_inside_tree():
		return
	for p in get_tree().get_nodes_in_group("players"):
		if "camera_rig" in p and is_instance_valid(p.camera_rig):
			p.camera_rig.vista_k = 0.0


## What stops you: the gate's two shoulders. [middle, size] from this node.
static func solids() -> Array:
	var out := []
	for s in [-1.0, 1.0]:
		out.append([Vector3(s * (DOOR_HALF + 6.6) * 0.5, 3.0, PLANE - 0.1), Vector3(6.6 - DOOR_HALF, 6.0, 2.4)])
	return out


# --- Building ----------------------------------------------------------------------------------------

func _build_ring() -> void:
	var stone := SkyKit.material("stone")
	var shade := SkyKit.material("stone_shade")
	var gold := EnvMaterials.flat(GOLD, Color(1.0, 0.72, 0.28), 0.22, 0.32, 0.25)
	var z := PLANE
	# Nothing fills the ring but the door in its frame and the struts that hold it: the orrery shows through.
	for deg in [4.0, 28.0, 52.0, 128.0, 152.0, 176.0]:
		var dir := Vector2.from_angle(deg_to_rad(deg))
		var near := 0.0
		while near < RING_IN and _in_frame(HUB + dir * near):
			near += 0.1
		var strut := PackedVector2Array([Vector2(near - 0.15, -0.13), Vector2(RING_IN + 0.1, -0.2), Vector2(RING_IN + 0.1, 0.2), Vector2(near - 0.15, 0.13)])
		var mi := _piece(self, slab(strut, -0.2, 0.2, 0.05), gold)
		mi.position = Vector3(HUB.x, HUB.y, z)
		mi.rotation.z = deg_to_rad(deg)
	# The door's own frame, stone then gold.
	_piece(self, slab(_frame(DOOR_HALF, DOOR_HIGH, 0.0, 0.55), z - 0.9, z + 0.62, 0.1), stone)
	_piece(self, slab(_frame(DOOR_HALF, DOOR_HIGH, 0.2, 0.32), z + 0.5, z + 0.7, 0.0), gold)
	# The great ring in twenty-four fitted stones.
	var n := 24
	for k in n:
		var a0 := TAU * k / n + 0.012
		var a1 := TAU * (k + 1) / n - 0.012
		var mid := HUB.y + sin((a0 + a1) * 0.5) * RING_OUT
		if mid < -0.2:
			continue
		var deep := 0.95 if k % 2 == 0 else 0.86
		_piece(self, slab(_moved(band(RING_IN, RING_OUT, a0, a1, 5), HUB), z - deep, z + deep, 0.09), stone if k % 2 == 0 else shade)
	for r in [RING_IN + 0.16, RING_OUT - 0.16]:
		_piece(self, slab(_moved(band(r - 0.05, r + 0.05, -0.85, PI + 0.85, 72), HUB), z + 0.8, z + 1.0, 0.0), gold)
	# A crown of rays past the ring: the silhouette of a star.
	for k in 13:
		var a := lerpf(0.16, PI - 0.16, k / 12.0)
		var long := 1.5 if k % 2 == 0 else 0.8
		var ray := PackedVector2Array([Vector2(RING_OUT - 0.1, -0.24), Vector2(RING_OUT + long, 0.0), Vector2(RING_OUT - 0.1, 0.24)])
		var mi := _piece(self, slab(ray, -0.22, 0.22, 0.05), gold if k % 2 == 0 else stone)
		mi.position = Vector3(HUB.x, HUB.y, z)
		mi.rotation.z = a
	# Shoulders: stepped blocks that carry the ring, each with a lit crystal.
	_lamp_mat = _glowing(Color(1.0, 0.86, 0.55))
	for s in [-1.0, 1.0]:
		for b in [[4.95, 0.7, 3.3, 2.5], [5.0, 2.1, 2.7, 2.1], [5.25, 3.1, 1.7, 1.7]]:
			var box := PackedVector2Array([Vector2(-b[2] * 0.5, -0.7), Vector2(b[2] * 0.5, -0.7), Vector2(b[2] * 0.5, 0.7), Vector2(-b[2] * 0.5, 0.7)])
			_piece(self, slab(box, -b[3] * 0.5, b[3] * 0.5, 0.12), stone if b[1] != 2.1 else shade).position = Vector3(s * b[0], b[1], z)
		var band_ := BoxMesh.new()
		band_.size = Vector3(2.76, 0.12, 2.16)
		_piece(self, band_, gold).position = Vector3(s * 5.0, 1.55, z)
		var lamp := PrismMesh.new()
		lamp.size = Vector3(0.75, 1.5, 0.75)
		_piece(self, lamp, _lamp_mat).position = Vector3(s * 5.55, 4.45, z + 0.2)
	_halo = OmniLight3D.new()
	_halo.light_color = Color(1.0, 0.84, 0.55)
	_halo.omni_range = 13.0
	_halo.position = Vector3(0, 3.6, 2.2)
	add_child(_halo)


func _build_sockets() -> void:
	var stone := SkyKit.material("stone")
	var dark := EnvMaterials.flat(Color(0.05, 0.06, 0.1), Color.BLACK, 0.0, 0.95)
	var gold := EnvMaterials.flat(GOLD, Color(1.0, 0.72, 0.28), 0.22, 0.32, 0.25)
	for i in 3:
		var at := socket(i)
		var root := Node3D.new()
		root.position = at
		add_child(root)
		_piece(root, slab(band(0.0, SOCKET_R + 0.12, 0.0, TAU, 40), -1.1, -0.1, 0.12), stone)
		_piece(root, slab(band(SOCKET_R - 0.16, SOCKET_R, 0.0, TAU, 40), -0.14, 0.12, 0.0), gold)
		_piece(root, slab(band(0.0, SOCKET_R - 0.16, 0.0, TAU, 40), -0.2, -0.07, 0.0), stone)
		_piece(root, slab(emblem(i, 0.86), -0.1, -0.04, 0.0), dark)      # the hollow: the seal's own shape, waiting
		var m := _glowing(SkyOrrery.COLORS[i])
		_emblem_mats.append(m)
		var e := Node3D.new()
		e.position = at
		add_child(e)
		_piece(e, slab(emblem(i, 0.8), -0.08, 0.16, 0.05), m)
		emblems.append(e)


func _build_leaves() -> void:
	var face := EnvMaterials.flat(Color(0.3, 0.34, 0.46), Color.BLACK, 0.0, 0.6, 0.25)
	var gold := EnvMaterials.flat(GOLD, Color(1.0, 0.72, 0.28), 0.22, 0.32, 0.25)
	_seam = _glowing(Color(1.0, 0.9, 0.6))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var leaf := Node3D.new()
		leaf.position = Vector3(s * DOOR_HALF, 0, PLANE)
		add_child(leaf)
		_leaves.append(leaf)
		var half := PackedVector2Array()
		for p in arch(DOOR_HALF, DOOR_HIGH, 0.0):
			if p.x * s >= -0.001:
				half.append(p - Vector2(s * DOOR_HALF, 0))
		if s < 0.0:   # the arch runs right to left: close the half at the middle, still counter-clockwise
			half.append(Vector2(DOOR_HALF, 0))
		else:
			half.append(Vector2(-DOOR_HALF, 0))
		_piece(leaf, slab(half, -0.18, 0.18, 0.04), face)
		# The orrery drawn across both leaves: three half rings and a half sun.
		var c := Vector2(-s * DOOR_HALF, 3.1)
		var a0 := PI * 0.5 if s < 0.0 else -PI * 0.5
		for r in [0.95, 1.55, 2.15]:
			_piece(leaf, slab(_moved(band(r - 0.06, r + 0.06, a0, a0 + PI, 28), c), 0.14, 0.26, 0.0), gold)
		_piece(leaf, slab(_moved(band(0.0, 0.5, a0, a0 + PI, 16), c), 0.14, 0.32, 0.04), gold)
		for y in [0.45, 5.6]:
			_piece(leaf, slab(PackedVector2Array([Vector2(minf(0.0, -s * DOOR_HALF * 0.92), y - 0.05), Vector2(maxf(0.0, -s * DOOR_HALF * 0.92), y - 0.05),
				Vector2(maxf(0.0, -s * DOOR_HALF * 0.92), y + 0.05), Vector2(minf(0.0, -s * DOOR_HALF * 0.92), y + 0.05)]), 0.14, 0.24, 0.0), gold)
		var line := BoxMesh.new()
		line.size = Vector3(0.05, DOOR_HIGH - 0.1, 0.4)
		_piece(leaf, line, _seam).position = Vector3(-s * (DOOR_HALF - 0.025), DOOR_HIGH * 0.5 - 0.05, 0)
	seam(0.0)


func _build_floor() -> void:
	var stone := SkyKit.material("stone")
	# The threshold runs back over the clouds under the arch.
	var sill := BoxMesh.new()
	sill.size = Vector3(12.6, 1.4, 4.4)
	_piece(self, sill, stone).position = Vector3(0, -0.66, PLANE - 0.6)
	var rock := SkyKit.mesh(&"isle_rock")
	if rock != null:
		var under := _piece(self, rock, null)
		under.scale = Vector3(1.9, 1.3, 0.8)
		under.position = Vector3(0, -1.2, PLANE - 0.8)
	# Three rings in the ground, one for each seal; the innermost is the Sun's, as in the orrery.
	for i in 3:
		var m := _glowing(SkyOrrery.COLORS[i])
		_ring_mats.append(m)
		var r: float = [1.5, 2.35, 3.2][i]
		var line := _piece(self, slab(band(r - 0.09, r + 0.09, 0.0, TAU, 56), -0.02, 0.05, 0.0), m)
		line.rotation.x = -PI * 0.5
		line.position = Vector3(0, 0.02, 3.0)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sign_ := _piece(self, slab(emblem(i, 0.42), -0.02, 0.06, 0.0), m)
		sign_.rotation.x = -PI * 0.5
		var a := deg_to_rad([215.0, 325.0, 90.0][i])
		sign_.position = Vector3(cos(a) * r, 0.03, 3.0 - sin(a) * r)
		sign_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_stair() -> void:
	_step_mat = StandardMaterial3D.new()
	_step_mat.albedo_color = SkyKit.STONE
	_step_mat.roughness = 0.5
	_step_mat.emission_enabled = true
	_step_mat.emission = Color(0.55, 0.42, 0.2)
	var edge := EnvMaterials.flat(Color(1.0, 0.85, 0.5), Color(1.0, 0.8, 0.4), 1.6, 0.4)
	var slab_ := BoxMesh.new()
	slab_.size = Vector3(4.6, 0.28, 1.0)
	var lip := BoxMesh.new()
	lip.size = Vector3(4.7, 0.08, 0.08)
	for i in STEPS:
		var s := _piece(self, slab_, _step_mat)
		s.scale = Vector3(1.0 - 0.03 * i, 1, 1)
		_piece(s, lip, edge).position = Vector3(0, 0.12, 0.5)
		_steps.append(s)


func _piece(on: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	on.add_child(mi)
	return mi


func _glowing(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.45)
	m.roughness = 0.4
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.0
	return m


# --- Shapes: outlines run counter-clockwise, x right and y up as you face the gate ---------------------

## A seal's own shape, `r` m from middle to tip: 0 the Sun's rayed disc, 1 the Moon's crescent, 2 the Star's four points.
static func emblem(i: int, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	match i:
		0:
			for k in 32:   # eight rays: base, base, tip
				var a := TAU * k / 32.0
				out.append(Vector2.from_angle(a) * r * [1.0, 0.62, 0.6, 0.62][k % 4])
		1:
			for k in 21:
				out.append(Vector2.from_angle(lerpf(0.75, TAU - 0.75, k / 20.0)) * r * 0.95)
			var tip := Vector2.from_angle(0.75) * r * 0.95
			var c := Vector2(r * 0.52, 0)
			var a0 := (tip - c).angle()
			for k in range(1, 14):
				out.append(c + Vector2.from_angle(lerpf(-a0, a0 - TAU, k / 14.0)) * (tip - c).length())
		_:
			for k in 8:
				out.append(Vector2.from_angle(TAU * k / 8.0) * r * (1.05 if k % 2 == 0 else 0.3))
	return out


## The doorway's outline from the ground at the right, over the point and down to the ground at the left (DungeonDoor's own curve).
static func arch(half: float, high: float, base: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(half, base)])
	var spring := high * SPRING
	var n := 10
	for k in n + 1:
		var u := float(k) / n
		out.append(Vector2(half * (1.0 - pow(u, 1.6)), lerpf(spring, high, u)))
	for k in range(n - 1, -1, -1):
		var u := float(k) / n
		out.append(Vector2(-half * (1.0 - pow(u, 1.6)), lerpf(spring, high, u)))
	out.append(Vector2(-half, base))
	return out


## Within the doorway's frame.
static func _in_frame(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, arch(DOOR_HALF + 0.5, DOOR_HIGH + 0.8, -1.0))


## The strip that follows the doorway from `a` to `b` metres outside it.
static func _frame(half: float, high: float, a: float, b: float) -> PackedVector2Array:
	var out := arch(half + b, high + b * 1.6, 0.0)
	var inner := arch(half + a, high + a * 1.6, 0.0)
	for i in range(inner.size() - 1, -1, -1):
		out.append(inner[i])
	return out


## A stretch of a ring (or, with `r0` 0, of a disc) from angle `a0` to `a1`.
static func band(r0: float, r1: float, a0: float, a1: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var whole := is_equal_approx(a1 - a0, TAU)
	for i in n + (0 if whole and r0 <= 0.0 else 1):
		out.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r1)
	if r0 > 0.0:
		for i in range(n, -1, -1):
			out.append(Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * r0)
	elif not whole:
		out.append(Vector2.ZERO)
	return out


static func _moved(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + by)
	return out


## An outline given thickness from `z0` to `z1`, its front edge cut back by `bevel` so it catches the light. Flat shaded.
static func slab(pts: PackedVector2Array, z0: float, z1: float, bevel: float) -> ArrayMesh:
	var n := pts.size()
	var front := pts.duplicate()
	if bevel > 0.0:
		for i in n:
			var a := (pts[i] - pts[(i + n - 1) % n]).normalized()
			var b := (pts[(i + 1) % n] - pts[i]).normalized()
			var na := Vector2(-a.y, a.x)
			var nb := Vector2(-b.y, b.x)
			var m := (na + nb).normalized()
			front[i] = pts[i] + m * bevel / maxf(m.dot(na), 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var faces := _fill(pts)
	for i in range(0, faces.size(), 3):
		var t := [faces[i], faces[i + 1], faces[i + 2]]
		if (pts[t[1]] - pts[t[0]]).cross(pts[t[2]] - pts[t[0]]) < 0.0:
			t = [t[0], t[2], t[1]]
		for k in [0, 2, 1]:
			st.add_vertex(Vector3(front[t[k]].x, front[t[k]].y, z1))
		for k in [0, 1, 2]:
			st.add_vertex(Vector3(pts[t[k]].x, pts[t[k]].y, z0))
	for i in n:
		var j := (i + 1) % n
		if pts[i].is_equal_approx(pts[j]):
			continue
		var low := z1 - bevel
		_quad(st, Vector3(pts[i].x, pts[i].y, z0), Vector3(pts[j].x, pts[j].y, z0), Vector3(pts[j].x, pts[j].y, low), Vector3(pts[i].x, pts[i].y, low))
		if bevel > 0.0:
			_quad(st, Vector3(pts[i].x, pts[i].y, low), Vector3(pts[j].x, pts[j].y, low), Vector3(front[j].x, front[j].y, z1), Vector3(front[i].x, front[i].y, z1))
	st.generate_normals()
	return st.commit()


## Triangles of an outline. A band is a strip (a whole ring touches itself, which the general way can't cut).
static func _fill(pts: PackedVector2Array) -> PackedInt32Array:
	var n := pts.size()
	@warning_ignore("integer_division")
	var h := n / 2
	if n % 2 == 0 and h > 1 and pts[0].distance_to(pts[n - 1]) < pts[0].distance_to(pts[h]) + 0.001 and _is_strip(pts):
		var out := PackedInt32Array()
		for i in h - 1:
			out.append_array([i, i + 1, n - 1 - i, i + 1, n - 2 - i, n - 1 - i])
		return out
	return Geometry2D.triangulate_polygon(pts)


## The second half runs back along the first, on the same rays.
static func _is_strip(pts: PackedVector2Array) -> bool:
	return pts[0].is_equal_approx(pts[pts.size() / 2 - 1])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, c, b, a, d, c]:
		st.add_vertex(v)
