extends TestCase
## Step 300 (PLAN-region3 row R3-23): the Grounds' three laser runs.


func test_the_map_marks_three_starts_on_open_ground() -> void:
	var l := AetherworksField.make_layout()
	var rs := l.find("r")
	eq(rs.size(), GroundsRuns.IDS.size(), "one start cell per run")
	rs.sort_custom(func(a, b): return a.x < b.x)
	eq(rs, [Vector2i(6, 39), Vector2i(25, 9), Vector2i(40, 27)], "Gardens, Range, Yard, west to east")
	for c in rs:
		check(not AetherworksField.MAP[c.y][c.x] in "#fW", "the start cell is open ground")


func test_every_run_keeps_the_pace_rule_on_every_mode() -> void:
	for m in Enums.Mode.size():
		for i in GroundsRuns.IDS.size():
			var r := GroundsRuns.make_run(i, m)
			eq(r.pace_issues(), [], "%s keeps ahead of the wall on mode %d" % [r.title, m])
			check(r.pace_lead() > 1.0, "%s: the wall is %.1f m behind at the console" % [r.title, r.pace_lead()])
			r.free()


func test_runs_are_ids_with_grades_and_each_has_its_twist() -> void:
	var r0 := GroundsRuns.make_run(0)
	check(r0.floors.any(func(f): return f.kind == FloorHazard.Kind.COOLANT), "Gardens: coolant")
	var r1 := GroundsRuns.make_run(1)
	check(r1.lasers.any(func(l): return l.kind == LaserHazard.Kind.TRIPWIRE), "Range: a tripwire inside the run")
	var r2 := GroundsRuns.make_run(2)
	eq(r2.floors.filter(func(f): return f.kind == FloorHazard.Kind.CONVEYOR).size(), 3, "Yard: three belts")
	check(r2.obstacles.any(func(o): return o.kind == &"conveyor" and o.with), "one with you")
	check(r2.obstacles.any(func(o): return o.kind == &"conveyor" and not o.with), "one against you")
	check(r2.floors.any(func(f): return f.kind == FloorHazard.Kind.SHOCK), "and shock grating")
	for r in [r0, r1, r2]:
		check(r.grade_times()[2] < r.grade_times()[1] and r.grade_times()[1] < r.grade_times()[0], "%s: Gold < Silver < Bronze" % r.title)
		r.free()


func test_the_range_tripwire_speeds_the_wall_without_an_alarm_pip() -> void:
	var r := GroundsRuns.make_run(1)
	var w: LaserHazard
	for l in r.lasers:
		if l.kind == LaserHazard.Kind.TRIPWIRE:
			w = l
	r.start()
	var before := r.wall_speed()
	w.tripped.emit(null)
	check(r.wall_speed() > before * 1.15, "the wall runs faster after a trip (%.2f -> %.2f)" % [before, r.wall_speed()])
	r.free()


## Step 647: LaserHazard and FloorHazard work in world axes and the runs are turned, so until then the north and south
## runs' gates lay along a side wall and their belts pushed sideways. Every mode's run, placed with its turn:
func test_every_beam_crosses_and_every_belt_flows_along_its_turned_corridor() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for i in GroundsRuns.IDS.size():
		var r := GroundsRuns.make_run(i, Enums.Mode.NIGHTMARE)
		tree.root.add_child(r)
		r.start()
		for l in r.lasers:
			if l.kind == LaserHazard.Kind.GATE or l.kind == LaserHazard.Kind.TRIPWIRE:
				var b: Dictionary = l.pose_at(0.0).beams[0]
				var a := r.to_local(Vector3(b.a.x, 0, b.a.y))
				var c := r.to_local(Vector3(b.b.x, 0, b.b.y))
				near(a.x, c.x, 0.01, "%s: a gate at x %.1f lies across" % [r.title, a.x])
				check(minf(a.z, c.z) >= -r.width * 0.5 - 0.01 and maxf(a.z, c.z) <= r.width * 0.5 + 0.01,
					"%s: and inside the walls (z %.1f to %.1f)" % [r.title, a.z, c.z])
				near((l.global_transform.basis.x - Vector3.RIGHT).length(), 0.0, 0.001, "%s: drawn where it hits" % r.title)
			elif l.is_sweep():
				var across: float = l.size.x if absf(r.global_transform.basis.x.x) > 0.5 else l.size.y
				var along: float = l.size.y if absf(r.global_transform.basis.x.x) > 0.5 else l.size.x
				check(across > 0.0 and along > 0.0, "a sweep has a footprint")
		for f in r.floors:
			if f.kind == FloorHazard.Kind.CONVEYOR:
				var d := Vector2.from_angle(f.heading)
				var flow := r.global_transform.basis.inverse() * Vector3(d.x, 0, d.y)
				check(absf(flow.x) > 0.99, "%s: a belt flows along the corridor (%s)" % [r.title, flow])
			var on := r.to_global(Vector3(f.position.x, 0, f.position.z))
			check(f.covers(on), "%s: a floor hazard covers its own spot" % r.title)
			if f.kind == FloorHazard.Kind.CONVEYOR:
				var span: float = maxf(f.size.x, f.size.y)
				check(f.covers(r.to_global(Vector3(f.position.x + span * 0.45, 0, r.width * 0.45))),
					"%s: the belt's rectangle lies along the corridor" % r.title)
		r.free()


func test_the_long_runs_have_new_ids_and_one_more_idea_each() -> void:
	for id in GroundsRuns.IDS:
		check(String(id).ends_with("_2"), "%s: a 34 m record does not stand against it" % id)
	check(GroundsRuns.LENGTH >= 60.0, "about twice as long")
	var g := GroundsRuns.make_run(0)
	var vents := g.floors.filter(func(f): return f.kind == FloorHazard.Kind.COOLANT and absf(f.position.z) > 0.5)
	eq(vents.size(), 2, "Gardens: two half-width vents to weave between")
	check(vents[0].position.z * vents[1].position.z < 0.0, "one each side")
	var rn := GroundsRuns.make_run(1)
	check(rn.lasers.any(func(l): return l.kind == LaserHazard.Kind.SCAN and l.low), "Range: a sliding low bar")
	var y := GroundsRuns.make_run(2)
	var halves := y.lasers.filter(func(l): return l.kind == LaserHazard.Kind.GATE and l.length < GroundsRuns.WIDTH * 0.75)
	eq(halves.size(), 2, "Yard: two half gates")
	for r in [g, rn, y]:
		r.free()


func test_a_harder_modes_sweep_does_not_stack_across_re_runs() -> void:
	var r := GroundsRuns.make_run(0, Enums.Mode.NIGHTMARE)
	var n := r.lasers.size()
	for k in 3:
		r.lit = true
		r.start()
		r.kill_switch()
	r.reset()
	eq(r.lasers.size(), n, "one sweep at most, gone when the run resets")
	r.free()


## Step 647: the runs were placed at `height_at` (the rock under the floor, -1.3), so their lasers, vents, plate and
## console stood underground ("the props aren't generated").
func test_the_runs_stand_on_the_floor_and_block_above_a_jump() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var f := AetherworksField.new()
	tree.root.add_child(f)
	eq(f.runs.runs.size(), 3, "three runs")
	for r in f.runs.runs:
		near(r.global_position.y, 0.0, 0.01, "%s stands on the walkable floor" % r.title)
		for side in [-1.0, 1.0]:
			check(r.wall_height(side) <= LaserRun.WALL_VIS, "%s: drawn low enough to see over" % r.title)
	# Nothing solid of the field's stands inside a corridor (the base field's ruin columns did, one per `r` cell).
	for n in f.get_children():
		if n is StaticBody3D:
			for r in f.runs.runs:
				var l: Vector3 = r.to_local(n.global_position)
				check(not (l.x > 0.0 and l.x < r.length and absf(l.z) < r.width * 0.5 - 0.3),
					"%s: a solid stands inside at %s" % [r.title, l])
	var across: LaserRun = f.runs.runs[1]
	eq(across.wall_height(1.0), LaserRun.WALL_LOW, "the Range's near wall is a low one")
	f.free()
