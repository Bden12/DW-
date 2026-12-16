class_name PuzzleGate
extends LeverGate
## A barred gate a puzzle piece (valve, plate group) opens, and may close again (GDD 14).
## `open()` and `open_now()` come from the gate; `close()` is new, so the Spire's gates stay as they were.

func _init() -> void:
	super()
	hint = "Barred. Something nearby opens it."


## Open without the tween (restoring a solved puzzle).
func open_now() -> void:
	is_open = true
	enabled = false
	if _door != null:
		_door.position.y = -LevelGeometry.WALL_HEIGHT
		(_door.get_child(1) as CollisionShape3D).disabled = true
	for c in get_children():
		if c is Label3D:
			c.queue_free()


func close() -> void:
	if not is_open:
		return
	is_open = false
	enabled = true
	if _door == null:
		return
	(_door.get_child(1) as CollisionShape3D).set_deferred("disabled", false)
	_door.create_tween().tween_property(_door, "position:y", LevelGeometry.WALL_HEIGHT * 0.5, 0.8)
	Interactable.label(self, label_text, Color(0.7, 0.75, 1.0), 3.2, 40)
