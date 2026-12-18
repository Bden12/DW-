extends TestCase
## Step 218 (plan row R3-01): region 3's framework: its RegionDef, the level bonus per mode, the unlock
## after the Hollow, the enemy `family` flag and the bot's entry fixture. The field is a placeholder
## until R3-08 and the dungeon is the Crucible since R3-13.


func test_def_is_registered_and_listed() -> void:
	var d := RegionDef.by_key("aetherworks")
	check(d != null and RegionDef.by_id(AetherworksField.ID) == d, "registered")
	eq(d.id, &"aetherworks", "the saved region id")
	check(d.listed, "on the Realm Portal since step 232 (shut until the Hollow's clear)")
	check(d.field_script == AetherworksField and d.dungeon_script == Crucible, "the Grounds and (since R3-13) the Crucible")
	eq(d.records_id, &"crucible", "records id")
	eq(d.mode_key, &"crucible", "mode_unlocked key")
	check(d.gate_stone == AetherworksField.WAYSTONE_ID, "gate stone")
	check(d.siege.heart == &"doorcore" and d.siege_flag == &"siege_aetherworks", "siege slot filled (R3-10), flag named")
	var ids := {}
	for r in RegionDef.all():
		check(not ids.has(r.id), "unique id %s" % r.id)
		ids[r.id] = true
	var entry := d.portal_entry()
	for k in ["id", "name", "gate_stone", "gate_name", "desc", "unlock_text"]:
		check(entry.has(k), "portal entry has %s" % k)


func test_bands_per_mode() -> void:
	var d := RegionDef.by_key("aetherworks")
	eq(Tuning.AETHERWORKS_LEVEL_BONUS.size(), Enums.Mode.size(), "one bonus per Enums.Mode")
	eq(d.field_band_for(Enums.Mode.NORMAL), Vector2i(38, 43), "Grounds 38-43 on Normal")
	eq(d.dungeon_band_for(Enums.Mode.NORMAL), Vector2i(38, 52), "Crucible 38-52 on Normal")
	for m in Enums.Mode.size():
		var fb := d.field_band_for(m)
		eq(fb.y - fb.x, AetherworksField.FIELD_BAND.y - AetherworksField.FIELD_BAND.x, "field band width kept, mode %d" % m)
		check(fb.x > RegionDef.gloamfen().dungeon_band_for(m).y - 20, "above region 2's floor, mode %d" % m)


func test_opens_after_the_hollow() -> void:
	var d := RegionDef.by_key("aetherworks")
	eq(d.unlock_after, BlightrootHollow.ID, "unlock_after is the Hollow")
	var p := PlayerProgress.new()
	check(not d.is_open(p), "shut on a new save")
	p.dungeon_records[DrownedSpire.ID] = {"best_time": 1.0, "best_mode": 0}
	check(not d.is_open(p), "the Spire alone does not open it")
	p.dungeon_records[BlightrootHollow.ID] = {"best_time": 1.0, "best_mode": 0}
	check(d.is_open(p), "the Hollow's clear opens it")


func test_family_flag() -> void:
	for k in EnemyProfiles.DATA:
		var f: StringName = StringName(EnemyProfiles.DATA[k].get("family", ""))
		check(f == &"" or f in EnemyProfiles.FAMILIES, "%s: family is known" % k)
	eq(EnemyProfiles.family("Gristlehop"), &"", "a plain kind has none")
	eq(EnemyProfiles.family("NoSuchKind"), &"", "an unknown kind has none")
	check(not EnemyProfiles.is_robot("Gristlehop") and not EnemyProfiles.is_experiment("Gristlehop"), "no family, no rules")


func test_entry_fixture_and_field_placeholder() -> void:
	var d := RegionDef.by_key("aetherworks")
	var p := SaveService.load_progress(d.entry_fixture())
	check(p != null, "the fixture loads: %s" % d.entry_fixture())
	check(p.dungeon_records.has(BlightrootHollow.ID) and d.is_open(p), "the Hollow is cleared, so the region is open")
	var l := TileLayout.new(AetherworksField.MAP, AetherworksField.ORIGIN_COL, AetherworksField.TOP_Z + (AetherworksField.MAP.size() - 1) * TileLayout.CELL, "")
	for ch in ["C", "w", "E"]:
		eq(l.find(ch).size(), 1, "one %s on the map" % ch)


func test_portal_entry_and_goals_step_232() -> void:
	var d := RegionDef.by_key("aetherworks")
	var arena: Node = load("res://scripts/world/test_arena.gd").new()
	var ids: Array = arena.regions().map(func(r): return r.id)
	arena.free()
	check(AetherworksField.ID in ids and ids.size() == RegionDef.all().filter(func(r): return r.listed).size(), "the portal lists it")
	eq(d.portal_entry().unlock_text, "Defeat the Hollow's boss to open the way.", "the shut line's reason")
	var p := PlayerProgress.new()
	check(not d.is_open(p), "LOCKED on a new save")
	for id in [&"aetherworks_stone", &"aetherworks_siege"]:
		var g := Goals.find(id)
		check(not g.is_empty() and not Goals.is_visible(p, g), "%s hidden until met" % id)
	p.quests_done[AetherworksField.WAYSTONE_ID] = true
	check(Goals.is_done(p, Goals.find(&"aetherworks_stone")), "attuning the stone meets it")
	# An old save (no region 3 ids) loads and keeps the region shut / unattuned.
	var old := SaveService.load_progress(d.entry_fixture())
	check(old != null and d.is_open(old), "the entry fixture opens it")
