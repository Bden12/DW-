extends TestCase
## Step 302 (plan row R4-01): region 4's framework: its RegionDef with three sanctums and the citadel
## (DungeonDef), records ids, seals as quests_done flags, the level bonus per mode, the unlock after the
## Crucible and the bot's entry fixture. The field is a placeholder until R4-13.


func test_def_is_registered_and_listed() -> void:
	var d := RegionDef.by_key("skyreach")
	check(d != null and RegionDef.by_id(SkyreachField.ID) == d, "registered")
	eq(d.id, &"skyreach", "the saved region id")
	check(d.listed, "on the Realm Portal since step 332 (shut until the Crucible's clear)")
	check(d.field_script == SkyreachField and d.dungeon_script == null, "placeholder field, no dungeon script yet")
	check(d.siege_flag == &"", "no siege in region 4")
	eq(d.unlock_after, AetherworksField.CRUCIBLE_ID, "opens after the Crucible")
	var entry := d.portal_entry()
	for k in ["id", "name", "gate_stone", "gate_name", "desc", "unlock_text"]:
		check(entry.has(k), "portal entry has %s" % k)


func test_four_dungeons_with_unique_ids() -> void:
	var d := RegionDef.by_key("skyreach")
	eq(d.dungeons.size(), 4, "three sanctums and the citadel")
	for k in ["sun", "moon", "star", "citadel"]:
		check(d.dungeon(k) != null, "dungeon %s" % k)
	check(d.dungeon("nope") == null, "unknown key is null")
	eq(d.records_id, d.dungeon("citadel").records_id, "the single-dungeon fields name the citadel")
	var seen := {}
	for r in RegionDef.all():
		var ids: Array = [r.records_id]
		for dd in r.dungeons:
			ids.append(dd.records_id)
		for i in ids:
			check(not seen.has(i) or i == r.records_id and r.dungeons.size() > 0 and seen[i] == r.id, "unique records id %s" % i)
			seen[i] = r.id
	for dd in d.dungeons:
		eq(dd.mode_key, dd.records_id, "mode key is the records id: %s" % dd.key)


func test_seals_gate_the_dungeons() -> void:
	var d := RegionDef.by_key("skyreach")
	var p := PlayerProgress.new()
	check(not d.dungeon("sun").is_open(p), "Dawn is shut until the Starhook trial")
	p.quests_done[SkyreachField.TRIAL_FLAG] = true
	check(d.dungeon("sun").is_open(p), "the trial opens Dawn")
	check(not d.dungeon("moon").is_open(p) and not d.dungeon("star").is_open(p), "Moon and Star need Dawn's seal")
	p.quests_done[d.dungeon("sun").seal_flag] = true
	check(d.dungeon("moon").is_open(p) and d.dungeon("star").is_open(p), "Dawn's seal opens both, in either order")
	check(not d.dungeon("citadel").is_open(p), "the citadel needs all three")
	p.quests_done[d.dungeon("moon").seal_flag] = true
	check(not d.dungeon("citadel").is_open(p), "two seals are not enough")
	p.quests_done[d.dungeon("star").seal_flag] = true
	check(d.dungeon("citadel").is_open(p), "three seals open the citadel")
	eq(d.dungeon("citadel").seal_flag, &"", "the citadel stores no seal")


func test_bands_per_mode() -> void:
	var d := RegionDef.by_key("skyreach")
	eq(Tuning.SKYREACH_LEVEL_BONUS.size(), Enums.Mode.size(), "one bonus per Enums.Mode")
	eq(d.field_band_for(Enums.Mode.NORMAL), Vector2i(54, 58), "field 54-58 on Normal")
	eq(d.dungeon_band_for_key("sun", Enums.Mode.NORMAL), Vector2i(55, 60), "Dawn 55-60")
	eq(d.dungeon_band_for_key("moon", Enums.Mode.NORMAL), Vector2i(58, 63), "Moonwell 58-63")
	eq(d.dungeon_band_for_key("star", Enums.Mode.NORMAL), Vector2i(58, 63), "Starfall 58-63")
	eq(d.dungeon_band_for_key("citadel", Enums.Mode.NORMAL), Vector2i(62, 68), "Citadel 62-68")
	eq(d.dungeon_band_for(Enums.Mode.NORMAL), Vector2i(62, 68), "the single-dungeon band is the citadel's")
	var cr := RegionDef.by_key("aetherworks")
	for m in Enums.Mode.size():
		check(d.field_band_for(m).x > cr.field_band_for(m).y, "above region 3's field, mode %d" % m)


func test_opens_after_the_crucible() -> void:
	var d := RegionDef.by_key("skyreach")
	var p := PlayerProgress.new()
	check(not d.is_open(p), "shut on a new save")
	p.dungeon_records[BlightrootHollow.ID] = {"best_time": 1.0, "best_mode": 0}
	check(not d.is_open(p), "the Hollow alone does not open it")
	p.dungeon_records[AetherworksField.CRUCIBLE_ID] = {"best_time": 1.0, "best_mode": 0}
	check(d.is_open(p), "the Crucible's clear opens it")


func test_entry_fixture_and_field_placeholder() -> void:
	var d := RegionDef.by_key("skyreach")
	var p := SaveService.load_progress(d.entry_fixture())
	check(p != null, "the fixture loads: %s" % d.entry_fixture())
	check(p.dungeon_records.has(AetherworksField.CRUCIBLE_ID) and d.is_open(p), "the Crucible is cleared, so the region is open")
	var l := TileLayout.new(SkyreachField.MAP, SkyreachField.ORIGIN_COL, SkyreachField.TOP_Z + (SkyreachField.MAP.size() - 1) * TileLayout.CELL, "")
	for ch in ["C", "w", "E"]:
		eq(l.find(ch).size(), 1, "one %s on the map" % ch)


func test_portal_door_goals_and_old_saves() -> void:
	var d := RegionDef.by_key("skyreach")
	var old := PlayerProgress.new()   # an old-format save: no seals, no records, nothing of region 4
	check(not d.is_open(old), "shut until the Crucible is cleared")
	check(d.unlock_text != "", "says why")
	old.dungeon_records[AetherworksField.CRUCIBLE_ID] = {"best": 600.0, "best_mode": 0}
	check(d.is_open(old), "open after the Crucible")
	check(d.dungeon("sun").is_open(old) == false and d.dungeon("moon").is_open(old) == false, "sanctum doors shut on an old save")
	var cit := d.dungeon("citadel")
	check(not cit.is_open(old), "the citadel needs all three seals")
	old.quests_done[SkyreachField.SEAL_DAWN] = true
	old.quests_done[SkyreachField.SEAL_MOONWELL] = true
	check(not cit.is_open(old), "two seals are not enough")
	old.quests_done[SkyreachField.SEAL_STARFALL] = true
	check(cit.is_open(old), "three seals open it")
	for id in [&"skyreach_stone", &"skyreach_trial", &"seal_dawn", &"seal_moonwell", &"seal_starfall"]:
		var g := Goals.find(id)
		check(not g.is_empty() and g.hidden, "%s is a hidden goal" % id)
	var fresh := PlayerProgress.new()
	check(not Goals.is_visible(fresh, Goals.find(&"seal_dawn")), "hidden until met")
	check(Goals.value(fresh, Goals.find(&"seal_dawn")) == 0, "an old save reads 0")
