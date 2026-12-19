extends TestCase
## P1: Very Hard unlocks after the Leviathan falls on Hard, and every mode-indexed table has 3 entries.


func test_unlock_chain() -> void:
	var p := PlayerProgress.new()
	check(not p.mode_unlocked(Enums.Mode.HARD), "Hard locked at the start")
	check(not p.mode_unlocked(Enums.Mode.VERY_HARD), "Very Hard locked at the start")
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NORMAL)
	check(p.mode_unlocked(Enums.Mode.HARD), "Hard opens after Normal clear")
	check(not p.mode_unlocked(Enums.Mode.VERY_HARD), "Very Hard stays locked after Normal")
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.HARD)
	check(p.mode_unlocked(Enums.Mode.VERY_HARD), "Very Hard opens after Hard clear")


func test_tables_have_three_entries() -> void:
	var n := Enums.Mode.size()
	eq(n, 4)
	eq(Enums.MODE_NAMES.size(), n)
	eq(Tuning.MODE_ENEMY_HP.size(), n)
	eq(Tuning.MODE_ENEMY_DMG.size(), n)
	eq(Tuning.PRIME_CHANCE.size(), n)
	eq(Tuning.GRADE_MODE_BONUS.size(), n)
	eq(Tuning.MODE_TOP_GRADE.size(), n)
	eq(Tuning.MODE_LEVEL_LEAD.size(), n)
	eq(Tuning.VARIANT_ODDS.size(), n)
	eq(Tuning.AFFINITY_ODDS.size(), n)


func test_very_hard_steps_up() -> void:
	var m := Enums.Mode.VERY_HARD
	check(GateSiege.walker_speed_mult(m) > GateSiege.walker_speed_mult(Enums.Mode.HARD), "siege walkers faster")
	check(GateSiege.walker_speed_mult(Enums.Mode.NORMAL) == 1.0, "Normal unchanged")
	check(SpireLeviathan.gap_mult(m) < SpireLeviathan.gap_mult(Enums.Mode.HARD), "Leviathan gaps shorter")
	check(SpireLeviathan.max_mires(m) > SpireLeviathan.max_mires(Enums.Mode.HARD), "more mire on Very Hard")
	check(Difficulty.mode_hp_mult(m) > Difficulty.mode_hp_mult(Enums.Mode.HARD), "more HP")


func test_nightmare_unlock_and_step_up() -> void:
	var p := PlayerProgress.new()
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.HARD)
	check(not p.mode_unlocked(Enums.Mode.NIGHTMARE), "Nightmare needs a Very Hard clear")
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.VERY_HARD)
	check(p.mode_unlocked(Enums.Mode.NIGHTMARE), "Nightmare opens after Very Hard")
	var m := Enums.Mode.NIGHTMARE
	var vh := Enums.Mode.VERY_HARD
	check(Difficulty.mode_hp_mult(m) > Difficulty.mode_hp_mult(vh), "more HP")
	check(Difficulty.mode_dmg_mult(m) > Difficulty.mode_dmg_mult(vh), "more damage")
	check(GateSiege.walker_speed_mult(m) > GateSiege.walker_speed_mult(vh), "faster walkers")
	check(SpireLeviathan.gap_mult(m) < SpireLeviathan.gap_mult(vh), "shorter Leviathan gaps")
	check(SpireLeviathan.max_mires(m) > SpireLeviathan.max_mires(vh), "more mire")
	check(FloorHazard.dead_mult(m) < FloorHazard.dead_mult(vh), "shorter dead windows")
	check(FloorHazard.share_mult(m) > FloorHazard.share_mult(vh), "bigger trap hits")
	eq(Difficulty.enemy_level(1, 15, 20, m), 46, "Nightmare floor 46")
	check(VariantRoller.odds(m)[1] > VariantRoller.odds(vh)[1], "more Elites")
	check(DrownedSpire.sluice_wave(m).size() >= 3, "Sluiceguard room at its fullest")
