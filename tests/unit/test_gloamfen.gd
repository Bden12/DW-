extends TestCase
## Step 136 (PLAN-region2 row 129): Gloamfen's field map, courses, idols and causeway.


func test_map_has_the_markers_the_field_needs() -> void:
	var l := GloamfenField.make_layout()
	eq(l.find("C").size(), 1, "one portal home")
	eq(l.find("E").size(), 1, "one dungeon gate")
	eq(l.find("w").size(), 1, "one gate waystone")
	eq(l.find("h").size(), 1, "Stilthome's stone")
	eq(l.find("i").size(), 3, "three Bloom Idols")
	eq(l.find("q").size(), 3, "an idol guard pack each")
	eq(l.find("y").size(), 3, "a root wall each")
	eq(l.find("k").size(), 7, "the causeway")
	eq(l.find("e").size(), 7, "seven event spots (the eighth became a ward plinth in the siege arena)")
	eq(l.find("n").size(), 1, "the Leechling nest")
	for c in l.find("p"):
		check(GloamfenField.PACK_AT.has(c), "pack %s has a recipe" % str(c))
	for c in l.find("q"):
		check(GloamfenField.GUARD_AT.has(c), "guard %s has a recipe" % str(c))
	for id in GloamfenField.PACK_AT.values() + GloamfenField.GUARD_AT.values():
		check(Encounter.RECIPES.has(id), "%s is a recipe" % id)


func test_map_never_uses_the_chasm_or_region_one_glyphs() -> void:
	# v is FieldArea's walled chasm (it would wall every jump); G, Q, W, I, %, s, r are the draft's letters.
	for row in GloamfenField.MAP:
		for ch in ["v", "G", "Q", "W", "I", "%", "s", "r"]:
			check(not String(row).contains(ch), "glyph %s is not used" % ch)


func test_siege_arena_cells() -> void:
	var l := GloamfenField.make_layout()
	eq(l.find("M").size(), 4, "four maws")
	eq(l.find("P").size(), 5, "five plinths")
	eq(l.find("S").size(), 5, "five sap pods")
	for d in "1234":
		check(l.find(d).size() >= 3, "lane %s has cells" % d)
	# Every arena cell is ground you can stand on (not water, rock or a course pool).
	var f := GloamfenField.new()
	add_child_free(f)
	f.layout = l
	for ch in "MPS1234":
		for c in l.find(ch):
			check(f.walkable(c.x, c.y), "%s cell %s is walkable" % [ch, str(c)])


func test_courses_fill_their_f_cells() -> void:
	var l := GloamfenField.make_layout()
	var total := 0
	for key in GloamfenCourses.SITES:
		var s: Dictionary = GloamfenCourses.SITES[key]
		for r in range(s.rows[0], s.rows[1] + 1):
			for c in range(s.cols[0], s.cols[1] + 1):
				eq(l.at(c, r), "f", "%s cell %d,%d is a pool cell" % [key, c, r])
				total += 1
	eq(l.find("f").size(), total, "no stray f cells")


func test_every_course_passes_the_kit_rules() -> void:
	for key in GloamfenCourses.SITES:
		var c := GloamfenCourses.build(key)
		eq(c.validate(), [] as Array[String], "%s validates" % key)
		if key != "dead":
			eq(c.shape_issues(), [] as Array[String], "%s has a good shape" % key)
		c.free()


func test_ground_route_reaches_everything_before_the_idols() -> void:
	var f := GloamfenField.new()
	add_child_free(f)
	f.layout = GloamfenField.make_layout()
	var seen := _flood(f, f.layout.find("C")[0])
	for ch in ["N", "h", "u", "n", "p", "$", "g"]:
		for c in f.layout.find(ch):
			if ch == "$" and c in [Vector2i(29, 2), Vector2i(4, 38)]:
				continue   # the chest isle and the dead-tree chest sit behind a course
			if ch == "p" and f.layout.at(c.x, c.y) == "p" and c.y < 13 and c.x > 30:
				continue
			check(seen.has(c) or ch == "p" and c.y <= 9, "%s at %s reachable on foot" % [ch, str(c)])
	for ch in ["i", "q", "E", "w", "k"]:
		for c in f.layout.find(ch):
			check(not seen.has(c), "%s at %s is behind a course or the causeway" % [ch, str(c)])
	f.free()


func _flood(f: GloamfenField, start: Vector2i) -> Dictionary:
	var seen := {start: true}
	var q := [start]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= f.layout.width or n.y >= f.layout.height or seen.has(n):
				continue
			if f.walkable(n.x, n.y):
				seen[n] = true
				q.append(n)
	return seen


func test_idols_wither_their_walls_and_the_third_raises_the_causeway() -> void:
	var f := GloamfenField.new()
	f.mode = Enums.Mode.NORMAL
	f.zone_min = 16
	f.zone_max = 21
	add_child_free(f)
	eq(f.idols.size(), 3, "three idols")
	check(not f.walkable(37, 8), "the causeway is shut")
	for i in 3:
		f.idols[i].guards.clear()
		f.idols[i].light()
		eq(f.lit_count(), i + 1, "idol %d lit" % i)
	check(f.causeway_up, "the third idol raised the causeway")
	check(f.walkable(37, 8), "the causeway is walkable")
	for idol in f.idols:
		check(f.idol_walls[idol][0].withered(), "each wall withered")
	f.free()


func test_region_def_reads_the_fen_recipes_and_hunt_kinds() -> void:
	var d := RegionDef.by_key("gloamfen")
	eq(d.field_script, GloamfenField, "the field")
	var f := GloamfenField.new()
	eq(f.hunt_kinds(), ["Gloomtoad", "Bogmarshal", "Brinecrab Sentinel"], "region 2's hunt kinds")
	f.free()
	eq(d.event_recipe(&"burrow"), "fen_burrow_ambush", "events use the fen recipes")


func add_child_free(n: Node) -> void:
	TestCase.tree.root.add_child(n)


## Step 192 (collision audit, tools/field_audit.gd): packs and event rings used to put enemies in pools,
## water, rock and the causeway beside the pack's cell. Several builds, as the commander's angle and the
## events roll by chance.
func test_pack_and_event_spawns_stand_on_open_ground() -> void:
	for sd in 6:
		var f := GloamfenField.new()
		f.rng.seed = sd + 1
		f.mode = [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.NIGHTMARE][sd % 3]
		f.zone_min = 16
		f.zone_max = 21
		add_child_free(f)
		for e in f.pack_enemies + f.event_enemies:
			if is_instance_valid(e) and e.kind != "Sporewing" and e.kind != "Stormwing":
				var c := f.layout.cell_of(e.position)
				check(f.open_at(e.position), "seed %d: %s spawns on '%s' at cell %s" % [sd + 1, e.kind, f.layout.at(c.x, c.y), str(c)])
