extends TestCase
## Step 219 (plan row R3-04): the robot and experiment family rules and the Overload reaction.


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _mk(root: Node3D, family: StringName, extra: Dictionary = {}) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.profile = e.profile.duplicate()
	e.profile["family"] = family
	for k in extra:
		e.profile[k] = extra[k]
	e.can_leash = false
	root.add_child(e)
	return e


func _hit(e: Enemy, dmg: int, wtype: int = -1) -> int:
	var before := e.hp
	e.receive({"damage": dmg, "crit": false, "blocked": false, "wtype": wtype}, null)
	return roundi(before - e.hp)


func test_plates_cut_damage_until_broken() -> void:
	var r := _root()
	var e := _mk(r, &"robot")
	eq(RobotRules.plates_left(e), 3, "three plates by default")
	var plain := _mk(r, &"")
	eq(_hit(plain, 100), 100, "no family: full damage")
	eq(_hit(e, 100), 60, "plated robot takes 60%")
	var total: float = e.max_hp * float(Tuning.ROBOT.plate_share)
	_hit(e, int(total) + 5)   # plenty to break all
	eq(RobotRules.plates_left(e), 0, "plates gone")
	e.hp = e.max_hp
	eq(_hit(e, 100), 100, "bare robot takes full damage")
	r.free()


func test_blunt_chips_plates_twice_as_hard() -> void:
	var r := _root()
	var a := _mk(r, &"robot")
	var b := _mk(r, &"robot")
	var per: float = a.max_hp * float(Tuning.ROBOT.plate_share) / 3.0
	var d := int(per * 0.8)
	_hit(a, d, Enums.WeaponType.SLASH)
	_hit(b, d, Enums.WeaponType.BLUNT)
	eq(RobotRules.plates_left(a), 3, "a blade at 0.8 of a plate: none off yet")
	eq(RobotRules.plates_left(b), 2, "blunt chips x2: one plate off")
	var c := _mk(r, &"robot")
	_hit(c, int(per * 0.6), Enums.WeaponType.CRUSH)
	eq(RobotRules.plates_left(c), 2, "crush too")
	r.free()


func test_exposed_ignores_plates_and_sunder_strips() -> void:
	var r := _root()
	var e := _mk(r, &"robot")
	e.apply_status(Enums.Status.EXPOSED)
	var taken := _hit(e, 100)
	check(taken >= 100, "Exposed ignores plates (and takes +20%%): %d" % taken)
	eq(RobotRules.plates_left(e), 3, "and does not chip them")
	var s := _mk(r, &"robot")
	RobotRules.strip(s)
	eq(RobotRules.plates_left(s), 0, "Sunder strips every plate")
	var o := _mk(r, &"robot")
	RobotRules.break_plates(o, 1)
	eq(RobotRules.plates_left(o), 2, "Overload breaks one")
	r.free()


func test_dots_ignore_plates() -> void:
	var r := _root()
	var e := _mk(r, &"robot")
	var before := e.hp
	e.receive({"damage": 50, "crit": false, "blocked": false, "dot": true}, null)
	eq(roundi(before - e.hp), 50, "poison ticks are not cut")
	eq(RobotRules.plates_left(e), 3, "and do not chip")
	r.free()


func test_status_durations_by_family() -> void:
	var r := _root()
	var robot := _mk(r, &"robot")
	var exp := _mk(r, &"experiment")
	var plain := _mk(r, &"")
	for e in [robot, exp, plain]:
		e.stats.resistances.fill(0.0)
		e.apply_status(Enums.Status.POISON, 10.0)
		e.apply_status(Enums.Status.BLEED, 10.0)
		e.apply_status(Enums.Status.BURN, 10.0)
	var pt := plain.statuses.time_left(Enums.Status.POISON)
	near(robot.statuses.time_left(Enums.Status.POISON), pt * 0.5, 0.01, "poison half on a robot")
	near(robot.statuses.time_left(Enums.Status.BLEED), plain.statuses.time_left(Enums.Status.BLEED) * 0.5, 0.01, "bleed half")
	near(robot.statuses.time_left(Enums.Status.BURN), plain.statuses.time_left(Enums.Status.BURN), 0.01, "burn unchanged on a robot")
	near(exp.statuses.time_left(Enums.Status.BURN), plain.statuses.time_left(Enums.Status.BURN) * 1.5, 0.01, "burn 1.5x on an experiment")
	near(exp.statuses.time_left(Enums.Status.POISON), pt, 0.01, "poison normal on an experiment")
	r.free()


func test_shock_short_circuits_a_robot() -> void:
	var r := _root()
	var e := _mk(r, &"robot")
	for i in 3:
		e.apply_status(Enums.Status.SHOCK)
	check(not e.can_be_stunned(), "three Shock stacks stun it (guard up)")
	check(e._stun_guard >= float(Tuning.ROBOT.short_circuit), "for the short-circuit time")
	var p := _mk(r, &"")
	for i in 3:
		p.apply_status(Enums.Status.SHOCK)
	check(p._stun_guard < e._stun_guard - 0.9, "a plain enemy gets the short jolt only")
	r.free()


func test_overload_reaction() -> void:
	var r := _root()
	var ids := []
	for p in Reactions.PAIRS:
		ids.append(p[0])
	check(&"overload" in ids and Tuning.REACTIONS.has(&"overload"), "Overload is a reaction with numbers")
	var pl := PlayerController.new()
	r.add_child(pl)
	var e := _mk(r, &"robot")
	var near_e := _mk(r, &"robot")
	near_e.global_position = e.global_position + Vector3(2, 0, 0)
	var far := _mk(r, &"robot")
	far.global_position = e.global_position + Vector3(8, 0, 0)
	e.apply_status(Enums.Status.SHOCK)
	eq(Reactions.pending(e, Enums.Status.BURN), &"overload", "Burn on a Shocked enemy sets it off")
	Reactions.run(pl, e, &"overload", 1.0)   # tiny hits: the blast must not chip plates by damage
	eq(RobotRules.plates_left(e), 2, "target loses a plate")
	eq(RobotRules.plates_left(near_e), 2, "so does a robot within 3 m")
	eq(RobotRules.plates_left(far), 3, "not one 8 m away")
	check(e._stun_guard >= float(Tuning.ROBOT.short_circuit) * 2.0, "doubled short-circuit")
	r.free()


func test_wreck_reboot_and_scrap() -> void:
	var r := _root()
	var e := _mk(r, &"robot")
	var w := RobotWreck.leave(e)
	check(w != null, "a robot leaves a wreck")
	eq(RobotWreck.leave(_mk(r, &"")), null, "a plain kind does not")
	# No Overseer near: the countdown never starts.
	w._process(10.0)
	check(w.countdown < 0.0 and not w.rebooted, "no Overseer, no reboot")
	var boss := _mk(r, &"robot", {"reboots": true})
	boss.global_position = w.global_position + Vector3(4, 0, 0)
	w._process(1.0)
	check(w.countdown > 0.0, "an Overseer within range starts the countdown")
	w._process(float(Tuning.ROBOT.wreck_secs))
	check(w.rebooted, "rebooted after the countdown")
	var up: Array = []
	for n in r.get_children():
		if n is Enemy and n.has_meta(&"reboots"):
			up.append(n)
	eq(up.size(), 1, "one new robot stands")
	near((up[0] as Enemy).hp, (up[0] as Enemy).max_hp * 0.5, 1.0, "at half HP")
	eq(int(up[0].get_meta(&"reboots", 0)), 1, "and remembers it")
	# A scrapped wreck stays down.
	var w2 := RobotWreck.leave(_mk(r, &"robot"))
	check(w2.strike(), "a blow scraps it")
	w2._process(100.0)
	check(not w2.rebooted, "never reboots")
	# The reboot cap.
	var w3 := RobotWreck.leave(_mk(r, &"robot"))
	w3.reboots = int(Tuning.ROBOT.max_reboots)
	w3.global_position = boss.global_position
	w3._process(100.0)
	check(not w3.rebooted, "capped at max_reboots")
	r.free()
