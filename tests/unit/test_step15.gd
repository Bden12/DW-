extends TestCase
## Step 15: Saltmere Flats, the Drowned Spire's field area (reached from camp by the Realm Portal).


func _field() -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.rng.seed = 7
	f.build()
	return f


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _free(f: FieldArea) -> void:
	for e in f.pack_enemies:
		e.free()
	f.free()


func test_field_map_meets_the_spire_and_has_a_portal_home() -> void:
	var l := SaltmereFlats.make_layout()
	for row in SaltmereFlats.MAP:
		eq(row.length(), l.width, "rows are the same width")
	var e := l.center_v(l.find("E")[0])
	var spire := DrownedSpire.make_layout(Enums.Mode.NORMAL)
	var se := spire.center_v(spire.find("E")[0])
	near(e.x, se.x, 0.01, "the gate lines up with the Spire's entrance")
	near(e.z - TileLayout.CELL * 0.5, se.z + TileLayout.CELL * 0.5, 0.01, "and meets it edge to edge")
	eq(l.find("C").size(), 1, "one portal home")
	var c := l.center_v(l.find("C")[0])
	check(not FrontierCamp.RECT.grow(50.0).intersects(l.bounds()), "the camp is nowhere near the field's ground")
	var f := _field()
	check(f.home_portal != null and f.home_portal.home, "a Realm Portal stands at C")
	check(f.arrival_point().z < c.z and f.contains(f.arrival_point()), "you arrive just north of it, inside the field")
	# The south edge is closed now: rock south of the portal home.
	var below := c + Vector3(0, 0, TileLayout.CELL * 1.5)
	check(f.height_at(below.x, below.z) > 0.5, "rock closes the map's south edge (%.1f m)" % f.height_at(below.x, below.z))
	var homes := []
	f.portal_home.connect(func(_p): homes.append(1))
	var pc := _player()
	f.home_portal.interact(pc)
	eq(homes.size(), 1, "the portal home asks the scene to take you back to camp")
	pc.free()
	_free(f)


func test_every_spot_is_reachable_and_the_river_needs_the_bridge() -> void:
	var f := _field()
	var l := f.layout
	var start := l.center_v(l.find("C")[0])
	for ch in "pg$wNaE":
		for cell in l.find(ch):
			check(not f.nav_path(start, l.center_v(cell)).is_empty(), "%s at %s is reachable from camp" % [ch, cell])
	# Without the bridge there is no way north.
	var no_bridge := func(cell: Vector2i) -> bool: return f._nav_blocked(cell) or l.at(cell.x, cell.y) == "="
	var cells := l.path(l.find("C")[0], l.find("E")[0], no_bridge)
	eq(cells.size(), 0, "the river can only be crossed at a bridge")
	_free(f)


func test_field_contents() -> void:
	var f := _field()
	eq(f.pack_enemies.size(), 15, "six packs: 3 + 3 + 3 + 2 + 2 + 2")
	for e in f.pack_enemies:
		check(e.aggro_range > 0.0 and e.wander_radius > 0.0, "packs amble about until you come close")
		check(e.level <= f.zone_max, "field enemies stay in the field's level band")
	eq(f.chests.size(), 4, "four chests")
	eq(f.blooms.size(), 5, "five aether blooms")
	eq(f.triggers.size(), 1, "one drop-in ambush, in the pass")
	check(not f.triggers[0].seals, "it doesn't lock anything")
	eq(f.npcs.size(), 1, "the Scout")
	check(f.waystone != null and f.waystone.stone_id == SaltmereFlats.WAYSTONE_ID, "the gate's waystone")
	check(f.counts.get("cliff", 0) > 300 and f.counts.get("tree", 0) > 20 and f.counts.get("tuft", 0) > 1000,
		"cliffs, trees and grass: %s" % f.counts)
	eq(f.counts.get("bridge", 0), 6, "three two-cell bridges: the river and two chasms")
	_free(f)


func test_cliffs_are_low_in_front_and_tall_behind() -> void:
	var f := _field()
	var lip := []
	var back := []
	for k in f.cliff_tops:
		var info: Dictionary = f.cliff_tops[k]
		var p := f.layout.center(k.x, k.y)
		if info.depth != 1:
			continue
		(lip if info.lip else back).append(info.h)
	var mean := func(a: Array) -> float:
		var t := 0.0
		for v in a:
			t += v
		return t / maxf(1.0, a.size())
	var lm: float = mean.call(lip)
	var bm: float = mean.call(back)
	check(lip.size() > 10 and back.size() > 10, "both kinds of edge")
	check(lm > 0.0 and lm < bm - 1.0, "a lip (%.1f m) is lower than the cliffs behind (%.1f m)" % [lm, bm])
	_free(f)


func test_terrain_is_smooth() -> void:
	var f := _field()
	var b := f.bounds()
	var worst := 0.0
	var x := b.position.x
	while x < b.end.x:
		var z := b.position.y
		while z < b.end.y:
			var h0 := f.height_at(x, z)
			var h1 := f.height_at(x + 0.5, z)
			if minf(h0, h1) > -1.5:   # chasm walls are meant to be sheer (step 17)
				worst = maxf(worst, absf(h1 - h0))
			z += 1.7
		x += 1.3
	check(worst < 3.0, "no sheer box steps in the hills (worst %.2f m over half a metre)" % worst)
	var c := f.layout.center_v(f.layout.find("C")[0])
	check(f.height_at(c.x, c.z) < 0.1, "the track is at ground level")
	_free(f)


func test_blooms_and_waystones() -> void:
	var f := _field()
	var pc := _player()
	var got := []
	f.bloom_harvested.connect(func(_b, _p, n): got.append(n))
	var b: AetherBloom = f.blooms[0]
	b.interact(pc)
	b.interact(pc)
	eq(got.size(), 1, "a bloom gives once per trip")
	check(got[0] >= 15, "a handful of shards")
	check(not b.enabled, "and goes quiet")
	# The gate's stone attunes on the first touch (the camp's portal can then set you down
	# beside it) and carries you home after that.
	f.waystone.is_attuned = func() -> bool: return pc.progress.quests_done.has(SaltmereFlats.WAYSTONE_ID)
	var trips := []
	f.waystone.travel.connect(func(_s, _p): trips.append("home"))
	f.waystone.interact(pc)
	check(pc.progress.quests_done.has(SaltmereFlats.WAYSTONE_ID), "touching the gate's stone attunes it")
	eq(trips, [], "attuning doesn't move you")
	f.waystone.interact(pc)
	eq(trips, ["home"], "then it carries you home")
	var data := SaveService.to_dict(pc.progress)
	check(SaveService.from_dict(JSON.parse_string(JSON.stringify(data))).quests_done.has(SaltmereFlats.WAYSTONE_ID),
		"attunement is saved")
	pc.free()
	_free(f)


func test_minimap_share_within_bounds() -> void:
	var m := Minimap.new()
	m.rects = [{"rect": Rect2(-2.5, -2.5, 10, 5), "kind": "field", "seen": false},
		{"rect": Rect2(-2.5, 97.5, 10, 5), "kind": "path", "seen": false}]
	m.reveal_around(Vector2(0, 0))
	near(m.explored_share(Rect2(-10, -10, 30, 20)), 1.0, 0.01, "everything near the start is seen")
	near(m.explored_share(Rect2(-10, 90, 30, 20)), 0.0, 0.01, "nothing far away")
	near(m.explored_share(), 0.5, 0.01, "half overall")
	m.free()


func test_frontier_camp_is_a_closed_hub_with_a_realm_portal() -> void:
	var camp := FrontierCamp.new()
	camp._ready()
	eq(camp.vendors.size(), 8, "every stall is in camp")
	check(camp.portal != null and not camp.portal.home, "the camp's Realm Portal (it opens the region menu)")
	check(FrontierCamp.RECT.has_point(Vector2(camp.portal.position.x, camp.portal.position.z)), "inside the camp")
	check(FrontierCamp.RECT.has_point(Vector2(FrontierCamp.SPAWN.x, FrontierCamp.SPAWN.z)), "you start in camp")
	# Walled all round: four unbroken walls that meet at the corners.
	eq(camp.walls.size(), 4, "four walls (the portal is the only way out)")
	var span := Rect2()
	for w in camp.walls:
		var sz: Vector3 = (w.get_child(1) as CollisionShape3D).shape.size
		var r := Rect2(w.position.x - sz.x * 0.5, w.position.z - sz.z * 0.5, sz.x, sz.z)
		span = r if span.size == Vector2.ZERO else span.merge(r)
		check(sz.y >= 2.0, "walls are tall enough not to hop")
	check(span.grow(-0.9).encloses(FrontierCamp.RECT), "the walls close the camp on every side")
	check(camp.portal.tech, "the camp's portal is the alloy one")
	camp.free()
