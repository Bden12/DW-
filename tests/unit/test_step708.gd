extends TestCase
## Step 708 (the weapon review of 1 Jan 2027): the Warhammer and Double-Head Axe hit harder, the Rapier, Scattergun and Burner softer.
## Worked out at Hard's start (STR 452, a Longblade's ATK 122): STR is most of a hit, so only damage_scale and combo move a family.

const STR := 452.0
const ATK := 122.0


## Damage a second on one target, before tech and defence: the combo, its finisher's extra hit, crits. A gun: every pellet lands.
func _single(family: String) -> float:
	var w := SliceContent.weapon(family)
	var hit := (ATK * w.atk_mod / (Tuning.MELEE_ATK_BONUS if w.ranged else 1.0) + STR) * w.damage_scale * w.pellets
	var sum := 0.0
	for m in w.combo:
		sum += m
	var beats := float(w.combo.size())
	if not w.ranged:
		var extra: float = {Enums.WeaponType.SLASH: Tuning.FINISH_WAVE_POWER, Enums.WeaponType.PIERCE: Tuning.FINISH_SPIKE_POWER,
			Enums.WeaponType.FORCE: Tuning.FINISH_PALM_POWER}.get(w.type, Tuning.FINISH_QUAKE_POWER)
		sum += w.combo[-1] * extra
		beats += 0.6   # a finisher's longer swing
	return hit * sum / (beats * w.swing_time) * (1.0 + Tuning.archetype_spd(family)) * (1.0 + w.crit_chance * (w.crit_mult - 1.0))


func test_the_five_numbers() -> void:
	eq(SliceContent.weapon("Warhammer").combo, [1.2, 1.35, 2.0] as Array[float], "plain blows up; a charged one doesn't read the combo")
	near(SliceContent.weapon("Warhammer").damage_scale, 1.0, 0.0001, "so this stays at 1")
	for row in [["Double-Head Axe", 1.15], ["Rapier", 0.9], ["Scattergun", 0.7], ["Burner", 0.62]]:
		near(SliceContent.weapon(row[0]).damage_scale, row[1], 0.0001, row[0])


func test_nobody_else_moved() -> void:
	for f in SliceContent.FAMILIES:
		if not f in ["Double-Head Axe", "Rapier", "Scattergun", "Burner", "Wand"]:
			near(SliceContent.weapon(f).damage_scale, 1.0, 0.0001, f)


func test_the_order_on_one_target() -> void:
	var blade := _single("Longblade")
	check(_single("Warhammer") / blade > 0.62, "the Warhammer was 59%% of a Longblade: %.2f" % (_single("Warhammer") / blade))
	check(_single("Double-Head Axe") / blade > 0.70, "the Double-Head Axe was 65%%: %.2f" % (_single("Double-Head Axe") / blade))
	check(_single("Rapier") < _single("Twinblades"), "the Rapier's reach and dodge cost it something beside the Twinblades")
	check(_single("Rapier") > blade, "but it still out-hits a Longblade up close")
	check(_single("Scattergun") / blade < 1.3, "every pellet point blank was 165%% (its double load left out): %.2f" % (_single("Scattergun") / blade))
	check(_single("Burner") < blade, "the Burner was 119%%: %.2f" % (_single("Burner") / blade))
