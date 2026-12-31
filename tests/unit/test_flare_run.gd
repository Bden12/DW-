extends TestCase
## Step 672 (playtest 6 row R): the Dawn Sanctum's flare run. The line can be run clean at two speeds in every mode, the light
## obeys the glare's rule, pillars fall after use, a mirror holds the light, and losing, retrying and the chest work.

const DT := 1.0 / 60.0


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _run(m: Enums.Mode = Enums.Mode.NORMAL) -> FlareRun:
	var r := FlareRun.new()
	r.mode = m
	TestCase.tree.root.add_child(r)
	r.set_physics_process(false)
	return r


## Walks `pc` by the run's own guide until it ends. `from`: seconds to dawdle on the plate first.
func _walk(r: FlareRun, pc: PlayerController, speed: float, dawdle: float = 0.0) -> void:
	pc.position = FlareRun.PLATE_AT
	r.start(pc)
	var t := 0.0
	while r.state == FlareRun.State.RUNNING and t < 60.0:
		if t >= dawdle:
			pc.position = pc.position.move_toward(r.guide(pc.position, speed), speed * DT)
		r.advance(DT, [pc])
		t += DT


func test_the_line_runs_clean_at_two_speeds_in_every_mode() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
		for speed in [FlareRun.RUN_SPEED, 5.1]:
			var r := _run(m)
			var pc := _player()
			_walk(r, pc, speed)
			check(r.finishes == 1 and r.last_clean, "mode %d at %.1f m/s: finished %d, burns %d, %.1f s" % [m, speed, r.finishes, r.burns, r.elapsed])
			if speed == FlareRun.RUN_SPEED:
				check(r.last_grade == 3, "mode %d: a clean line is Gold (%.1f s)" % [m, r.elapsed])
			pc.free()
			r.free()


func test_a_runner_who_never_stops_finds_every_gap_just_burst() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.NIGHTMARE]:
		var r := _run(m)
		var pc := _player()
		pc.position = FlareRun.PLATE_AT
		r.start(pc)
		var pts := FlareRun.line()
		var i := 1
		while i < pts.size() and r.state == FlareRun.State.RUNNING:
			pc.position = pc.position.move_toward(pts[i], FlareRun.RUN_SPEED * DT)
			if pc.position.distance_to(pts[i]) < 0.05:
				i += 1
			r.advance(DT, [pc])
		check(r.finishes == 1 and r.last_clean, "mode %d: the beat is a green wave (%d burns)" % [m, r.burns])
		pc.free()
		r.free()


func test_the_light_catches_a_dawdler_heats_first_and_never_kills() -> void:
	var r := _run()
	var pc := _player()
	var full := pc.max_hp
	pc.position = FlareRun.PLATE_AT + Vector3(0, 0, 0)
	r.start(pc)
	var burned_at := -1.0
	var t := 0.0
	var said := []
	r.said.connect(func(s): said.append(s))
	while r.state == FlareRun.State.RUNNING and t < 30.0:
		r.advance(DT, [pc])
		t += DT
		if burned_at < 0.0 and r.burns > 0:
			burned_at = t
	var reaches := FlareRun.PLATE_AT.x / FlareRun.FRONT_SPEED
	near(burned_at, reaches + SunHazard.GLARE_HEAT, 0.1, "1.5 s in the light before the first burn")
	eq(r.losses, 1, "three burns and the run is lost")
	near(t, burned_at + 2.0 * SunHazard.GLARE_STACK, 0.1, "one burn a second")
	check(pc.position.distance_to(FlareRun.BACK_AT) < 0.2, "set down beside the plate")
	check(pc.hp > full * 0.6, "it costs little (%.0f of %.0f)" % [pc.hp, full])
	check(r.chest.sealed, "the chest stays shut")
	check(said.size() == 1, "a line says so")
	# And again at once: step back on the plate.
	pc.position = FlareRun.PLATE_AT
	for i in 40:
		r.advance(DT, [pc])
	check(r.state == FlareRun.State.RUNNING and r.burns == 0, "standing on the plate starts a fresh try")
	pc.free()
	r.free()


func test_caught_by_the_light_you_can_hop_the_shades_clean() -> void:
	for speed in [FlareRun.RUN_SPEED, 5.1]:
		var r := _run()
		var pc := _player()
		var sh := FlareRun.shade_rect(0)
		pc.position = Vector3(sh.end.x - 0.4, 0, 1.2)
		r.start(pc)
		while r.front < sh.end.x + 1.0:   # the light goes over
			r.advance(DT, [pc])
		eq(r.burns, 0, "shade is safe")
		for f in r.flares:   # the light alone: the flares are the other tests'
			f.set_active(false)
		var next := FlareRun.shade_rect(1)
		var edge: float = FlareRun.SIDES[1] * (FlareRun.GAP_Z - FlareRun.GAP_HALF + 0.7)
		var most := 0.0
		for goal in [Vector3(FlareRun.WALLS_X[1], 0, edge), Vector3(next.position.x + 0.3, 0, 1.4)]:
			while pc.position.distance_to(goal) > 0.05:
				pc.position = pc.position.move_toward(goal, speed * DT)
				r.advance(DT, [pc])
				most = maxf(most, r.dawn.heat_of(pc))
		check(r.burns == 0 and most < SunHazard.GLARE_HEAT, "shade to shade at %.1f m/s inside the heat (%.2f s)" % [speed, most])
		pc.free()
		r.free()


func test_a_pillar_falls_after_use_and_stands_again_next_time() -> void:
	var r := _run()
	var pc := _player()
	var c := FlareRun.shade_rect(0).get_center()
	pc.position = Vector3(c.x, 0, c.y)
	r.start(pc)
	while r.front < FlareRun.WALLS_X[0] + FlareRun.SHADE_DX.x - 0.1:
		r.advance(DT, [pc])
	eq(r.pillars_up(), 5, "before the light comes it costs nothing to stand there")
	for i in int(FlareRun.PILLAR_STANDS * 60) - 10:
		r.advance(DT, [pc])
	eq(r.pillars_up(), 5, "it holds its two seconds")
	for i in 20:
		r.advance(DT, [pc])
	eq(r.pillars_up(), 4, "then it falls")
	eq(r.dawn.shades.size(), 4, "and its shade with it")
	eq((r.pillars[0].body as StaticBody3D).collision_layer, 0, "nothing left to bump into")
	r.cancel()
	r.start(pc)
	check(r.pillars_up() == 5 and r.dawn.shades.size() == 5, "every pillar stands for a new try")
	pc.free()
	r.free()


func test_a_mirror_holds_the_light_once_a_run() -> void:
	var r := _run()
	var pc := _player()
	var m := r.mirrors[0]
	m.interact(pc)
	check(not m.spent and m.presses == 0, "it does nothing before the run")
	pc.position = FlareRun.PLATE_AT
	r.start(pc)
	r.advance(0.5, [pc])
	var was := r.front
	m.interact(pc)
	m.interact(pc)
	eq(m.presses, 1, "one turn a run")
	for i in int(FlareRun.MIRROR_HOLD * 60) - 2:
		r.advance(DT, [pc])
	near(r.front, was, 0.001, "the front stands still")
	for i in 30:
		r.advance(DT, [pc])
	check(r.front > was + 1.0, "then it comes on")
	pc.free()
	r.free()


func test_the_chest_pays_for_a_clean_run_and_a_retry_improves_it() -> void:
	var r := _run()
	var pc := _player()
	r.chest.interact(pc)
	check(not r.chest.opened, "sealed until a finish")
	pc.position = FlareRun.PLATE_AT
	r.start(pc)
	r.burns = 1
	pc.position = Vector3(FlareRun.FINISH_X + 0.2, 0, 0)
	r.elapsed = FlareRun.SILVER + 5.0
	r.advance(DT, [pc])
	check(r.finishes == 1 and not r.last_clean and r.last_grade == 1, "a burned, slow finish is Bronze")
	eq(r.chest.loot_table, "chest", "the plain chest")
	eq(r.take_pay(), FlareRun.PAY[1])
	_walk(r, pc, FlareRun.RUN_SPEED)
	check(r.last_clean and r.chest.loot_table == "hidden_chest", "a clean retry makes it the rich one")
	eq(r.take_pay(), FlareRun.PAY[3] - FlareRun.PAY[1], "a better grade pays the difference")
	eq(r.take_pay(), 0, "once")
	pc.position = FlareRun.PLATE_AT
	r.start(pc)
	r.burns = 1
	pc.position = Vector3(FlareRun.FINISH_X + 0.2, 0, 0)
	r.advance(DT, [pc])
	eq(r.chest.loot_table, "hidden_chest", "a worse run never spoils it")
	pc.free()
	r.free()


func test_walking_out_stops_it_and_the_record_is_kept_like_a_laser_runs() -> void:
	var r := _run()
	var pc := _player()
	pc.position = FlareRun.PLATE_AT
	r.start(pc)
	check(r.timer_text() != "", "the HUD shows it")
	pc.position = Vector3(-3, 0, 0)
	r.advance(DT, [pc])
	check(r.state == FlareRun.State.READY and not r.dawn.active and r.timer_text() == "", "out of the door: it stops")
	var prog := PlayerProgress.new()
	check(LaserRun.record(prog, FlareRun.ID, 3, 13.0).record, "the time is kept")
	near(float(prog.laser_run_best[String(FlareRun.ID)]), 13.0, 0.001)
	pc.free()
	r.free()


func test_no_flare_reaches_a_shade_and_every_wall_leaves_one_cell_open() -> void:
	var r := _run()
	for f in r.flares:
		for i in FlareRun.WALLS_X.size():
			var s := FlareRun.shade_rect(i)
			var q := Vector2(clampf(f.position.x, s.position.x, s.end.x), clampf(f.position.z, s.position.y, s.end.y))
			check(q.distance_to(Vector2(f.position.x, f.position.z)) > SunHazard.FLARE_RADIUS + 0.2, "flare at %s, shade %d" % [f.position, i])
		for m in r.mirrors:
			check(f in r.gap_flares or f.position.distance_to(m.position) > SunHazard.FLARE_RADIUS, "no corner flare on a mirror")
	r.free()
	var d := DawnSanctum.new()
	TestCase.tree.root.add_child(d)
	var rect := d.layout.room_rect("m")
	eq(rect.size, Vector2i(14, 3), "the hall on the map")
	near(d.layout.room_size("m").x, FlareRun.LENGTH, 0.01)
	var shut := 0
	for c in rect.size.x:
		for k in rect.size.y:
			if d.is_blocked(rect.position + Vector2i(c, k)):
				shut += 1
	eq(shut, 10, "five walls, two cells each")
	check(not d.layout.path(d.layout.cell_of(d.flare_run.position + FlareRun.CHEST_AT), rect.position + Vector2i(0, 1), d.is_blocked).is_empty(), "and a way back")
	check(d.flare_run.chest in d.chests and d.flare_run.flares[0] in d.suns, "its chest and hazards are the sanctum's")
	d.free()
