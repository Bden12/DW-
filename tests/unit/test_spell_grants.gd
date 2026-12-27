extends TestCase
## Step 155 (Builds B8, GDD 05/22): utility spells granted by gear.

const FAR := Vector3(900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _board(spell: StringName) -> GearItem:
	var g := GearItem.of_armor(SliceContent.armor("Sage Board"))
	g.spell = spell
	return g


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = FAR
	return pc


func _wear(pc: PlayerController, g: GearItem) -> void:
	pc.progress.inventory.add_gear(g)
	pc.progress.equipment.equip(g, pc.progress)
	pc.recompute_stats()


func _enemy(at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	_root().add_child(e)
	e.global_position = at
	return e


func test_every_utility_spell_is_defined() -> void:
	for id in SliceContent.UTILITY_SPELLS:
		var s := SliceContent.spell(id)
		check(s.display_name != "" and s.blurb != "" and s.mp_share > 0.0 and Tuning.SPELL_MP.has(id), "%s has a name, text and cost" % id)
	for fam in SpellGrants.POOLS:
		for id in SpellGrants.POOLS[fam]:
			check(SpellGrants.valid(id), "%s pool spell %s exists" % [fam, id])


func test_granting_and_slotting() -> void:
	var pc := _player()
	eq(pc.caster.slots.map(func(s): return s.id), [&"ember_bolt", &"minor_mend"], "form spells by default")
	_wear(pc, _board(&"guard_up"))
	check(pc.spell_pool().has(&"guard_up"), "worn board grants it to the pool")
	eq(pc.caster.slots.map(func(s): return s.id), [&"ember_bolt", &"minor_mend"], "never slotted unasked")
	check(pc.pick_spell(1, &"guard_up"), "picked into slot 2")
	eq(pc.caster.slots[1].id, &"guard_up")
	check(not pc.pick_spell(0, &"purge"), "a spell not on offer can't be picked")
	pc.free()


func test_unequip_falls_back_to_a_form_spell() -> void:
	var pc := _player()
	var g := _board(&"quickstep")
	_wear(pc, g)
	pc.pick_spell(1, &"quickstep")
	pc.toggle_armor(g)   # off
	eq(pc.caster.slots[1].id, &"minor_mend", "the slot falls back to the form's spell")
	pc.toggle_armor(g)   # on again: the pick is remembered
	eq(pc.caster.slots[1].id, &"quickstep", "and comes back with the item")
	pc.free()


func test_resolve_never_doubles_a_spell() -> void:
	var r := SpellGrants.resolve([&"a", &"b"], [&"c"], [&"c", &"c"])
	eq(r, [&"c", &"b"], "second slot falls back")
	eq(SpellGrants.resolve([&"a", &"b"], [], [&"zzz", &""]), [&"a", &"b"], "unknown picks are ignored")


func test_guard_up_and_quickstep() -> void:
	var pc := _player()
	var def0 := pc.stats.defense
	var spd0 := pc.move_speed()
	var atk0 := pc.attack_speed()
	pc._release_spell(SliceContent.spell(&"guard_up"))
	near(pc.stats.defense, def0 * 1.25, 0.01, "+25% DEF")
	pc._release_spell(SliceContent.spell(&"quickstep"))
	near(pc.move_speed(), spd0 * 1.2, 0.01, "+20% run speed")
	near(pc.attack_speed(), atk0 + 0.2, 0.01, "and swing speed")
	pc._tick_spell_buffs(Tuning.SPELL_BUFF_SECS + 1.0)
	near(pc.stats.defense, def0, 0.01, "Guard Up ends")
	near(pc.move_speed(), spd0, 0.01, "Quickstep ends")
	pc.free()


func test_root_snare_binds_and_purge_cleans() -> void:
	var pc := _player()
	var near_e := _enemy(FAR + pc.forward() * 3.0)
	var far_e := _enemy(FAR + Vector3(40, 0, 0))
	pc._release_spell(SliceContent.spell(&"root_snare"))
	check(near_e.statuses.rooted(), "an enemy in the snare is Bound")
	check(not far_e.statuses.rooted(), "one outside is not")
	pc.apply_status(Enums.Status.BURN, 10.0)
	pc.apply_status(Enums.Status.CHILL, 0.0)
	pc.apply_status(Enums.Status.FORTIFIED, 0.0, false)
	pc._release_spell(SliceContent.spell(&"purge"))
	check(not pc.statuses.has(Enums.Status.BURN) and not pc.statuses.has(Enums.Status.CHILL), "debuffs gone")
	check(pc.statuses.has(Enums.Status.FORTIFIED), "buffs stay")
	near_e.free()
	far_e.free()
	pc.free()


func test_frost_breath_chills_a_cone() -> void:
	var pc := _player()
	var front := _enemy(FAR + pc.forward() * 3.0)
	var behind := _enemy(FAR - pc.forward() * 3.0)
	pc._release_spell(SliceContent.spell(&"frost_breath"))
	check(front.statuses.has(Enums.Status.CHILL), "the enemy in front is Chilled")
	check(not behind.statuses.has(Enums.Status.CHILL), "the one behind is not")
	front.free()
	behind.free()
	pc.free()


## Step 549: its text promises Numb at three stacks; cast as fast as its cooldown allows, it has to get there.
func test_frost_breath_builds_to_numb() -> void:
	var pc := _player()
	var e := _enemy(FAR + pc.forward() * 3.0)
	e.max_hp = 1e7
	e.hp = 1e7
	var s := SliceContent.spell(&"frost_breath")
	var pause := s.cooldown + 0.5   # nobody presses it the instant it is back
	for i in 3:
		check(not e.statuses.has(Enums.Status.NUMB), "not Numb after %d" % i)
		if i > 0:
			e.statuses.tick(pause)
			eq(e.statuses.stacks(Enums.Status.CHILL), i, "the Chill outlasts the wait")
		pc._release_spell(s)
	check(e.statuses.has(Enums.Status.NUMB), "the third cast Numbs")
	e.free()
	pc.free()


func test_saves() -> void:
	var g := _board(&"purge")
	var d := SaveService._gear_to(g)
	eq(SaveService._gear_from(d).spell, &"purge", "round trip")
	d.spell = "nonsense"
	eq(SaveService._gear_from(d).spell, &"", "an unknown id loads as none")
	d.erase("spell")
	eq(SaveService._gear_from(d).spell, &"", "an old save has none")
	d.spell = "root_snare"
	var fam := GearItem.of_armor(SliceContent.armor("Scout Board"))
	var d2 := SaveService._gear_to(fam)
	d2.spell = "root_snare"
	eq(SaveService._gear_from(d2).spell, &"", "a spell its family can't carry loads as none")


func test_drops_never_in_shops_and_sage_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var n := 0
	for i in 200:
		if SpellGrants.roll(rng, "Sage Board") != &"":
			n += 1
	check(n > 60 and n < 140, "about half of Sage Boards roll a spell (%d)" % n)
	eq(SpellGrants.roll(rng, "Nonexistent"), &"", "no pool, no spell")
	eq(GearItem.of_armor(SliceContent.armor("Sage Board")).spell, &"", "a fresh (shop) piece has none")


func test_item_page_shows_the_spell() -> void:
	check("Guard Up" in _board(&"guard_up").describe(), "the item page names the granted spell")


## Step 491: Ember Bolt, Flare Burst and Minor Mend were silent to cast.
func test_every_spell_is_heard_when_it_leaves_you() -> void:
	var world := Node3D.new()   # shots and flashes are added beside the player: freed with it
	_root().add_child(world)
	var pc := _player()
	pc.reparent(world)
	for id in [&"ember_bolt", &"flare_burst", &"minor_mend"] + SliceContent.UTILITY_SPELLS + SliceContent.LEARNED_SPELLS:
		var sound: String = PlayerController.CAST_SOUND.get(id, "")
		check(SfxSynth.SOUNDS.has(sound), "%s has a cast sound" % id)
		var before: int = Sfx.played.get(sound, 0)
		pc._release_spell(SliceContent.spell(id))
		eq(int(Sfx.played.get(sound, 0)), before + 1, "%s plays it once as it is let go" % id)
	world.free()
