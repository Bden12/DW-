class_name InputWatch
extends Node
## Keeps PlayerInput's "last device" current from every input event, paused or not.


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	PlayerInput.note_event(event)
