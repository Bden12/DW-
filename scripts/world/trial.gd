class_name Trial
extends Node3D
## A combat trial (GDD 09, secrets): an ambush room behind a secret wall with a time limit.
## The clock starts when the room seals. Clear every wave before it runs out and a rich chest
## appears; finish late and you only get a plain one. A countdown hangs over the room.
## A knock-out resets the room, and the trial with it, so you can try again.

signal started
signal finished(won: bool)

enum State { WAITING, RUNNING, OVERTIME, WON, LOST }

var room: AmbushRoom
var time_limit: float = 50.0
var time_left: float = 50.0
var state: State = State.WAITING
var title := "Trial"
var _label: Label3D


func _ready() -> void:
	_label = Interactable.label(self, "", Color(0.6, 0.85, 1.0), 1.9, 64)   # under the roof: at 5 m it named the secret from outside (step 546)
	_update_label()


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if room == null:
		return
	var rs: AmbushRoomState.State = room.logic.state
	match state:
		State.WAITING:
			if rs == AmbushRoomState.State.SEALED:
				state = State.RUNNING
				time_left = time_limit
				started.emit()
		State.RUNNING, State.OVERTIME:
			if rs == AmbushRoomState.State.CLEARED:
				var won := state == State.RUNNING
				state = State.WON if won else State.LOST
				finished.emit(won)
			elif rs == AmbushRoomState.State.IDLE:
				state = State.WAITING   # the room was reset (a knock-out): try again
			elif state == State.RUNNING:
				time_left -= delta
				if time_left <= 0.0:
					time_left = 0.0
					state = State.OVERTIME
	_update_label()


func _update_label() -> void:
	if _label == null:
		return
	match state:
		State.WAITING:
			_label.text = "%s: clear it in %s" % [title, DungeonRun.format_time(time_limit).trim_suffix(".0")]
			_label.modulate = Color(0.6, 0.85, 1.0)
		State.RUNNING:
			_label.text = DungeonRun.format_time(time_left)
			_label.modulate = Color(1.0, 0.85, 0.3) if time_left > 10.0 else UiStyle.danger()
		State.OVERTIME:
			_label.text = "Time's up"
			_label.modulate = UiStyle.danger()
		State.WON:
			_label.text = "Trial cleared!"
			_label.modulate = Color(0.5, 1.0, 0.6)
		State.LOST:
			_label.text = "Too slow"
			_label.modulate = Color(0.7, 0.7, 0.7)
