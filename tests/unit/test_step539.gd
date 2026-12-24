extends TestCase
## Step 539 (docs/PLAN-new-forms.md row A2): Ashveil's stats, gate, traits, tree and ascendancy at work, and Inferno Pillar.

const St := Enums.Status
const CAST := Enums.WeaponType.CAST


## An Ashveil holding `family`, with only these tree nodes' rules (and `extra`).
func _player(family: String = "Staff", nodes: Array = [], extra: Array = []) -> PlayerController:
	var p := PlayerProgress.new()
	p.form_id = &"ashveil"
	p.level = 30
	SliceContent.starter_kit(p)
	var w := GearItem.of_weapon(SliceContent.weapon(family))
	p.inventory.add_gear(w)
	p.equipment.equip(w, p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"ashveil"))
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.model = null
	pc.recompute_stats(true)
	pc.weapon.crit_chance = 0.0
	pc.rng.seed = 539
	pc.build.rng.seed = 539
	pc._sync_build_rules()
	pc.build.rules = []
	var t := PassiveTrees.for_form(&"ashveil")
	for id in nodes:
		for r in PassiveTree.node_rules(t.nodes[StringName(id)]):
			pc.build.add_rule(r)
	for r in extra:
		pc.build.add_rule(r)
	return pc


func _enemy(pc: PlayerController, at: float = 1.5, side: float = 0.0, hp: int = 10000000) -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(hp, 0, 10, 50, 50, 0, 0), true)
	own(e)
	TestCase.tree.root.add_child(e)
	e.add_to_group("enemies")
	e.global_position = pc.global_position + pc.forward() * at + pc.forward().cross(Vector3.UP) * side
	return e


func _bolt(burns := 0.0) -> SpellDef:
	var s := SliceContent.spell(&"ember_bolt")
	s.status_chance = burns
	return s


# --- The form ----------------------------------------------------------------------------------------

func test_stats_and_arms() -> void:
	var f := SliceContent.form(&"ashveil")
	for id in SliceContent.FORM_IDS:
		var o := SliceContent.form(id)
		if id != f.id and o.stage == Enums.Stage.ADVANCED:
			check(f.base_stats.wisdom > o.base_stats.wisdom and f.base_stats.mp > o.base_stats.mp and f.base_stats.hp < o.base_stats.hp, "more WIS and MP, less HP than %s" % id)
	for fam in SliceContent.FAMILIES:
		eq(f.is_specialist(fam), SliceContent.weapon(fam).type == CAST, fam)
	check(f.trains_spell(SliceContent.spell(&"frost_breath")), "every spell trains Cast fast")
	eq(f.spells.slice(0, 2), [&"ember_bolt", &"inferno_pillar"] as Array[StringName], "the new spell is in hand from the start")


func test_gate_and_lineage() -> void:
	var evo := SliceContent.ashveil_evolution()
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.level = 15
	p.record_clear(&"drowned_spire", 5000.0, Enums.Mode.NORMAL)
	p.tech.values[Enums.WeaponType.SLASH] = 2000.0
	check(not EvolutionService.can_evolve(evo, p, StatBlock.new()), "a blade master has not earned it")
	p.tech.values[CAST] = 150.0
	check(EvolutionService.can_evolve(evo, p, StatBlock.new()), "150 Cast")
	eq(PassiveTrees.lineage(&"ashveil"), [&"cindrel", &"ashveil"] as Array[StringName], "it keeps Cindrel's tree")


# --- Tree and traits ---------------------------------------------------------------------------------

## A wand hits about twice as often as a staff, so each payment is about half: the same MP a second.
func test_warm_ink() -> void:
	for fam in SliceContent.CASTER_ARMS:
		var pc := _player(fam, [], [FormTraits.signature(&"ashveil").rule])
		var e := _enemy(pc)
		for i in 4:
			pc.caster.mp = 0.0
			pc.caster._since_paid = 0.0
			pc.weapon_strike(e, 1.0, false)
			near(pc.caster.mp, pc.caster.max_mp * (0.03 * SliceContent.weapon(fam).swing_time / 0.5 if i == 3 else 0.0), 0.01, "%s hit %d" % [fam, i + 1])
		free_owned()


func test_brand() -> void:
	var pc := _player("Staff", ["brand_b", "key_0"])
	var e := _enemy(pc)
	near(pc.build.mod(BuildEvents.MOD_SPELL_DMG, {"enemy": e}), 0.0)
	pc.inflict(e, St.CHILL)
	pc.spell_strike(e, _bolt(1.0))
	check(e.statuses.has(St.BURN), "Carried Flame: Shatter leaves it Burning")
	near(pc.build.mod(BuildEvents.MOD_SPELL_DMG, {"enemy": e}), 0.1, 0.0001, "Fanned Embers")
	near(pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e}), -0.15, 0.0001, "the drawback")


func test_blood_ink_names_its_price() -> void:
	var pc := _player("Wand", ["key_1"])
	var s := pc.caster.spell_in(0)
	check(pc.spell_price(s).ends_with(" MP"), "with MP: %s" % pc.spell_price(s))
	pc.caster.mp = pc.caster.cost(s) * 0.5
	check(pc.spell_price(s).contains(" MP + ") and pc.spell_price(s).ends_with(" HP"), "half short: %s" % pc.spell_price(s))
	pc.caster.mp = 0.0
	var price := roundi(pc.max_hp * Tuning.BLOOD_CAST_HP * pc.caster.cost(s) / pc.caster.form_mp)
	eq(pc.spell_price(s), "%d HP" % price)
	var before := pc.hp
	check(pc.cast(s), "cast")
	near(before - pc.hp, price, 0.6, "and that is what it takes")
	pc.hp = 1.0
	check(pc.spell_price(s).ends_with(" MP"), "can't pay: the MP it needs")


func test_full_well_and_dry_quill() -> void:
	var pc := _player("Staff", ["key_2", "well_omen_3"])
	var e := _enemy(pc)
	var spells := func(at): return pc.build.mod(BuildEvents.MOD_SPELL_DMG, {"enemy": e, "mp_at": at})
	near(spells.call(0.8), 0.15)
	near(spells.call(0.5), 0.0)
	near(spells.call(0.2), -0.15)
	pc.caster.mp = pc.caster.max_mp * 0.4
	near(pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e}), 0.15)
	pc.caster.mp = pc.caster.max_mp
	near(pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e}), 0.0)


func test_kept_embers_pays_once_a_kill() -> void:
	var pc := _player("Staff", ["well_brand_3"])
	var e := _enemy(pc, 1.5, 0.0, 1)
	e.apply_status(St.BURN, 10.0)
	pc.caster.mp = 0.0
	pc.caster._since_paid = 0.0
	pc.weapon_strike(e, 50.0, false)
	check(e.is_dead(), "dead")
	near(pc.caster.mp, pc.caster.max_mp * 0.04, 0.01)


## The whole kit at once, with each weapon: nothing errors and the pieces that matter show.
func test_the_whole_kit_fires() -> void:
	for fam in SliceContent.CASTER_ARMS:
		var t := PassiveTrees.for_form(&"ashveil")
		var rules: Array = [FormTraits.signature(&"ashveil").rule] + FormTraits.minors(&"ashveil").map(func(m): return m.rule)
		var asc := Ascendancy.tree_for(&"ashveil")
		for id in asc.nodes:
			if not asc.nodes[id].rule.is_empty():
				rules.append(asc.nodes[id].rule)
		var pc := _player(fam, t.nodes.keys(), rules)
		pc.weapon.crit_chance = 0.5
		var e := _enemy(pc)
		var fired := {}
		pc.build.fired.connect(func(tr, _c): fired[tr] = int(fired.get(tr, 0)) + 1)
		for i in 16:
			pc.caster.mp = pc.caster.max_mp
			pc.caster._cooldowns.clear()
			pc._cast_lock = 0.0
			check(pc.cast(pc.caster.spell_in(i % 2)), "%s: cast %d" % [fam, i])
			pc.inflict(e, St.CHILL)
			e.remove_meta(&"react_until")
			pc.spell_strike(e, _bolt(1.0))
			pc.weapon_strike(e, 1.0, false)
		check(int(fired.get(BuildEvents.REACTION, 0)) > 4, "%s: reactions" % fam)
		check(pc.statuses.has(St.HASTENED), "%s: Rising Smoke" % fam)
		check(pc.build.timed.any(func(t): return t.mod == BuildEvents.MOD_DMG_TAKEN and is_equal_approx(t.v, -0.1)), "%s: Smoke Veil" % fam)
		check(pc.chip_dmg_t > 0.0, "%s: Two inks or Foretold" % fam)
		free_owned()


## Step 543: Smoke Veil used to raise a barrier, and with one up Cindrel's Mana Coal takes 25% off every spell: MP never ran out.
func test_its_casts_never_hold_mana_coal_open() -> void:
	var rules := PassiveTrees.for_form(&"ashveil").nodes.values().map(func(n): return n.get("rule", {}))
	for r in rules:
		for one in (r if r is Array else [r]):
			check(not (one.get("trigger", &"") == BuildEvents.SPELL_CAST and one.get("effect", {}).get("kind", "") == "barrier"), "no barrier for a cast")


# --- Inferno Pillar ----------------------------------------------------------------------------------

## Every pillar of one cast, at once (their timers don't run in a test).
func _pillars(pc: PlayerController, big := 1.0) -> Array[Vector3]:
	var s := SliceContent.spell(&"inferno_pillar")
	var burnt := {}
	var spots := pc.pillar_spots(s, pc.forward(), big)
	for at in spots:
		pc._pillar_rises(at, s, 1.0, big, burnt, 1.0)
	return spots


func test_the_line_hits_each_once_and_burns() -> void:
	var pc := _player()
	var hits := {}
	pc.build.fired.connect(func(t, c): if t == BuildEvents.SPELL_HIT: hits[c.enemy] = int(hits.get(c.enemy, 0)) + 1)
	var on := [_enemy(pc, 1.0), _enemy(pc, 4.0), _enemy(pc, 5.0, 1.0), _enemy(pc, 8.8)]
	var off := [_enemy(pc, 4.0, 3.0), _enemy(pc, 11.5), _enemy(pc, -2.5)]
	_pillars(pc)
	for e in on:
		eq(int(hits.get(e, 0)), 1, "in the line, hit once")
		check(e.statuses.has(St.BURN), "and Burning")
	for e in off:
		check(not hits.has(e), "beside, beyond or behind it: nothing")


## No enemy on the line can stand between two pillars.
func test_no_gaps_in_the_line() -> void:
	var pc := _player()
	var s := SliceContent.spell(&"inferno_pillar")
	for big in [1.0, Tuning.CHARGED_SPELL_REACH]:
		var spots := pc.pillar_spots(s, pc.forward(), big)
		eq(spots.size(), Tuning.PILLAR_COUNT)
		for i in spots.size() - 1:
			check(spots[i].distance_to(spots[i + 1]) < s.radius * big * 1.2, "close enough to overlap")
		near(pc.global_position.distance_to(Vector3(spots[-1].x, pc.global_position.y, spots[-1].z)) + s.radius * big, s.range * big, 0.05, "as long as it says")


func test_it_needs_a_staff_to_charge_and_mp_to_cast() -> void:
	var pc := _player("Staff")
	pc.caster.mp = pc.caster.max_mp
	check(pc.can_charge_spell(SliceContent.spell(&"inferno_pillar")), "the staff charges it")
	check(pc.caster.cost(SliceContent.spell(&"inferno_pillar")) > pc.caster.cost(SliceContent.spell(&"flare_burst")), "it costs more than Flare Burst")
	check(PlayerController.CAST_SOUND.has(&"inferno_pillar") and SfxSynth.SOUNDS.has(PlayerController.CAST_SOUND[&"inferno_pillar"]), "and has a sound")
