extends TestCase
## Step 372: one-handed swings use one arm, and Magmaul's run bounds instead of pattering.


func test_free_arm_stays_out_of_the_swing() -> void:
	for fam in MoveSets.FAMILIES:
		var s: Dictionary = MoveSets.FAMILIES[fam]
		if s.has("shot") or s.get("dual", false) or ModelLibrary.TWO_HAND_GRIP.has(fam):
			continue
		for action in s.combo + [s.finisher, s.windup, s.charge]:
			for k in CreatureModel.keys_of(action):
				check(float(k[1].get("off", 0.0)) > -1.4, "%s %s: the free arm isn't raised with the weapon" % [fam, action])


func test_magmaul_bounds() -> void:
	var m := ModelLibrary.build(&"magmaul", Color.WHITE, Enums.Element.FIRE)
	var leg := m.legs[0].position.y
	var c := CreatureModel.gait_cycle(6.4, leg, m.run_duty, m.run_swing)
	var plain := CreatureModel.gait_cycle(6.4, leg)
	check(c.cadence < 4.0, "a heavy run, not a patter (%.1f steps/s, was %.1f)" % [c.cadence, plain.cadence])
	# Planted feet still move at exactly the body's speed.
	var sweep: float = c.stride * c.duty * 2.0
	var a := leg * sin(CreatureModel.leg_pose(0.0, c.duty, sweep, leg).x)
	var b := leg * sin(CreatureModel.leg_pose(c.duty * 0.999, c.duty, sweep, leg).x)
	near(a - b, 6.4 * c.duty * 2.0 / c.cadence, 0.01, "no foot sliding")
	m.free()
