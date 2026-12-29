extends TestCase
## Step 567: Saltmere's jump course, the Broken Aqueduct (GDD 09).


func _field() -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.forced_waysides = [""]
	f.build()
	return f


func test_course_passes_the_kit_and_shape_rules() -> void:
	var c := SaltmereCourses.aqueduct()
	eq(c.validate(), [] as Array[String], "validates")
	eq(c.shape_issues(), [] as Array[String], "has a good shape")
	var logs := 0
	for p in c.platforms:
		check(p.kind in [JumpPlatform.Kind.STATIC, JumpPlatform.Kind.SINKING, JumpPlatform.Kind.LOG], "only the first kinds taught")
		logs += 1 if p.kind == JumpPlatform.Kind.LOG else 0
	eq(logs, 1, "one log")
	for k in c.links.size():
		check(c.measure(k).gap <= 2.9, "link %d is an easy gap (%.1f m)" % [k, c.measure(k).gap])
	check(SaltmereCourses.TOP > MoveFeel.apex_of(Tuning.JUMP_SPEED) + 1.0, "the span can't be climbed from the bank")
	c.free()


func test_course_sits_on_its_river_cells_off_the_track() -> void:
	var l := SaltmereFlats.make_layout()
	var s := SaltmereCourses.SITE
	var total := 0
	for r in range(s.rows[0], s.rows[1] + 1):
		for c in range(s.cols[0], s.cols[1] + 1):
			eq(l.at(c, r), "k", "river cell %d,%d" % [c, r])
			total += 1
	eq(l.find("k").size(), total, "no stray k cells")
	eq(Vector2((s.cols[1] - s.cols[0] + 1) * 5.0, (s.rows[1] - s.rows[0] + 1) * 5.0), SaltmereCourses.SIZE)


func test_field_places_it_and_keeps_the_way_open() -> void:
	var f := _field()
	check(f.course != null, "built")
	var o := f.course.position
	var clear := Rect2(o.x, o.z - 14.0, 32.0, 25.0)
	for ch in ["p", "e", "g", "$", "w", "N", "z", "a", "M", "P", "S"]:
		for cell in f.layout.find(ch):
			var at := f.layout.center_v(cell)
			check(not clear.has_point(Vector2(at.x, at.z)), "%s at %s is clear of the course" % [ch, cell])
	for cell in f.layout.find("k"):
		check(not f.walkable(cell.x, cell.y), "the river is not a way over")
	var chest: Chest = null
	for c in f.chests:
		if c.position.distance_to(o + SaltmereCourses.CHEST) < 0.1:
			chest = c
	check(chest != null, "a chest on the span")
	var path := f.nav_path(f.arrival_point(), f.layout.center_v(f.layout.find("E")[0]))
	check(path.size() > 100, "C to E is still a walk (%d cells)" % path.size())
	var bridge := false
	for p in path:
		var k := f.layout.cell_of(p)
		check(f.layout.at(k.x, k.y) != "k", "never through the course")
		bridge = bridge or k == Vector2i(39, 17)
	check(bridge, "by the bridge")
	check(f.wayside_keep_out.size() >= 1, "on the waysides' keep-out list")
	var jumps := f.route().filter(func(w): return w.get("action", "") == "jump")
	eq(jumps.size(), f.course.links.size(), "the bot's route crosses it")
	f.free()


func test_the_water_wakes_pier_by_pier() -> void:
	var c := SaltmereCourses.aqueduct()
	var w: SaltmereCourses.Waterway = c.get_children().filter(func(n): return n is SaltmereCourses.Waterway)[0]
	TestCase.tree.root.add_child(c)
	c.safe[1] = 0
	w._physics_process(0.016)
	check(w.woken.has(0) and not w.woken.has(w.goal), "only where you have stood")
	c.safe[1] = w.goal
	w._physics_process(0.016)
	check(w.woken.has(w.goal), "the spring at the end")
	c.free()
