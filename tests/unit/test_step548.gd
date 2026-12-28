extends TestCase
## Step 548 (GDD 05): the eight learned spells: how you learn them, what each does, and the loops they must not open.

const St := Enums.Status
const FAR := Vector3(900, 0, 900)

var _world: Node3D


func _player(cleared: Array = SpellGrants.LEARNED.keys()) -> PlayerController:
	_world = Node3D.new()   # rings, bolts and zones are added beside the player: freed with it
	own(_world)
	TestCase.tree.root.add_child(_world)
	var p := PlayerProgress.new()
	p.level = 30
	for id in cleared:
		p.record_clear(id, 100.0, Enums.Mode.NORMAL)
	var pc := PlayerController.new()
	pc.setup(p, SliceContent.form(&"cindrel"))
	_world.add_child(pc)
	pc.global_position = FAR
	pc.recompute_stats(true)
	pc.rng.seed = 548
	return pc


func _foe(pc: PlayerController, ahead: float, side: float = 0.0) -> Combatant:
	var e := Combatant.new()
	e.set_stats(StatBlock.make(10000000, 0, 10, 50, 50, 0, 0), true)
	_world.add_child(e)
	e.add_to_group("enemies")
	e.global_position = pc.global_position + pc.forward() * ahead + pc.forward().cross(Vector3.UP) * side
	return e


func _zone(pc: PlayerController) -> SpellZone:
	var all := pc.get_tree().get_nodes_in_group(SpellZone.GROUP)
	return all[0] if not all.is_empty() else null


func _cast(pc: PlayerController, id: StringName) -> void:
	pc._release_spell(SliceContent.spell(id))


# --- Learning ----------------------------------------------------------------------------------------

func test_each_main_dungeon_teaches_two() -> void:
	var taught: Array[String] = []
	for place in SpellGrants.LEARNED:
		check(RegionDef.all().any(func(d): return d.records_id == place), "%s is a region's main dungeon" % place)
		var two: Array = SpellGrants.LEARNED[place]
		eq(two.size(), 2, String(place))
		check(SliceContent.spell(two[0]).shape in SpellDef.HARMFUL and not SliceContent.spell(two[1]).shape in SpellDef.HARMFUL, "%s: one hurts, one helps" % place)
		for id in two:
			taught.append(String(id))
	taught.sort()
	var all: Array[String] = []
	for id in SliceContent.LEARNED_SPELLS:
		all.append(String(id))
	all.sort()
	eq(taught, all, "every learned spell is taught once")


func test_every_learned_spell_is_whole() -> void:
	for id in SliceContent.LEARNED_SPELLS:
		var s := SliceContent.spell(id)
		check(s.display_name != "" and s.blurb != "" and SpellGrants.taught_by(id) != "", "%s has a name, a text and a place" % id)
		check(not SliceContent.UTILITY_SPELLS.has(id), "%s never rolls on armor" % id)


func test_learned_with_the_clear_and_never_slotted_unasked() -> void:
	var pc := _player([])
	check(not pc.spell_pool().has(&"maelstrom"), "nothing before the Spire")
	check(not pc.pick_spell(0, &"maelstrom"), "and it can't be picked")
	pc.progress.record_clear(&"drowned_spire", 100.0, Enums.Mode.NORMAL)
	check(pc.spell_pool().has(&"maelstrom") and pc.spell_pool().has(&"stoneward"), "both with the clear")
	check(not pc.spell_pool().has(&"rot_cloud"), "the next region's not yet")
	pc.refresh_spells()
	eq(pc.caster.slots.map(func(s): return s.id), [&"ember_bolt", &"minor_mend"], "the slots stay as they were")
	check(pc.pick_spell(0, &"maelstrom"), "until you choose")
	eq(pc.caster.slots[0].id, &"maelstrom")


func test_an_old_save_knows_them_and_a_pick_survives() -> void:
	var p := PlayerProgress.new()
	p.record_clear(&"drowned_spire", 100.0, Enums.Mode.NORMAL)
	var d := SaveService.to_dict(p)
	check(not str(d).contains("maelstrom"), "nothing new is written: the clear is the record")
	check(SpellGrants.known(SaveService.from_dict(d)).has(&"maelstrom"), "a save from before knows the spell")
	p.spell_picks[1] = &"stoneward"
	eq(SaveService.from_dict(SaveService.to_dict(p)).spell_picks[1], &"stoneward", "the pick round-trips")


func test_minor_mend_in_every_form_and_in_loadouts() -> void:
	var pc := _player()
	for f in SliceContent.FORM_IDS:
		pc.become(SliceContent.form(f))
		check(pc.spell_pool().has(&"minor_mend"), "%s can heal" % f)
		eq(pc.spell_pool().count(&"minor_mend"), 1, "%s lists it once" % f)
	pc.pick_spell(0, &"rot_cloud")
	Loadouts.store(pc, 0)
	pc.pick_spell(0, &"ember_bolt")
	eq(Loadouts.apply(pc, 0), [] as Array[String], "a loadout skips nothing")
	eq(pc.caster.slots[0].id, &"rot_cloud", "and puts a learned spell back")


# --- Damage ------------------------------------------------------------------------------------------

func test_maelstrom_drags_and_chills() -> void:
	var pc := _player()
	var mid := _foe(pc, 6.0)
	var e := Enemy.new()
	e.setup("Gristlehop", 30, Enums.Variant.NORMAL, 11)
	_world.add_child(e)
	e.set_physics_process(false)
	e.global_position = mid.global_position + Vector3(3.0, 0, 0)
	_cast(pc, &"maelstrom")
	check(mid.hp < mid.max_hp and mid.statuses.has(St.CHILL), "the one it is on is hit and Chilled")
	check(e._knock.x < -1.0, "one 3 m off is dragged in (%s)" % e._knock)
	check(e._knock.length() <= 3.0, "not past the middle")
	e._knock = Vector3.ZERO
	e.boss_rank = "boss"
	_cast(pc, &"maelstrom")
	eq(e._knock, Vector3.ZERO, "a boss doesn't budge")
	eq(mid.statuses.stacks(St.CHILL), 2, "each cast is another stack")


func test_chain_spark_jumps_and_fades() -> void:
	var pc := _player()
	var row: Array = []
	for i in 6:
		row.append(_foe(pc, 3.0 + 3.0 * i))
	var away := _foe(pc, 3.0, 20.0)
	var s := SliceContent.spell(&"chain_spark")
	eq(SpellShapes.chain(pc, s), row.slice(0, 4), "the nearest in front, then the next, four in all")
	eq(SpellShapes.chain(pc, s, 1.35).size(), 6, "two more when charged")
	pc.weapon.crit_chance = 0.0
	_cast(pc, &"chain_spark")
	var lost := row.map(func(e): return e.max_hp - e.hp)
	check(lost[0] > lost[1] and lost[1] > lost[2] and lost[2] > lost[3] and lost[3] > 0.0, "weaker with each jump: %s" % [lost])
	eq(lost[4], 0.0, "the fifth is safe")
	check(row[0].statuses.has(St.SHOCK) and row[3].statuses.has(St.SHOCK), "and Shocked")
	eq(away.hp, away.max_hp, "one off to the side is not touched")


func test_seeking_uses_the_spells_reach_and_stops_at_walls() -> void:
	var pc := _player()
	var e := _foe(pc, 10.0)
	var s := SliceContent.spell(&"chain_spark")
	check(pc.weapon.reach < 9.0, "a blade doesn't reach 10 m")
	eq(SpellShapes.target(pc, s), e, "the spell does")
	e.global_position = FAR - pc.forward() * 5.0
	eq(SpellShapes.target(pc, s), null, "nobody behind you")


func test_rot_cloud_hits_once_then_poisons() -> void:
	var pc := _player()
	var e := _foe(pc, 5.0)
	var hits := [0]
	pc.weapon_hit.connect(func(_e, _r, _g): hits[0] += 1)
	_cast(pc, &"rot_cloud")
	var z := _zone(pc)
	check(z != null, "a cloud lies there")
	z.set_physics_process(false)
	z.advance(0.05)
	eq(hits[0], 1, "one spell hit")
	eq(e.statuses.stacks(St.POISON), 1, "and a stack of Poison")
	for i in 40:
		z.advance(0.1)
	eq(hits[0], 1, "never a second hit, however long it stays")
	eq(e.statuses.stacks(St.POISON), 3, "but Poison up to its cap")
	var late := _foe(pc, 5.0, 1.0)
	z.advance(0.1)
	check(late.statuses.has(St.POISON), "one who walks in later is caught too")
	_cast(pc, &"rot_cloud")
	eq(pc.get_tree().get_nodes_in_group(SpellZone.GROUP).size(), 1, "a second cloud replaces the first")
	eq(pc.hp, pc.max_hp, "it never hurts you")


func test_rot_cloud_leaves_reactions_to_you() -> void:
	var pc := _player()
	var e := _foe(pc, 5.0)
	Reactions.clock_override = 1000.0
	_cast(pc, &"rot_cloud")
	var z := _zone(pc)
	z.set_physics_process(false)
	z.advance(0.05)
	var got := pc.inflict(e, St.BURN, 100.0)
	eq(got, "reaction", "Burn on the poisoned: Blight Flare")
	Reactions.clock_override = 1100.0   # it could react again by now
	e.statuses.active.clear()
	e.statuses.apply(St.BURN, 10.0)
	z._next = 0.0
	z.advance(0.05)
	check(e.statuses.has(St.BURN) and e.statuses.has(St.POISON), "the cloud's own later Poison sets nothing off")
	Reactions.clock_override = -1.0


func test_falling_star_lands_late_and_hard() -> void:
	var pc := _player()
	pc.weapon.crit_chance = 0.0
	var e := _foe(pc, 8.0)
	_cast(pc, &"falling_star")
	var z := _zone(pc)
	z.set_physics_process(false)
	z.advance(Tuning.STAR_FALL_SECS * 0.9)
	eq(e.hp, e.max_hp, "not yet")
	z.advance(Tuning.STAR_FALL_SECS * 0.2)
	var star := e.max_hp - e.hp
	e.hp = e.max_hp
	pc.spell_strike(e, SliceContent.spell(&"ember_bolt"))
	check(star > (e.max_hp - e.hp) * 1.8, "far harder than a bolt")
	e.hp = e.max_hp
	_cast(pc, &"falling_star")
	z = _zone(pc)
	z.set_physics_process(false)
	e.global_position += Vector3(6, 0, 0)
	z.advance(Tuning.STAR_FALL_SECS * 1.1)
	eq(e.hp, e.max_hp, "it can be walked out of")


# --- Support -----------------------------------------------------------------------------------------

func test_stoneward_holds_then_goes() -> void:
	var pc := _player()
	_cast(pc, &"stoneward")
	var full := pc.barrier
	check(full > pc.max_hp * 0.05 and full < pc.max_hp * 0.4, "a real barrier (%.0f of %.0f HP)" % [full, pc.max_hp])
	_cast(pc, &"stoneward")
	near(pc.barrier, full, 1.0, "never two on top of each other")   # Cast tech grew a little
	pc._tick_ward(SliceContent.spell(&"stoneward").duration + 0.1)
	eq(pc.barrier, 0.0, "gone when its time is up")
	pc.gain_barrier(10.0)
	_cast(pc, &"stoneward")
	pc._tick_ward(100.0)
	eq(pc.barrier, 10.0, "what you had before stays")
	_cast(pc, &"stoneward")
	pc.gain_barrier(20.0)
	pc._tick_ward(100.0)
	eq(pc.barrier, 20.0, "and what you gained under it")
	check(SliceContent.spell(&"stoneward").cooldown > SliceContent.spell(&"stoneward").duration * 1.5, "it can't be kept up (Mana Coal)")


func test_stoneward_is_refused_free_where_barriers_are_locked_out() -> void:
	var pc := _player()
	pc.pick_spell(0, &"stoneward")
	pc.build.add_rule({"mod": BuildEvents.LOCK_NO_BARRIER, "v": 1.0, "source": &"test"})
	check(pc.build.locked(BuildEvents.LOCK_NO_BARRIER), "locked")
	var mp := pc.caster.mp
	check(not pc.cast(pc.caster.slots[0]), "refused")
	eq(pc.caster.mp, mp, "and nothing paid")


func test_war_chant_lifts_weapon_and_spells() -> void:
	var pc := _player()
	pc.weapon.crit_chance = 0.0
	var e := _foe(pc, 1.5)
	var bolt := SliceContent.spell(&"ember_bolt")
	var sum := func(blow: Callable) -> float:
		e.hp = e.max_hp
		for i in 60:
			blow.call()
		e.statuses.active.clear()
		return e.max_hp - e.hp
	var swing := func(): pc.weapon_strike(e, 1.0, false)
	var cast := func(): pc.spell_strike(e, bolt)
	pc.build.rules = []
	bolt.status_chance = 0.0
	var w0: float = sum.call(swing)
	var s0: float = sum.call(cast)
	_cast(pc, &"war_chant")
	near(sum.call(swing) / w0, 1.0 + Tuning.SPELL_WAR_CHANT, 0.05, "weapon")
	near(sum.call(cast) / s0, 1.0 + Tuning.SPELL_WAR_CHANT, 0.05, "spells")
	pc._tick_spell_buffs(100.0)
	near(sum.call(swing) / w0, 1.0, 0.05, "and it ends")


func test_mending_ring_heals_who_stays() -> void:
	var pc := _player()
	pc.hp = 1.0
	var tech := pc.progress.tech.get_tech(Enums.WeaponType.CAST)
	_cast(pc, &"mending_ring")
	var trained := pc.progress.tech.get_tech(Enums.WeaponType.CAST)
	check(trained > tech, "a cast trains Cast tech")
	var z := _zone(pc)
	z.set_physics_process(false)
	var s := SliceContent.spell(&"mending_ring")
	for i in int(s.duration * 10) + 2:
		z.advance(0.1)
	near(pc.hp - 1.0, SpellShapes.mend_worth(pc, s) * Tuning.RING_OF_MEND * pc.healing_mult(), 2.0, "the whole of it to the end")
	eq(pc.progress.tech.get_tech(Enums.WeaponType.CAST), trained, "its pulses don't")
	pc.hp = 1.0
	_cast(pc, &"mending_ring")
	z = _zone(pc)
	z.set_physics_process(false)
	pc.global_position += Vector3(10, 0, 0)
	z.advance(2.0)
	eq(pc.hp, 1.0, "nothing for walking off")


func test_dread_howl_weakens_all_round() -> void:
	var pc := _player()
	var front := _foe(pc, 4.0)
	var back := _foe(pc, -4.0)
	var far := _foe(pc, 12.0)
	_cast(pc, &"dread_howl")
	check(front.statuses.has(St.WEAKEN) and back.statuses.has(St.WEAKEN), "everything near")
	check(not far.statuses.has(St.WEAKEN), "nothing far")


func test_blood_never_buys_a_heal_or_a_ward() -> void:
	var pc := _player()
	pc.build.add_rule({"mod": BuildEvents.LOCK_BLOOD_CAST, "v": 1.0, "source": &"test"})
	pc.caster.mp = 0.0
	for id in [&"minor_mend", &"mending_ring", &"stoneward"]:
		check(not pc.caster.affords(SliceContent.spell(id)), "%s needs MP" % id)
	check(pc.caster.affords(SliceContent.spell(&"chain_spark")), "a damage spell can be paid in HP")


func test_the_picker_lists_what_is_left_to_learn() -> void:
	var pc := _player([&"drowned_spire"])
	var rows := _rows(pc)
	var by := {}
	for r in rows:
		by[r.text] = r
	eq(by["Maelstrom"].tag, "KNOWN")
	eq(by["Rot Cloud"].tag, "LOCKED")
	check(String(by["Rot Cloud"].desc).contains("Blightroot Hollow"), "it says where")
	eq(by["Ember Bolt"].tag, "FORM")


func _rows(pc: PlayerController) -> Array:
	var menu := MenuScreen.new()
	own(menu)
	return GameMenus._spell_pick_page(menu, pc, 0)


## Step 575 (owner: "you shouldn't lose your pre-evolution spells"): every earlier form's spells stay on offer, and an old save has them.
func test_evolving_takes_no_spell_away() -> void:
	for id in [&"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var p := PlayerProgress.new()
		p.form_id = id
		var pc := PlayerController.new()
		own(pc)
		pc.setup(p, SliceContent.form(id))
		for old in SliceContent.form(&"cindrel").spells:
			check(pc.spell_pool().has(old), "%s still has %s" % [id, old])
			check(pc.pick_spell(0, old), "and can slot it")
		var seen := {}
		for sp in pc.spell_pool():
			check(not seen.has(sp), "%s: %s is on offer once" % [id, sp])
			seen[sp] = true
