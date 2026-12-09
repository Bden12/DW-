extends TestCase
## Step 15: Saltmere Flats, the field area between camp and the Drowned Spire.


func _field() -> SaltmereFlats:
	var f := SaltmereFlats.new()
	f.camp_rect = Rect2(-11, 512.5, 22, 12)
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


func test_field_map_joins_camp_and_stands_apart_from_spire() -> void:
	var l := SaltmereFlats.make_layout()
	for row in SaltmereFlats.MAP:
		eq(row.length(), l.width, "rows are the same width")
	var e := l.center_v(l.find("E")[0])
	var spire := DrownedSpire.make_layout(Enums.Mode.NORMAL)
	var se := spire.center_v(spire.find("E")[0])
	check(e.z - se.z > 250.0, "the Spire is far from the gate: a place of its own, not the field's far end")
	check(not l.bounds().intersects(spire.bounds().grow(100.0)), "the field and the Spire don't touch")
	near(l.bounds().end.y, 512.5, 0.01, "the field's south edge is the camp's north wall")
	var c := l.center_v(l.find("C")[0])
	near(c.x, 0.0, 0.01, "the camp gate is at x = 0")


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
		check(not f.camp_rect.grow(2.0).has_point(Vector2(p.x, p.z)), "no rock in camp (%s)" % k)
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
	# The camp's stone stays dark until its twin at the gate is attuned.
	var camp := Waystone.new()
	camp.in_camp = true
	camp.is_attuned = func() -> bool: return pc.progress.quests_done.has(SaltmereFlats.WAYSTONE_ID)
	f.waystone.is_attuned = camp.is_attuned
	var trips := []
	camp.travel.connect(func(_s, _p): trips.append("out"))
	f.waystone.travel.connect(func(_s, _p): trips.append("home"))
	camp.interact(pc)
	eq(trips, [], "a dark stone goes nowhere")
	check(camp.prompt().contains("dark"), "and says so")
	f.waystone.interact(pc)
	check(pc.progress.quests_done.has(SaltmereFlats.WAYSTONE_ID), "touching the gate's stone attunes it")
	camp.interact(pc)
	f.waystone.interact(pc)
	eq(trips, ["out", "home"], "then they carry you there and back")
	var data := SaveService.to_dict(pc.progress)
	check(SaveService.from_dict(JSON.parse_string(JSON.stringify(data))).quests_done.has(SaltmereFlats.WAYSTONE_ID),
		"attunement is saved")
	camp.free()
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


func test_gate_door_asks_before_the_spire() -> void:
	var f := _field()
	var e := f.layout.center_v(f.layout.find("E")[0])
	check(f.gate_door != null and f.gate_door.prompt() != "", "the gate has a door that asks")
	check(f.gate_door.position.distance_to(e) < 1.0, "standing in the gate's cell")
	check(f.gate_door.map_icon() == "door", "a door on the map")
	check(not f.walkable(f.layout.find("E")[0].x, -1), "rock closes the field's north edge behind the gate")
	check(f.return_point().distance_to(f.gate_door.position) > f.gate_door.talk_range + 1.0,
		"coming back out you land clear of the door, so it doesn't ask again at once")
	_free(f)


func test_spire_mouth_is_walled_with_a_way_out() -> void:
	var d := DrownedSpire.new()
	d._build()
	var e := d.entrance_point()
	var walled := false
	for w in d.layout.wall_runs(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK):
		var c: Vector3 = w[0]
		walled = walled or (absf(c.x - e.x) < 0.1 and c.z > e.z)
	check(walled, "a wall closes the Spire's mouth")
	check(d.exit_door != null and d.exit_door.position.distance_to(e) < 1.0, "a way out in it")
	check(d.arrival_point().distance_to(d.exit_door.position) > d.exit_door.talk_range + 1.0,
		"you arrive clear of the way out")
	check(d.arrival_point().z < DrownedSpire.ENTRANCE_Z, "arriving starts the run")
	check(d.layout.is_floor(d.layout.cell_of(d.arrival_point()).x, d.layout.cell_of(d.arrival_point()).y),
		"on the floor")
	d.free()
