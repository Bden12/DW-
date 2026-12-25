class_name KeyDoor
extends Interactable
## A locked door (GDD 09). It opens for a player whose run holds the key; otherwise its
## prompt says what's missing. `has_key` is set by the scene (it asks the DungeonRun).

var key_id: StringName = &"spire_key"
var key_name: String = "Spire Key"
var width: float = 4.0
var has_key: Callable
## Who holds the key, said with the prompt ("" = nothing; step 546).
var key_hint := ""
var is_open := false
var label_text := "Locked"
var door_color := Color(0.25, 0.3, 0.5)
var _door: StaticBody3D


func _ready() -> void:
	_door = LevelGeometry.box(self, Vector3(0, LevelGeometry.WALL_HEIGHT * 0.5, 0),
		Vector3(width, LevelGeometry.WALL_HEIGHT, 0.8), door_color)
	talk_range = 3.2
	(_door.get_child(0) as MeshInstance3D).visible = false
	_dress(Vector3(width, LevelGeometry.WALL_HEIGHT, 0.8))
	if is_open:   # opened before it entered the scene (tests, rebuilt levels)
		_door.position.y = -LevelGeometry.WALL_HEIGHT
		(_door.get_child(1) as CollisionShape3D).disabled = true
	else:
		Interactable.label(self, label_text, Color(0.7, 0.75, 1.0), 3.2, 40)


## Step 546: the door's look (it was a flat slab): two heavy leaves in `door_color`, bound in iron, with an aether lock on both
## faces. Under the body, so it sinks with it; the collider is the slab it always was.
func _dress(s: Vector3) -> void:
	var leaves: Array = []
	var iron: Array = []
	for side in [-1.0, 1.0]:
		leaves.append([Vector3(side * s.x * 0.25, 0, 0), Vector3(s.x * 0.5 - 0.05, s.y, s.z * 0.7)])
		iron.append([Vector3(side * (s.x * 0.5 - 0.12), 0, 0), Vector3(0.24, s.y, s.z)])
	for y in [-0.36, 0.0, 0.36]:
		iron.append([Vector3(0, y * s.y, 0), Vector3(s.x, 0.2, s.z * 0.86)])
	for i in 6:   # studs on the bands
		for y in [-0.36, 0.36]:
			iron.append([Vector3(lerpf(-0.42, 0.42, i / 5.0) * s.x, y * s.y, 0), Vector3(0.14, 0.14, s.z)])
	_boxes(leaves, EnvMaterials.flat(door_color.darkened(0.25), Color.BLACK, 0.0, 0.85))
	_boxes(iron, EnvMaterials.flat(Color(0.17, 0.17, 0.19), Color.BLACK, 0.0, 0.5, 0.55))
	for face in [-1.0, 1.0]:
		var lock := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.32
		tm.rings = 20
		tm.ring_segments = 8
		lock.mesh = tm
		lock.rotation.x = PI * 0.5
		lock.position = Vector3(0, 0, face * s.z * 0.46)
		lock.material_override = EnvMaterials.flat(Color(0.2, 0.4, 0.6), Color(0.4, 0.75, 1.0), 1.8)
		_door.add_child(lock)


## Boxes `[centre, size]` as one draw call under the door's body.
func _boxes(rows: Array, mat: Material) -> void:
	var unit := BoxMesh.new()
	unit.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = unit
	mm.instance_count = rows.size()
	for i in rows.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(rows[i][1]), rows[i][0]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	_door.add_child(mi)


func prompt() -> String:
	if is_open:
		return ""
	return "unlock with the %s" % key_name if _holder_has_key() else "Locked: needs the %s%s" % [key_name, ". " + key_hint if key_hint != "" else ""]


func _holder_has_key() -> bool:
	return has_key.is_valid() and has_key.call()


func interact(p: PlayerController) -> void:
	if is_open or not _holder_has_key():
		return
	open()
	used.emit(p)


func open() -> void:
	is_open = true
	enabled = false
	if _door == null:
		return
	(_door.get_child(1) as CollisionShape3D).set_deferred("disabled", true)
	_door.create_tween().tween_property(_door, "position:y", -LevelGeometry.WALL_HEIGHT, 0.8)
	for c in get_children():
		if c is Label3D:
			c.queue_free()


func map_icon() -> String:
	return "" if is_open else "door"
