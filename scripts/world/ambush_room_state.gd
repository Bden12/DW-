class_name AmbushRoomState
extends RefCounted
## The ambush-room rules (GDD 09) without any nodes: step in → gates seal → waves → gates open.
## The AmbushRoom node feeds it the player's position and the number of live enemies.

enum State { IDLE, SEALED, CLEARED }

const WAVE_DELAY := 1.2       # pause between waves
const FIRST_WAVE_DELAY := 0.6
## A sealed room with nobody in it this long (knocked back through a gate as it slammed) resets
## rather than lock you out of it.
const OUTSIDE_GRACE := 2.0

var state: State = State.IDLE
var wave_count: int = 1
var wave_index: int = -1      # the wave currently in the room (-1 = none yet)
var _delay: float = 0.0
var _waiting: bool = false
var _outside: float = 0.0


func _init(p_wave_count: int = 1) -> void:
	wave_count = maxi(p_wave_count, 1)


## Call when the player is fully inside the room. Returns true if this sealed the room.
func player_entered() -> bool:
	if state != State.IDLE:
		return false
	state = State.SEALED
	_waiting = true
	_delay = FIRST_WAVE_DELAY
	return true


## Advances the room. Returns a list of events: "spawn_wave:<n>" and/or "cleared".
func tick(delta: float, alive: int) -> Array:
	var events: Array = []
	if state != State.SEALED:
		return events
	if _waiting:
		_delay -= delta
		if _delay <= 0.0:
			_waiting = false
			wave_index += 1
			events.append("spawn_wave:%d" % wave_index)
		return events
	if alive > 0:
		return events
	if wave_index + 1 >= wave_count:
		state = State.CLEARED
		events.append("cleared")
	else:
		_waiting = true
		_delay = WAVE_DELAY
	return events


## Call each frame while sealed with whether any living player is inside. Returns true when the
## room should reset (nobody has been in it for OUTSIDE_GRACE seconds).
func occupancy(delta: float, someone_inside: bool) -> bool:
	if state != State.SEALED or someone_inside:
		_outside = 0.0
		return false
	_outside += delta
	return _outside >= OUTSIDE_GRACE
