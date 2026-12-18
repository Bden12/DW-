extends TestCase
## Step 223 (plan row R3-18): region 3's loot and build pieces: the lab chips, Insulated, the three lab relics and
## their uniques, schematics (unlock, craft, saves), the lab shop stock and the lab drop band.


func _root() -> Node3D:
	var r := Node3D.new()
	Engine.get_main_loop().root.add_child(r)
	return r


func _robot(root: Node3D) -> Enemy:
	var e := SliceContent.make_enemy("Gristlehop")
	e.setup("Gristlehop", 20, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
	e.profile = e.profile.duplicate()
	e.profile["family"] = &"robot"
	e.can_leash = false
	root.add_child(e)
	return e


func _worn(p: PlayerProgress, key: StringName, grade: int, armor := true) -> void:
	var g: GearItem = p.equipment.core if armor else p.equipment.weapon
	if g == null:
		g = GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.COMMON, 2)
		p.equipment.core = g
	g.set_chip_slots(2)
	g.chips[0] = ChipDef.make(ChipDef.Family.TRIGGER, grade, Enums.Element.NEUTRAL, key)


func test_lab_chips_read_back_and_never_drop_outside_the_lab() -> void:
	var p := PlayerProgress.new()
	_worn(p, &"grounding", 1)
	near(p.equipment.lab_chip(&"grounding"), 0.5, 0.0001, "a Beta Grounding chip halves Shock")
	near(p.equipment.lab_chip(&"plate_breaker"), 0.0, 0.0001, "and no Plate Breaker is worn")
	var r := rng(7)
	for i in 400:
		var c := LootFactory.random_chip(r, Enums.Mode.NORMAL, Enums.Element.NEUTRAL, false)
		check(not (c.family == ChipDef.Family.TRIGGER and Tuning.TRIGGER_CHIPS[c.trig].get("lab", false)), "no lab chip outside the lab band")
	var lab := 0
	for i in 400:
		var c2 := LootFactory.random_chip(r, Enums.Mode.NORMAL, Enums.Element.NEUTRAL, true)
		if c2.family == ChipDef.Family.TRIGGER and Tuning.TRIGGER_CHIPS[c2.trig].get("lab", false):
			lab += 1
	check(lab > 40, "the lab band drops lab chips (%d / 400)" % lab)
	check(PlayerProgress.new().lab_open() == false, "the lab stock is closed on a fresh save")
	var shop := Shop.chip_shop(false, true)
	check(shop.entries.size() == Shop.chip_shop(false, false).entries.size() + 3, "the lab shop adds three chips")


func test_plate_breaker_adds_to_the_chip() -> void:
	var root := _root()
	var plain := _robot(root)
	var bonus := _robot(root)
	plain.receive({"damage": 100, "crit": false, "blocked": false, "wtype": -1}, null)
	bonus.receive({"damage": 100, "crit": false, "blocked": false, "wtype": -1, "plate_bonus": 0.6}, null)
	var total: float = plain.max_hp * float(Tuning.ROBOT.plate_share)
	near(float(RobotRules.plates(plain).hp), total - 100.0, 0.5, "100 chips 100 of the plates")
	near(float(RobotRules.plates(bonus).hp), total - 160.0, 0.5, "Plate Breaker chips 60% more")
	root.free()


func test_insulated_halves_the_first_laser_hit_every_8_seconds() -> void:
	var root := _root()
	var pl := PlayerController.new()
	root.add_child(pl)
	pl.progress = PlayerProgress.new()
	var core := GearItem.of_armor(SliceContent.armor("Tide Mail"), Enums.Rarity.COMMON, 1)
	core.perk = &"insulated"
	pl.progress.equipment.core = core
	check(ArmorPerks.valid("Tide Mail", &"insulated"), "Tide Mail can roll Insulated")
	near(pl.laser_taken_mult(), 0.5, 0.0001, "the first laser hit is halved")
	near(pl.laser_taken_mult(), 1.0, 0.0001, "the second, inside 8 s, is not")
	pl._perk_cd[&"insulated"] = 0.0
	near(pl.laser_taken_mult(), 0.5, 0.0001, "and again once the cooldown is over")
	root.free()


func test_grounding_shortens_shock_on_you() -> void:
	var root := _root()
	var pl := PlayerController.new()
	root.add_child(pl)
	pl.progress = PlayerProgress.new()
	pl.apply_status(Enums.Status.SHOCK)
	var plain: float = pl.statuses.time_left(Enums.Status.SHOCK)
	pl.statuses.active.clear()
	_worn(pl.progress, &"grounding", 1)
	pl.apply_status(Enums.Status.SHOCK)
	var cut: float = pl.statuses.time_left(Enums.Status.SHOCK)
	check(plain > 0.0, "a plain Shock has a time (%s)" % plain)
	check(cut < plain * 0.75, "Grounding cuts it (%s vs %s)" % [cut, plain])
	root.free()


func test_lab_relics_and_uniques_exist_and_are_rules() -> void:
	for id in [&"arc_coil", &"meltdown_cell", &"scrappers_hook"]:
		var found := SliceContent.relics().filter(func(r): return r.id == id)
		eq(found.size(), 1, "%s exists once" % id)
		check(found[0].slot == 2 and not found[0].rules().is_empty(), "%s is a slot-2 rule" % id)
		check(found[0].boss == &"", "%s is not a boss unique" % id)
	for b in [&"specimen_zero", &"patient_nine", &"custodian"]:
		check(not BossUniques.of_boss(b).is_empty(), "%s has a unique" % b)
	eq(BossUniques.of_boss(&"specimen_zero").size(), 2, "two for Specimen Zero")


func test_arc_coil_chains_shock_and_scrappers_hook_scraps_the_wreck() -> void:
	var root := _root()
	var pl := PlayerController.new()
	root.add_child(pl)
	pl.progress = PlayerProgress.new()
	var a := _robot(root)
	var b := _robot(root)
	b.global_position = a.global_position + Vector3(3, 0, 0)
	BuildEvents.chain_status(pl, a, Enums.Status.SHOCK, 6.0)
	check(b.statuses.has(Enums.Status.SHOCK), "Arc Coil chains Shock to the robot 3 m away")
	check(not a.statuses.has(Enums.Status.SHOCK), "and not back onto the source")
	var wreck := RobotWreck.leave(a)
	check(wreck != null, "the robot leaves a wreck")
	BuildEvents.scrap_wreck(pl, a, 12)
	check(wreck == null or not is_instance_valid(wreck) or wreck.scrapped or wreck.is_queued_for_deletion(), "Scrapper's Hook scraps it")
	eq(pl.progress.shards_carried, 12, "and pays its shards")
	root.free()


func test_meltdown_cell_blasts_around_the_target() -> void:
	var root := _root()
	var pl := PlayerController.new()
	root.add_child(pl)
	var a := _robot(root)
	var b := _robot(root)
	b.global_position = a.global_position + Vector3(2, 0, 0)
	var before := b.hp
	BuildEvents.reaction_blast(pl, a, 50.0, 3.0)
	check(b.hp < before, "a robot within 3 m takes the second blast")
	root.free()


func test_schematics_unlock_craft_and_round_trip() -> void:
	eq(Schematics.ids().size(), 8, "about eight schematics")
	for id in Schematics.ids():
		var d: Dictionary = Schematics.DATA[id]
		check(ArmorPerks.valid(d.family, d.perk), "%s's perk can be carried by %s" % [id, d.family])
	var p := PlayerProgress.new()
	eq(Schematics.blocker(p, &"insulated_plate"), "no schematic", "locked until found")
	check(Schematics.unlock(p, &"insulated_plate"), "unlocks")
	check(not Schematics.unlock(p, &"insulated_plate"), "once")
	check(not Schematics.unlock(p, &"nonsense"), "an unknown id learns nothing")
	check(Schematics.blocker(p, &"insulated_plate").begins_with("needs"), "then it needs scrap")
	p.inventory.materials[Tuning.LAB_SCRAP] = Tuning.SCHEMATIC_COST.scrap
	p.shards_carried = Tuning.SCHEMATIC_COST.shards
	var r := rng(3)
	var g := Schematics.craft(p, r, &"insulated_plate")
	check(g != null, "crafts")
	eq(g.perk, &"insulated", "the perk is fixed")
	eq(g.armor.family, "Bark Plate", "in its family")
	eq(int(p.inventory.materials.get(Tuning.LAB_SCRAP, 0)), 0, "scrap spent")
	eq(Shardkeeper.total(p), 0, "shards spent")
	check(p.inventory.gear.has(g), "in the bag")
	check(Schematics.craft(p, r, &"insulated_plate") == null, "and a second craft is blocked without more scrap")
	var back := SaveService.from_dict(SaveService.to_dict(p))
	check(back.schematics.has(&"insulated_plate"), "the schematic set survives a save")
	var old := SaveService.to_dict(p)
	old.erase("schematics")
	eq(SaveService.from_dict(old).schematics.size(), 0, "an older save has none")
