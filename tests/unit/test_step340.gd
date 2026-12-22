extends TestCase
## Step 340 (PLAN-region4 row R4-24): the Zenith Sovereign's rewards: its uniques, Blightseed pool and chances, goals, records.


func test_blightseed_chances_follow_gdd_11() -> void:
	var b := &"zenith_sovereign"
	check(BlightSeeds.chance(b, 60, Enums.Mode.NORMAL) == 0.0, "Normal never")
	check(BlightSeeds.chance(b, 49, Enums.Mode.HARD) == 0.0, "below level 50 never")
	check(is_equal_approx(BlightSeeds.chance(b, 50, Enums.Mode.HARD), 0.06), "Hard 6%")
	check(is_equal_approx(BlightSeeds.chance(b, 60, Enums.Mode.VERY_HARD), 0.10), "Very Hard 10%")
	check(is_equal_approx(BlightSeeds.chance(b, 60, Enums.Mode.NIGHTMARE, 4), 0.11), "Overload 4: 10% + 1%")
	check(is_equal_approx(BlightSeeds.chance(b, 60, Enums.Mode.NIGHTMARE, 500), 0.25), "capped at 25%")
	check(BlightSeeds.chance(&"sluiceguard", 60, Enums.Mode.HARD) == 0.0, "no pool, no seed")
	check(Tuning.SEED_CHANCE.size() == Enums.Mode.size(), "one chance per mode")


func test_pool_is_its_own_and_rolls_stay_in_it() -> void:
	var pool := BlightSeeds.pool(&"zenith_sovereign")
	check(pool.size() >= 2 and pool.size() <= 3, "2-3 types")
	check(pool != BlightSeeds.pool(&"spire_leviathan"), "not the Leviathan's pool")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var got := 0
	for i in 400:
		var t := BlightSeeds.roll(rng, &"zenith_sovereign", 60, Enums.Mode.VERY_HARD)
		if t != &"":
			got += 1
			check(pool.has(t), "from the pool")
	check(got > 15 and got < 70, "about 10%% of 400 (got %d)" % got)
	check(BlightSeeds.roll(rng, &"zenith_sovereign", 60, Enums.Mode.NORMAL) == &"", "Normal rolls none")


func test_uniques_goals_and_records() -> void:
	check(BossUniques.of_boss(&"zenith_sovereign").size() == 2, "two uniques")
	check(BossUniques.boss_for_kind("Zenith Sovereign") == &"zenith_sovereign", "kind finds its key")
	var ids: Array = Goals.all().map(func(g): return g.id)
	for id in [&"zenith_sovereign", &"sovereign_crownless", &"citadel_hard", &"citadel_fast"]:
		check(ids.has(id), "goal %s" % id)
	check(Records.TIMES.has(SkyreachField.CITADEL_ID), "the citadel has record times")
	check(Tuning.ZENITH_CORE != Tuning.STAR_CORE, "its own core")
