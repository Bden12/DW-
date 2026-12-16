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
	var bark := EnvMaterials.flat(Color(0.2, 0.15, 0.1))
	for i in 7:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.36
		cm.height = 3.6 + 0.3 * (i % 3)
		m.mesh = cm
		m.material_override = bark
		m.position = Vector3(-2.0 + i * 0.66, 1.8, sin(i * 2.1) * 0.8)
		m.rotation = Vector3(sin(i * 1.7) * 0.25, 0, cos(i * 1.3) * 0.3)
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
