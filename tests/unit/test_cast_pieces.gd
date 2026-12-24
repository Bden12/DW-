extends TestCase
## Step 536 (docs/PLAN-new-forms.md row SP7): Cast's relics, Prime effects, perks and seed, for the staff and the wand. They work with either
## weapon, and nothing shows them to a player until a Cast weapon can be had.

const CAST := Enums.WeaponType.CAST


func _relic(id: StringName) -> RelicDef:
	return SliceContent.known_relics().filter(func(r): return r.id == id)[0]


func _player(family: String, relic: StringName = &"") -> PlayerController:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.level = 20
	SliceContent.starter_kit(p)
	var w := GearItem.of_weapon(SliceContent.weapon(family))
	p.inventory.add_gear(w)
	p.equipment.equip(w, p)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	own(pc)
	TestCase.tree.root.add_child(pc)
	pc.model = null   # no contact wait: blows land at once
	pc.recompute_stats(true)
	pc.caster.slots.assign([SliceContent.spell(&"ember_bolt"), SliceContent.spell(&"minor_mend")])
	pc.set_relic(_relic(relic) if relic != &"" else null)
	return pc


func _enemy(pc: PlayerController, at: float, side: float = 0.0) -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(1000000, 0, 10, 50, 50, 0, 0), true)
	own(e)
	TestCase.tree.root.add_child(e)
	e.add_to_group("enemies")
	e.global_position = pc.global_position + pc.forward() * at + pc.forward().cross(Vector3.UP) * side
	return e


## Bolts in the air now, removed.
func _bolts() -> Array:
	var out := TestCase.tree.root.get_children().filter(func(n): return n is Projectile and not n.is_queued_for_deletion())
	for b in out:
		b.queue_free()
	return out


func _open(body: Callable) -> void:
	SliceContent.held_open = true
	body.call()
	SliceContent.held_open = false


# --- Out of sight until Ashveil ---------------------------------------------------------------------

func test_nothing_shows_them_before_the_weapons() -> void:
	var c := Compendium.context(_player("Longblade").progress)
	var told := func(): return str(CompendiumPages.weapon_entries(c)) + str(CompendiumPages.gear_entries(c) + CompendiumPages.modifier_entries(c) + CompendiumPages.build_entries(c)) + str(CompendiumEndgame.entries(c))
	var shown: String = told.call()
	for word in ["Twin Chime", "Kindled Rim", "Answering Star", "Cast Blightseed"]:
		check(not shown.contains(word), "%s is not in the Compendium" % word)
	check(not Goals.reward_text(Goals.find(&"hollow_hard")).contains("Answering Star"), "nor in the ledger")
	check(not SliceContent.relics().any(func(r): return r.slot == 1 and r.weapon_type == CAST), "nor on the relic list")
	check(not BlightSeeds.open_types().has(&"cast"), "no seed page row")
	for b in BlightSeeds.POOLS:
		check(not BlightSeeds.pool(b).has(&"cast"), "%s drops no Cast seed" % b)
	var p := PlayerProgress.new()
	p.seed_picks = 1
	check(not FaultWeekly.pick_seed(p, &"cast"), "nor does the weekly Fault")
	for fam in SliceContent.HELD_BACK:
		check(not WeaponPerks.families().has(fam), "no themed chest rolls a %s" % fam)
	_open(func():
		check(told.call().contains("Kindled Rim"), "the option shows them")
		check(Goals.reward_text(Goals.find(&"hollow_hard")).contains("Answering Star"), "the ledger too")
		check(BlightSeeds.open_types().has(&"cast") and BlightSeeds.sources(&"cast").size() >= 2, "and the seed has its bosses")
		check(BlightSeeds.pool(&"solarch").has(&"cast"), "which drop it")
		check(WeaponPerks.families().has("Wand"), "and themed chests roll them"))


func test_cast_has_as_many_relics_as_the_others_and_a_save_keeps_them() -> void:
	var mine := RelicDef.usable(SliceContent.known_relics(), CAST)
	check(mine.size() in [3, 4], "%d relics" % mine.size())
	eq(mine.filter(func(r): return r.is_reward()).size(), 1, "one of them earned")
	var pc := _player("Staff", &"kindled_rim")
	eq(pc.relic.id, &"kindled_rim", "a staff wears one")
	var back := SaveService.from_dict(SaveService.to_dict(pc.progress))
	eq(back.equipment.relic.id, &"kindled_rim", "and a save keeps it, option or not")
	check(not _player("Longblade").set_relic(_relic(&"kindled_rim")), "a blade can't")


# --- Relics ---------------------------------------------------------------------------------------------

func test_twin_chime_throws_a_second_star() -> void:
	var pc := _player("Wand", &"twin_chime")
	check(pc._relic_is(RelicDef.Effect.ECHO_FINISHER), "on")
	_bolts()
	pc._throw_echo(0.5)
	eq(_bolts().size(), 1, "one more star")
	var e := _enemy(pc, 3.0)
	var fired := []
	pc.build.fired.connect(func(t, _c): fired.append(t))
	pc._bolt_hit(e, 1.0, {"echo": true})
	check(BuildEvents.HIT in fired and not BuildEvents.FINISHER in fired, "the echo is a hit, not another finisher")


func test_kindled_rim_readies_one_spell() -> void:
	for family in ["Staff", "Wand"]:
		var pc := _player(family, &"kindled_rim")
		var e := _enemy(pc, 1.5)
		for i in Tuning.RIM_EVERY_N:
			check(pc._next_spell.is_empty(), "%s: %d hits ready nothing" % [family, i])
			pc.weapon_strike(e, 1.0, false)
		check(not pc._next_spell.is_empty(), "%s: the 4th does" % family)
		pc.caster.mp = pc.caster.max_mp
		check(pc.cast(pc.caster.slots[1]), "mend")
		check(not pc._next_spell.is_empty(), "a heal doesn't use it")
		pc._cast_lock = 0.0
		check(pc.cast(pc.caster.slots[0]), "bolt")
		check(pc._next_spell.is_empty(), "a damaging spell does")
	var late := _player("Wand", &"kindled_rim")
	late.ready_spell("Rim", 0.3)
	late._tick_perks(Tuning.CAST_RELIC_SECS + 0.1)
	check(late._next_spell.is_empty(), "it fades")


func test_answering_star_readies_one_hit() -> void:
	var pc := _player("Staff", &"answering_star")
	pc.caster.mp = pc.caster.max_mp
	check(pc.cast(pc.caster.slots[1]), "mend")
	check(pc._next_hit.is_empty(), "a heal readies nothing")
	pc._cast_lock = 0.0
	check(pc.cast(pc.caster.slots[0]), "bolt")
	near(float(pc._take_next_hit().mult), 1.0 + Tuning.ANSWER_HIT_BONUS, 0.0001, "the next hit is stronger")
	near(float(pc._take_next_hit().mult), 1.0, 0.0001, "and only that one")


# --- Prime ------------------------------------------------------------------------------------------------

func test_the_prime_star_falls_on_the_target_every_fourth_blow() -> void:
	for level in [3, 10]:
		var pc := _player("Wand")
		pc.weapon_item.prime = true
		pc.weapon_item.prime_level = level
		var big := 1 if level == 10 else 0
		var r: float = Tuning.PRIME_STAR_RADIUS[big]
		var target := _enemy(pc, 6.0)
		var close := _enemy(pc, 6.0, 0.0)
		close.global_position += pc.forward().cross(Vector3.UP) * (r + close.hit_radius() - 0.2)
		var far := _enemy(pc, 6.0, 0.0)
		far.global_position -= pc.forward().cross(Vector3.UP) * (r + far.hit_radius() + 0.4)
		for i in 4:
			pc.swing()
			_bolts()
			eq(pc.prime_procs, 1 if i == 3 else 0, "blow %d" % (i + 1))
		check(target.hp >= target.max_hp, "it takes a moment to fall")
		eq(pc._aim_target(), target, "on the one the blow was for")
		pc._star_lands(target.global_position, r, 1.0)
		check(target.hp < target.max_hp and close.hp < close.max_hp, "+%d: it hurts the target and who stands by it" % level)
		check(far.hp >= far.max_hp, "+%d: not past its radius" % level)
		for e in [target, close, far]:
			e.remove_from_group("enemies")


func test_two_spell_buffs_do_not_stack() -> void:
	var pc := _player("Staff")
	var give := func(v: float): pc.build.run_effect({"kind": "timed_mod", "mod": BuildEvents.MOD_SPELL_DMG, "v": v, "secs": 5.0}, {})
	var base := pc.build.mod(BuildEvents.MOD_SPELL_DMG)
	give.call(0.2)
	give.call(0.15)
	near(pc.build.mod(BuildEvents.MOD_SPELL_DMG) - base, 0.2, 0.0001, "the larger one holds, whichever came last")
