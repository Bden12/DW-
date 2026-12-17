extends TestCase
## Step 187 (docs/PLAN-vfx.md V6/V7): every status has a look on the body, at most two debuffs
## are drawn at once, buffs always show, and an ended status lets go of its effect.


func test_every_status_has_a_look() -> void:
	for k in Enums.Status.values():
		if k == Enums.Status.NONE:
			continue
		check(SpellFx.STATUS_LOOK.has(k) or StatusFx.has_look(k), "%s has a look" % Enums.STATUS_NAMES[k])


func test_at_most_two_debuffs_and_every_buff() -> void:
	var S := Enums.Status
	var shown := StatusFx.shown([S.WEAKEN, S.CHILL, S.EXPOSED, S.BURN, S.RALLIED, S.HASTENED])
	check(shown.size() == 4, "two debuffs and two buffs: %s" % [shown])
	check(S.EXPOSED in shown and S.BURN in shown, "the debuffs that matter most win")
	check(not S.WEAKEN in shown and not S.CHILL in shown, "the rest wait")
	check(S.RALLIED in shown and S.HASTENED in shown, "buffs always show")


func test_new_status_effect_follows_the_status() -> void:
	var c := Combatant.new()
	c.statuses.apply(Enums.Status.BIND, 5.0, 1.0, true)
	c._sync_status_fx()
	check(c._status_fx.get(Enums.Status.BIND) is Node3D, "bands while bound")
	c.statuses.active.clear()
	c._sync_status_fx()
	check(c._status_fx.is_empty(), "let go when it ends")
	c.free()
