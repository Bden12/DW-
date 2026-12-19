extends TestCase


func test_variant_odds_and_caps() -> void:
	var o := VariantRoller.odds(Enums.Mode.NORMAL)
	near(o[0], 0.05)
	near(o[1], 0.0125)
	near(o[2], 0.004)
	var capped := VariantRoller.odds(Enums.Mode.NORMAL, 1000)
	near(capped[1], Tuning.VARIANT_CAP_ELITE)
	near(capped[2], Tuning.VARIANT_CAP_SUPER)


func test_variants_get_physically_bigger() -> void:
	eq(Tuning.VARIANT_SIZE.size(), Enums.Variant.size())
	near(Tuning.VARIANT_SIZE[Enums.Variant.NORMAL], 1.0)
	for v in range(1, Tuning.VARIANT_SIZE.size()):
		check(Tuning.VARIANT_SIZE[v] > Tuning.VARIANT_SIZE[v - 1], "rank %d bigger than rank %d" % [v, v - 1])
	check(Tuning.VARIANT_SIZE[Enums.Variant.ELITE] >= 1.4, "elites are clearly bigger")


func test_variant_distribution() -> void:
	var r := rng()
	var counts := [0, 0, 0, 0]
	var n := 200000
	for i in n:
		counts[VariantRoller.roll(r, Enums.Mode.NORMAL)] += 1
	near(counts[Enums.Variant.RARE] / float(n), 0.05, 0.003, "rare share")
	near(counts[Enums.Variant.ELITE] / float(n), 0.0125, 0.0015, "elite share")
	near(counts[Enums.Variant.SUPER_ELITE] / float(n), 0.004, 0.0008, "super elite share")


func test_no_mythic_on_normal() -> void:
	var lr := LootRoller.new()
	eq(lr.rarity_weights(Enums.Mode.NORMAL, 0, 0, {})[Enums.Rarity.MYTHIC], 0.0)
	check(lr.rarity_weights(Enums.Mode.HARD, 0, 0, {})[Enums.Rarity.MYTHIC] > 0.0, "mythic on hard")
	var r := rng()
	for i in 20000:
		check(lr.roll_rarity(r, Enums.Mode.NORMAL) != Enums.Rarity.MYTHIC, "no mythic on normal")


func test_rarity_floor() -> void:
	var lr := LootRoller.new()
	var r := rng()
	for i in 5000:
		check(lr.roll_rarity(r, Enums.Mode.NORMAL, 0, Enums.Rarity.EPIC) >= Enums.Rarity.EPIC, "floor respected")


func test_pity_grows_and_resets() -> void:
	var lr := LootRoller.new()
	var r := rng()
	lr.roll_rarity(r, Enums.Mode.NORMAL, 0, 0, {Enums.Rarity.LEGENDARY: 0.0})
	near(lr.pity_bonus, Tuning.PITY_PER_MISS)
	lr.roll_rarity(r, Enums.Mode.NORMAL, 0, Enums.Rarity.LEGENDARY)
	near(lr.pity_bonus, 0.0, 0.0, "reset after legendary")


func test_rarity_distribution_roughly_matches_weights() -> void:
	var lr := LootRoller.new()
	var r := rng(99)
	var counts := [0, 0, 0, 0, 0]
	var n := 100000
	for i in n:
		counts[lr.roll_rarity(r, Enums.Mode.NORMAL)] += 1
	near(counts[0] / float(n), 0.70, 0.02, "common share")
	near(counts[1] / float(n), 0.22, 0.02, "rare share")
	# pity lifts legendary a little above its 1.4% base
	check(counts[3] / float(n) > 0.014 and counts[3] / float(n) < 0.03, "legendary share %f" % (counts[3] / float(n)))


func test_grade_from_level_and_mode() -> void:
	var r := rng()
	for i in 500:
		var g := LootRoller.grade_for(r, 30, Enums.Mode.NORMAL)
		check(g == Enums.Grade.GAMMA or g == Enums.Grade.BETA, "lv30 normal → Gamma (or Beta)")
	for i in 500:
		eq(LootRoller.grade_for(r, 5, Enums.Mode.NORMAL), Enums.Grade.ALPHA)
	for i in 500:
		check(LootRoller.grade_for(r, 200, Enums.Mode.VERY_HARD) in [Enums.Grade.DELTA, Enums.Grade.EPSILON], "step 276: Very Hard tops out at Epsilon, may shift once")


func test_boss_drops() -> void:
	var lr := LootRoller.new()
	var r := rng()
	for i in 200:
		var drops := lr.roll_drops(r, "boss", 15, Enums.Mode.NORMAL)
		check(drops.size() >= 2 and drops.size() <= 3, "boss rolls 3 x DROP_VOLUME, rounded at random")
		for d in drops:
			check(d.rarity >= Enums.Rarity.RARE, "boss floor is Rare")
			var slots: Array = Tuning.CHIP_SLOTS[d.rarity]
			check(d.chip_slots >= slots[0] and d.chip_slots <= slots[1], "chip slots in range")


func test_prime_upgrade_math() -> void:
	eq(PrimeUpgrade.fodder_needed(1), 100)
	eq(PrimeUpgrade.fodder_needed(10), 3981)
	near(PrimeUpgrade.atk_mult(0), 1.15)
	near(PrimeUpgrade.atk_mult(10), 1.84)
	check(PrimeUpgrade.needs_material(3), "+3 needs material")
	check(not PrimeUpgrade.needs_material(4), "+4 doesn't")
	eq(PrimeUpgrade.effects_unlocked(6), 2)
	var fodder := [{"grade": Enums.Grade.BETA, "rarity": Enums.Rarity.EPIC}]   # 20 × 4 = 80
	check(not PrimeUpgrade.can_upgrade(0, fodder, false), "80 < 100")
	fodder.append({"grade": Enums.Grade.ALPHA, "rarity": Enums.Rarity.RARE})   # +20
	check(PrimeUpgrade.can_upgrade(0, fodder, false), "100 is enough for +1")
	check(not PrimeUpgrade.can_upgrade(2, [{"grade": 6, "rarity": 4}], false), "+3 blocked without material")
	check(not PrimeUpgrade.can_upgrade(10, [{"grade": 6, "rarity": 4}], true), "max level")


func test_drop_volume_cut_25_percent_per_mode() -> void:
	eq(Tuning.DROP_VOLUME.size(), Enums.Mode.size(), "one volume per mode")
	var lr := LootRoller.new()
	var r := rng()
	for m in Enums.Mode.size():
		var normal := 0
		var elite := 0
		var boss_min := 99
		for i in 4000:
			normal += lr.roll_drops(r, "normal", 10, m).size()
			elite += lr.roll_drops(r, "elite", 10, m).size()
			boss_min = mini(boss_min, lr.roll_drops(r, "boss", 10, m).size())
		near(normal / 4000.0, 0.12 * Tuning.DROP_VOLUME[m], 0.02, "normal kills keep the volume")
		near(elite / 4000.0, maxf(1.0, Tuning.DROP_TABLE.elite.rolls * Tuning.DROP_VOLUME[m]), 0.06, "elites keep the volume (never under one)")
		check(boss_min >= 1, "a guaranteed table never drops nothing")


func test_leech_chips_are_rarer() -> void:
	var r := rng()
	var counts := {}
	for i in 6000:
		var c := LootFactory.random_chip(r, Enums.Mode.NORMAL)
		counts[c.family] = counts.get(c.family, 0) + 1
	var leech: int = counts.get(ChipDef.Family.LEECH, 0)
	var power: int = counts.get(ChipDef.Family.POWER, 0)
	check(leech > 0 and leech < power * 0.6, "leech %d vs power %d" % [leech, power])


func test_no_heal_rules_in_the_trees() -> void:   # step 195: leech is chips-only now
	for path in ["passive_trees", "element_trees", "ascendancy"]:
		var txt := FileAccess.get_file_as_string("res://scripts/progression/%s.gd" % path)
		check(txt != "" and not txt.contains('"kind": "heal"'), "%s has no heal rule" % path)
	eq(SliceContent.relics().filter(func(x): return x.id == &"bloodtithe").size(), 1)


## Step 204: wider rolls with the same middle as before; the item says where its roll sits.
func test_wider_rolls_same_middle() -> void:
	var old_mid := [0.95, 1.0, 1.05, 1.10, 1.15]
	for r in Enums.Rarity.values():
		var lo: float = Tuning.STAT_ROLL[r][0]
		var hi: float = Tuning.STAT_ROLL[r][1]
		near((lo + hi) / 2.0, old_mid[r], 0.0001, "rarity %d keeps its middle" % r)
		check(hi - lo >= 0.19, "rarity %d spread is wide" % r)
	near((Tuning.AFFIX_ROLL[0] + Tuning.AFFIX_ROLL[1]) / 2.0, 1.0)
	var g := GearItem.of_weapon(SliceContent.weapon("Rifle"), Enums.Rarity.EPIC)
	g.stat_roll = Tuning.STAT_ROLL[Enums.Rarity.EPIC][1]
	near(g.roll_quality(), 1.0)
	check(g.roll_line().contains("top roll"), g.roll_line())
	g.stat_roll = Tuning.STAT_ROLL[Enums.Rarity.EPIC][0]
	near(g.roll_quality(), 0.0)
	check(not g.roll_line().contains("top roll"), "a low roll isn't a top roll")
	g.stat_roll = 5.0
	near(g.roll_quality(), 1.0, 0.0001, "clamped")
