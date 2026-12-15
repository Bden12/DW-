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
	eq(n, 3)
	eq(Enums.MODE_NAMES.size(), n)
	eq(Tuning.MODE_ENEMY_HP.size(), n)
	eq(Tuning.MODE_ENEMY_DMG.size(), n)
	eq(Tuning.PRIME_CHANCE.size(), n)
	eq(Tuning.GRADE_MODE_BONUS.size(), n)
	eq(Tuning.VARIANT_ODDS.size(), n)
	eq(Tuning.AFFINITY_ODDS.size(), n)


func test_very_hard_steps_up() -> void:
	var m := Enums.Mode.VERY_HARD
	check(GateSiege.walker_speed_mult(m) > GateSiege.walker_speed_mult(Enums.Mode.HARD), "siege walkers faster")
	check(GateSiege.walker_speed_mult(Enums.Mode.NORMAL) == 1.0, "Normal unchanged")
	check(SpireLeviathan.gap_mult(m) < SpireLeviathan.gap_mult(Enums.Mode.HARD), "Leviathan gaps shorter")
	check(SpireLeviathan.max_mires(m) > SpireLeviathan.max_mires(Enums.Mode.HARD), "more mire on Very Hard")
	check(Difficulty.mode_hp_mult(m) > Difficulty.mode_hp_mult(Enums.Mode.HARD), "more HP")
