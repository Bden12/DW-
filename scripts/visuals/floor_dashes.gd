class_name FloorDashes
extends MultiMeshInstance3D
## A dashed line lying on the floor along a polyline (step 386): a beam's warning, or the faint guide that shows where a
## puzzle's light would run. One multimesh, laid out again only when the path or the width changes; `tint` is free to call
## every frame.

const DASH := 0.55
const STEP := 1.0
const LIFT := 0.05

var width := 0.3
var _mat: StandardMaterial3D
var _path := PackedVector3Array()
var _y := INF
var _w := 0.0


static func make(p_width: float, c: Color) -> FloorDashes:
	var f := FloorDashes.new()
	f.width = p_width
	f._mat.albedo_color = c
	return f


func _init() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	pm.material = _mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = pm


func tint(c: Color) -> void:
	_mat.albedo_color = c


## Lays the dashes along `pts` (world x, z) on the floor at height `floor_y`.
func set_path(pts: PackedVector3Array, p_floor_y: float) -> void:
	visible = pts.size() >= 2
	if not visible or (pts == _path and is_equal_approx(p_floor_y, _y) and is_equal_approx(width, _w)):
		return
	_path = pts.duplicate()
	_y = p_floor_y
	_w = width
	var at: Array[Transform3D] = []
	for i in pts.size() - 1:
		var a := Vector3(pts[i].x, p_floor_y + LIFT, pts[i].z)
		var b := Vector3(pts[i + 1].x, p_floor_y + LIFT, pts[i + 1].z)
		var length := a.distance_to(b)
		if length < 0.01:
			continue
		var d := (b - a) / length
		var t := 0.0
		while t < length:
			var e := minf(t + DASH, length)
			at.append(Transform3D(Basis(Vector3(-d.z, 0.0, d.x) * width, Vector3.UP, d * (e - t)), a + d * (t + e) * 0.5))
			t += STEP
	if multimesh.instance_count < at.size():
		multimesh.instance_count = at.size() + 16
	multimesh.visible_instance_count = at.size()
	for i in at.size():
		multimesh.set_instance_transform(i, at[i])


func clear() -> void:
	visible = false


## Dashes laid now, and the height they lie at (tests).
func count() -> int:
	return multimesh.visible_instance_count if visible else 0


func floor_y() -> float:
	return _y
