class_name FenWall
extends StaticBody3D
## A knot of roots across a path (Gloamfen, plan row 129): shut until its idol is lit, then it
## withers and the way home from the idol's ledge is open. A solid collider the size of the cell.

var width := 5.0
var _mesh_root: Node3D


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 4.0, width)
	shape.shape = box
	shape.position.y = 2.0
	add_child(shape)
	_mesh_root = Node3D.new()
	add_child(_mesh_root)
	_build_roots()


## Mangrove prop roots (step 248): a fat central trunk whose roots arch out and down to the ground
## on both faces, bent in two segments, with a tangle of thin cross roots and a moss cap. The
## collider above is unchanged (the whole cell); the look fills the cell without leaving it.
func _build_roots() -> void:
	var bark := EnvMaterials.flat(Color(0.2, 0.15, 0.1))
	var dark := EnvMaterials.flat(Color(0.13, 0.1, 0.07))
	var moss := EnvMaterials.flat(Color(0.2, 0.26, 0.12), Color.BLACK, 0.0, 0.95)
	var half := width * 0.5 - 0.3
	_root(Vector3(0, 0.0, 0), Vector3(0.1, 3.9, 0), 0.5, 0.3, bark)   # the trunk
	for i in 9:
		var a := TAU * i / 9.0 + sin(i * 2.3) * 0.2
		var out := Vector3(cos(a), 0, sin(a))
		var reach: float = half * (0.8 + 0.2 * sin(i * 1.9))
		var top := Vector3(0, 3.0 + 0.3 * sin(i * 3.1), 0) + out * 0.25
		var knee := out * reach * 0.45 + Vector3(0, 3.3 + 0.2 * cos(i * 1.7), 0)
		var foot := out * reach + Vector3(0, 0.0, 0)
		_root(top, knee, 0.2, 0.17, bark)
		_root(knee, foot, 0.17, 0.1, bark if i % 2 == 0 else dark)
	for i in 6:   # cross roots tangling the gaps between the arches
		var a0 := TAU * i / 6.0 + 0.3
		var a1 := a0 + 0.9
		var p0 := Vector3(cos(a0), 0, sin(a0)) * half * 0.7 + Vector3(0, 0.5 + 0.25 * i, 0)
		var p1 := Vector3(cos(a1), 0, sin(a1)) * half * 0.7 + Vector3(0, 1.3 + 0.2 * i, 0)
		_root(p0, p1, 0.07, 0.05, dark)
	var cap := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	sm.height = 0.5
	cap.mesh = sm
	cap.material_override = moss
	cap.position = Vector3(0.1, 3.85, 0)
	_mesh_root.add_child(cap)


## One tapered root from `a` to `b` (local coordinates), `ra` thick at `a`, `rb` at `b`.
func _root(a: Vector3, b: Vector3, ra: float, rb: float, mat: Material) -> void:
	var d := b - a
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rb
	cm.bottom_radius = ra
	cm.height = d.length()
	cm.radial_segments = 6
	cm.rings = 1
	m.mesh = cm
	m.material_override = mat
	var up := d.normalized()
	var axis := Vector3.UP.cross(up)
	var turned := Basis.IDENTITY
	if axis.length() > 0.001:
		turned = Basis(axis.normalized(), Vector3.UP.angle_to(up))
	m.transform = Transform3D(turned, (a + b) * 0.5)
	_mesh_root.add_child(m)


func withered() -> bool:
	return not is_inside_tree() or collision_layer == 0


## The roots die back: no collider, the mesh sinks away.
func wither() -> void:
	collision_layer = 0
	collision_mask = 0
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	if is_inside_tree():
		var t := create_tween()
		t.tween_property(_mesh_root, "position:y", -4.0, 1.2)
	else:
		_mesh_root.position.y = -4.0
