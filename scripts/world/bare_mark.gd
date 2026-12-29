class_name BareMark
extends Node3D
## The mark on the ground before a siege heart's bare side (step 574): a pale gold arc with arrowheads that point in at it, so
## the side reads by shape and place when the heart itself hides it. Not red (danger) and not blue (yours): gold, like "Open!".
## While the side is about to move, a second arc blinks where it is going and arrowheads run round to it.

const COL := Color(1.0, 0.84, 0.42)
const RADIUS := 4.5
const PATH_STEPS := 5

var _now: MeshInstance3D
var _next: MeshInstance3D
var _path: Array[MeshInstance3D] = []
static var _arc: ArrayMesh
static var _head: ArrayMesh


static func _tri(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	for p in [a, b, c]:
		st.add_vertex(Vector3(p.x, 0, p.y))


## An arrowhead at the origin pointing along +X.
static func _arrow(st: SurfaceTool, at: Vector2, d: Vector2, s: float) -> void:
	var n := Vector2(-d.y, d.x)
	var tip := at + d * s
	for k: float in [1.0, -1.0]:
		var wing: Vector2 = at - d * s * 0.5 + n * s * 0.95 * k
		_tri(st, tip, wing, at + d * s * 0.25)
		_tri(st, wing, wing - d * s * 0.55, at + d * s * 0.25)
		_tri(st, wing - d * s * 0.55, at - d * s * 0.3, at + d * s * 0.25)


static func arc_mesh(half: float) -> ArrayMesh:
	if _arc != null:
		return _arc
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for i in n:
		var a := lerpf(-half, half, float(i) / n)
		var b := lerpf(-half, half, float(i + 1) / n)
		var u := Vector2.from_angle(a)
		var v := Vector2.from_angle(b)
		_tri(st, u * RADIUS, v * RADIUS, v * (RADIUS + 0.2))
		_tri(st, u * RADIUS, v * (RADIUS + 0.2), u * (RADIUS + 0.2))
	for k: float in [-1.0, 1.0]:   # the ends turn in toward it
		var e := Vector2.from_angle(half * k)
		var t: Vector2 = Vector2(-e.y, e.x) * k
		_tri(st, e * (RADIUS + 0.2), e * (RADIUS - 0.7), e * (RADIUS - 0.7) - t * 0.18)
		_tri(st, e * (RADIUS + 0.2), e * (RADIUS - 0.7) - t * 0.18, e * (RADIUS + 0.2) - t * 0.18)
	for k: float in [-0.55, 0.0, 0.55]:
		var d := Vector2.from_angle(half * k)
		_arrow(st, d * (RADIUS + 0.95), -d, 0.5 if k == 0.0 else 0.36)
	_arc = st.commit()
	return _arc


static func _material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = COL
	return m


func _piece(mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.09
	add_child(mi)
	return mi


func setup(half: float) -> void:
	_now = _piece(arc_mesh(half))
	_next = _piece(arc_mesh(half))
	if _head == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_arrow(st, Vector2.ZERO, Vector2.RIGHT, 0.7)
		_head = st.commit()
	for i in PATH_STEPS:
		_path.append(_piece(_head))


func _alpha(mi: MeshInstance3D, a: float) -> void:
	mi.visible = a > 0.01
	(mi.material_override as StandardMaterial3D).albedo_color.a = a


## `at`: the bare side (rad). `to` and `k` (0..1): where it goes next and how far its warning has run (k < 0: it stays).
## `flare`: 0..1, just bared.
func pose(at: float, to: float, k: float, flare: float, shown: float, t: float) -> void:
	_now.rotation.y = -at
	var s := 1.0 + 0.12 * flare
	_now.scale = Vector3(s, 1, s)
	_alpha(_now, shown * (0.72 + 0.12 * sin(t * 4.0) + 0.16 * flare if k < 0.0 else lerpf(0.7, 0.2, k)))
	_next.rotation.y = -to
	_alpha(_next, 0.0 if k < 0.0 else shown * (0.3 + 0.5 * (0.5 + 0.5 * sin(t * lerpf(10.0, 24.0, k)))))
	var turn := wrapf(to - at, -PI, PI)
	for i in _path.size():
		var mi := _path[i]
		if k < 0.0:
			mi.visible = false
			continue
		var f := (float(i) + 0.5) / _path.size()
		var a := at + turn * f
		mi.position = Vector3(cos(a), 0, sin(a)) * RADIUS + Vector3(0, 0.1, 0)
		mi.rotation.y = -(a + signf(turn) * PI * 0.5)
		_alpha(mi, shown * clampf(1.0 - absf(f - fmod(k * 2.2, 1.1)) * 3.5, 0.12, 1.0))
