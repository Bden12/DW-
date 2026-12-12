extends TestCase
## Step 59 (GDD 21 §5, V3/V4): spell weight, element looks, status effects on bodies.


func test_weight_bolt_small_nova_big() -> void:
	var bolt := SliceContent.spell(&"ember_bolt")
	var nova := SliceContent.spell(&"flare_burst")
	check(SpellFx.weight(bolt) < 0.5, "a bolt is small")
	check(SpellFx.weight(nova) >= 0.6, "a burst is big")
	check(SpellFx.weight(nova) > SpellFx.weight(bolt) + 0.2, "and clearly bigger")


func test_every_element_has_a_look() -> void:
	for e in Enums.Element.values():
		var l := SpellFx.look(e)
		check(l.has("core") and l.has("edge"), "element %d has colours" % e)


func test_status_effects_exist_only_for_the_visual_ones() -> void:
	for k in [Enums.Status.SHOCK, Enums.Status.CHILL, Enums.Status.NUMB, Enums.Status.POISON]:
		var p := SpellFx.status_effect(k, 1.5, 0.4)
		check(p != null and p.amount <= 8, "%s has a small effect" % Enums.STATUS_NAMES[k])
		if p:
			p.free()
	check(SpellFx.status_effect(Enums.Status.WEAKEN, 1.5, 0.4) == null, "Weaken keeps to its label")


func test_status_effect_follows_the_status() -> void:
	var c := Combatant.new()
	c.statuses.apply(Enums.Status.POISON, 5.0, 1.0, true)
	c._sync_status_fx()
	check(c._status_fx.has(Enums.Status.POISON), "bubbles while poisoned")
	c.statuses.active.clear()
	c._sync_status_fx()
	check(c._status_fx.is_empty(), "gone when it ends")
	c.free()
