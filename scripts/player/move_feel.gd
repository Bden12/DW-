class_name MoveFeel
extends RefCounted
## Pure movement-feel maths (step 66), kept free of nodes so the tests can run it at any delta.

## Frame-rate independent replacement for lerp(a, b, clamp(k * delta)): same result whether the
## time is spent in one step or many.
static func smooth(k: float, delta: float) -> float:
	return 1.0 - exp(-k * delta)


## Hand smoothing is only needed where the engine has no 3D physics interpolation (before 4.4).
static func needs_hand_smoothing(version: Dictionary = Engine.get_version_info()) -> bool:
	return int(version.major) < 4 or (int(version.major) == 4 and int(version.minor) < 4)


## The next walking velocity (flat plane): `want` is the speed and direction the stick asks for.
static func step_velocity(cur: Vector3, want: Vector3, delta: float) -> Vector3:
	cur.y = 0.0
	want.y = 0.0
	var rate := Tuning.MOVE_ACCEL
	if want.length_squared() < 0.0001:
		rate = Tuning.MOVE_DECEL
	elif cur.length() > 0.5 and rad_to_deg(cur.angle_to(want)) > Tuning.TURN_ANGLE_DEG:
		rate = Tuning.TURN_ACCEL
	elif want.length() < cur.length():
		rate = Tuning.MOVE_DECEL
	return cur.move_toward(want, rate * delta)


## Gravity for this step: lighter at the top of an arc, heavier on the way down.
static func gravity(base: float, vy: float, jumping: bool) -> float:
	if vy < 0.0:
		return base * Tuning.FALL_GRAVITY_MULT
	if jumping and absf(vy) < Tuning.APEX_SPEED:
		return base * Tuning.APEX_GRAVITY_MULT
	return base


## Gamepad stick: radial deadzone, rescaled so the edge of the dead zone is 0, then a curve.
static func stick(v: Vector2) -> Vector2:
	var len := v.length()
	if len <= Tuning.PAD_DEADZONE:
		return Vector2.ZERO
	var t := minf((len - Tuning.PAD_DEADZONE) / (1.0 - Tuning.PAD_DEADZONE), 1.0)
	return v / len * pow(t, Tuning.PAD_CURVE)
