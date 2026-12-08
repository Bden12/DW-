class_name Lever
extends Interactable
## A wall lever (GDD 09): pull it once and it opens its gate somewhere else in the dungeon.
## The gate is a LeverGate; the dungeon wires `pulled` to `gate.open()`.

signal pulled(lever: Lever)

var lever_name := "lever"
var is_pulled := false
var _handle: Node3D


func _ready() -> void:
	LevelGeometry.box(self, Vector3(0, 0.6, 0), Vector3(0.9, 1.2, 0.5), Color(0.4, 0.38, 0.34))
	_handle = Node3D.new()
	_handle.position = Vector3(0, 1.1, -0.3)
	_handle.rotation.x = -0.7
	add_child(_handle)
	var bar := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.9, 0.14)
	bar.mesh = bm
	bar.position.y = 0.45
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.75, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.2)
	mat.emission_energy_multiplier = 0.8
	bar.material_override = mat
	_handle.add_child(bar)
	Interactable.label(self, "Lever", Color(1.0, 0.85, 0.5), 2.4, 40)


func prompt() -> String:
	return "" if is_pulled else "pull the %s" % lever_name


func interact(p: PlayerController) -> void:
	if is_pulled:
		return
	is_pulled = true
	enabled = false
	if _handle and _handle.is_inside_tree():
		_handle.create_tween().tween_property(_handle, "rotation:x", 0.7, 0.3)
	for c in get_children():
		if c is Label3D:
			c.queue_free()
	pulled.emit(self)
	used.emit(p)


func map_icon() -> String:
	return "" if is_pulled else "lever"
