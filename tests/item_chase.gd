class_name ItemChase
extends RefCounted
## How long the bot walks at a dropped item before it gives up on it (tests/smoke_arena.gd, the Spire).
## `chase` (item id -> seconds) is the run's own table: LIMIT or more means given up, for good.

const LIMIT := 6.0   # seconds in one go
const TOTAL := 12.0  # seconds in all, however often it turned to something else in between

var chase: Dictionary
var _total := {}
var _last := 0


func _init(table: Dictionary) -> void:
	chase = table


## `delta` more seconds spent walking at `id`. True on the call that gives up on it.
## Turning to another item starts the count in one go again, but never the total: step 453, two items out of
## reach side by side took turns being the nearest and reset each other, so neither was ever given up on.
func tick(id: int, delta: float) -> bool:
	if id != _last:
		if chase.get(_last, 0.0) < LIMIT:   # given up on stays given up on (step 444)
			chase[_last] = 0.0
		_last = id
	_total[id] = _total.get(id, 0.0) + delta
	chase[id] = LIMIT if _total[id] >= TOTAL else chase.get(id, 0.0) + delta
	return chase[id] >= LIMIT
