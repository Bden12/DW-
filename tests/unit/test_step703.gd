extends TestCase
## Steps 702-704, the critic's first three fixes (docs/reviews/2027-01-01-difficulty.md): the Leviathan never out-hits Hard's share on
## the modes above it, a boss's called Elites hit at half and the boss at more, and the Matriarch's own share isn't her brood's.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _made(kind: String, level: int, variant: int, mode: int) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, level, variant, 7, mode)
	own(e)
	return e


func test_the_tables_name_real_bosses_with_a_number_a_mode() -> void:
	for table in [Tuning.BOSS_ADD_DMG, Tuning.BOSS_OWN_DMG]:
		for k in table:
			check(SliceContent.BOSSES.has(k), "%s is a boss" % k)
			eq(table[k].size(), Enums.Mode.size(), "%s: one a mode" % k)
	eq(Tuning.LEVIATHAN_MODE_DMG.size(), Enums.Mode.size())
	eq(Tuning.MATRIARCH_DMG_MULT.size(), Enums.Mode.size())
	eq(DrownedSpire.SLUICE_ELITE_COUNT.size(), Enums.Mode.size())
	eq(Tuning.by_mode(Tuning.BOSS_ADD_DMG, "Solarch", 0), 1.0, "a boss it doesn't name keeps its own")


func test_own_blows_follow_the_table() -> void:
	for m in Enums.Mode.size():
		for k in Tuning.BOSS_OWN_DMG:
			near(_made(k, 30, Enums.Variant.NORMAL, m).dmg_mult, Difficulty.mode_dmg_mult(m) * Tuning.BOSS_OWN_DMG[k][m], 0.001, "%s on mode %d" % [k, m])
		near(_made("Solarch", 30, Enums.Variant.NORMAL, m).dmg_mult, Difficulty.mode_dmg_mult(m), 0.001, "nobody else, mode %d" % m)


func test_the_thornwarden_hits_at_least_twice_as_hard_on_every_mode() -> void:   # step 715 (owner)
	for m in Enums.Mode.size():
		check(Tuning.by_mode(Tuning.BOSS_OWN_DMG, "Thornwarden", m) >= 2.0, "mode %d" % m)


func test_called_elites_hit_at_the_bosses_share_and_the_rest_in_full() -> void:
	for k in ["Thornwarden", "Solarch"]:
		var boss := _made(k, 40, Enums.Variant.NORMAL, 0)
		_root().add_child(boss)
		var t := BossAdds.new()
		t.boss = boss
		own(t)
		var add: Enemy = t._maker("Gristlehop", Enums.Variant.ELITE, 5).call(Vector3(-900, 0, -900))
		var plain := _made("Gristlehop", 40, Enums.Variant.ELITE, 0)
		var share := Tuning.by_mode(Tuning.BOSS_ADD_DMG, k, 0)
		near(add.dmg_mult, plain.dmg_mult * share, 0.001, "%s's Elite" % k)
		near(add.raised_blow(30.0, true, 100.0), maxf(30.0, minf(30.0 * add.blow_mult(true), 100.0 * Tuning.BLOW_CAP * share)), 0.001, "and its cap comes down with it")
		add.free()


func test_a_bosss_own_hp_by_mode() -> void:   # step 710
	for m in Enums.Mode.size():
		near(Compendium.enemy_numbers("Thornwarden", 30, m).hp, _made("Thornwarden", 30, Enums.Variant.NORMAL, m).max_hp, 1.0, "Compendium and fight agree, mode %d" % m)
	check(Tuning.by_mode(Tuning.BOSS_HP, "Thornwarden", Enums.Mode.NORMAL) > 1.0, "the Thornwarden lasts longer on Normal")
	eq(Tuning.by_mode(Tuning.BOSS_HP, "Custodian", Enums.Mode.NORMAL), 1.0, "the others as they were")


func test_the_compendium_shows_the_same_blows() -> void:
	for k in ["Sluiceguard", "Thornwarden", "Custodian", "Spire Leviathan", "Gloam Matriarch", "Solarch"]:
		for m in Enums.Mode.size():
			near(Compendium.enemy_numbers(k, 30, m).dmg, _made(k, 30, Enums.Variant.NORMAL, m).dmg_mult, 0.001, "%s, mode %d" % [k, m])


func test_the_matriarchs_share_is_hers_alone() -> void:
	for m in Enums.Mode.size():
		var b := _made("Gloam Matriarch", 30, Enums.Variant.NORMAL, m)
		near(b.dmg_mult, Difficulty.mode_dmg_mult(m) * Tuning.MATRIARCH_DMG_MULT[m], 0.001)
		near(b.summon_dmg(), 1.0, 0.001, "her brood takes none of it, mode %d" % m)
