class_name KeyDoor
extends Interactable
## A locked door (GDD 09). It opens for a player whose run holds the key; otherwise its
## prompt says what's missing. `has_key` is set by the scene (it asks the DungeonRun).

var key_id: StringName = &"spire_key"
var key_name: String = "Spire Key"
var width: float = 4.0
var has_key: Callable
var is_open := false
var label_text := "Locked"
var door_color := Color(0.25, 0.3, 0.5)
var _door: StaticBody3D


func _ready() -> void:
	_door = LevelGeometry.box(self, Vector3(0, LevelGeometry.WALL_HEIGHT * 0.5, 0),
		Vector3(width, LevelGeometry.WALL_HEIGHT, 0.8), door_color)
	talk_range = 3.2
	if is_open:   # opened before it entered the scene (tests, rebuilt levels)
		_door.position.y = -LevelGeometry.WALL_HEIGHT
		(_door.get_child(1) as CollisionShape3D).disabled = true
	else:
		Interactable.label(self, label_text, Color(0.7, 0.75, 1.0), 3.2, 40)


func prompt() -> String:
	if is_open:
		return ""
	return "unlock with the %s" % key_name if _holder_has_key() else "Locked: needs the %s" % key_name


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
