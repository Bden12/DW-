extends TestCase
## Step 333 (PLAN-region4 row R4-21): the Orrery Citadel's map, wings, puzzles, hook sizing and the arena contract R4-22 reads.


func _citadel(m: Enums.Mode = Enums.Mode.NORMAL) -> OrreryCitadel:
	var d := OrreryCitadel.new()
	d.mode = m
	TestCase.tree.root.add_child(d)
	return d


func _reach(d: OrreryCitadel, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dv
			if seen.has(n) or not d.layout.is_floor(n.x, n.y) or d.is_blocked(n):
				continue
			seen[n] = true
			todo.append(n)
	return seen


func test_layout_rooms_and_markers() -> void:
	var l := OrreryCitadel.make_layout(Enums.Mode.NORMAL)
	check(l.rooms_are_rectangles(), "rooms are rectangles")
	for ch in OrreryCitadel.ROOM_CHARS:
		check(not l.find(String(ch)).is_empty(), "room %s is on the map" % ch)
	eq(l.find("E").size(), 1, "one entrance")
	eq(l.find("t").size(), 1, "one thornglass")
	eq(l.find("g").size(), 1, "one sun gate")
	eq(l.find("k").size(), 1, "one board gate")
	eq(l.find("d").size(), 1, "one orrery door")
	eq(l.find("f").size(), 20, "the sun chasm is five by four cells")
	eq(l.find("V").size(), 4, "the veil chasm is four cells")
	eq(l.find("b").size(), 2, "the fading span is two cells")
	eq(l.find("e").size(), 5, "five event spots")
	var e: Vector2i = l.find("e")[0]
	for dr in [-1, 0, 1]:
		for dc in [-1, 0, 1]:
			check(l.is_floor(e.x + dc, e.y + dr), "the event spot sits in a 3x3 alcove")
	eq(OrreryCitadel.SECRETS.size(), 3, "three secret walls (GDD: 2-4)")
	var s: Vector2i = l.room_size("O") / 5
	eq(s, Vector2i(13, 13), "the arena is a 13 x 13 cell square")


func test_the_arena_contract() -> void:
	var d := _citadel()
	var half: float = d.layout.room_size("O").x * 0.5
	check(OrreryCitadel.ARENA_RADIUS <= half, "the arena disc fits its room")
	check(OrreryCitadel.ISLE_EDGE < OrreryCitadel.ARENA_RADIUS, "the isles' band lies inside the disc")
	var outer: float = OrreryCitadel.RING_RADII[2] + OrreryCitadel.RING_WIDTH * 0.5
	check(OrreryCitadel.DAIS_RADIUS < OrreryCitadel.RING_RADII[0] - OrreryCitadel.RING_WIDTH * 0.5, "the dais is inside the first ring")
	check(outer < OrreryCitadel.ISLE_EDGE, "the rings end before the isles' edge")
	for k in 2:
		check(OrreryCitadel.RING_RADII[k] + OrreryCitadel.RING_WIDTH * 0.5 < OrreryCitadel.RING_RADII[k + 1] - OrreryCitadel.RING_WIDTH * 0.5,
			"ring %d and %d do not touch" % [k, k + 1])
	check(d.arena_center().is_equal_approx(d.layout.room_center("O")), "arena_center is the room's middle")
	check(d.in_boss_arena(d.arena_center()) and not d.in_boss_arena(d.layout.room_center("D")), "in_boss_arena is the room O")
	check(d.sovereign_room != null and d.sovereign_room.position.is_equal_approx(d.arena_center()) and d.rooms.has(d.sovereign_room),
		"the Sovereign's ambush room is the arena (step 339: one boss, no padding adds)")
	d.queue_free()
	d.free()


func test_builds_every_piece() -> void:
	var d := _citadel()
	check(d.thorn != null and d.gate_g != null and d.dial != null and d.eye != null, "the sun wing's puzzle stands")
	check(d.board != null and d.board_gate != null and d.orrery_door != null, "the board, its gate and the orrery door stand")
	check(d.shrine != null and d.shrine2 != null and d.shrine3 != null, "three shrines")
	check(d.waystone != null and d.waystone.stone_id == OrreryCitadel.ORREY_STONE, "the waystone stands at the orrery's door")
	eq(d.rooms.size(), 6, "six ambush rooms (sun hall, moon hall, star hall, board room, crown hall, the Sovereign's arena)")
	eq(d.secret_walls.size(), 3, "three secret walls")
	check(d.suns.size() >= 6 and d.moons.size() >= 7 and d.stars.size() >= 12, "all three sets are placed (%d/%d/%d)" % [d.suns.size(), d.moons.size(), d.stars.size()])
	eq(d.veil_anchors.size(), 3, "three veil anchors")
	check(d.veil_anchors[1].hidden_until_lens, "the middle one shows only to the Sunlens")
	eq(d.anchors.size(), 3, "three sun-chasm anchors")
	check(d.layout.at(30, 61) == "V" and d.gap_marks.contains("V") and d.gap_marks.contains("b"), "chasm and span carry no floor")
	d.queue_free()
	d.free()


func test_the_crown_hall_combines_all_three_sets() -> void:
	var d := _citadel()
	var c: Vector3 = d.layout.room_center("D")
	var rect := d.layout.room_rect("D")
	var count := func(arr: Array) -> int:
		var n := 0
		for h in arr:
			if rect.has_point(d.layout.cell_of(h.position)):
				n += 1
		return n
	check(count.call(d.suns) >= 2 and count.call(d.moons) >= 3 and count.call(d.stars) >= 3, "sun, moon and star hazards share the crown hall")
	check(not d.crown_glare.active and not d.crown_beam.active, "its sun hazards sleep until the doors slam")
	check(c != Vector3.ZERO, "the room has a centre")
	d.queue_free()
	d.free()


func test_hook_sizing() -> void:
	var d := _citadel()
	var sun: Array = []
	for a in d.anchors:
		sun.append(a.position)
	check(Starhook.validate(sun).is_empty(), "the sun chasm's chain is hookable: %s" % [Starhook.validate(sun)])
	var veil: Array = []
	for a in d.veil_anchors:
		veil.append(a.position)
	check(Starhook.validate(veil).is_empty(), "the veil chasm's chain is hookable: %s" % [Starhook.validate(veil)])
	d.queue_free()
	d.free()


func test_the_route_needs_both_tools() -> void:
	var d := _citadel()
	var start: Vector2i = d.layout.find("E")[0]
	var seen := _reach(d, start)
	check(seen.has(d.layout.find("A")[0]), "the sun hall is reachable on foot")
	check(not seen.has(d.layout.find("t")[0]) and not seen.has(d.layout.find("H")[0]), "the sun gate shuts the thornglass and what is past it")
	d.dial.sun_hit(10.0)
	d.gate_g.open_now()
	seen = _reach(d, start)
	check(seen.has(d.layout.find("t")[0]) == false, "the thornglass stays: only the Sunlens burns it")
	d.thorn.sun_hit(Tuning.LENS_BURN_TIME + 0.1)
	seen = _reach(d, start)
	check(seen.has(d.layout.find("H")[0]), "the south bank opens")
	check(not seen.has(d.layout.find("N")[0]), "the north bank is across the chasm: only the hook crosses")
	check(not seen.has(d.layout.find("D")[0]), "the crown hall is far beyond")
	d.queue_free()
	d.free()


func test_the_door_waits_for_the_crown_hall_and_the_stone_sets_the_arrival() -> void:
	var d := _citadel()
	var cell: Vector2i = d.layout.find("d")[0]
	check(d.is_blocked(cell), "the orrery door is shut")
	d.crown_hall.cleared.emit(d.crown_hall)
	check(not d.is_blocked(cell), "the crown hall's fall opens it")
	d.queue_free()
	var e := _citadel()
	var normal := e.arrival_point()
	check(e.is_blocked(e.layout.find("d")[0]), "a plain arrival is at the entrance")
	e.stone_attuned = func() -> bool: return true
	var at := e.arrival_point()
	check(at.distance_to(normal) > 100.0 and e.layout.room_rect("U").has_point(e.layout.cell_of(at)), "an attuned stone puts you in the shrine room")
	check(not e.is_blocked(e.layout.find("d")[0]), "with the orrery door open")
	e.queue_free()
	d.free()
	e.free()


func test_hard_grows_the_halls() -> void:
	var n := _citadel(Enums.Mode.NORMAL)
	var h := _citadel(Enums.Mode.HARD)
	var count := func(d: OrreryCitadel) -> int:
		var total := 0
		for r in d.rooms:
			for w in r.waves:
				for ent in w:
					total += int(ent.get("count", 1))
		return total
	check(count.call(h) > count.call(n), "Hard has more enemies than Normal")
	n.queue_free()
	h.queue_free()
	n.free()
	h.free()
