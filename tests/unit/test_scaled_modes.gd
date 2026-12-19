extends TestCase
## Step 276: from Hard, enemies stand a fixed lead above the player's level as the region was built; Normal keeps
## its bands; weapon and armor grades have a top per mode.


func test_levels_by_mode() -> void:
	var lead := [0, 8, 12, 16]
	for m in [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
		eq(Difficulty.enemy_level(3, 8, 55, m), 55 + lead[m], "%s: your level plus the lead" % Enums.MODE_NAMES[m])
		eq(Difficulty.enemy_level(3, 8, 99, m), 99 + lead[m], "%s: past the player's cap" % Enums.MODE_NAMES[m])
		eq(Difficulty.enemy_level(38, 52, 1, m), 38 + 15 * m, "%s: never under the zone's floor" % Enums.MODE_NAMES[m])
	eq(Difficulty.enemy_level(3, 8, 55, Enums.Mode.NORMAL), 8, "Normal keeps its band")
	eq(Difficulty.entry_level(55, Enums.Mode.NORMAL), 1, "Normal packs stand at the floor")
	eq(Difficulty.entry_level(55, Enums.Mode.HARD), 55)


func _fields() -> Array:
	return [SaltmereFlats, GloamfenField, AetherworksField]


func test_every_field_and_its_siege_scale() -> void:
	for script in _fields():
		for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
			var f: FieldArea = script.new()
			f.rng.seed = 276
			f.mode = m
			f.zone_min = 10
			f.zone_max = 15
			f.entry_level = Difficulty.entry_level(55, m)
			TestCase.tree.root.add_child(f)
			var want := 10 if m == Enums.Mode.NORMAL else 63
			var seen := 0
			for e in f.pack_enemies + f.event_enemies:
				if is_instance_valid(e):
					seen += 1
					check(e.level >= want and e.level <= want + 5, "%s Lv %d, about %d" % [e.kind, e.level, want])
			check(seen > 5, "packs were built (%d)" % seen)
			eq(f.siege.entry_level, f.entry_level, "the siege locks the same level")
			for t in f.triggers:
				eq(t.entry_level, f.entry_level, "and so does each ambush")
			f.free()


func test_every_dungeon_room_and_event_locks_the_level() -> void:
	for script in [DrownedSpire, BlightrootHollow, Crucible]:
		var d: DungeonBase = script.new()
		d.rng.seed = 276
		d.mode = Enums.Mode.HARD
		d.entry_level = 55
		TestCase.tree.root.add_child(d)
		check(d.rooms.size() > 3, "rooms were built")
		for r in d.rooms:
			eq(r.entry_level, 55, "room %s" % r.room_id)
			eq(Difficulty.enemy_level(r.zone_min, r.zone_max, r._player_level(), r.mode), 63, "room %s spawns at +8" % r.room_id)
		if d.events != null:   # the Spire has no event set
			eq(d.events.entry_level, 55, "events too")
		d.free()


func _grades(level: int, m: Enums.Mode, n: int) -> Array:
	var r := rng(276)
	var counts := [0, 0, 0, 0, 0, 0, 0]
	for i in n:
		counts[LootRoller.grade_for(r, level, m)] += 1
	return counts


func test_each_mode_has_a_top_grade() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD]:
		var c := _grades(110, m, 1000)
		var top: int = Tuning.MODE_TOP_GRADE[m]
		check(c[top] > 700, "%s mostly drops its top grade" % Enums.MODE_NAMES[m])
		for g in range(top + 1, c.size()):
			eq(c[g], 0, "%s never drops %s" % [Enums.MODE_NAMES[m], Enums.GRADE_NAMES[g]])
	eq(_grades(22, Enums.Mode.NORMAL, 500)[Enums.Grade.GAMMA], 0, "Gloamfen's floor is still Beta on Normal")


func test_omega_is_rare_and_only_on_nightmare() -> void:
	var c := _grades(71, Enums.Mode.NIGHTMARE, 20000)
	near(c[Enums.Grade.OMEGA] / 20000.0, Tuning.OMEGA_CHANCE, 0.01, "Omega share")
	check(c[Enums.Grade.ZETA] > 14000, "Zeta is the usual Nightmare drop")
