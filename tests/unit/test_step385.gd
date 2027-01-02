extends TestCase
## Step 385 (Hard pass): the early regions' end bosses catch up above Normal; topples stay a share of the fight.


func _made(kind: String, mode: Enums.Mode) -> Enemy:
	var e := SliceContent.make_enemy(kind)
	e.setup(kind, 66, Enums.Variant.NORMAL, 3, mode)
	return e


func test_early_bosses_gain_hp_only_above_normal() -> void:
	for kind in Tuning.EARLY_BOSS_HP:
		var n := _made(kind, Enums.Mode.NORMAL)
		for m in [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
			var h := _made(kind, m)
			var plain: float = n.max_hp * Tuning.MODE_ENEMY_HP[m]
			near(h.max_hp / plain, Tuning.EARLY_BOSS_HP[kind] * Tuning.by_mode(Tuning.BOSS_HP, kind, m), 0.01, "%s HP on mode %d" % [kind, m])
			near(h.break_max / h.max_hp, n.break_max / n.max_hp, 0.001, "%s: as many topples a fight" % kind)
			near(Compendium.enemy_numbers(kind, 66, m).hp / h.max_hp, 1.0, 0.01, "the Compendium agrees on %s" % kind)
			ModelLibrary.discard(h)
		n.free()
	near(Difficulty.early_boss_mult("Specimen Zero", Enums.Mode.HARD), 1.0, 0.001, "later bosses are left alone")
