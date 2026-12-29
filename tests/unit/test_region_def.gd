extends TestCase
## Step 122: the region descriptor (RegionDef), the loud EnemyProfiles.of, the commander/underling
## profile flags and an old-format save that still resolves its region.


func test_saltmere_def_holds_todays_numbers() -> void:
	var d := RegionDef.saltmere()
	eq(d.id, SaltmereFlats.ID, "the saved region id is unchanged")
	eq(d.key, "saltmere", "the bot flag's key")
	eq(d.dungeon_band, Vector2i(3, 17), "the Spire's band (step 209: was 1-15)")
	eq(d.field_band, Vector2i(3, 8), "the field's band (step 209: was 1-6)")
	eq(d.records_id, DrownedSpire.ID, "records id is the dungeon's")
	eq(d.mode_key, DrownedSpire.ID, "the mode_unlocked key")
	eq(d.siege_flag, GateSiege.FLAG, "the siege flag")
	eq(d.siege.waves, GateSiege.WAVES, "the siege waves")
	eq(d.siege.phase_elites, GateSiege.PHASE_ELITE, "the phase elites")
	eq(d.siege.lanes, 3, "three lanes")
	eq(d.siege.heart, &"rotbloom", "the Rotbloom heart")
	eq(d.event_recipe(&"burrow"), "burrow_ambush", "events resolve to recipes")
	check(RegionDef.by_id(SaltmereFlats.ID) != null and RegionDef.by_key("saltmere") != null, "registry finds it")
	check(RegionDef.by_key("nope") == null and RegionDef.by_id(&"nope") == null, "unknown: null")


func test_portal_entry_keeps_its_keys() -> void:
	var e := RegionDef.saltmere().portal_entry()
	for k in ["id", "name", "gate_stone", "gate_name", "desc"]:
		check(e.has(k), "portal entry has %s" % k)
	eq(e.gate_stone, SaltmereFlats.WAYSTONE_ID, "the gate stone")


func test_siege_reads_the_slot() -> void:
	var s := GateSiege.new()
	eq(s.waves, GateSiege.WAVES, "defaults are region 1's constants")
	eq(s.total_waves(), GateSiege.WAVES.size(), "total waves")
	s.waves = [[{"lane": 0, "kind": "Gristlehop", "count": 2}]]
	eq(s.total_waves(), 1, "a slot with one wave")
	eq(s.wave_entries(3)[0].count, 4 + Tuning.extra_bodies(&"siege"), "extra waves repeat the last with one more each (and step 570's one)")
	s.free()


func test_unknown_kind_has_no_profile() -> void:
	check(EnemyProfiles.lookup("Nope").is_empty(), "lookup of an unknown kind is empty")
	check(not EnemyProfiles.lookup("Gristlehop").is_empty(), "a real kind has one")


func test_every_authored_kind_has_a_profile() -> void:
	var kinds := {}
	for k in Encounter.ROLES:
		kinds[k] = true
	for k in load("res://scripts/world/test_arena.gd").ENEMY_KINDS:
		kinds[k] = true
	for rid in Encounter.RECIPES:
		var r: Dictionary = Encounter.RECIPES[rid]
		for w in r.get("waves", []):
			for en in w:
				kinds[en.kind] = true
		for pool in r.get("pools", []):
			for w in pool:
				for en in w:
					kinds[en.kind] = true
		for k in r.get("extras", []):
			kinds[k] = true
	for d in RegionDef.all():
		for w in d.siege.get("waves", []):
			for en in w:
				kinds[en.kind] = true
		for k in d.siege.get("phase_elites", {}).values():
			kinds[k] = true
	for k in kinds:
		check(not EnemyProfiles.lookup(k).is_empty(), "%s has a profile" % k)


func test_commander_and_underling_flags() -> void:
	check(EnemyProfiles.is_commander("Warcaller"), "Warcaller is a commander")
	check(not EnemyProfiles.is_commander("Gristlehop"), "Gristlehop is not")
	eq(EnemyProfiles.underling_duty("Warden"), &"ward", "Warden shields")
	eq(EnemyProfiles.underling_duty("Mender"), &"mend", "Mender heals")
	eq(EnemyProfiles.underling_duty("Warcaller"), &"", "a commander is no underling")
	for k in Encounter.ROLES:
		eq(Encounter.role(k) == "underling", EnemyProfiles.underling_duty(k) != &"", "%s: role and duty agree" % k)
		eq(Encounter.role(k) == "commander", EnemyProfiles.is_commander(k), "%s: role and flag agree" % k)


func test_old_save_still_resolves_its_region() -> void:
	var d := SaveService.to_dict(PlayerProgress.new())
	for k in ["gate_return", "dungeon_records"]:
		d.erase(k)
	var p := SaveService.from_dict(d)
	check(p.gate_return.is_empty() or p.gate_return is Dictionary, "an old save has no gate return")
	check(p.dungeon_mode_cleared(Enums.Mode.NORMAL, RegionDef.saltmere().mode_key), "Normal is always open")
	check(not p.dungeon_mode_cleared(Enums.Mode.HARD, RegionDef.saltmere().mode_key), "Hard stays locked")
	var g := GateReturn.sanitize({"region": String(SaltmereFlats.ID)})
	check(RegionDef.by_id(StringName(g.get("region", SaltmereFlats.ID))) != null, "a Saltmere gate return resolves")


func test_default_profile_kinds_are_explicit() -> void:
	for k in EnemyProfiles.DEFAULT_PROFILE_KINDS:
		check(EnemyProfiles.lookup(k).is_empty(), "%s has no entry of its own" % k)
		eq(EnemyProfiles.of(k), EnemyProfiles.DATA["Gristlehop"], "%s runs on Gristlehop's profile on purpose" % k)
