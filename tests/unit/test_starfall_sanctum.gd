extends TestCase
## Step 324 (PLAN-region4 row R4-19): the Starfall Sanctum's map, hazards, hook sizing, thornglass, board and arena.


func _sanctum(m: Enums.Mode = Enums.Mode.NORMAL) -> StarfallSanctum:
	var d := StarfallSanctum.new()
	d.mode = m
	TestCase.tree.root.add_child(d)
	return d


func _reach(d: StarfallSanctum, from: Vector2i, hooked := false) -> Dictionary:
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
	var l := StarfallSanctum.make_layout(Enums.Mode.NORMAL)
	check(l.rooms_are_rectangles(), "rooms are rectangles")
	for ch in StarfallSanctum.ROOM_CHARS:
		check(not l.find(String(ch)).is_empty(), "room %s is on the map" % ch)
	eq(l.find("E").size(), 1, "one entrance")
	eq(l.find("t").size(), 1, "one thornglass")
	eq(l.find("b").size(), 1, "one board gate")
	eq(l.find("g").size(), 18, "three cloud gaps of 2 x 3 cells")
	eq(l.find("e").size(), 4, "four event spots")
	for dr in [-1, 0, 1]:
		for dc in [-1, 0, 1]:
			var c: Vector2i = l.find("e")[0]
			check(l.is_floor(c.x + dc, c.y + dr), "the event spot sits in a 3x3 alcove")
	eq(l.find("Y").size() + l.find("Z").size(), 2, "two secret walls")
	eq(l.find("Q").size() + l.find("U").size(), 18, "two 3x3 shrines")
	eq(StarfallSanctum.SECRETS.size(), 2, "two secrets")


func test_builds_every_piece() -> void:
	var d := _sanctum()
	check(d.thorn != null and d.board != null and d.board_gate != null, "thornglass, board and gate stand")
	eq(d.arena_nodes.size(), 6, "six star nodes in the arena")
	eq(d.gaps.size(), 3, "three cloud gaps")
	eq(d.crater_stars.size(), 3, "three crater stars")
	eq(d.rooms.size(), 4, "four ambush rooms (hall, hex room, board room, the Astrarch's arena)")
	eq(d.secret_walls.size(), 2, "two secret walls")
	check(d.shrine != null and d.shrine2 != null, "two shrines")
	check(d.stars.size() >= 12, "the Star set is placed (got %d)" % d.stars.size())
	check(d.gap_marks == "g" and d.layout.at(30, 17) == "g", "the gaps carry no floor")
	d.queue_free()
	d.free()


func test_the_route_needs_the_sunlens_and_the_hook() -> void:
	var d := _sanctum()
	var start: Vector2i = d.layout.find("E")[0]
	var seen := _reach(d, start)
	check(seen.has(d.layout.find("B")[0]), "the hex room is reachable on foot")
	check(not seen.has(d.layout.find("g")[0]) and not seen.has(Vector2i(ISLET(1), 17)), "the first islet is not")
	var thorn_cell: Vector2i = d.layout.find("t")[0]
	check(d.is_blocked(thorn_cell), "the thornglass blocks the corridor")
	check(not seen.has(Vector2i(26, 17)), "nothing past the thornglass is reachable before the Sunlens")
	d.thorn.sun_hit(Tuning.LENS_BURN_TIME + 0.1)
	check(d.thorn.is_burned and not d.is_blocked(thorn_cell), "the Sunlens burns it open")
	seen = _reach(d, start)
	check(seen.has(Vector2i(26, 17)) and seen.has(Vector2i(28, 17)), "the first islet's near end opens")
	check(not seen.has(Vector2i(31, 17)), "the other islets are across a gap: only hooks cross")
	check(not seen.has(d.layout.find("K")[0]), "the board room is beyond the gaps")
	d.queue_free()
	d.free()


func ISLET(k: int) -> int:
	return StarfallSanctum.ISLET_COLS[k].x


func test_hook_sizing_between_craters() -> void:
	var d := _sanctum()
	for k in 3:
		var st: StarHazard = d.crater_stars[k]
		var from: Vector3 = d.islet_edge(k)
		var anchor_at := st.position + Vector3(0, StarHazard.CRATER_LIFT, 0)
		var dist := from.distance_to(anchor_at)
		check(dist <= Tuning.HOOK_RANGE - 0.5, "hook %d reaches its crater with room to spare (%.1f m of %.1f)" % [k, dist, Tuning.HOOK_RANGE])
		check(dist > 8.0, "hook %d really crosses the gap (%.1f m)" % [k, dist])
		# The star lands on the islet's near cell, far from where you stand before the hook.
		check(Vector2(from.x - st.position.x, from.z - st.position.z).length() > StarHazard.STAR_RADIUS + 5.0,
			"the standing spot is clear of the impact")
	# An open crater lasts 6 s of a 9.7 s cycle; the three stars are staggered so a crater is open somewhere always.
	var per: float = d.crater_stars[0].period()
	near(per, 9.7, 0.01, "the star cycle")
	var always := true
	var t := 0.0
	while t < per * 2.0:
		var open := 0
		for st in d.crater_stars:
			if st.crater_open():
				open += 1
		if open == 0:
			always = false
		for st in d.crater_stars:
			st.advance(0.1, [])
		t += 0.1
	check(always, "some crater is open at every moment of the cycle")
	# No chain over HOOK_CHAIN_MAX without a platform: each hook ends on an islet.
	check(StarfallSanctum.ISLET_COLS.size() - 1 <= Tuning.HOOK_CHAIN_MAX, "no long chain")
	d.queue_free()
	d.free()


func test_only_craters_are_anchors_in_the_corridor() -> void:
	var d := _sanctum()
	var lo: float = d.layout.center(StarfallSanctum.ISLET_COLS[0].x, 17).x - 3.0
	var hi: float = d.layout.center(StarfallSanctum.ISLET_COLS[3].y, 17).x + 3.0
	var inside := 0
	for a in d.get_tree().get_nodes_in_group(StarAnchor.GROUP):
		if a.global_position.x > lo and a.global_position.x < hi and absf(a.global_position.z - d.layout.center(30, 17).z) < 9.0:
			inside += 1
			var is_crater := false
			for st in d.crater_stars:
				if st.anchor == a:
					is_crater = true
			check(is_crater, "an anchor in the crater corridor is a crater's")
	eq(inside, 3, "exactly the three craters")
	d.queue_free()
	d.free()


func test_board_follows_the_murals_order() -> void:
	var d := _sanctum()
	var b: ConstellationBoard = d.board
	check(not b.is_solved and not d.board_gate.is_open, "unsolved at the start")
	check(b.mural_text().contains("3  >  1  >  4  >  2  >  5"), "the mural shows the order (%s)" % b.mural_text())
	b.hook(0)
	eq(b.wrong, 1, "a wrong first node is forgiven (and resets)")
	eq(b.progress, 0, "...and starts over")
	for i in StarfallSanctum.BOARD_ORDER:
		b.hook(i)
	check(b.is_solved and d.board_gate.is_open, "the right order solves it and opens the gate")
	check(not d.is_blocked(d.layout.find("b")[0]), "the gate cell is open")
	# A saved solved board comes back silently.
	var d2 := _sanctum()
	d2.puzzle_store.merge(d.puzzle_store)
	d2.board.apply_solved()
	check(d2.board.is_solved and d2.board_gate.is_open, "a solved board is restored")
	d.queue_free()
	d2.queue_free()
	d.free()
	d2.free()


func test_arena_is_empty_with_six_nodes() -> void:
	var d := _sanctum()
	var c: Vector3 = d.layout.room_center("M")
	var pts := StarfallSanctum.arena_node_points(c)
	eq(pts.size(), 6, "six nodes")
	for p in pts:
		near(Vector2(p.x - c.x, p.z - c.z).length(), StarfallSanctum.ARENA_RADIUS, 0.01, "on the ring")
		check(d.layout.room_rect("M").has_point(d.layout.cell_of(p)), "inside the arena")
	check(d.astrarch_room != null and d.astrarch_room.room_id == &"boss", "the arena is the Astrarch's boss room (R4-20)")
	check(d.arena_lines.size() == StarfallSanctum.ARENA_PAIRS.size(), "a glyph line per pair")
	check(d.in_boss_arena(c) and not d.in_boss_arena(d.layout.room_center("A")), "the arena test")
	d.queue_free()
	d.free()


func test_route_waypoints_are_floor_and_hooks_have_anchors() -> void:
	var d := _sanctum()
	var hooks := 0
	for wp in d.route():
		check(wp.has("at"), "a waypoint has a spot")
		if wp.get("action", "") == "hook":
			hooks += 1
			check(wp.anchor != null, "a hook waypoint carries its anchor")
		elif not d.layout.is_floor(d.layout.cell_of(wp.at).x, d.layout.cell_of(wp.at).y):
			check(false, "waypoint %s is on rock" % str(wp.at))
	eq(hooks, 8, "three crater hooks and five board hooks")
	d.queue_free()
	d.free()


func test_hard_mode_still_builds() -> void:
	var d := _sanctum(Enums.Mode.HARD)
	check(d.rooms.size() == 4, "same rooms on Hard")
	d.queue_free()
	d.free()


func test_dressing_keeps_objectives_clear() -> void:
	var d := _sanctum()
	var keep := d._keep_clear()
	check(keep.size() > 15, "keep-clear points are gathered (%d)" % keep.size())
	for p in d.dressing.prop_points:
		for k in [d.shrine.position, d.shrine2.position, d.thorn.position]:
			check(Vector2(p.x - k.x, p.z - k.z).length() > 1.0, "a prop hides nothing")
	d.queue_free()
	d.free()
