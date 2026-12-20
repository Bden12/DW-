extends TestCase
## Step 300 (PLAN-region3 row R3-23): the Grounds' three laser runs.


func test_the_map_marks_three_starts_on_open_ground() -> void:
	var l := AetherworksField.make_layout()
	var rs := l.find("r")
	eq(rs.size(), GroundsRuns.IDS.size(), "one start cell per run")
	rs.sort_custom(func(a, b): return a.x < b.x)
	eq(rs, [Vector2i(6, 33), Vector2i(31, 9), Vector2i(40, 33)], "Gardens, Range, Yard, west to east")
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
	check(r0.obstacles.any(func(o): return o.kind == &"coolant"), "Gardens: coolant")
	var r1 := GroundsRuns.make_run(1)
	check(r1.lasers.any(func(l): return l.kind == LaserHazard.Kind.TRIPWIRE), "Range: a tripwire inside the run")
	var r2 := GroundsRuns.make_run(2)
	eq(r2.floors.filter(func(f): return f.kind == FloorHazard.Kind.CONVEYOR).size(), 2, "Yard: two conveyors")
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
