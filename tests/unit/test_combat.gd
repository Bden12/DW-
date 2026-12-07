extends TestCase


func test_elem_mult_matches_gdd_table() -> void:
	near(DamageCalc.elem_mult(0), 1.0)
	near(DamageCalc.elem_mult(200), 0.6667, 0.001)
	near(DamageCalc.elem_mult(400), 0.5)
	near(DamageCalc.elem_mult(-200), 2.0)
	near(DamageCalc.elem_mult(-900), 2.0, 0.0001, "resistance floors at -200")


func test_tech_mult() -> void:
	near(DamageCalc.tech_mult(0), 1.0)
	near(DamageCalc.tech_mult(3000), 2.5)


func test_physical_damage() -> void:
	# (20 + 70) × 1 × 1 × 100/(100+100) × 1 = 45
	near(DamageCalc.physical(20, 70, 0, 1.0, 100, 0), 45.0)
	# tech 2000 doubles it
	near(DamageCalc.physical(20, 70, 2000, 1.0, 100, 0), 90.0)


func test_spell_damage_uses_spirit() -> void:
	# (40 + 60) × 1 × 100/(100+100) = 50
	near(DamageCalc.spell(40, 60, 0, 100, 0), 50.0)
	check(DamageCalc.spell(40, 60, 0, 300, 0) < 50.0, "more spirit, less spell damage")


func test_block_chance_clamps() -> void:
	near(DamageCalc.block_chance(100, 100), 1.0 / 3.0)
	near(DamageCalc.block_chance(0, 100), Tuning.BLOCK_MIN)
	near(DamageCalc.block_chance(1000, 10), Tuning.BLOCK_MAX)


func test_roll_block_rate_and_unblockable() -> void:
	var r := rng()
	var blocks := 0
	var n := 20000
	for i in n:
		if DamageCalc.roll(r, 100, true, 100, 100).blocked:
			blocks += 1
	near(blocks / float(n), 1.0 / 3.0, 0.02, "block rate")
	for i in 2000:
		check(not DamageCalc.roll(r, 100, false, 1000, 1).blocked, "unblockable never blocks")


func test_blocked_hit_deals_20_percent_and_min_1() -> void:
	var r := rng()
	for i in 500:
		var hit := DamageCalc.roll(r, 100, true, 1000, 1)
		if hit.blocked:
			check(hit.damage >= 19 and hit.damage <= 21, "blocked ≈ 20, got %d" % hit.damage)
	eq(DamageCalc.roll(r, 0.01, false).damage, 1, "minimum damage")
