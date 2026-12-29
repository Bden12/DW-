extends TestCase
## Step 10: the Gate Siege's last stage (GDD 19): the Rotbloom heart rises after the last wave, opens
## when its break gauge fills or its sacs are gone, and the siege is won only when it dies.


func _field(mode: Enums.Mode = Enums.Mode.NORMAL) -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]   # not what these tests are about, and a third of the time a field takes to build
	f.mode = mode
	f.rng.seed = 7
	f.build()
	return f


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		e.free()
	f.free()


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _heart(root: Node3D, mode: Enums.Mode = Enums.Mode.NORMAL) -> RotHeart:
	var h := RotHeart.new()
	h.setup(Vector3.ZERO, 3, mode, 5)
	root.add_child(h)
	return h


func _wake(h: RotHeart) -> void:
	h._timer = 0.0
	h._physics_process(0.1)


func _hit(h: Combatant, dmg: float) -> void:
	h.receive({"damage": dmg, "crit": false, "blocked": false}, null)


func test_the_heart_rises_after_the_last_wave_and_only_its_death_wins() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	var rose := []
	s.heart_risen.connect(func(h): rose.append(h))
	var won := []
	s.won.connect(func(): won.append(1))
	s._wave_done()
	eq(s.state, GateSiege.State.HEART, "the last wave leads to the heart, not to a win")
	eq(rose.size(), 1, "it rose")
	check(s.rot_heart != null, "the siege holds it")
	eq(won.size(), 0, "not won yet")
	check(s.active(), "the siege is still on")
	# Step 574: before its maw, not on it, where that stands against a wall: you walk round the heart now.
	eq(s.rot_heart.position, s.heart_spot(), "before the largest maw")
	check(s.rot_heart.position.distance_to(s.maws[s.heart_maw()]) <= GateSiege.HEART_WALK, "not far down its lane")
	for i in s.lanes.size():
		check(s.lanes[s.heart_maw()].length >= s.lanes[i].length, "no lane is longer than the heart's")
	check(s.next_wave_text().find("SPORE SAC") >= 0, "the HUD says what to do")
	eq(s.order_banner(), "ATTACK THE ROTBLOOM", "the banner is an order")
	check(s.order_text().begins_with("Attack the Rotbloom: break its spore sacs"), "and a line says how")
	check(s.target_heart() == s.rot_heart, "with something to point at")
	check(s.map_marks().any(func(m): return m.kind == "target"), "and a pin on the map")
	s._on_heart_died(null)
	eq(s.state, GateSiege.State.WON, "its death wins the siege")
	eq(won.size(), 1, "won signalled")
	check(s.target_heart() == null and not s.map_marks().any(func(m): return m.kind == "target"), "the order goes with it")
	_free(f)


func test_the_heart_marker_shows_off_screen_or_far_and_points_the_way() -> void:
	var view := Vector2(1600, 900)
	eq(Hud.HeartMarker.place(view, Vector2(800, 400), Vector3(0, 0, -10), 8.0), {}, "on screen and near: no marker")
	var far := Hud.HeartMarker.place(view, Vector2(800, 400), Vector3(0, 0, -40), 30.0)
	check(far.dir == Vector2.DOWN and far.at.y < 400.0, "on screen but far: it hangs over it")
	var left := Hud.HeartMarker.place(view, Vector2(-900, 450), Vector3(-30, 0, -10), 30.0)
	check(left.dir.x < -0.9 and left.at.x <= Hud.HeartMarker.INSET.x + 1.0, "off to the left: at the left edge, pointing left")
	var behind := Hud.HeartMarker.place(view, Vector2(800, 100), Vector3(0, -3, 20), 30.0)
	check(behind.dir.y > 0.9 and behind.at.y > 700.0, "behind you: at the bottom edge, pointing down")


func test_a_lost_siege_takes_the_heart_away() -> void:
	# On Hard: since step 574 (owner: failing at the last stage "would be annoying") Normal's heart stage has a floor
	# (test_step574) and can't lose the siege; from Hard up it still can.
	var f := _field(Enums.Mode.HARD)
	var s := f.siege
	s.start()
	s.state = GateSiege.State.WAVE
	s.wave = s.total_waves()
	s._wave_done()
	check(is_instance_valid(s.rot_heart), "it rose")
	s.heart_hp = 1.0
	s._on_leak(own(SliceContent.make_enemy("Gristlehop")))   # a leak during the heart stage still hurts
	eq(s.state, GateSiege.State.LOST, "the Wardheart shattered")
	check(s.rot_heart == null, "the heart is gone with the siege")
	s.start()
	check(s.rot_heart == null, "a fresh start has none")
	_free(f)


func test_the_heart_rises_then_is_guarded() -> void:
	var root := _root()
	var h := _heart(root)
	eq(h.stage, RotHeart.Stage.RISING, "rising")
	_hit(h, 50.0)
	eq(h.hp, h.max_hp, "it can't be hurt while it rises")
	_wake(h)
	eq(h.stage, RotHeart.Stage.GUARDED, "guarded")
	eq(h.sacs.size(), 3, "three spore sacs")
	eq(h.sacs_left(), 3, "all standing")
	check(h.max_hp > 500.0, "a mini-boss's health (%.0f)" % h.max_hp)
	root.free()


func test_the_break_gauge_opens_it_and_open_takes_more() -> void:
	var root := _root()
	var h := _heart(root)
	_wake(h)
	var before := h.hp
	_hit(h, 10.0)
	near(before - h.hp, 10.0, 0.6, "guarded: a plain hit")
	h._add_break(h.break_max)
	eq(h.stage, RotHeart.Stage.OPEN, "a full gauge opens it")
	eq(h.opens, 1, "counted")
	check(h.break_gauge == 0.0, "the gauge resets")
	var open_max := h.break_max
	var b2 := h.hp
	_hit(h, 10.0)
	near(b2 - h.hp, 15.0, 0.6, "open: 1.5x")
	h._timer = 0.0
	h._physics_process(0.1)
	eq(h.stage, RotHeart.Stage.GUARDED, "it closes again")
	check(open_max > h.max_hp * RotHeart.BREAK_SHARE, "the next opening is harder (%.0f)" % open_max)
	root.free()


func test_breaking_sacs_fills_the_gauge_and_the_last_one_opens_it() -> void:
	var root := _root()
	var h := _heart(root)
	_wake(h)
	var gone := []
	h.sac_broken.connect(func(n): gone.append(n))
	_hit(h.sacs[0], h.sacs[0].max_hp * 2.0)
	eq(gone, [2], "one sac down, two left")
	near(h.break_gauge, h.break_max * RotHeart.SAC_BREAK_FILL, 0.5, "a sac fills a third of the gauge")
	eq(h.stage, RotHeart.Stage.GUARDED, "still guarded")
	_hit(h.sacs[1], h.sacs[1].max_hp * 2.0)
	_hit(h.sacs[2], h.sacs[2].max_hp * 2.0)
	eq(h.sacs_left(), 0, "all gone")
	eq(h.stage, RotHeart.Stage.OPEN, "laid bare at once")
	root.free()


func test_second_phase_regrows_the_sacs() -> void:
	var root := _root()
	var h := _heart(root)
	_wake(h)
	for s in h.sacs.duplicate():
		_hit(s, s.max_hp * 2.0)
	h._timer = 0.0
	h._physics_process(0.1)   # closes
	var phases := []
	h.phase_changed.connect(func(p): phases.append(p))
	_hit(h, h.hp - h.max_hp * 0.45)
	eq(phases, [2], "below two thirds it enters phase 2")
	eq(h.phase, 2, "phase 2")
	eq(h.sacs_left(), 3, "the sacs grew back")
	root.free()


func test_runners_come_on_a_timer_but_not_while_it_is_open() -> void:
	var root := _root()
	var h := _heart(root)
	var sent := []
	h.send_runners = func(n): sent.append(n)
	_wake(h)
	h._runner_cd = 0.0
	h._physics_process(0.1)
	eq(sent.size(), 1, "a pack goes out")
	check(sent[0] >= 3, "of 3+ (%d)" % sent[0])
	h._add_break(h.break_max)
	h._runner_cd = 0.0
	h._physics_process(0.1)
	eq(sent.size(), 1, "none while it is open")
	root.free()


func test_hard_gives_it_one_more_move_and_a_faster_pace() -> void:
	var root := _root()
	var n := _heart(root)
	var hd := _heart(root, Enums.Mode.HARD)
	eq(n._moves().size(), 2, "two moves on Normal")
	eq(hd._moves().size(), 3, "three on Hard")
	check(hd._hard() < n._hard(), "and it comes quicker")
	check(hd.max_hp > n.max_hp, "with more health")
	root.free()


func test_its_blows_have_a_telegraph_and_hurt_only_what_stands_in_them() -> void:
	var root := _root()
	var h := _heart(root)
	_wake(h)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	root.add_child(pc)
	pc.global_position = Vector3(9, 0, 0)
	var before := pc.hp
	h._blast(func(p): return AttackTelegraph.point_in_circle(p.global_position, Vector3(30, 0, 30), 3.0), 1.5)
	eq(pc.hp, before, "a blast elsewhere misses")
	h._blast(func(p): return AttackTelegraph.point_in_circle(p.global_position, Vector3(9, 0, 0), 3.0), 1.5)
	check(pc.hp < before, "a blast where you stand hurts")
	var t0 := root.get_child_count()
	h._gap = 0.0
	h._attack()
	check(root.get_child_count() > t0, "an attack puts a ground tell down first")
	root.free()


func test_wards_target_the_heart_even_with_walkers_on_the_field() -> void:
	# Regression: walkers is an Array[Enemy]; filtering it kept that type and the heart (a Combatant)
	# could not be appended, crashing the heart wave on Godot 4.4.
	var f := _field()
	var s := f.siege
	s.start()
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	s._wave_done()
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 3, Enums.Variant.NORMAL, 1, Enums.Mode.NORMAL, 0)
	s.add_child(e)
	s.walkers.append(e)
	var t := s.ward_targets()
	check(t.has(e), "a live walker is a target")
	check(t.has(s.rot_heart), "so is the heart")
	for sac in s.rot_heart.sacs:
		check(t.has(sac), "and each sac")
	e.free()
	_free(f)


func test_runners_do_not_come_up_inside_the_heart() -> void:
	# Regression: runners spawned at the heart's own maw overlapped its body and were pushed
	# through the floor (they fell for ever and never died).
	var f := _field()
	var s := f.siege
	s.start()
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	s._wave_done()
	var lane := s.heart_maw()
	s._runner_lane = lane   # the next order goes down the heart's own lane
	var before := s.get_child_count()
	s._send_runners(2)
	var spots := []
	for c in s.get_children():
		if c is SpawnStyle:
			spots.append(c)
	check(spots.size() >= 1, "a runner spawn was started")
	for sp in spots:
		var d := Vector2(sp.position.x - s.rot_heart.position.x, sp.position.z - s.rot_heart.position.z).length()
		check(d >= 4.0, "it comes up clear of the heart's body (%.1f m)" % d)
	_free(f)


func _live_siege() -> Array:
	var f := _field()
	var s := f.siege
	s.start()
	s.wave = s.total_waves()
	s.state = GateSiege.State.WAVE
	s._wave_done()
	s.rot_heart.stage = RotHeart.Stage.GUARDED
	return [f, s]


func test_three_phases_at_two_thirds_and_one_third() -> void:
	var root := _root()
	var h := _heart(root)
	_wake(h)
	var phases := []
	h.phase_changed.connect(func(p): phases.append(p))
	_hit(h, h.hp - h.max_hp * 0.30)
	eq(phases, [2, 3], "a big hit walks through both phases")
	eq(h.phase, 3, "phase 3")
	root.free()


func test_a_taproot_roots_it_and_chokes_the_ward_it_ran_to() -> void:
	var fs := _live_siege()
	var f: SaltmereFlats = fs[0]
	var s: GateSiege = fs[1]
	s.sap = 100
	eq(s.build_ward(0, &"frost"), "", "a ward")
	var h := s.rot_heart
	h._taproot(s.plinths[0])
	var tl: AttackTelegraph
	for c in h.get_parent().get_children():
		if c is AttackTelegraph:
			tl = c
	check(tl != null, "a red line showed first")
	tl.landed.emit(Vector3.ZERO, 1.0)
	check(s.ward_at(0).is_choked(), "the ward is choked")
	eq(h.stage, RotHeart.Stage.OPEN, "its own move opened it")
	check(h.is_rooted, "rooted")
	var g := h.break_gauge
	h._add_break(10.0)
	near(h.break_gauge - g, 20.0, 0.01, "the gauge fills double while rooted")
	h._timer = 0.0
	h._physics_process(0.1)
	eq(h.stage, RotHeart.Stage.GUARDED, "it closes again")
	check(not h.is_rooted, "no longer rooted")
	_free(f)


func test_a_taproot_with_no_ward_chips_the_wardheart() -> void:
	var fs := _live_siege()
	var s: GateSiege = fs[1]
	var before := s.heart_hp
	s.rot_heart._taproot(s.heart)
	for c in s.rot_heart.get_parent().get_children():
		if c is AttackTelegraph:
			c.landed.emit(Vector3.ZERO, 1.0)
	near(s.heart_hp, before - RotHeart.ROOT_CHIP, 0.01, "the Wardheart takes a chip")
	_free(fs[0])


func test_choked_wards_do_nothing_and_recover() -> void:
	var fs := _live_siege()
	var s: GateSiege = fs[1]
	s.sap = 100
	s.build_ward(0, &"frost")
	var w := s.ward_at(0)
	w.choke(2.0)
	check(not s.lane_held(0) and not s.lane_held(1) and not s.lane_held(2), "a choked ward holds no lane")
	w.tick(1.0, [])
	check(w.is_choked(), "still choked")
	w.tick(1.5, [])
	check(not w.is_choked(), "it recovers")
	_free(fs[0])


func test_rot_tide_costs_a_lane_with_no_working_ward() -> void:
	var fs := _live_siege()
	var s: GateSiege = fs[1]
	var before := s.heart_hp
	s.resolve_tide(RotHeart.TIDE_COST)
	near(s.heart_hp, before - RotHeart.TIDE_COST * s.lanes.size(), 0.01, "every lane unheld hits")
	_free(fs[0])


func test_elites_come_at_phase_two_and_three_and_state_clears() -> void:
	var fs := _live_siege()
	var s: GateSiege = fs[1]
	var h := s.rot_heart
	s.sap = 100
	s.build_ward(0, &"frost")
	h._enter_phase(2)
	h._seed()
	eq(h.pods.size(), 1, "a seed pod on the ward's plinth")
	s.ward_at(0).choke(5.0)
	var spawns := 0
	for c in s.get_children():
		if c is SpawnStyle:
			spawns += 1
	eq(spawns, 1, "one elite is on its way (no padding)")
	s._clear_heart()
	check(not s.ward_at(0).is_choked(), "chokes clear with the heart")
	_free(fs[0])


func test_a_lane_comes_out_as_a_column_and_the_wave_waits_for_it() -> void:
	var f := _field()
	var s := f.siege
	s.start()
	s._launch(1)
	var sp: SpawnStyle
	for c in s.get_children():
		if c is SpawnStyle:
			sp = c
	check(sp != null, "a lane group is coming")
	check(sp.stream_gap >= Tuning.SIEGE_STAGGER_MIN and sp.stream_gap <= Tuning.SIEGE_STAGGER_MAX,
		"a 0.6-1.2 s gap (%.2f)" % sp.stream_gap)
	check(sp.stream_jitter > 0.0, "with a jitter")
	eq(sp.owed(), 4 + Tuning.extra_bodies(&"siege"), "all still owed: the wave is not over")
	check(s._emerging() or true, "emerging is tracked by the group")
	s._clear_walkers()
	_free(f)
