extends TestCase


func test_stat_block_at_level() -> void:
	var base := StatBlock.make(150, 60, 70, 95, 55, 55, 75)
	var growth := StatBlock.make(14, 4, 3, 3, 2, 2, 2)
	var s := StatBlock.at_level(base, growth, 10)
	near(s.hp, 150 + 14 * 9)
	near(s.strength, 70 + 3 * 9)
	near(StatBlock.at_level(base, growth, 1).hp, 150)


func test_xp_curve() -> void:
	eq(Leveling.xp_to_next(1), 50)
	eq(Leveling.xp_to_next(2), 152)
	eq(Leveling.xp_to_next(10), 1991)
	eq(Leveling.xp_to_next(Tuning.LEVEL_CAP), 0)


func test_add_xp_levels_up_and_caps() -> void:
	var st := {"level": 1, "xp": 0}
	eq(Leveling.add_xp(st, 50), 1)
	eq(st.level, 2)
	eq(st.xp, 0)
	Leveling.add_xp(st, 100000000)
	eq(st.level, Tuning.LEVEL_CAP)
	eq(st.xp, 0)


func test_tech_gain_formula() -> void:
	near(TechProgress.gain_per_hit(true, 1, 1, false), 6.0, 0.0001, "specialty doubles")
	near(TechProgress.gain_per_hit(false, 30, 30, false), 3.0 * 0.66, 0.0001)
	near(TechProgress.gain_per_hit(false, 61, 61, false), 0.75, 0.0001)
	near(TechProgress.gain_per_hit(false, 30, 10, false), 3.0 * 0.66 * 0.25, 0.0001, "weak enemies floor at 0.25")
	near(TechProgress.gain_per_hit(false, 10, 40, false), 3.0 * 1.5, 0.0001, "strong enemies cap at 1.5")
	near(TechProgress.gain_per_hit(false, 1, 1, true), 1.5, 0.0001, "blocked = half")


func test_tech_cap_and_gating() -> void:
	var t := TechProgress.new()
	check(t.can_equip(Enums.WeaponType.SLASH, Enums.Grade.ALPHA), "Alpha is always usable")
	check(not t.can_equip(Enums.WeaponType.SLASH, Enums.Grade.BETA), "Beta needs 150")
	for i in 25:
		t.add_hit(Enums.WeaponType.SLASH, true, 1, 1)
	near(t.get_tech(Enums.WeaponType.SLASH), 150.0)
	check(t.can_equip(Enums.WeaponType.SLASH, Enums.Grade.BETA), "150 unlocks Beta")
	check(not t.can_equip(Enums.WeaponType.BLUNT, Enums.Grade.BETA), "tech is per type")
	for i in 2000:
		t.add_hit(Enums.WeaponType.SLASH, true, 1, 50)
	near(t.get_tech(Enums.WeaponType.SLASH), Tuning.TECH_CAP)
	eq(t.dominant_type(), Enums.WeaponType.SLASH)


func test_tech_roundtrip() -> void:
	var t := TechProgress.new()
	t.add_hit(Enums.WeaponType.SHOT, false, 1, 1)
	var t2 := TechProgress.new()
	t2.from_dict(t.to_dict())
	near(t2.get_tech(Enums.WeaponType.SHOT), 3.0)


func test_difficulty_scaling() -> void:
	eq(Difficulty.enemy_level(1, 15, 20, Enums.Mode.NORMAL), 15, "clamped to band top")
	eq(Difficulty.enemy_level(5, 15, 1, Enums.Mode.NORMAL), 5, "clamped to band bottom")
	eq(Difficulty.enemy_level(1, 15, 20, Enums.Mode.HARD), 55)
	eq(Difficulty.enemy_level(1, 15, 20, Enums.Mode.VERY_HARD), 95)
	near(Difficulty.overload_hp_mult(10), 5.2338, 0.001)
	near(Difficulty.overload_dmg_mult(10), 2.5937, 0.001)
	near(Difficulty.overload_xp_mult(10), 2.2)
	near(Difficulty.overload_shard_mult(10), 2.5)
	check(is_finite(Difficulty.overload_hp_mult(500)), "endless Overload stays finite")
	near(Difficulty.coop_hp_mult(4), 3.25)


func test_shardkeeper_costs() -> void:
	eq(Shardkeeper.stat_cost(0), 20)
	eq(Shardkeeper.stat_cost(3), 160)
	eq(Shardkeeper.ko_loss(105), 10)
