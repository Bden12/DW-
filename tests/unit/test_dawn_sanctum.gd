extends TestCase
## Step 322 (PLAN-region4 row R4-15): the Dawn Sanctum's map, hazards taught alone then combined, its two mirror-and-dial
## puzzles, the Starhook chasm, the empty court and the lens exit puzzle.


func _dawn(m: Enums.Mode = Enums.Mode.NORMAL) -> DawnSanctum:
	var d := DawnSanctum.new()
	d.mode = m
	TestCase.tree.root.add_child(d)
	return d


func _reach(d: DawnSanctum, from: Vector2i, cross_chasm: bool = false) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dv
			if seen.has(n) or not d.layout.is_floor(n.x, n.y):
				continue
			if d.is_blocked(n) and not (cross_chasm and d.layout.at(n.x, n.y) == "f"):
				continue
			seen[n] = true
			todo.append(n)
	return seen


func _has_room(d: DawnSanctum, seen: Dictionary, ch: String) -> bool:
	return seen.has(d.layout.room_rect(ch).position)


func test_layout_parses_with_rectangle_rooms_secrets_and_an_event_alcove() -> void:
	var l := DawnSanctum.make_layout(Enums.Mode.NORMAL)
	check(l.rooms_are_rectangles(), "rooms are rectangles")
	for ch in DawnSanctum.ROOM_CHARS:
		check(not l.find(String(ch)).is_empty(), "room %s is on the map" % ch)
	eq(l.find("E").size(), 1, "one entrance")
	eq(l.find("f").size(), 20, "the chasm is 5 x 4")
	eq(l.find("e").size(), 1, "one dungeon event spot")
	for c in l.find("e"):
		for dr in [-1, 0, 1]:
			for dc in [-1, 0, 1]:
				check(l.is_floor(c.x + dc, c.y + dr) and not l.at(c.x + dc, c.y + dr) in DawnSanctum.ROOM_CHARS,
					"the event spot sits in a 3x3 alcove")
	eq(DawnSanctum.SECRETS.size(), 2, "two secret walls")
	for mark in DawnSanctum.SECRETS:
		eq(l.find(mark).size(), 1, "one passage %s" % mark)
		check(DawnSanctum.SECRETS[mark] in DawnSanctum.ROOM_CHARS, "secret %s hides a room" % mark)
	var walk := 0
	for r in DawnSanctum.MAP.size():
		for c in String(DawnSanctum.MAP[0]).length():
			if l.is_floor(c, r):
				walk += 1
	check(walk >= 300 and walk <= 420, "about 350 open cells (%d)" % walk)


func test_the_route_opens_in_order_and_the_chasm_needs_the_hook() -> void:
	var d := _dawn()
	var start: Vector2i = d.layout.find("E")[0]
	var seen := _reach(d, start)
	for ch in "AqBCn":
		check(_has_room(d, seen, ch) or ch == "n", "room %s is open from the start" % ch)
	for ch in "HNMLP":
		check(not _has_room(d, seen, ch), "room %s is shut at first" % ch)
	check(not seen.has(d.layout.find("g")[0]), "the sun gate is shut")
	d.gate_g.open()
	seen = _reach(d, start)
	check(_has_room(d, seen, "H"), "the gate opens the south bank")
	check(not _has_room(d, seen, "N"), "the chasm cuts the north bank off on foot (the Starhook crosses it)")
	seen = _reach(d, start, true)
	for ch in "NMLP":
		check(_has_room(d, seen, ch), "room %s opens once the chasm is crossed" % ch)
	d.free()


func test_the_hook_chain_fits_the_sizing_rules() -> void:
	var d := _dawn()
	eq(d.anchors.size(), 3, "three anchors")
	var pts: Array = [d.hook_start() + Vector3(0, 1.0, 0)]
	for a in d.anchors:
		pts.append(a.position)
	var problems := Starhook.validate(pts)
	eq(problems.size(), 0, "gaps within HOOK_RANGE and a short chain: %s" % str(problems))
	check(d.layout.room_rect("H").has_point(d.layout.cell_of(d.hook_start())), "the chain starts on the south bank")
	check(d.layout.room_rect("N").has_point(d.layout.cell_of(d.anchors[2].position)), "the last anchor hangs over the north bank")
	check(d.layout.room_rect("N").has_point(d.layout.cell_of(d.hook_landing())), "the landing is on the north bank")
	check(d.chasm.safe_fixed >= 0 and d.chasm.pool.size.y >= 20.0, "a fall returns you to the south bank")
	d.free()


func test_sun_hazards_are_taught_alone_then_combined() -> void:
	var d := _dawn()
	check(d.teach_glare.active and d.teach_beam.active, "the corridor hazards are awake: taught alone, before any fight")
	check(not d.hall_glare.active and not d.hall_beam.active, "the hall's hazards sleep until the doors slam")
	var kinds := {}
	for s in d.suns:
		kinds[s.kind] = true
	eq(kinds.size(), 3, "glare, sunbeam and flare are all used")
	check(d.layout.room_rect("G" if false else "B").size != Vector2i.ZERO, "the hall exists")
	# Every flare warns first (FLARE_WARN) and shade exists in each glare zone.
	for s in d.suns:
		if s.kind == SunHazard.Kind.GLARE:
			check(not s.shades.is_empty(), "a glare zone has shade to stand in")
	# The hall seals and its hazards wake with it.
	d.hall.sealed.emit(d.hall)
	check(d.hall_glare.active and d.hall_beam.active, "the doors slam: glare and beam wake")
	d.hall.cleared.emit(d.hall)
	check(not d.hall_glare.active, "cleared: they sleep again")
	d.free()


func test_the_hall_and_the_cast_stay_inside_the_budget() -> void:
	for w in DawnSanctum.HALL_WAVES:
		check(Encounter.wave_cost(w) <= Encounter.budget(Enums.Mode.NORMAL), "wave costs %.1f" % Encounter.wave_cost(w))
		for e in w:
			check(EnemyProfiles.DATA.has(e.kind), "%s has a profile" % e.kind)
	check(EnemyProfiles.DATA.has(DawnSanctum.PATROL), "the Dawn Lion has a profile")
	var d := _dawn()
	eq(d.rooms.size(), 1, "one ambush room")
	eq(d.triggers.size(), 0, "no other ambush")
	d.free()


func test_puzzle_one_needs_both_mirrors_turned_then_lights_the_dial_and_opens_the_gate() -> void:
	var d := _dawn()
	var path := d.eye.beam_path()
	check(not SunHazard.path_hits(path, d.dial.global_position), "untouched, the beam misses the dial")
	for i in 2:
		d.posts[0].turn_once()
	check(not SunHazard.path_hits(d.eye.beam_path(), d.dial.global_position), "one mirror is not enough")
	for i in 3:
		d.posts[1].turn_once()
	check(SunHazard.path_hits(d.eye.beam_path(), d.dial.global_position), "both mirrors set: the beam lands on the dial")
	check(not d.dial.is_lit and not d.gate_g.is_open, "the dial is still cold")
	d.dial.sun_hit(Tuning.LENS_DIAL_TIME + 0.1)
	check(d.dial.is_lit and d.gate_g.is_open, "a lit dial opens the sun gate")
	check(d.run.has_key(StringName(d.dial.save_key)), "the solved dial is kept with the run")
	d.free()


func test_the_lens_exit_puzzle_is_solvable_with_the_sunlens_and_not_without_the_mirror() -> void:
	var d := _dawn()
	var res := d.fire_lens(DawnSanctum.LENS_AIM)
	check(not (d.lens_dial in res.hits), "mirror unturned: the light misses the dial")
	for i in 2:
		d.lens_post.turn_once()
	res = d.fire_lens(DawnSanctum.LENS_AIM)
	check(d.lens_dial in res.hits, "mirror turned twice: the lens' light finds the dial")
	check(res.length <= Tuning.LENS_RANGE, "the whole path fits the lens' range (%.1f of %.0f)" % [res.length, Tuning.LENS_RANGE])
	check(res.bounces == 1, "one bounce")
	d.fire_lens(DawnSanctum.LENS_AIM, Tuning.LENS_DIAL_TIME + 0.2)
	check(d.lens_dial.is_lit and d.lens_gate.is_open, "lit: the lens gate opens")
	# The glass pane sits where the beam crosses the wall, and the gate is at the room's edge.
	var cross_z := (DawnSanctum.LENS_MIRROR.at.z + (DawnSanctum.WALL_X - DawnSanctum.LENS_MIRROR.at.x))
	check(cross_z > DawnSanctum.PANE_Z.x and cross_z < DawnSanctum.PANE_Z.y, "the beam crosses the wall inside the pane (z %.1f)" % cross_z)
	d.free()


func test_the_court_is_empty_with_four_pillars_and_four_mirrors_facing_in() -> void:
	var d := _dawn()
	eq(d.court_pillars.size(), 4, "four shade pillars")
	eq(d.court_shades.size(), 4, "each has shade")
	eq(d.court_posts.size(), 4, "four turnable mirrors")
	for p in d.court_posts:
		var to_center: Vector3 = (d.court_center() - p.global_position).normalized()
		check(p.mirror.normal().dot(to_center) > 0.99, "a court mirror faces the middle")
	check(d.layout.room_rect("M").size == Vector2i(9, 9), "a 9 x 9 court")
	var foes := 0
	for e in d.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and d.in_boss_arena(e.global_position):
			foes += 1
	eq(foes, 0, "nothing stands in the court (the Solarch is R4-16's)")
	d.free()


func test_the_debug_grant_stands_in_for_the_solarch() -> void:
	var d := _dawn()
	var got := []
	d.lens_granted.connect(func(_p): got.append(1))
	d.debug_grant_sunlens()
	d.debug_grant_sunlens()
	eq(got.size(), 1, "the Sunlens is granted once")
	check(d.layout.room_rect("P").has_point(d.layout.cell_of(d.portal.position)), "the portal stands in the alcove")
	var p := PlayerProgress.new()
	p.grant_tool(ToolItem.SUNLENS)
	check(p.owns_tool(ToolItem.SUNLENS), "the progress takes the tool")
	d.free()


func test_the_region_names_the_sanctum_and_the_arena_picks_it_by_key() -> void:
	var def := RegionDef.skyreach()
	check(def.dungeon("sun").dungeon_script == DawnSanctum, "the sun sanctum is wired")
	check(def.dungeon_script_for("sun") == DawnSanctum, "named by key")
	check(def.dungeon_script_for("") == DawnSanctum, "the first built one by default")
	check(def.dungeon_script_for("moon") == null, "the others wait for their rows")
	eq(def.active_dungeon("").name, "Dawn Sanctum", "the title follows the key")
	check(RegionDef.gloamfen().dungeon_script_for("sun") == BlightrootHollow, "a one-dungeon region ignores the key")


func test_secrets_are_walled_and_the_two_shrines_exist() -> void:
	var d := _dawn()
	eq(d.secrets_total(), 2, "two secret walls")
	check(d.shrine != null and d.shrine2 != null and d.shrine != d.shrine2, "two shrines")
	check(d.is_blocked(d.layout.find("Y")[0]) and d.is_blocked(d.layout.find("X")[0]), "both passages start sealed")
	var n := d.route().size()
	check(n > 15, "a route for the bot (%d waypoints)" % n)
	d.free()
