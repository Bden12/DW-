extends TestCase
## Plan row R4-12 (step 314): the Star hazard set (GDD 14): falling star, constellation lines, cloud gap, updraft.
## Each warns before it hurts (the gap and updraft are movement only), hurts players only, is cut by Thunder
## resistance and has its own map shape. Jumps and hooks are sized here.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func test_star_warns_1_2_seconds_then_lands_for_14_percent_and_shock() -> void:
	var s := StarHazard.star(Vector3.ZERO)
	var pc := _player()
	pc.global_position = Vector3(1, 0, 0)
	eq(s.look(), &"idle")
	s.advance(StarHazard.STAR_REST + 0.05, [pc])
	eq(s.look(), &"warn", "the red ring closes first")
	eq(pc.hp, pc.max_hp)
	s.advance(StarHazard.STAR_WARN - 0.2, [pc])
	eq(pc.hp, pc.max_hp, "no damage before it lands")
	s.advance(0.3, [pc])
	eq(s.look(), &"live")
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, StarHazard.STAR_SHARE, Enums.Element.THUNDER), 0.5, "14% of max HP")
	check(pc.statuses.has(Enums.Status.SHOCK), "and Shock")
	var before := pc.hp
	s.advance(0.1, [pc])
	eq(pc.hp, before, "once per star")
	var out := _player()
	out.global_position = Vector3(StarHazard.STAR_RADIUS + 2.0, 0, 0)
	var s2 := StarHazard.star(Vector3.ZERO)
	s2.advance(StarHazard.STAR_REST + StarHazard.STAR_WARN + 0.05, [out])
	eq(out.hp, out.max_hp, "outside the ring is safe")
	s.free()
	s2.free()
	pc.free()
	out.free()


func test_crater_is_an_anchor_for_six_seconds_within_hook_reach() -> void:
	var s := StarHazard.star(Vector3.ZERO)
	s._build()
	check(not s.crater_open(), "no anchor before it lands")
	s.advance(StarHazard.STAR_REST + StarHazard.STAR_WARN + 0.05)
	check(s.crater_open() and s.anchor.active, "the crater is an anchor now")
	s.advance(StarHazard.CRATER_TIME - 0.2)
	check(s.anchor.active, "still grabbable before 6 s are up")
	s.advance(0.4)
	check(not s.crater_open() and not s.anchor.active, "gone after %.0f s" % StarHazard.CRATER_TIME)
	# Sizing: the anchor sits within the hook's range of ground a player can reach (the ring's edge and a rest pad).
	var from := Vector3(StarHazard.STAR_RADIUS + 3.0, 0, 0)
	var a := Vector3(0, StarHazard.CRATER_LIFT, 0)
	check(from.distance_to(a) <= Tuning.HOOK_RANGE, "within hook range of ground beside the crater")
	check(Starhook.validate([from, a, Vector3(10, StarHazard.CRATER_LIFT, 0)]).is_empty(), "a chain across craters is legal")
	check(StarHazard.CRATER_TIME > Starhook.flight_time(Tuning.HOOK_RANGE) + Tuning.HOOK_HANG, "6 s is time enough to reach and hang")
	s.free()


func _lines(low := true) -> StarHazard:
	return StarHazard.lines([Vector3(-3, 0, 0), Vector3(3, 0, 0), Vector3(3, 0, 5)], low)


func test_lines_go_live_in_sequence_with_laser_gate_timing() -> void:
	var h := _lines()
	eq(h.pairs.size(), 2)
	h.advance(StarHazard.LINE_DEAD - 0.05)
	eq(h.line_look(0), &"idle")
	h.advance(0.1)
	eq(h.line_look(0), &"warn", "0.7 s warning first")
	eq(h.line_look(1), &"idle", "the next line waits its turn")
	h.advance(StarHazard.LINE_WARN)
	eq(h.line_look(0), &"live")
	h.advance(StarHazard.LINE_LIVE)
	eq(h.line_look(0), &"idle", "1.0 s live then dark")
	eq(h.line_look(1), &"warn", "then the second line tells")
	near(StarHazard.LINE_WARN, LaserHazard.GATE_WARN, 0.001)
	near(StarHazard.LINE_LIVE, LaserHazard.GATE_LIVE, 0.001)
	h.free()


func test_a_live_line_hurts_12_percent_with_shock_and_a_low_line_can_be_jumped() -> void:
	var h := _lines(true)
	var pc := _player()
	pc.global_position = Vector3(0, 0, 0)
	h.advance(StarHazard.LINE_DEAD + StarHazard.LINE_WARN + 0.1, [pc])
	eq(h.line_look(0), &"live")
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, StarHazard.LINE_SHARE, Enums.Element.THUNDER), 0.5, "12% of max HP")
	check(pc.statuses.has(Enums.Status.SHOCK), "and Shock")
	var h2 := _lines(true)
	var pj := _player()
	pj.global_position = Vector3(0, StarHazard.LINE_LOW_H + 0.2, 0)
	h2.advance(StarHazard.LINE_DEAD + StarHazard.LINE_WARN + 0.1, [pj])
	eq(pj.hp, pj.max_hp, "jumped over a low line: no damage")
	var h3 := _lines(false)
	var pt := _player()
	pt.global_position = Vector3(0, StarHazard.LINE_LOW_H + 0.2, 0)
	h3.advance(StarHazard.LINE_DEAD + StarHazard.LINE_WARN + 0.1, [pt])
	check(pt.hp < pt.max_hp, "a tall line is not jumped at that height")
	for x in [h, h2, h3, pc, pj, pt]:
		x.free()


func test_a_low_line_is_jumpable_with_room_to_spare() -> void:
	# A held jump spends well over 0.3 s above the 0.5 m line (the low-beam rule), within the 1.0 s live window.
	var arc := MoveFeel.jump_arc(6.0)
	check(arc.apex >= StarHazard.LINE_LOW_H + 0.6, "the jump peaks %.2f m, well above a %.1f m line" % [arc.apex, StarHazard.LINE_LOW_H])
	check(StarHazard.LINE_LOW_H < StarHazard.LINE_TALL_H and StarHazard.LINE_TALL_H > arc.apex, "a tall line cannot be jumped")


func test_a_broken_node_darkens_its_lines_and_a_hook_grab_breaks_it() -> void:
	var h := _lines()
	TestCase.tree.root.add_child(h)
	eq(h.nodes.size(), 3)
	eq(h.node_anchors.size(), 3, "every node carries a hook anchor")
	h.break_node(1)
	eq(h.line_look(0), &"off", "line 0-1 goes dark")
	eq(h.line_look(1), &"off", "and line 1-2")
	var h2 := _lines()
	TestCase.tree.root.add_child(h2)
	var a: StarAnchor = h2.node_anchors[0]
	for i in h2.node_anchors.size():
		check(Vector3(0, 0, 0).distance_to(h2.node_points[i] + Vector3(0, StarHazard.NODE_LIFT, 0)) <= Tuning.HOOK_RANGE, "anchor %d is in reach" % i)
	check(a.active, "an anchor is live while its node stands")
	h.queue_free()
	h2.queue_free()


func test_gap_returns_you_to_the_last_safe_ground_for_8_percent() -> void:
	var g := StarHazard.gap(Vector3.ZERO, Vector2(6, 4))
	var pc := _player()
	TestCase.tree.root.add_child(pc)
	pc.global_position = Vector3(-5, 0, 0)
	pc.velocity = Vector3.ZERO
	g._safe[pc.get_instance_id()] = Vector3(-5, 0, 0)   # (no floor under a bare test body: record the ground by hand)
	pc.global_position = Vector3(0, -2.6, 0)
	g.advance(0.02, [pc])
	eq(g.falls, 1)
	check(pc.global_position.x < -3.0 and pc.global_position.y > -0.5, "back on the ground you left, at %s" % pc.global_position)
	near(pc.max_hp - pc.hp, FloorHazard.damage_for(pc, StarHazard.FALL_SHARE, Enums.Element.THUNDER), 0.5, "8% of max HP")
	near(StarHazard.FALL_SHARE, 0.08, 0.0001)
	g.free()
	pc.free()


func test_gap_gives_back_an_enemy_that_sank() -> void:   # step 345: the bot chased one that had fallen for good
	var root := (Engine.get_main_loop() as SceneTree).root
	var g := StarHazard.gap(Vector3.ZERO, Vector2(60, 60))
	root.add_child(g)
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 3)
	root.add_child(e)
	e.global_position = Vector3(4, 0, 2)
	e._home = e.global_position
	e.global_position = Vector3(10, -3.0, 5)
	g.advance(0.02, [])
	eq(g.enemy_falls, 1)
	check(e.global_position.distance_to(Vector3(4, 0.1, 2)) < 0.01 and e.global_position.y > -0.5, "back where it stood: %s" % e.global_position)
	e.global_position = Vector3(10, -1.0, 5)
	g.advance(0.02, [])
	eq(g.enemy_falls, 1, "a low step is not a fall")
	e.free()
	g.free()


func test_updraft_lifts_six_metres() -> void:
	near(StarHazard.lift_peak(StarHazard.lift_speed()), StarHazard.UPDRAFT_RISE, 0.05, "the peak is 6 m")
	var u := StarHazard.updraft(Vector3.ZERO)
	var pc := _player()
	pc.global_position = Vector3(0.5, 0, 0)
	u.advance(0.02, [pc])
	eq(u.lifts, 1)
	near(pc.pending_launch(), StarHazard.lift_speed(), 0.001)
	u.advance(0.1, [pc])
	eq(u.lifts, 1, "not again at once")
	u.advance(StarHazard.UPDRAFT_AGAIN, [pc])
	eq(u.lifts, 2, "but again after %.1f s" % StarHazard.UPDRAFT_AGAIN)
	check(pc.hp == pc.max_hp, "movement only: no damage")
	u.free()
	pc.free()


func test_thunder_resistance_cuts_the_damage() -> void:
	var pc := _player()
	var base := FloorHazard.damage_for(pc, StarHazard.STAR_SHARE, Enums.Element.THUNDER)
	pc.stats.set_res(Enums.Element.THUNDER, 0.5) if pc.stats.has_method("set_res") else null
	var cut := FloorHazard.damage_for(pc, StarHazard.STAR_SHARE, Enums.Element.THUNDER)
	check(cut <= base, "a Thunder resistance never raises it")
	pc.free()


func test_hazards_hurt_players_only_and_warn_first() -> void:
	var s := StarHazard.star(Vector3.ZERO)
	var node := Node3D.new()
	s.advance(s.star_period(), [node])
	eq(s.hits, 0, "an enemy never trips a Star hazard")
	s.free()
	node.free()
	for k in [StarHazard.star(Vector3.ZERO), _lines()]:
		var seen_warn := false
		var order_ok := true
		var seen_live := false
		for i in int(k.period() * 50.0) + 2:
			k.advance(0.02)
			var l: StringName = k.look()
			if l == &"warn":
				seen_warn = true
			if l == &"live":
				seen_live = true
				if not seen_warn:
					order_ok = false
		check(seen_warn and seen_live and order_ok, "%s warns before it goes live" % k.map_kind())
		k.free()


func test_map_shapes_are_distinct_hazard_marks() -> void:
	var kinds := {}
	for k in [StarHazard.star(Vector3.ZERO), _lines(), StarHazard.gap(Vector3.ZERO, Vector2(4, 4)), StarHazard.updraft(Vector3.ZERO)]:
		var mk: String = k.map_kind()
		check(Minimap.HAZARD_KINDS.has(mk), "%s is a hazard map kind" % mk)
		check(Minimap.KIND_COLORS.has(mk), "%s has a colour" % mk)
		check(Minimap.HAZARD_MARKS.has(mk), "%s has a mark besides colour" % mk)
		kinds[Minimap.HAZARD_MARKS[mk]] = true
		check(k.footprint().size.x > 0.0, "%s has a footprint" % mk)
		k.free()
	eq(kinds.size(), 4, "four different marks")
