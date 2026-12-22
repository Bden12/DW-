extends TestCase
## Step 226 (PLAN-region3 row R3-08): the Aetherworks Grounds' map, ring and shortcuts, packs, courses, hunt kinds.

const FLOOR_BLOCK := "#fy"


func test_map_has_the_markers_the_field_needs() -> void:
	var l := AetherworksField.make_layout()
	eq(l.width, 51, "51 columns")
	eq(l.height, 54, "54 rows")
	eq(l.find("C").size(), 1, "one portal home")
	eq(l.find("E").size(), 1, "one blast door")
	eq(l.find("w").size(), 1, "one Crucible stone")
	eq(l.find("h").size(), 1, "the Field Office's stone")
	eq(l.find("N").size(), 1, "the Scout")
	eq(l.find("u").size(), 1, "the shrine")
	eq(l.find("G").size(), 3, "three relay slots")
	eq(l.find("q").size(), 3, "a guard pack each")
	eq(l.find("K").size(), 1, "the console slot")
	eq(l.find("y").size(), 3, "three shortcut shutters")
	eq(l.find("p").size(), 6, "six packs")
	eq(l.find("z").size(), 2, "two trip zones")
	check(l.find("e").size() >= 7, "event spots")
	for c in l.find("p"):
		check(AetherworksField.PACK_AT.has(c), "pack %s has a recipe" % str(c))
	for c in l.find("q"):
		check(AetherworksField.GUARD_AT.has(c), "guard %s has a recipe" % str(c))
	for id in AetherworksField.PACK_AT.values() + AetherworksField.GUARD_AT.values():
		check(Encounter.RECIPES.has(id), "%s is a recipe" % id)


func test_map_never_uses_region_two_glyphs() -> void:
	for row in AetherworksField.MAP:
		for ch in ["v", "~", "k", "i", "x", "t", "o", "n"]:
			check(not String(row).contains(ch), "glyph %s is not used" % ch)


## Walks from C on foot; `open_y` lets the shutters through.
func _flood(l: TileLayout, open_y: bool) -> Dictionary:
	var start: Vector2i = l.find("C")[0]
	var seen := {start: true}
	var q: Array[Vector2i] = [start]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			var ch := l.at(n.x, n.y)
			if seen.has(n) or ch == "" or ch == "#" or ch == "f" or ch == "W" or (ch in "yD" and not open_y):
				continue
			seen[n] = true
			q.append(n)
	return seen


func test_everything_is_reachable_on_foot_with_the_shutters_shut() -> void:
	var l := AetherworksField.make_layout()
	var seen := _flood(l, false)
	for ch in ["N", "h", "u", "w", "E", "p", "q", "z", "e", "$", "g", "K", "l", "a"]:
		for c in l.find(ch):
			check(seen.has(c), "%s at %s is reachable without a shortcut" % [ch, str(c)])
	var opened := _flood(l, true)
	for c in l.find("G"):
		check(opened.has(c), "relay %s is reachable once the doors are open" % str(c))
		check(seen.has(c) == (c == Vector2i(38, 10)), "only the Range's relay stands in the open (%s)" % str(c))
	for c in l.find("y"):
		check(opened.has(c), "shutter %s is walkable once open" % str(c))


func test_the_ring_is_a_loop_round_the_dome() -> void:
	var l := AetherworksField.make_layout()
	# Dome cells stay rock; the ring's four legs are track.
	for c in [Vector2i(25, 24), Vector2i(20, 19), Vector2i(30, 29)]:
		eq(l.at(c.x, c.y), "#", "dome rock at %s" % str(c))
	for c in [Vector2i(9, 30), Vector2i(25, 12), Vector2i(41, 30), Vector2i(25, 46)]:
		check(l.at(c.x, c.y) in [",", "C"], "the ring's track at %s" % str(c))
	# The ring is a line until its end (the east road is shut): the doors lie past the Yard, a long first crossing.
	var d := _dist(l, l.find("C")[0])
	check(d.has(l.find("E")[0]), "the gate is reachable")
	check(d[l.find("E")[0]] >= 85, "a long route to the doors: %d cells" % d[l.find("E")[0]])


func _dist(l: TileLayout, start: Vector2i) -> Dictionary:
	var dist := {start: 0}
	var q: Array[Vector2i] = [start]
	var i := 0
	while i < q.size():
		var c: Vector2i = q[i]
		i += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			var ch := l.at(n.x, n.y)
			if dist.has(n) or ch == "" or ch == "#" or ch == "f" or ch == "y" or ch == "W" or ch == "D":
				continue
			dist[n] = dist[c] + 1
			q.append(n)
	return dist


func test_the_siege_arena_is_clear_ground_round_the_door_and_stone() -> void:
	var l := AetherworksField.make_layout()
	var a := AetherworksField.ARENA
	for c in [l.find("E")[0], l.find("w")[0]]:
		check(a.has_point(c), "%s is inside the arena" % str(c))
	for r in range(a.position.y, a.end.y):
		for c in range(a.position.x, a.end.x):
			check(l.at(c, r) != "#" and l.at(c, r) != "f", "arena cell %d,%d is open" % [c, r])


func test_courses_fill_their_f_cells() -> void:
	var l := AetherworksField.make_layout()
	var total := 0
	for key in AetherworksCourses.SITES:
		var s: Dictionary = AetherworksCourses.SITES[key]
		for r in range(s.rows[0], s.rows[1] + 1):
			for c in range(s.cols[0], s.cols[1] + 1):
				eq(l.at(c, r), "f", "%s cell %d,%d is a pool cell" % [key, c, r])
				total += 1
	eq(l.find("f").size(), total, "no stray f cells")


func test_every_course_passes_the_kit_rules() -> void:
	for key in AetherworksCourses.SITES:
		var c := AetherworksCourses.build(key)
		eq(c.validate(), [] as Array[String], "%s validates" % key)
		eq(c.shape_issues(), [] as Array[String], "%s has a good shape" % key)
		eq(c.fall_kind, "coolant", "%s falls into coolant" % key)
		c.free()


func test_region_def_reads_the_recipes_look_and_hunt_kinds() -> void:
	var d := RegionDef.by_key("aetherworks")
	eq(d.field_script, AetherworksField, "the field")
	check(not d.recipes.packs.is_empty(), "the recipe set is read")
	eq(d.look, AetherworksField.LOOK, "the region's look")
	eq(own(AetherworksField.new()).hunt_kinds(), ["Voltoad", "Bulwark", "Overseer"], "region 3's hunt kinds")
	for kind in [&"elite", &"rockslide", &"burrow", &"colour"]:
		check(Encounter.RECIPES.has(d.event_recipe(kind)), "event %s has a recipe" % kind)
	for id in Encounter.set_ids("aetherworks"):
		check(Encounter.RECIPES.has(id), "%s exists" % id)


func test_the_robots_join_the_recipes_and_fit_the_budget() -> void:
	eq(Encounter.role("Sentry"), "ranged", "the Sentry shoots")
	eq(Encounter.role("Bulwark"), "brute", "the Bulwark is a brute")
	var used := {}
	for id in Encounter.set_ids("aetherworks"):
		for w in Encounter.RECIPES[id].get("waves", []):
			for e in w:
				used[e.kind] = true
	for k in ["Sentry", "Bulwark"]:
		check(used.has(k), "%s is in a region 3 recipe" % k)
	check(Encounter.RECIPES.aw_warband.commander_kind == "Overseer", "an Overseer leads the doors' warband")
	var cap := Encounter.budget(Enums.Mode.NORMAL) * Encounter.SETS.aetherworks.budget_mult
	for id in AetherworksField.PACK_AT.values() + AetherworksField.GUARD_AT.values():
		for w in Encounter.RECIPES[id].get("waves", []):
			check(Encounter.wave_cost(w) <= cap, "%s wave cost %.1f is within %.1f" % [id, Encounter.wave_cost(w), cap])


func add_child_free(n: Node) -> void:
	TestCase.tree.root.add_child(n)


func _build(seed_: int, mode_: int) -> AetherworksField:
	var f := AetherworksField.new()
	f.rng.seed = seed_
	f.mode = mode_
	f.zone_min = 38
	f.zone_max = 43
	add_child_free(f)
	return f


func test_the_field_builds_with_everything_on_it() -> void:
	var f := _build(1, Enums.Mode.NORMAL)
	eq(f.pack_cells.size(), 6, "six packs stand")
	eq(f.guard_packs.size(), 3, "three guard packs stand")
	eq(f.shutters.size(), 3, "three shutters")
	eq(f.courses.size(), 2, "two courses")
	check(f.waystone != null and f.extra_waystones.size() == 1, "the gate stone and the Field Office stone")
	check(f.gate_door != null and f.gate_door.lock_text != "", "the blast door is locked")
	check(f.scout != null, "the Scout stands at the Field Office")
	check(f.chests.size() >= 9, "chests: %d" % f.chests.size())
	check(f.blooms.size() >= 5, "blooms: %d" % f.blooms.size())
	f.queue_free()


func test_the_grounds_are_dressed_in_decayed_tech() -> void:
	var f := _build(1, Enums.Mode.NORMAL)
	for kind in ["moss", "conduit", "lamp", "vein", "domelet", "container_vine", "lab_face", "roof_plant", "dome_vine", "dome_crack"]:
		check(f.counts.get(kind, 0) > 0, "dressing: %s (%d)" % [kind, f.counts.get(kind, 0)])
	check(f.counts.get("domelet", 0) <= AetherworksField.DOMELET_MAX, "few domelets")
	f.queue_free()


func test_shutters_open_from_their_far_side_only() -> void:
	var f := _build(2, Enums.Mode.NORMAL)
	var cell: Vector2i = f.layout.find("y")[0]
	check(not f.walkable(cell.x, cell.y), "a shut shutter blocks")
	var s: Dictionary = f.shutters[cell]
	check(not f.layout.find("C").is_empty(), "map has a portal")
	# The far side is the one further from C on foot with the shutters shut: every shutter's far cell is on the ring side.
	var d := _dist(f.layout, f.layout.find("C")[0])
	for k in f.shutters:
		var fc: Vector2i = f.shutters[k].far_cell
		for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = k + dd
			if d.has(n):
				check(d[fc] >= d[n], "shutter %s: its far cell is the one further round the ring" % str(k))
	f.open_shutter(cell)
	check(f.walkable(cell.x, cell.y), "an open shutter lets you through")
	check(s.open and f.shutter_open(cell), "it stays open")
	f.queue_free()


func test_pack_and_event_spawns_stand_on_open_ground() -> void:
	for sd in 4:
		var f := _build(sd + 1, [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.NIGHTMARE][sd % 3])
		for e in f.pack_enemies + f.event_enemies:
			if is_instance_valid(e) and e.kind != "Sporewing" and not e.profile.get("hover", false):
				var c := f.layout.cell_of(e.position)
				check(f.open_at(e.position), "seed %d: %s spawns on '%s' at cell %s" % [sd + 1, e.kind, f.layout.at(c.x, c.y), str(c)])
		f.queue_free()


func test_the_bot_route_is_built_and_ends_at_the_stone() -> void:
	var f := _build(3, Enums.Mode.NORMAL)
	var r := f.route()
	check(r.size() > 40, "a long route: %d steps" % r.size())
	eq(r[r.size() - 1].action, "waystone", "it ends at the Crucible's stone (no gate step until the siege and the dungeon exist)")
	f.queue_free()
