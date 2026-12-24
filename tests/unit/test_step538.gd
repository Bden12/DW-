extends TestCase
## Step 538 (docs/PLAN-new-forms.md row A1): the spell pieces Ashveil's tree is built from.

const BURN := Enums.Status.BURN
const CHILL := Enums.Status.CHILL


func _player(rules: Array = [], arms: Array = []) -> PlayerController:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.level = 20
	SliceContent.starter_kit(p)
	var w := GearItem.of_weapon(SliceContent.weapon("Longblade"))
	p.inventory.add_gear(w)
	p.equipment.equip(w, p)
	var form := SliceContent.form(&"cindrel")
	form.arms.append_array(arms)
	var pc := PlayerController.new()
	pc.setup(p, form)
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.model = null
	pc.recompute_stats(true)
	pc.weapon.crit_chance = 0.0
	pc.rng.seed = 538
	pc.build.rng.seed = 538
	for r in rules:
		pc.build.add_rule(r)
	return pc


func _enemy(pc: PlayerController, at: float = 1.5, hp: int = 1000000) -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(hp, 0, 10, 50, 50, 0, 0), true)
	own(e)
	TestCase.tree.root.add_child(e)
	e.add_to_group("enemies")
	e.global_position = pc.global_position + pc.forward() * at
	return e


## A bolt that always (or never) carries its Burn.
func _bolt(burns: bool) -> SpellDef:
	var s := SliceContent.spell(&"ember_bolt")
	s.status = BURN
	s.status_chance = 1.0 if burns else 0.0
	return s


func _mod(key: StringName, v: float, conds: Array = []) -> Dictionary:
	return {"mod": key, "v": v, "conds": conds}


## Average damage of `n` bolts cast with `at` of the MP.
func _spell_damage(pc: PlayerController, at: float) -> float:
	var e := _enemy(pc)
	var sum := 0.0
	for i in 300:
		var before := e.hp
		pc.spell_strike(e, _bolt(false), 1.0, false, at)
		sum += before - e.hp
		e.hp = e.max_hp
		pc.progress.tech.values[Enums.WeaponType.CAST] = 0.0
	return sum / 300.0


func test_mp_conditions() -> void:
	var pc := _player()
	var is_so := func(k, v, ctx = {}): return pc.build.conditions_hold([{"k": k, "v": v}], ctx)
	pc.caster.mp = pc.caster.max_mp * 0.7
	check(is_so.call("mp_above", 0.7) and not is_so.call("mp_below", 0.7), "the line itself is above")
	pc.caster.mp = pc.caster.max_mp * 0.29
	check(is_so.call("mp_below", 0.3) and not is_so.call("mp_above", 0.3), "just under it is below")
	check(is_so.call("mp_above", 0.7, {"mp_at": 0.9}), "a spell goes by the MP it was cast with")


## Full Well: stronger when full, weaker when nearly empty, judged before the cost and not when the bolt lands.
func test_spells_go_by_the_mp_you_cast_with() -> void:
	var well := [_mod(BuildEvents.MOD_SPELL_DMG, 0.25, [{"k": "mp_above", "v": 0.7}]), _mod(BuildEvents.MOD_SPELL_DMG, -0.15, [{"k": "mp_below", "v": 0.3}])]
	var plain := _spell_damage(_player(), 1.0)
	var pc := _player(well)
	pc.caster.mp = 0.0
	near(_spell_damage(pc, 1.0) / plain, 1.25, 0.03, "cast full, landing when empty")
	near(_spell_damage(pc, 0.5) / plain, 1.0, 0.03)
	near(_spell_damage(pc, 0.1) / plain, 0.85, 0.03)
	near(_spell_damage(pc, -1.0) / plain, 0.85, 0.03, "not told: what you have now")


## The share reaches the hit from a real release (projectile, burst and cone all pass it on).
func test_the_release_carries_the_mp_share() -> void:
	for id in [&"flare_burst", &"frost_breath"]:
		var pc := _player()
		_enemy(pc, 3.0)
		var got := []
		pc.build.fired.connect(func(t, c): if t == BuildEvents.SPELL_HIT: got.append(c.mp_at))
		pc.caster.mp = 0.0
		pc._release_spell(SliceContent.spell(id), 1.0, false, 0.8)
		eq(got, [0.8], str(id))
		free_owned()


## Cinder Script lengthens Burn from spells, not from blades.
func test_burn_from_spells_only() -> void:
	var pc := _player([{"mod": BuildEvents.MOD_STATUS_SECS, "v": 0.4, "status": BURN, "conds": [{"k": "by_spell"}]}])
	var secs := func(e): return e.statuses.active[BURN].timers[0]
	var by_blade := _enemy(pc)
	pc.inflict(by_blade, BURN, 100.0)
	var by_spell := _enemy(pc)
	pc.spell_strike(by_spell, _bolt(true))
	near(secs.call(by_spell) / secs.call(by_blade), 1.4, 0.01)
	check(not pc.spell_landing, "over once the hit is done")


func test_reactions_hit_harder() -> void:
	var lost := func(rules: Array):
		var pc := _player(rules)
		var e := _enemy(pc)
		Reactions.run(pc, e, &"conduct", 1000.0)
		return e.max_hp - e.hp
	near(lost.call([_mod(BuildEvents.MOD_REACT_DMG, 0.25)]) / lost.call([]), 1.25, 0.01)


## Carried Flame: the enemy burns on after a reaction a spell set off, sized by the reaction, and no second reaction starts.
func test_a_spells_reaction_leaves_burn() -> void:
	var rule := {"trigger": &"reaction", "conds": [{"k": "by_spell"}], "effect": {"kind": "apply_status", "status": BURN, "of_reaction": true}}
	var pc := _player([rule])
	var n := [0]
	pc.build.fired.connect(func(t, _c): if t == BuildEvents.REACTION: n[0] += 1)
	var e := _enemy(pc)
	pc.inflict(e, CHILL, 0.0)
	pc.spell_strike(e, _bolt(true))
	eq(n[0], 1, "Shatter")
	check(e.statuses.has(BURN) and e.statuses.top_dps(BURN) > 0.0, "burning, and it hurts")
	var other := _enemy(pc)
	pc.inflict(other, CHILL, 0.0)
	pc.inflict(other, BURN, 100.0)
	eq(n[0], 2, "Shatter from a blade")
	check(not other.statuses.has(BURN), "leaves nothing more")


func _ink() -> PlayerController:
	var pc := _player([_mod(BuildEvents.LOCK_BLOOD_CAST, 1.0)])
	pc.caster.slots.assign([SliceContent.spell(&"ember_bolt"), SliceContent.spell(&"minor_mend")])
	return pc


func test_blood_pays_for_missing_mp() -> void:
	var plain := _player()
	plain.caster.mp = 0.0
	check(not plain.caster.can_cast(SliceContent.spell(&"ember_bolt")), "without it, no MP means no spell")
	var pc := _ink()
	var bolt := pc.caster.slots[0]
	var cost := pc.caster.cost(bolt)
	check(pc.cast(bolt), "with MP")
	near(pc.hp, pc.max_hp, 0.01, "MP first")
	pc._cast_lock = 0.0
	pc.caster._cooldowns.clear()
	pc.caster.mp = cost * 0.25
	check(pc.cast(bolt), "a quarter of the MP")
	near(pc.caster.mp, 0.0)
	near(pc.max_hp - pc.hp, pc.max_hp * Tuning.BLOOD_CAST_HP * cost * 0.75 / pc.caster.form_mp, 0.01, "HP for the rest")


func test_blood_never_takes_the_last_hp_or_pays_for_a_heal() -> void:
	var pc := _ink()
	pc.caster.mp = 0.0
	pc.hp = 1.0
	check(not pc.cast(pc.caster.slots[0]), "refused, not free")
	near(pc.hp, 1.0)
	pc.hp = pc.max_hp
	check(not pc.caster.can_cast(pc.caster.slots[1]), "Minor Mend needs MP")


func test_healing_is_weaker_everywhere() -> void:
	var pc := _player([_mod(BuildEvents.MOD_HEALING, -0.25)])
	pc.hp = 1.0
	pc.heal(20.0)
	near(pc.hp, 16.0, 0.01)
	near(pc.healing_mult(), 0.75)
	near(_player().healing_mult(), 1.0)


func test_weapon_hits_give_more_mp() -> void:
	var given := func(rules: Array):
		var pc := _player(rules)
		pc._physics_process(0.0)
		pc.caster.mp = 0.0
		pc.caster.on_weapon_hit()
		return pc.caster.mp
	near(given.call([_mod(BuildEvents.MOD_HIT_MP, 0.6)]) / given.call([]), 1.6, 0.01)


## Last Word beside Kindled Rim: both count, once.
func test_readied_spells_add_up() -> void:
	var pc := _player([{"trigger": &"reaction", "effect": {"kind": "next_spell", "name": "Last Word", "v": 0.3}}])
	var e := _enemy(pc)
	Reactions.run(pc, e, &"conduct", 10.0)
	Reactions.run(pc, e, &"conduct", 10.0)
	near(float(pc._next_spell["Last Word"].v), 0.3, 0.0001, "twice is not double")
	pc.ready_spell("Kindled Rim", 0.25)
	eq(pc._next_spell.size(), 2)
	check(pc.cast(SliceContent.spell(&"ember_bolt")), "cast")
	check(pc._next_spell.is_empty(), "used up")


## MP from a reaction your spell set off is capped like the spell's other refunds; from a blade it is not.
func test_a_spells_reaction_cant_pay_for_it() -> void:
	var pc := _player([{"trigger": &"reaction", "effect": {"kind": "mp", "v": 0.4}}])
	var s := _bolt(true)
	pc.caster.begin_cast(s)
	pc.caster.mp = 0.0
	for i in 3:
		var e := _enemy(pc)
		pc.inflict(e, CHILL, 0.0)
		pc.spell_strike(e, s)
	near(pc.caster.mp, pc.caster.cost(s) * Tuning.SPELL_REFUND_CAP, 0.01)
	pc.caster.mp = 0.0
	Reactions.run(pc, _enemy(pc), &"conduct", 10.0)
	near(pc.caster.mp, pc.caster.max_mp * 0.4, 0.01)


## Kept Embers: a Burn's own last tick still counts as "a Burning enemy died"; another status's doesn't.
func test_the_last_tick_still_counts_as_burning() -> void:
	var pc := _player([{"trigger": &"dot_kill", "conds": [{"k": "enemy_has", "status": BURN}], "effect": {"kind": "mp", "v": 0.04}}])
	pc.caster.mp = 0.0
	var e := _enemy(pc)
	pc.dot_killed(e, {Enums.Status.POISON: 5.0})
	near(pc.caster.mp, 0.0)
	pc.dot_killed(e, {BURN: 5.0})
	near(pc.caster.mp, pc.caster.max_mp * 0.04, 0.01)


func test_a_caster_form_trains_cast_with_every_spell() -> void:
	var bolt := SliceContent.spell(&"ember_bolt")
	var frost := SliceContent.spell(&"frost_breath")
	var plain := _player().form
	check(plain.trains_spell(bolt) and not plain.trains_spell(frost), "Cindrel: fire only")
	check(_player([], ["Staff", "Wand"]).form.trains_spell(frost), "with casting weapons: any")
