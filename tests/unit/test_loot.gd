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
		check(LootRoller.grade_for(r, 200, Enums.Mode.VERY_HARD) >= Enums.Grade.ZETA, "capped at Omega, may shift once")


func test_boss_drops() -> void:
	var lr := LootRoller.new()
	var r := rng()
	for i in 200:
		var drops := lr.roll_drops(r, "boss", 15, Enums.Mode.NORMAL)
		eq(drops.size(), 3)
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
