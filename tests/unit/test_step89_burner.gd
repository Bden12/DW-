extends TestCase
## Step 89 (W1): the Burner is 20% slower and every hit 15% lighter, and no grade or chip stacks twice.


func test_burner_slowed_and_lightened() -> void:
	var b := SliceContent.weapon("Burner")
	near(b.swing_time, 0.375, 0.0001, "0.3 s / 0.8 between shots")
	near(b.damage_scale, 0.765, 0.0001, "hits land at 76.5% (0.85, then 10% more)")
	near(SliceContent.weapon("Scattergun").damage_scale, 1.0, 0.0001, "other families are untouched")


func test_burn_tick_follows_one_hit_not_a_stack() -> void:
	var s := StatusEffects.new()
	for i in 6:
		s.apply_from_hit(Enums.Status.BURN, 100.0)   # six pellets in a row
	eq(s.stacks(Enums.Status.BURN), 1, "a burn refreshes, it never stacks")
	near(s.tick(1.01), 25.0, 0.01, "one tick = 25% of one hit")


func test_grade_scales_burner_once() -> void:
	var a := SliceContent.weapon("Burner", Enums.Grade.ALPHA).atk()
	var g := SliceContent.weapon("Burner", Enums.Grade.GAMMA).atk()
	near(g / a, float(Tuning.GRADE_BASE_ATK[2]) / float(Tuning.GRADE_BASE_ATK[0]), 0.0001, "Gamma = grade table ratio, once")
