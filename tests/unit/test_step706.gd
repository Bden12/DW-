extends TestCase
## Step 706 (docs/reviews/2027-01-01-materials.md, stage B): 35 materials on Normal become 4, each with one job, and an
## older save keeps the worth of what it held.


func _old_save() -> Dictionary:
	var p := PlayerProgress.new()
	p.inventory.add_gear(SliceContent.prime_longblade())
	p.inventory.add_gear(SliceContent.prime_longblade())
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	d.gear[0]["prime_points"] = 95.0
	d.gear[1]["prime_points"] = 20.0
	d["materials"] = {"comp_longblade": 3, "comp_double_head_axe": 2, "spire_core": 2, "gloam_core": 1, "zenith_core": 1, "bog_spore": 9, "lab_scrap": 5}
	d["items_held"] = {"sapstone_0": 2, "sapstone_1": 1, "sapstone_2": 1, "target_chest": 1}
	return d


func test_an_older_save_keeps_its_worth() -> void:
	var p := SaveService.from_dict(_old_save())
	eq(Materials.count(p, Materials.PARTS), 5 * Materials.PARTS_PER_COMPONENT + 12, "5 components, and 115 fodder points")
	eq(Materials.count(p, Materials.HEART), 4, "every boss core, one for one")
	eq(Sapstones.count(p), 2 + 3 + 9, "Rough, Clear and Radiant at 1, 3 and 9")
	eq(Materials.count(p, Tuning.LAB_SCRAP), 5, "what stays, stays")
	eq(p.items_held, {&"target_chest": 1}, "no old stones left")
	check(not p.inventory.materials.keys().any(func(k): return String(k).begins_with("comp_") or String(k).ends_with("_core") or String(k) == "bog_spore"), "no old ids left")


func test_loading_it_again_changes_nothing() -> void:
	var p := SaveService.from_dict(_old_save())
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(q.inventory.materials, p.inventory.materials, "counted once")
	eq(JSON.stringify(SaveService.to_dict(q)), JSON.stringify(SaveService.to_dict(p)))


func test_the_first_prime_is_for_the_weapon_in_hand() -> void:
	var p := PlayerProgress.new()
	eq(SliceContent.first_prime(p).weapon.family, "Longblade", "bare hands: as before")
	for fam in SliceContent.FAMILIES:
		p.equipment.weapon = GearItem.of_weapon(SliceContent.weapon(fam))
		var g := SliceContent.first_prime(p)
		check(g.prime and g.weapon.family == fam and g.grade() == Enums.Grade.ALPHA, fam)


func test_every_main_boss_warden_pays_the_same_heart() -> void:
	for id in FaultWardens.DATA:
		var c: Dictionary = FaultWardens.DATA[id].core
		check(c == FaultWardens.BELL_SHARD or c.item == Materials.HEART, String(id))


func test_the_materials_page_shows_what_you_have_met() -> void:
	var pc: PlayerController = own(PlayerController.new())
	pc.progress = PlayerProgress.new()
	pc.form = SliceContent.form(&"cindrel")
	var p := pc.progress
	var names := func(): return GameMenus._materials_page(null, pc).filter(func(r): return not r.get("header", false)).map(func(r): return String(r.text).get_slice("  ×", 0))
	eq(names.call(), ["Weapon Parts", "Prime Heart", "Sapstone"], "a new player's three")
	p.inventory.add_material(Tuning.LAB_SCRAP)
	p.unlock_mode(Enums.Mode.HARD)
	eq(names.call(), ["Weapon Parts", "Prime Heart", "Sapstone", "Lab Scrap", "Blightseeds", "Aether Cores"])
	p.equipment.weapon = SliceContent.prime_longblade()
	var row: Dictionary = GameMenus._materials_page(null, pc)[1]
	check(String(row.tag).contains("dismantling weapons") and String(row.desc).contains("to +1: 10"), str(row))


func test_dismantling_pays_no_gold_and_the_forge_page_says_the_price() -> void:
	var pc: PlayerController = own(PlayerController.new())
	pc.progress = PlayerProgress.new()
	pc.form = SliceContent.form(&"cindrel")
	var g := SliceContent.prime_longblade()
	g.prime_level = 2
	pc.progress.inventory.add_gear(g)
	pc.progress.inventory.add_material(Materials.PARTS, 38)
	var rows := GameMenus._forge_item(null, pc, g)
	eq(rows[0].text, "Weapon Parts 38 / 58  ·  Prime Heart 0 / 1")
	eq(rows[1].tag, "short of 20 Weapon Parts + 1 Prime Heart")
	check(String(rows[1].desc).contains("main boss"), "and where the Heart comes from")
