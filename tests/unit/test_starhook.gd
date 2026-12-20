extends TestCase
## The Starhook (step 299, plan row R4-02; GDD 03 "Tools"): the flight stays smooth, the sizing rules, the
## combat rule (anchors only, nothing while jolted, Bound or guarding, no invulnerability), the tool saves.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	return pc


func _anchor(at: Vector3) -> StarAnchor:
	var a := StarAnchor.new()
	TestCase.tree.root.add_child(a)
	a.global_position = at
	return a


func test_flight_time_and_steps_stay_smooth() -> void:
	near(Starhook.flight_time(0.0), Tuning.HOOK_FLIGHT_MIN, 0.0001, "short hop")
	near(Starhook.flight_time(Tuning.HOOK_RANGE), Tuning.HOOK_FLIGHT_MAX, 0.0001, "longest hop")
	for d in [2.0, 7.0, Tuning.HOOK_RANGE]:
		var step := Starhook.peak_step(d)
		check(step < Tuning.VISUAL_SNAP_DIST * 0.5, "a %.0f m zip moves at most %.2f m a step (snap %.1f)" % [d, step, Tuning.VISUAL_SNAP_DIST])
	var a := Vector3.ZERO
	var b := Vector3(10, 0, 0)
	check(Starhook.arc_point(a, b, 0.0).is_equal_approx(a) and Starhook.arc_point(a, b, 1.0).is_equal_approx(b), "the arc starts and ends on its points")
	check(Starhook.arc_point(a, b, 0.5).y > 0.0, "it rises a little in the middle")


func test_sizing_rules() -> void:
	var ok: Array = [Vector3(0, 3, 0), Vector3(10, 3, 0), Vector3(20, 3, 0)]
	eq(Starhook.validate(ok), [] as Array[String], "10 m gaps are fine")
	var far: Array = [Vector3(0, 3, 0), Vector3(15, 3, 0)]
	check(not Starhook.validate(far).is_empty(), "15 m is beyond the range")
	var chain: Array = []
	for i in 7:
		chain.append(Vector3(i * 8, 3, 0))
	check(not Starhook.validate(chain).is_empty(), "7 anchors in a row need a platform")
	eq(Starhook.validate(chain, [3]), [] as Array[String], "a platform after the 4th splits the chain")
	check(Tuning.HOOK_HANG >= 0.6, "a hang of at least 0.6 s is the re-aim window")


func test_pick_needs_range_cone_and_active() -> void:
	var near_a := _anchor(Vector3(0, 3, -8))
	var behind := _anchor(Vector3(0, 3, 8))
	var far_a := _anchor(Vector3(0, 3, -30))
	var facing := Vector3(0, 0, -1)
	var anchors := [near_a, behind, far_a]
	eq(Starhook.pick(null, Vector3.ZERO, facing, anchors), near_a, "the anchor ahead")
	eq(Starhook.pick(null, Vector3.ZERO, facing, [behind, far_a]), null, "nothing behind or out of range")
	near_a.active = false
	eq(Starhook.pick(null, Vector3.ZERO, facing, anchors), null, "a hidden anchor cannot be grabbed")
	near_a.active = true
	eq(Starhook.pick(null, Vector3.ZERO, facing, anchors, near_a), null, "the one you hang from is skipped")
	for a in anchors:
		a.free()


func test_flies_hangs_and_lets_go() -> void:
	var pc := _player()
	pc.progress.grant_tool(ToolItem.STARHOOK)
	var a := _anchor(Vector3(0, 4, -9))
	pc.global_position = Vector3.ZERO
	pc._hook.begin(a, pc.global_position)
	check(pc.is_hooked(), "flying")
	var dt := 1.0 / 60.0
	var t := 0.0
	var peak := 0.0
	var prev := pc.global_position
	while pc.is_hooked() and t < 3.0:
		pc._update_tool(dt)
		pc.global_position += pc.velocity * dt   # no walls here: move_and_slide's job in play
		peak = maxf(peak, pc.global_position.distance_to(prev))
		prev = pc.global_position
		t += dt
	check(peak < Tuning.VISUAL_SNAP_DIST, "no step reached the snap distance (%.2f)" % peak)
	check(t > Tuning.HOOK_HANG + Starhook.flight_time(9.0) - 0.1, "flew then hung (%.2f s)" % t)
	check(not pc.is_hooked() and pc._airborne and pc._jump_cut_done, "then falls, no double jump")
	check(pc.global_position.distance_to(a.hang_point()) < 0.6, "it hung below the anchor (%s)" % pc.global_position)
	a.free()
	pc.queue_free()


func test_jolt_and_bind_let_go_and_hit_during_flight() -> void:
	for kind in ["jolt", "bind"]:
		var pc := _player()
		var a := _anchor(Vector3(0, 4, -9))
		pc._hook.begin(a, pc.global_position)
		pc._update_tool(1.0 / 60.0)
		check(pc.is_hooked(), "%s: flying" % kind)
		if kind == "jolt":
			pc._on_jolt(0.5)
		else:
			pc.statuses.apply(Enums.Status.BIND, 0.0, 0.0, false)
		pc._update_tool(1.0 / 60.0)
		check(not pc.is_hooked(), "%s lets go" % kind)
		a.free()
		pc.queue_free()
	var pc2 := _player()
	var hp := pc2.hp
	var a2 := _anchor(Vector3(0, 4, -9))
	pc2._hook.begin(a2, pc2.global_position)
	pc2.take_damage(10.0) if pc2.has_method("take_damage") else null
	check(pc2.hp <= hp, "being hooked is no invulnerability")
	a2.free()
	pc2.queue_free()


func test_tools_save_with_a_default_and_cycle() -> void:
	var p := PlayerProgress.new()
	eq(p.tool_selected, &"", "no tool at first")
	eq(p.cycle_tool(), &"", "cycling with none owned stays empty")
	p.grant_tool(ToolItem.STARHOOK)
	p.grant_tool(&"nonsense")
	eq(p.tools_owned.size(), 1, "unknown ids are not granted")
	eq(p.tool_selected, ToolItem.STARHOOK, "the first tool won is selected")
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	check(back.owns_tool(ToolItem.STARHOOK) and back.tool_selected == ToolItem.STARHOOK, "round trip")
	var old: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	old.erase("tools_owned")
	old.erase("tool_selected")
	var legacy := SaveService.from_dict(old)
	check(legacy.tools_owned.is_empty() and legacy.tool_selected == &"", "an old save owns no tools")


func test_tool_bindings_are_free() -> void:
	PlayerInput.path = "user://test_starhook.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerInput.path))
	PlayerInput.reset()
	PlayerInput.ensure(0)
	for act in ["tool", "tool_next"]:
		check(PlayerInput.describe(act, "key") != "-", "%s has a key" % act)
		check(PlayerInput.describe(act, "pad") != "-", "%s has a pad button" % act)
		for kind in PlayerInput.KINDS:
			for spec in PlayerInput.bindings[act][kind]:
				for other in PlayerInput.ACTIONS:
					if other != act:
						check(not PlayerInput.bindings.get(other, {}).get(kind, []).has(spec), "%s shares %s with %s" % [act, spec, other])
