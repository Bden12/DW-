extends TestCase
## Step 512 (docs/PLAN-new-forms.md section 9): spells hit off WIS and the weapon's ATK, cost a share of the form's own MP, and weapon hits
## give MP back.


func _player(level: int = 20, form: StringName = &"pyrefang") -> PlayerController:
	var p := PlayerProgress.new()
	p.form_id = form
	p.level = level
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(form))
	TestCase.tree.root.add_child(pc)
	pc.recompute_stats(true)
	return pc


func _enemy() -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(100000, 0, 10, 50, 50, 10, 0), true)
	TestCase.tree.root.add_child(e)
	return e


func test_spell_formula() -> void:
	near(DamageCalc.player_spell(2.0, 60.0, 40.0, 1.0, 0.0, 100.0, 0.0), 100.0, 0.001, "(60 + 40) x 2, halved by 100 SPI")
	near(DamageCalc.player_spell(2.0, 60.0, 10.0, 4.0, 0.0, 100.0, 0.0), 100.0, 0.001, "a casting weapon's ATK counts for more")
	near(DamageCalc.player_spell(2.0, 60.0, 40.0, 1.0, 2000.0, 100.0, 0.0), 200.0, 0.001, "Cast tech multiplies")
	var share := func(fam: String) -> float: return SpellCaster.atk_share(SliceContent.weapon(fam))
	eq(share.call("Longblade"), Tuning.SPELL_ATK_SHARE)
	check(share.call("Staff") > share.call("Wand") and share.call("Wand") > share.call("Launcher"), "a staff feeds spells most, a wand more than a gun")


func test_a_better_weapon_makes_a_better_spell() -> void:
	var pc := _player()
	var e := _enemy()
	var bolt := SliceContent.spell(&"ember_bolt")
	bolt.status_chance = 0.0
	var hurt := []
	for grade in [Enums.Grade.ALPHA, Enums.Grade.DELTA]:
		pc.weapon_item = GearItem.of_weapon(SliceContent.weapon("Longblade", grade), Enums.Rarity.COMMON, 0)
		pc.weapon = pc.weapon_item.weapon
		var before := e.hp
		for i in 40:
			pc.spell_strike(e, bolt)
		hurt.append(before - e.hp)
	check(hurt[1] > hurt[0] * 1.3, "Delta over Alpha: %d against %d" % [hurt[1], hurt[0]])
	_done([pc, e])


func test_cost_is_a_share_of_the_forms_own_mp() -> void:
	var bolt := SliceContent.spell(&"ember_bolt")
	var last := 0.0
	for lv in [5, 40, 99]:
		var pc := _player(lv)
		near(pc.caster.form_mp, pc.form.stats_at(lv).mp, 0.001, "the form's MP, not the gear's")
		near(pc.caster.cost(bolt), roundf(pc.form.stats_at(lv).mp * Tuning.SPELL_MP[&"ember_bolt"]), 0.001)
		check(pc.caster.cost(bolt) > last, "dearer at Lv %d" % lv)
		last = pc.caster.cost(bolt)
		var casts := pc.caster.max_mp / pc.caster.cost(bolt)
		pc.caster.set_max_mp(pc.caster.max_mp * 1.5, true, pc.caster.form_mp)
		near(pc.caster.max_mp / pc.caster.cost(bolt), casts * 1.5, 0.001, "MP on gear buys more casts")
		_done([pc])


func test_weapon_hits_pay_mp_by_time_not_by_count() -> void:
	var c := SpellCaster.new()
	c.set_max_mp(1000, true, 200.0)
	c.mp = 0.0
	c.since_hit = 0.0
	c.on_weapon_hit()
	near(c.mp, 200.0 * Tuning.MP_PER_HIT_SEC * Tuning.MP_HIT_MAX_SECS, 0.001, "the first hit pays the most a hit can")
	c.on_weapon_hit()
	near(c.mp, 200.0 * Tuning.MP_PER_HIT_SEC * Tuning.MP_HIT_MAX_SECS, 0.001, "a second enemy in the same swing pays nothing more")
	c.mp = 0.0
	for i in 4:
		c.tick(0.25)
		c.on_weapon_hit()
	near(c.mp, 200.0 * Tuning.MP_PER_HIT_SEC, 0.001, "four quick hits in a second pay one second")
	c.mp = 0.0
	c.tick(1.0)
	c.on_weapon_hit()
	near(c.mp, 200.0 * Tuning.MP_PER_HIT_SEC, 0.001, "and so does one slow hit")


func test_a_landed_blow_pays_and_a_spell_does_not() -> void:
	var pc := _player()
	var e := _enemy()
	pc.caster.mp = 0.0
	pc.spell_strike(e, SliceContent.spell(&"ember_bolt"))
	eq(pc.caster.mp, 0.0, "a spell hit is not a weapon hit")
	pc.weapon_strike(e, 1.0, false)
	check(pc.caster.mp > 0.0, "a blow that lands gives MP")
	_done([pc, e])


func test_a_cast_never_pays_for_itself() -> void:
	var pc := _player()
	var bolt := SliceContent.spell(&"ember_bolt")
	for i in 5:
		pc.build.add_rule({"trigger": BuildEvents.SPELL_CAST, "effect": {"kind": "mp", "v": 0.2}, "source": &"tree"})
	check(pc.cast(bolt), "cast")
	near(pc.caster.max_mp - pc.caster.mp, pc.caster.cost(bolt) * (1.0 - Tuning.SPELL_REFUND_CAP), 0.01, "refunds stop at half the cost")
	pc.build.run_effect({"kind": "mp", "v": 1.0}, {})
	near(pc.caster.mp, pc.caster.max_mp, 0.01, "MP from anything else is not capped")
	_done([pc])


func test_haste_quickens_a_cast() -> void:
	var pc := _player()
	var bolt := SliceContent.spell(&"ember_bolt")
	var before := pc.cast_secs(bolt)
	check(before < bolt.cast_time, "SPD and the weapon's weight count")
	pc._spell_buffs[&"quickstep"] = 5.0
	check(pc.cast_secs(bolt) < before, "and so does Quickstep")
	near(SpellCaster.release_delay(bolt, 0.2), CreatureModel.contact_time("cast", 0.2), 0.0001, "the effect stays on the pose's contact frame")
	_done([pc])


func test_every_spell_has_its_numbers() -> void:
	for id in [&"ember_bolt", &"flare_burst", &"inferno_pillar", &"minor_mend"] + SliceContent.UTILITY_SPELLS + SliceContent.LEARNED_SPELLS:
		var s := SliceContent.spell(id)
		check(Tuning.SPELL_MP.has(id), "%s has a cost" % id)
		var hurts := s.shape in SpellDef.HARMFUL
		eq(s.mult > 0.0, hurts, "%s: damage only on damage spells" % id)


func _done(nodes: Array) -> void:
	for n in nodes:
		n.free()
