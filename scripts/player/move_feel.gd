class_name MoveFeel
extends RefCounted
## Pure movement-feel maths (step 66), kept free of nodes so the tests can run it at any delta.

## Frame-rate independent replacement for lerp(a, b, clamp(k * delta)): same result whether the
## time is spent in one step or many.
static func smooth(k: float, delta: float) -> float:
	return 1.0 - exp(-k * delta)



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


## A jump simulated with the real arc and air control (step 124; GDD 09 Jump courses): a run-up of
## `run_up` metres at `run_speed`, then a jump launched at `vy0` (jump held, so no cut) until the
## body comes back down to `land_y`. Returns {"reach": metres from takeoff to landing, "apex": the
## highest point, "time": seconds airborne, "ok": false if the arc never gets up to `land_y`}.
static func jump_arc(run_speed: float, run_up: float = 1.5, land_y: float = 0.0,
		vy0: float = Tuning.JUMP_SPEED, dt: float = 1.0 / 120.0, hang: float = 1.0) -> Dictionary:
	var v := Vector3.ZERO
	var want := Vector3(0, 0, -run_speed)
	var ran := 0.0
	while ran < run_up:
		v = step_velocity(v, want, dt)
		ran += v.length() * dt
	var air := want * Tuning.JUMP_AIR_MULT
	var y := 0.0
	var vy := vy0 / hang   # low gravity (MoonHazard): the same apex, `hang` times the air time
	var reach := 0.0
	var apex := 0.0
	var t := 0.0
	while t < 6.0:
		v = step_velocity(v, air, dt)
		vy -= gravity(PlayerController.GRAVITY, vy * hang, true) / (hang * hang) * dt
		y += vy * dt
		reach += v.length() * dt
		t += dt
		apex = maxf(apex, y)
		if vy < 0.0 and y <= land_y:
			break
	return {"reach": reach, "apex": apex, "time": t, "ok": apex >= land_y}


## The highest point of a straight-up launch at `vy0` (the apex hang included).
static func apex_of(vy0: float, dt: float = 1.0 / 240.0) -> float:
	var y := 0.0
	var vy := vy0
	while vy > 0.0:
		vy -= gravity(PlayerController.GRAVITY, vy, true) * dt
		y += vy * dt
	return y


## Launch pads (step 217): the launch speed that peaks `apex` m above the higher of the two ends, and
## the flight time until the body is `dy` m above the takeoff on the way down. The player is held to a
## constant horizontal speed (dist / time) for that time, so the landing is where the ring says.
static func launch_flight(dy: float, apex_over: float = Tuning.LAUNCH_APEX, dt: float = 1.0 / 240.0) -> Dictionary:
	var vy0 := launch_speed_for(maxf(dy, 0.0) + apex_over)
	var y := 0.0
	var vy := vy0
	var t := 0.0
	while t < 6.0:
		vy -= gravity(PlayerController.GRAVITY, vy, true) * dt
		y += vy * dt
		t += dt
		if vy < 0.0 and y <= dy:
			break
	return {"vy": vy0, "time": t}


## The launch speed whose apex is `height` metres up (spore-vent lifts). Bisects apex_of, because
## the apex hang makes sqrt(2gh) wrong.
static func launch_speed_for(height: float) -> float:
	var lo := 0.0
	var hi := 40.0
	for i in 40:
		var mid := (lo + hi) * 0.5
		if apex_of(mid) < height:
			lo = mid
		else:
			hi = mid
	return hi


## Gamepad stick: radial deadzone, rescaled so the edge of the dead zone is 0, then a curve.
static func stick(v: Vector2) -> Vector2:
	var length := v.length()
	if length <= Tuning.PAD_DEADZONE:
		return Vector2.ZERO
	var t := minf((length - Tuning.PAD_DEADZONE) / (1.0 - Tuning.PAD_DEADZONE), 1.0)
	return v / length * pow(t, Tuning.PAD_CURVE)
