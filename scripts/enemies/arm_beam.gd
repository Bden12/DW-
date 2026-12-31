class_name ArmBeam
extends LaserHazard
## Specimen Zero's own beam, drawn as every other laser is (the look of step 648: one bright line, threads to the floor, arrows where it goes next).
## It only draws: the boss turns it and deals its blows, so it is no hazard of its own.

var angle := 0.0          # radians, 0 = +x
var rate := 1.0           # rad/s, signed
var left := 0.0           # rad still to turn
var from := 1.6           # it starts this far out
var gap := Vector2.ZERO   # the tall turn's gap: from, to (m from the boss)
var reach_at: Callable    # angle -> how far out it ends (m from the boss)


func _init() -> void:
	kind = Kind.SWEEPER
	arm = 30.0
	active = false


func _ready() -> void:
	top_level = true
	set_physics_process(false)
	_build()


## The boss's beam this frame. `p_gap` ZERO: the low turn.
func turn_to(at: Vector3, p_angle: float, p_rate: float, p_left: float, p_gap: Vector2, delta: float) -> void:
	global_position = Vector3(at.x, 0, at.z)
	active = true
	angle = p_angle
	rate = p_rate
	left = p_left
	gap = p_gap
	low = gap == Vector2.ZERO
	_t += delta
	_beams = _beams_at(angle)


func rest() -> void:
	active = false
	_beams = []


func look() -> StringName:
	return &"live" if active else &"off"


func pose_at(t: float) -> Dictionary:
	var turned := rate * (t - _t)
	return {"beams": _beams_at(angle + turned), "live": active and absf(turned) <= left}


func _beams_at(a: float) -> Array:
	var o := _origin()
	var d := Vector2.from_angle(a)
	var end: float = reach_at.call(a)
	if low:
		return [{"a": o + d * from, "b": o + d * maxf(end, from)}]
	return [{"a": o + d * from, "b": o + d * minf(gap.x, end)}, {"a": o + d * minf(gap.y, end), "b": o + d * end}]


func _build_posts() -> void:
	pass
