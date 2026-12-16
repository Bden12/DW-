class_name MenuScroll
extends RefCounted
## Menu list navigation helpers (step 94): hold-to-repeat that speeds up, page jumps, and a
## rate limit for the move tick. Pure logic, so it is unit tested without a menu.

const FIRST_DELAY := 0.35   ## held this long before the first repeat
const SLOW_GAP := 0.08      ## repeat gap after that
const FAST_AFTER := 1.0     ## held this long -> the faster gap
const FAST_GAP := 0.04
const TICK_GAP_MS := 45     ## the Sfx.ui move tick plays at most this often
const WHEEL_PX := 96        ## one wheel notch scrolls this far (default is ~ a row)

var _held := 0.0
var _next := FIRST_DELAY
var _dir := 0
var _last_tick := -1000000


## Feed the held direction (-1, 0, 1) each frame. Returns how many extra steps to take this
## frame (already signed). The first press is handled by the normal focus move, not here.
func update(delta: float, dir: int) -> int:
	if dir == 0 or dir != _dir:
		_dir = dir
		_held = 0.0
		_next = FIRST_DELAY
		return 0
	_held += delta
	var steps := 0
	while _held >= _next and steps < 12:
		steps += 1
		_next += FAST_GAP if _next >= FAST_AFTER else SLOW_GAP
	return steps * dir


func is_holding() -> bool:
	return _dir != 0 and _held >= FIRST_DELAY


## The index a page jump lands on (dir -1 up, 1 down), clamped to the list.
static func page_target(index: int, count: int, page: int, dir: int) -> int:
	if count <= 0:
		return -1
	return clampi(index + dir * maxi(1, page), 0, count - 1)


## Rows per page for a view height and row height; one row overlaps so you keep your place.
static func page_rows(view_h: float, row_h: float) -> int:
	return maxi(1, int(view_h / maxf(row_h, 1.0)) - 1)


## True when a move tick may play now; records it.
func tick_ok(now_ms: int) -> bool:
	if now_ms - _last_tick < TICK_GAP_MS:
		return false
	_last_tick = now_ms
	return true
