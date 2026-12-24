extends TestCase
## Step 154 (Builds B4, GDD 22 / 06): weapon mastery perks (unlock by tech, active slots) and rolled perks.

func _drop(rarity: Enums.Rarity = Enums.Rarity.COMMON) -> Dictionary:
	return {"rarity": rarity, "stat_roll": 1.0, "prime": false, "chip_slots": 0, "affixes": 0}


func test_every_family_has_four_mastery_and_three_rolled() -> void:
	for fam in SliceContent.known_families():
		eq(WeaponPerks.mastery(fam).size(), 4, fam + " mastery")
		eq(WeaponPerks.pool(fam).size(), 3, fam + " rolled")
		for id in WeaponPerks.mastery(fam) + WeaponPerks.pool(fam):
			check(WeaponPerks.display_name(id) != "" and WeaponPerks.describe(id) != "", "%s has text" % id)
			var r := WeaponPerks.rule(id)
			check(BuildEvents.ALL.has(r.trigger) and r.effect.has("kind"), "%s is a valid rule" % id)


func test_unlock_thresholds() -> void:
	var fam := "Rapier"
	eq(WeaponPerks.unlocked(fam, 0.0).size(), 0)
	eq(WeaponPerks.unlocked(fam, 149.0).size(), 0)
	eq(WeaponPerks.unlocked(fam, 150.0).size(), 1)
	eq(WeaponPerks.unlocked(fam, 400.0).size(), 2)
	eq(WeaponPerks.unlocked(fam, 800.0).size(), 3)
	eq(WeaponPerks.unlocked(fam, 1300.0).size(), 4)


func test_active_slot_rule() -> void:
	var g := GearItem.of_weapon(SliceContent.weapon("Rapier"))
	var m := WeaponPerks.mastery("Rapier")
	eq(g.active_mastery(100.0).size(), 0, "nothing unlocked, nothing active")
	eq(g.active_mastery(150.0), [m[0]], "a fresh slot uses the first unlocked perk")
	check(g.pick_mastery(0, m[1], 400.0), "pick an unlocked perk")
	eq(g.active_mastery(1300.0), [m[1]], "one slot: the pick is the only active perk")
	check(not g.pick_mastery(0, m[3], 400.0), "a locked perk can't be picked")
	eq(g.active_mastery(150.0), [m[0]], "a pick that is locked again falls back")
	g.mastery.append(&"")
	check(g.pick_mastery(1, m[1], 1300.0), "same perk in slot 2 moves it")
	eq(g.mastery[0], &"", "the other slot let it go")
	eq(g.active_mastery(1300.0).size(), 2, "two slots, two different perks")
	check(g.active_mastery(1300.0)[0] != g.active_mastery(1300.0)[1], "they differ")


func test_drops_roll_and_second_slot() -> void:
	var r := rng(154)
	var seconds := 0
	for fam in SliceContent.FAMILIES:
		for i in 10:
			var it: GearItem = LootFactory._gear(r, GearItem.of_weapon(SliceContent.weapon(fam)), _drop())["item"]
			check(WeaponPerks.pool(fam).has(it.perk), fam + " rolls from its pool")
			eq(it.mastery.size(), 1, "common drops have one slot")
	for i in 400:
		var e: GearItem = LootFactory._gear(r, GearItem.of_weapon(SliceContent.weapon("Spear")), _drop(Enums.Rarity.EPIC))["item"]
		if e.mastery.size() == 2:
			seconds += 1
	check(seconds > 10 and seconds < 100, "Epic drops rarely have a second slot (%d of 400)" % seconds)
	var armor: GearItem = LootFactory._gear(r, GearItem.of_armor(SliceContent.armor("Bark Plate")), _drop())["item"]
	check(ArmorPerks.pool("Bark Plate").has(armor.perk), "armor still rolls its own perks")


func test_saves() -> void:
	var g := GearItem.of_weapon(SliceContent.weapon("Lance"), Enums.Rarity.EPIC)
	g.perk = WeaponPerks.pool("Lance")[0]
	g.mastery = [WeaponPerks.mastery("Lance")[2], WeaponPerks.mastery("Lance")[0]]
	var d := SaveService._gear_to(g)
	var back := SaveService._gear_from(d)
	eq(back.perk, g.perk, "rolled perk round trips")
	eq(back.mastery, g.mastery, "mastery picks round trip")
	d["wperk"] = "nonsense"
	d["mastery"] = ["nonsense", "rapier_counterpoint"]
	back = SaveService._gear_from(d)
	eq(back.perk, &"", "an unknown rolled id loads as none")
	eq(back.mastery, [&"", &""], "unknown or foreign mastery ids load as no pick")
	d = SaveService._gear_to(g)
	d.erase("wperk")
	d.erase("mastery")
	d["bought"] = false
	back = SaveService._gear_from(d)
	check(WeaponPerks.pool("Lance").has(back.perk), "an old dropped weapon rolls one on load")
	eq(back.mastery, [&""], "old weapons have one empty slot")
	d["bought"] = true
	eq(SaveService._gear_from(d).perk, &"", "an old bought weapon stays plain")


func test_rules_follow_tech_and_fire() -> void:
	var g := GearItem.of_weapon(SliceContent.weapon("Rapier"))
	g.perk = WeaponPerks.pool("Rapier")[1]
	eq(WeaponPerks.rules_for(g, 0.0).size(), 1, "the rolled perk works from the start")
	eq(WeaponPerks.rules_for(g, 150.0).size(), 2, "mastery adds a rule when unlocked")
	var rl: Dictionary = WeaponPerks.rules_for(g, 150.0)[0]
	eq(rl.source, WeaponPerks.SOURCE)
	# A mastery rule runs through BuildEvents: Counterpoint's dodge leaves the attacker Exposed.
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	((Engine.get_main_loop() as SceneTree).root).add_child(e)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	((Engine.get_main_loop() as SceneTree).root).add_child(pc)
	pc.global_position = Vector3(900, 0, 900)
	e.global_position = Vector3(901, 0, 900)
	pc.build.add_rule(WeaponPerks.rule(WeaponPerks.mastery("Rapier")[0]))
	pc.build.fire(BuildEvents.DODGE, {"enemy": e, "result": {}})
	check(e.statuses.has(Enums.Status.EXPOSED), "a dodge leaves the attacker Exposed")
