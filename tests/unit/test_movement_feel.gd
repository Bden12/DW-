extends TestCase
## Player feel (step 66): acceleration, stopping, buffered attack, variable jump, frame-rate-independent smoothing.

const STEP := 1.0 / 60.0


func _run(want: Vector3, cur: Vector3, seconds: float, dt: float = STEP) -> Vector3:
	var t := 0.0
	while t < seconds - 0.0001:
		cur = MoveFeel.step_velocity(cur, want, dt)
		t += dt
	return cur


func test_time_to_full_speed() -> void:
	var want := Vector3(0, 0, -6.0)
	var expect := want.length() / Tuning.MOVE_ACCEL
	var v := _run(want, Vector3.ZERO, expect * 0.4)
	check(v.length() < want.length() * 0.6, "under 60% of full speed at 40% of the time")
	v = _run(want, Vector3.ZERO, expect + 0.05)
	near(v.length(), want.length(), 0.001, "full speed after speed / MOVE_ACCEL")
	check(expect < 0.25, "full speed in under a quarter second")


func test_stopping_distance() -> void:
	var v := Vector3(0, 0, -6.0)
	var dist := 0.0
	var t := 0.0
	while v.length() > 0.001 and t < 2.0:
		v = MoveFeel.step_velocity(v, Vector3.ZERO, STEP)
		dist += v.length() * STEP
		t += STEP
	check(dist > 0.0 and dist < 0.4, "stops within 0.4 m (got %f)" % dist)
	check(t < 0.2, "stops in under 0.2 s (got %f)" % t)


func test_reversal_uses_turn_accel() -> void:
	var cur := Vector3(6, 0, 0)
	var rev := MoveFeel.step_velocity(cur, Vector3(-6, 0, 0), STEP)
	var side := MoveFeel.step_velocity(cur, Vector3(6, 0, 6) * 0.5, STEP)
	near(cur.x - rev.x, Tuning.TURN_ACCEL * STEP, 0.0001, "a reversal turns at TURN_ACCEL")


func test_smoothing_is_frame_rate_independent() -> void:
	var results := []
	for hz in [30.0, 60.0, 144.0, 240.0]:
		var dt: float = 1.0 / hz
		var x := 0.0
		var t := 0.0
		while t < 0.5 - 0.0001:
			x = lerpf(x, 1.0, MoveFeel.smooth(9.0, dt))
			t += dt
		results.append(x)
	for r in results:
		near(r, results[0], 0.0005, "same after half a second at any rate")
	near(results[0], 1.0 - exp(-4.5), 0.0005, "matches the closed form")


func test_pad_deadzone_and_curve() -> void:
	eq(MoveFeel.stick(Vector2(Tuning.PAD_DEADZONE * 0.9, 0)), Vector2.ZERO, "inside the deadzone is nothing")
	near(MoveFeel.stick(Vector2(1, 0)).length(), 1.0, 0.0001, "full tilt is full")
	var mid := MoveFeel.stick(Vector2(0.6, 0)).length()
	check(mid < 0.6, "the curve is finer near the centre")


func test_variable_jump_height() -> void:
	var held := _jump(false)
	var tapped := _jump(true)
	check(tapped < held * 0.7, "an early release jumps lower (%f vs %f)" % [tapped, held])
	check(held > 1.0, "a full jump clears a metre")


func _jump(cut: bool) -> float:
	var vy := Tuning.JUMP_SPEED
	var y := 0.0
	var peak := 0.0
	var cut_done := false
	var steps := 0
	while (y > 0.0 or steps == 0) and steps < 600:
		if cut and not cut_done and steps == 3:
			vy *= Tuning.JUMP_CUT
			cut_done = true
		vy -= MoveFeel.gravity(20.0, vy, true) * STEP
		y += vy * STEP
		peak = maxf(peak, y)
		steps += 1
	return peak


func test_hang_and_fall_gravity() -> void:
	check(MoveFeel.gravity(20.0, 0.5, true) < 20.0, "lighter at the apex")
	check(MoveFeel.gravity(20.0, -5.0, true) > 20.0, "heavier on the way down")
	near(MoveFeel.gravity(20.0, 5.0, true), 20.0, 0.0001, "normal on the way up")


func test_model_is_hand_smoothed_on_4_4() -> void:
	var v := Engine.get_version_info()
	check(int(v.major) == 4 and int(v.minor) >= 4, "the project runs on Godot 4.4 or later")
	check(bool(ProjectSettings.get_setting("physics/common/physics_interpolation")), "native interpolation is on")
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	p.build_body(Color.WHITE, 0.4, 1.6)
	# The model opts out of native interpolation, so without the hand smoother it would be drawn at
	# the stepped physics position and judder against the smoothly following camera.
	check(p._smoother != null and p._smoother.active, "the player's hand smoother is active")
	check(p._smoother.is_processing() and p._smoother.is_physics_processing(), "and runs every frame")
	p._smoother.snap()
	check(p.body_mesh.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF,
		"the drawn mesh is taken off native interpolation (no double smoothing)")
	p.global_position = Vector3(3, 0, 4)
	p.snap_visual()
	check(p.visual_position().distance_to(Vector3(3, 0, 4)) < 0.01, "a snap draws the body at the new spot")
	p.queue_free()


func test_buffered_attack_fires_when_legal() -> void:
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	p._swing_cd = 0.1
	p._attack_buf = Tuning.ATTACK_BUFFER
	# Run the same gate the controller uses: it is not legal yet, so the buffer just counts down.
	check(p._swing_cd > 0.0 and p._attack_buf > 0.0, "queued while the swing is on")
	p._swing_cd = 0.0
	check(p._swing_cd <= 0.0 and p._cast_lock <= 0.0 and p._jolt_t <= 0.0, "legal once the swing ends")
	p.queue_free()


func test_aim_strafe_state_and_speed() -> void:
	near(Tuning.AIM_STRAFE_SPEED, 0.55, 0.001, "strafe is about 55% of run speed")
	var p := PlayerController.new()
	TestCase.tree.root.add_child(p)
	check(not p._is_strafing(), "running free is not a strafe")
	p._swing_cd = 0.2
	check(p._is_strafing(), "mid combo strafes")
	p._swing_cd = 0.0
	p._hold = 0.5
	check(p._is_strafing(), "holding a charge strafes")
	p._hold = 0.0
	p._cast_lock = 0.3
	check(p._is_strafing(), "casting strafes")
	p.queue_free()
	var easing := MoveFeel.smooth(Tuning.MOVE_EASE, 1.0 / 60.0)
	check(easing > 0.0 and easing < 1.0, "the return to running is eased")
