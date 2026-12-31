class_name BellBlow
extends BossMove
## Tolmarrow strikes a bell of its own hall (step 668): it scuttles to the nearest one with the great claw up, a red circle closing under that bell, and
## brings the claw down on it. The bell answers with a ring over the whole floor; from phase 2 the one across the hall answers a moment later. The blow
## goes up its own arm: an opening, beside a bell you can strike back.

var bell := 0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _run := 0.0


func _init() -> void:
	id = "bell_blow"
	element = Enums.Element.WATER
	moves_body = true
	active_time = 0.35
	blow = 0.0


func _aim() -> void:
	var h := host as Tolmarrow
	_from = Knellborn._flat(h.move_origin())
	bell = h.near_bell(_from)
	var at := h.bell_at(bell)
	_to = _flat_clamp(at + (h.center - at).normalized() * Tolmarrow.BELL_STAND)
	_run = _from.distance_to(_to) / Tolmarrow.BELL_RUN
	tell_time = _run + Tolmarrow.BELL_CLAW_TELL


func _flat_clamp(p: Vector3) -> Vector3:
	return Knellborn._flat(host.move_clamp(Knellborn._flat(p)))


func running() -> bool:
	return beat == Beat.TELL and _t < _run


## Where it looks: at the bell.
func mark() -> Vector3:
	return (host as Tolmarrow).bell_at(bell)


func tick(delta: float) -> void:
	super.tick(delta)
	if beat == Beat.TELL and _run > 0.0:
		var k := clampf(_t / _run, 0.0, 1.0)
		host.move_set_pos(_from.lerp(_to, k))
		(host as Tolmarrow).velocity = (_to - _from) / _run if k < 1.0 else Vector3.ZERO   # its legs walk it there


func _draw_tell() -> void:
	(host as Tolmarrow).bells[bell].swing_up(tell_time)
	if _in_tree():
		var c := AttackTelegraph.circle(host.move_parent(), mark(), Tuning.KB_RING_MARK, tell_time)
		c.parry_cue = false
		_decal(c)


func _contact() -> void:
	(host as Tolmarrow).bell_answers(bell)


func _proposed_opening() -> float:
	return Tolmarrow.BELL_NUMB
