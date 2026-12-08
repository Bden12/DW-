extends TestCase
## Step 11: the labyrinth Drowned Spire (TileLayout text map, gates and levers, shortcut,
## second shrine, navigation).


func _tiny() -> TileLayout:
	# A 2×2 room "R" with a corridor bending north-east out of its north door.
	return TileLayout.new([
		"#####",
		"#..##",
		"#.###",
		"#RR##",
		"#RR##",
		"##E##",
	], 2, 0.0, "R")


func test_layout_geometry() -> void:
	var l := _tiny()
	eq(l.center(2, 5), Vector3.ZERO, "origin column on x = 0, last row on bottom_z")
	eq(l.center(2, 4), Vector3(0, 0, -5), "north is -Z")
	eq(l.cell_of(Vector3(2.4, 0, -7.4)), Vector2i(2, 4))
	check(not l.is_floor(-1, 0) and not l.is_floor(9, 9), "outside the map is rock")
	eq(l.room_rect("R"), Rect2i(1, 3, 2, 2))
	eq(l.room_center("R"), Vector3(-2.5, 0, -7.5))
	eq(l.room_size("R"), Vector2(10, 10))
	check(l.rooms_are_rectangles(), "R is a rectangle")
	var doors := l.room_doors("R")
	eq(doors.get("n", []), [-2.5], "north door over column 1")
	eq(doors.get("s", []), [2.5], "south door onto the entrance")
	check(not doors.has("e") and not doors.has("w"), "no side doors")
	# Floors: the room's two rows, and corridor runs (the 2-wide bend counts as one run).
	eq(l.floor_runs(true).size(), 2)
	eq(l.floor_runs(false).size(), 3)


func test_walls_and_entrance() -> void:
	var l := _tiny()
	var walls := l.wall_runs(2.5, 1.0)
	# The entrance's south edge stays open onto the camp.
	var e := l.center(2, 5)
	for w in walls:
		var c: Vector3 = w[0]
		var s: Vector3 = w[1]
		check(not (absf(c.x - e.x) < 0.1 and c.z > e.z), "no wall south of the entrance")
		check(s.y == 2.5 and (is_equal_approx(s.x, 1.0) or is_equal_approx(s.z, 1.0)), "1 m thick, full height")
	# Merged: the west side (room and corridor above it) is one long wall, not 5 m pieces.
	check(walls.any(func(w): return w[1].z >= 10.0 and w[0].x < -5.0), "merged west wall")
	check(l.pillars(2.5, 1.0).size() > 0, "outside corners get pillars")


func test_paths() -> void:
	var l := _tiny()
	var p := l.path(Vector2i(2, 5), Vector2i(2, 1))
	eq(p.back(), Vector2i(2, 1), "ends on the goal")
	eq(p.size(), 6, "through the room and round the bend")
	var shut := l.path(Vector2i(2, 5), Vector2i(2, 1), func(c): return c == Vector2i(1, 2))
	eq(shut.size(), 0, "a shut cell cuts the only way")
	eq(l.nearest_floor(Vector3(-7.4, 0, -10)), Vector2i(1, 3), "a point in the wall snaps to floor")
	var f := _tiny()
	f.fill("R")
	check(not f.is_floor(1, 3), "fill turns a room into rock")


func test_spire_map_is_sound() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var l := DrownedSpire.make_layout(m)
		check(l.rooms_are_rectangles(), "every room is a rectangle")
		eq(l.room_center("L"), DrownedSpire.BOSS_CENTER, "BOSS_CENTER matches the map")
		eq(l.room_size("L"), DrownedSpire.BOSS_SIZE)
		eq(l.find("E").size(), 1, "one entrance")
		eq(l.center_v(l.find("E")[0]).x, 0.0, "entrance lines up with the camp gate")
		for ch in ["K", "G", "Z", "1", "2", "3"]:
			eq(l.find(ch).size(), 1, "one %s" % ch)
		# Every floor cell can be reached from the entrance (no sealed-off pockets).
		var start: Vector2i = l.find("E")[0]
		var reach := 0
		var floor := 0
		for r in l.height:
			for c in l.width:
				if l.is_floor(c, r):
					floor += 1
					if Vector2i(c, r) == start or not l.path(start, Vector2i(c, r)).is_empty():
						reach += 1
		eq(reach, floor, "all %d floor cells reachable (%s)" % [floor, Enums.MODE_NAMES[m]])
		var size := l.bounds().size
		check(size.x >= 150.0 and size.y >= 190.0, "about 155 × 195 m")
	var hard := DrownedSpire.make_layout(Enums.Mode.HARD)
	eq(hard.room_center("H"), DrownedSpire.HIDDEN_CENTER, "HIDDEN_CENTER matches the map")
	check(not DrownedSpire.make_layout(Enums.Mode.NORMAL).is_floor(4, 28), "no cracked wall on Normal")


func test_gates_levers_and_route() -> void:
	var d := DrownedSpire.new()
	d._build()
	check(d.floodgate != null and d.shortcut_gate != null and d.key_door != null, "two gates and the key door")
	var entrance := d.layout.center_v(d.layout.find("E")[0])
	var hub := d.layout.room_center("r")
	var boss := d.layout.room_center("L")
	eq(d.nav_path(entrance, hub).size(), 0, "the floodgate bars the hub")
	check(not d.nav_path(entrance, d.layout.room_center("o")).is_empty(), "the lever room is open")
	d.floodgate_lever.interact(null)
	check(d.floodgate.is_open and d.floodgate_lever.is_pulled, "the lever raises the floodgate")
	var to_hub := d.nav_path(entrance, hub)
	check(to_hub.size() > 10, "the hub is a long walk in (%d steps)" % to_hub.size())
	eq(to_hub.back(), hub)
	eq(d.nav_path(hub, boss).size(), 0, "the key door bars the way north")
	check(not d.nav_path(hub, d.layout.room_center("S")).is_empty(), "the Sluiceguard is reachable")
	d.key_door.open()
	var long_way := d.nav_path(hub, boss).size()
	check(long_way > 15, "the long way round to the boss (%d steps)" % long_way)
	# The shortcut: from Ambush C back to the hub, once its lever is pulled.
	var c := d.layout.room_center("C")
	var round_trip := d.nav_path(c, hub).size()
	d.shortcut_lever.interact(null)
	check(d.shortcut_gate.is_open, "the shortcut lever raises its gate")
	check(d.nav_path(c, hub).size() < round_trip, "the shortcut is shorter")
	# The route visits every room on the map and ends at the boss.
	var route := d.route()
	eq(route.back().action, "boss")
	for key in ["chests", "lever", "shrine", "door", "shortcut", "shrine2"]:
		check(route.any(func(w): return w.get("action", "") == key), "route has a %s stop" % key)
	d.free()


func test_second_shrine_checkpoint() -> void:
	var d := DrownedSpire.new()
	d._build()
	d.run.start()
	eq(d.checkpoint_position(), d.shrine.position + Vector3(-2.5, 0.1, 0), "hub shrine by default")
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	d.shrine2.interact(pc)
	eq(d.run.checkpoint, &"shrine2")
	check(d.checkpoint_position().distance_to(d.shrine2.position) < 3.0, "knock-outs now return to the second shrine")
	check(d.shrine2.position.z < d.layout.room_center("C").z, "the second shrine is past Ambush C")
	pc.free()
	d.free()
