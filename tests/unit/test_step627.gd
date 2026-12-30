extends TestCase
## Step 627 (docs/PLAN-weapon-impact.md, A3): every melee family bites, by its weight, and a charged blow lands as hard as the finisher.


func test_every_melee_family_bites_and_nothing_else() -> void:
	for family: String in SliceContent.FAMILIES:
		eq(BlowFeel.bites(family), not SliceContent.weapon(family).ranged, "%s bites if it is swung" % family)


func test_the_hold_follows_the_weight() -> void:
	for family: String in BlowFeel.BITE:
		var w := SliceContent.weapon(family)
		var hold: float = BlowFeel.BITE[family][0]
		if w.weight() == 0:
			check(hold <= 0.035, "%s is light: %.3f s is almost no hold" % [family, hold])
			check(hold <= w.swing_time * 0.2, "%s swings every %.2f s: %.3f s is too long" % [family, w.swing_time, hold])
		else:
			check(hold >= 0.07 and hold <= 0.12, "%s holds %.3f s" % [family, hold])


## Alpha to Omega: the whole stop (hit pause and held pose) and the kick of the camera.
func test_a_charged_blow_lands_as_hard_as_the_finisher() -> void:
	for family: String in BlowFeel.BITE:
		var w := SliceContent.weapon(family)
		var set_ := MoveSets.of(family)
		var hold: float = BlowFeel.BITE[family][0] * BlowFeel.BIG
		var fin: float = MoveSets.length(set_.finisher, w.swing_time * 1.6)
		var chg: float = MoveSets.charge_length(set_.charge)
		var fin_held := BlowFeel.held(hold, (fin - CreatureModel.contact_time(set_.finisher, fin)) * BlowFeel.DONE)
		var chg_held := BlowFeel.held(hold, (chg - CreatureModel.contact_time(set_.charge, chg)) * BlowFeel.DONE)
		for scale: float in [Tuning.FINISH_SCALE_BASE, Tuning.FINISH_SCALE_MAX]:
			var p := BlowFeel.pause(w.hitstop, true, scale, false) * Tuning.HITSTOP_SCALE
			var fin_all := minf(p, ImpactFeel.PAUSE_MAX) + fin_held
			var chg_all := minf(p + BlowFeel.lost(family, set_.charge, chg), ImpactFeel.PAUSE_MAX) + chg_held
			check(chg_all >= fin_all - 0.0005, "%s: charged stops %.0f ms, its finisher %.0f" % [family, chg_all * 1000.0, fin_all * 1000.0])
		if w.weight() == 2:
			near(BlowFeel.lost(family, set_.charge, chg), 0.0, 0.0005, "%s: no longer pause on a heavy weapon" % family)
