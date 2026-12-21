extends TestCase
## Step 336 (PLAN-region4 row R4-25): Skyreach's resistance chips, materials, star-mural studies and old saves.


func test_every_sanctum_has_its_resistance_element() -> void:
	check(SkyLoot.sanctum_element(SkyreachField.DAWN_ID) == Enums.Element.FIRE, "Dawn: Fire")
	check(SkyLoot.sanctum_element(SkyreachField.MOONWELL_ID) == Enums.Element.WATER, "Moonwell: Water")
	check(SkyLoot.sanctum_element(SkyreachField.STARFALL_ID) == Enums.Element.THUNDER, "Starfall: Thunder")
	check(SkyLoot.sanctum_element(&"drowned_spire") == Enums.Element.NEUTRAL, "other dungeons: none")


func test_sanctum_chests_hold_their_chip_and_others_none() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var got := 0
	for i in 400:
		var d := SkyLoot.chest_chip(rng, SkyreachField.MOONWELL_ID, Enums.Mode.NORMAL)
		if not d.is_empty():
			got += 1
			var c: ChipDef = d.item
			check(c.family == ChipDef.Family.RESIST and c.element == Enums.Element.WATER, "a Water resistance chip")
	check(got > 80 and got < 200, "about %d%% of chests (%d/400)" % [roundi(Tuning.SKY_RESIST_CHEST_CHANCE * 100), got])
	check(SkyLoot.chest_chip(rng, &"drowned_spire", Enums.Mode.NORMAL).is_empty(), "no chip outside a sanctum")
	check(Tuning.SKY_RESIST_GRADE.size() == Enums.Mode.size(), "one chip grade per mode")


func test_shop_stock_follows_progress() -> void:
	var p := PlayerProgress.new()
	check(SkyLoot.shop_chips(p).is_empty(), "nothing before Skyreach")
	p.met_kinds[&"Cloudmaw"] = true
	check(SkyLoot.shop_chips(p).size() == 1, "Fire once its creatures are met")
	p.quests_done[SkyreachField.SEAL_DAWN] = true
	var els: Array = SkyLoot.shop_chips(p).map(func(c): return c.element)
	check(els.has(Enums.Element.FIRE) and els.has(Enums.Element.WATER) and els.has(Enums.Element.THUNDER), "all three after the Dawn seal")
	var s := Shop.chip_shop(false, false, SkyLoot.shop_chips(p))
	check(s.entries.size() >= SliceContent.shop_chips().size() + 3, "the Chip Shop stocks them")


func test_seals_and_cores_are_distinct_materials() -> void:
	var ids := [Tuning.SUN_SEAL, Tuning.MOON_SEAL, Tuning.STAR_SEAL, Tuning.SUN_CORE, Tuning.MOON_CORE, Tuning.STAR_CORE]
	var seen := {}
	for i in ids:
		check(not seen.has(i), "%s is unique" % i)
		seen[i] = true


func test_star_murals_study_region_4_kinds() -> void:
	for k in LabStudy.SKY_KINDS:
		check(LabStudy.line(k) != "", "%s has a line" % k)
		check(EnemyProfiles.lookup(k).size() > 0, "%s is a real kind" % k)
	var p := PlayerProgress.new()
	var m := LabTerminal.apply(p, {"kind": "mural", "target": "Skyrake", "text": "A mural."})
	check(p.studied.has("Skyrake") and m.contains("+10%"), "a mural studies")
	LabStudy.bind(p)
	near(LabStudy.mult("Skyrake"), 1.1, 0.0001, "+10% to that kind")
	near(LabStudy.mult("Cloudmaw"), 1.0, 0.0001, "and only to it")
	var back := SaveService.from_dict(SaveService.to_dict(p))
	check(back.studied.has("Skyrake"), "the study survives a save")
	LabStudy.bind(PlayerProgress.new())


func test_old_saves_load_without_the_new_fields() -> void:
	var old := SaveService.to_dict(PlayerProgress.new())
	old.erase("studied")
	old["materials"] = {}
	var p := SaveService.from_dict(old)
	check(p.studied.is_empty(), "no studies")
	check(SkyLoot.shop_chips(p).is_empty(), "no sky stock")
