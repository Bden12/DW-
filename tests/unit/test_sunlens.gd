extends TestCase
## The Sunlens (step 303, plan row R4-03; GDD 03 "Tools"): the beam's maths and bounces, what it lights, burns and
## reveals, Blind with a per-enemy cooldown and no damage, the aim rules (no MP, not while swinging), the save.


func _add(n: Node3D, at: Vector3) -> Node3D:
	TestCase.tree.root.add_child(n)
	n.global_position = at
	return n


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	return pc


func test_reflect_and_mirror_hit() -> void:
	var r := SunLens.reflect(Vector3(1, 0, 0), Vector3(-1, 0, 1).normalized())
	check(r.is_equal_approx(Vector3(0, 0, 1)), "a 45 degree mirror turns the beam a right angle (%s)" % r)
	near(SunLens.hit_mirror(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, -5), Vector3(0, 0, 1), 1.0), 5.0, 0.001, "front face hit")
	near(SunLens.hit_mirror(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, -5), Vector3(0, 0, -1), 1.0), -1.0, 0.001, "the back does not reflect")
	near(SunLens.hit_mirror(Vector3.ZERO, Vector3(0, 0, -1), Vector3(3, 0, -5), Vector3(0, 0, 1), 1.0), -1.0, 0.001, "off the edge")


func test_beam_length_and_bounce() -> void:
	var open := SunLens.trace(null, Vector3.ZERO, Vector3(0, 0, -1), [], [], [])
	near(open.length, Tuning.LENS_RANGE, 0.01, "18 m in the open")
	var m := SunMirror.new()
	_add(m, Vector3(0, 0, -6))
	m.rotation.y = deg_to_rad(135.0)   # its face points back at the player and to -X
	var res := SunLens.trace(null, Vector3.ZERO, Vector3(0, 0, -1), [m], [], [])
	eq(res.bounces, 1, "one bounce")
	near(res.length, Tuning.LENS_RANGE, 0.05, "the 18 m counts along the whole path")
	check(absf(res.end.x) > 8.0 and res.end.z > -8.0, "it left sideways (%s)" % res.end)
	m.free()


func test_dial_thornglass_anchor_and_enemy() -> void:
	var dial := SunDial.new()
	_add(dial, Vector3(0, 0, -6))
	var d := Tuning.LENS_DIAL_TIME
	dial.sun_hit(d * 0.5)
	check(not dial.is_lit, "half the time: not lit")
	dial.sun_hit(d * 0.6)
	check(dial.is_lit, "lit after the dial time")
	var anchor := StarAnchor.new()
	anchor.hidden_until_lens = true
	_add(anchor, Vector3(0, 0, -8))
	check(not anchor.active, "a hidden anchor starts off")
	var res := SunLens.trace(null, Vector3(0, 0.9, 0), Vector3(0, 0, -1), [], TestCase.tree.get_nodes_in_group(SunLens.TARGETS), [])
	check(anchor in res.hits and dial in res.hits, "the beam rests on both")
	anchor.sun_hit(Tuning.LENS_REVEAL_TIME + 0.01)
	check(anchor.active, "the anchor is revealed for good")
	var glass := Thornglass.new()
	_add(glass, Vector3(0, 0, -10))
	glass.sun_hit(Tuning.LENS_BURN_TIME * 0.5)
	check(not glass.is_burned, "thornglass holds at half")
	glass.sun_hit(Tuning.LENS_BURN_TIME * 0.6)
	check(glass.is_burned, "thornglass burns")
	dial.free()
	anchor.free()
	glass.free()


func test_blind_cooldown_and_no_damage() -> void:
	var lens := SunLens.new()
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	TestCase.tree.root.add_child(e)
	var hp0 := e.hp
	var res := {"hits": [e]}
	lens.apply(res, 0.016)
	check(e.statuses.stacks(Enums.Status.BLIND) > 0, "Blind applied")
	eq(e.hp, hp0, "no damage (D8)")
	check(lens.cooldowns.has(e.get_instance_id()), "cooldown started")
	lens.tick(Tuning.LENS_BLIND_CD + 0.1)
	check(lens.cooldowns.is_empty(), "the cooldown runs out after %.0f s" % Tuning.LENS_BLIND_CD)
	e.queue_free()


func test_aim_rules_and_save() -> void:
	var pc := _player()
	pc.progress.grant_tool(ToolItem.STARHOOK)
	pc.progress.grant_tool(ToolItem.SUNLENS)
	eq(pc.progress.cycle_tool(), ToolItem.SUNLENS, "tool_next reaches the Sunlens")
	check(not pc._lens_wanted(), "button not held: no beam")
	check(Tuning.LENS_RANGE == 18.0 and Tuning.LENS_BLIND == 1.5 and Tuning.LENS_BLIND_CD == 6.0, "plan numbers")
	var mp := pc.caster.mp
	pc._lens.apply({"hits": []}, 0.1)
	eq(pc.caster.mp, mp, "costs no MP")
	var back := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(pc.progress))))
	check(back.owns_tool(ToolItem.SUNLENS) and back.owns_tool(ToolItem.STARHOOK), "round trip keeps both tools")
	pc.queue_free()
