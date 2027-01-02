extends TestCase
## Step 150 (Builds B2, GDD 22): the BuildEvents bus, family and element statuses, the five reactions.

const FAR := Vector3(900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(family: String = "Longblade") -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon(family)
	pc.weapon_item = GearItem.of_weapon(pc.weapon)
	_root().add_child(pc)
	pc.global_position = FAR
	return pc


func _enemy(at: Vector3 = FAR + Vector3(2, 0, 0), lvl: int = 5) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", lvl, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	_root().add_child(e)
	e.global_position = at
	return e


func _free(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	Reactions.clock_override = -1.0


# --- The bus ---------------------------------------------------------------------------------

func test_every_trigger_fires_and_counts() -> void:
	var b := BuildEvents.new()
	var seen := []
	b.fired.connect(func(t, _c): seen.append(t))
	for t in BuildEvents.ALL:
		b.fire(t, {})
	eq(seen.size(), BuildEvents.ALL.size(), "each trigger reaches listeners")
	eq(b.count(BuildEvents.PARRY), 1, "counted")
	eq(BuildEvents.ALL.size(), 22, "the 13 GDD 22 triggers plus stun (step 170), status and reaction (step 223), reaction_burst (step 285), dot_kill and run (step 507), shot_hit (step 511), aim_end (step 527), signature (step 724)")


func test_every_nth_rule() -> void:
	var b := BuildEvents.new()
	var hits := []
	b.fired.connect(func(_t, _c): pass)
	b.add_rule({"trigger": BuildEvents.ATTACK, "every": 3, "effect": {"kind": "nothing"}, "source": &"t"})
	var calls := 0
	# Count via a condition-free rule: it runs the effect only on the 3rd, 6th.
	for i in 6:
		var before := b.count(BuildEvents.ATTACK)
		b.fire(BuildEvents.ATTACK, {})
		eq(b.count(BuildEvents.ATTACK), before + 1, "counter climbs")
	eq(b.count(BuildEvents.ATTACK), 6, "six attacks")


func test_conditions_and_effects_on_the_player() -> void:
	var pc := _player()
	var e := _enemy()
	pc.build.add_rule({"trigger": BuildEvents.HIT, "conds": [{"k": "enemy_has", "status": Enums.Status.BLEED}],
		"effect": {"kind": "buff_self", "status": Enums.Status.HASTENED, "secs": 3.0}, "source": &"t"})
	pc.build.fire(BuildEvents.HIT, {"enemy": e, "result": {}})
	check(not pc.statuses.has(Enums.Status.HASTENED), "condition not met: no buff")
	e.apply_status(Enums.Status.BLEED, 10.0)
	pc.build.fire(BuildEvents.HIT, {"enemy": e, "result": {}})
	check(pc.statuses.has(Enums.Status.HASTENED), "condition met: buffed")
	pc.build.add_rule({"trigger": BuildEvents.KILL, "conds": [{"k": "hp_below", "v": 0.5}],
		"effect": {"kind": "heal", "v": 0.25}, "source": &"t2"})
	pc.hp = pc.max_hp * 0.2
	pc.build.fire(BuildEvents.KILL, {"enemy": e})
	near(pc.hp, pc.max_hp * 0.45, 1.0, "healed a quarter")
	pc.build.clear_source(&"t2")
	check(pc.build.rules.size() == 1, "clear_source drops only that source")
	_free([pc, e])


func test_player_events_fire() -> void:
	var pc := _player()
	var e := _enemy()
	var got := {}
	pc.build.fired.connect(func(t, _c): got[t] = got.get(t, 0) + 1)
	pc.weapon_strike(e, 1.0)
	check(got.has(BuildEvents.HIT), "hit")
	pc._finishing = true
	pc.weapon_strike(e, 1.6)
	pc._finishing = false
	check(got.has(BuildEvents.FINISHER), "finisher")
	pc._charged_blow = true
	pc.weapon_strike(e, 2.2)
	pc._charged_blow = false
	check(got.has(BuildEvents.CHARGED), "charged")
	pc._parry(e)
	check(got.has(BuildEvents.PARRY), "parry")
	pc._dodged()
	check(got.has(BuildEvents.DODGE), "dodge")
	var weak := _enemy(FAR + Vector3(4, 0, 0))
	weak.hp = 1.0
	pc.weapon_strike(weak, 3.0)
	check(got.has(BuildEvents.KILL), "kill")
	_free([pc, e, weak])


func test_crit_taken_guard_and_spell_triggers() -> void:
	var pc := _player()
	var e := _enemy()
	var got := {}
	pc.build.fired.connect(func(t, _c): got[t] = got.get(t, 0) + 1)
	pc.rng.seed = 150   # step 152: seeded, an unseeded run missed a crit in 80 hits about 1 time in 60
	for i in 80:
		pc.weapon_strike(e, 1.0)
	check(got.has(BuildEvents.CRIT), "a crit shows up in 80 hits")
	pc.receive({"damage": 5, "crit": false, "blocked": false}, e)
	check(got.has(BuildEvents.TAKEN), "taking a hit")
	pc.guarding = true
	pc.receive({"damage": 5, "crit": false, "blocked": false, "guardable": true}, e)
	pc.guarding = false
	check(got.has(BuildEvents.GUARD), "guard")
	pc.build.fire(BuildEvents.SPELL_CAST, {})
	pc.build.fire(BuildEvents.DISK, {})
	check(got.has(BuildEvents.SPELL_CAST) and got.has(BuildEvents.DISK), "spell cast and disk")
	_free([pc, e])


# --- Family and element statuses ---------------------------------------------------------------

func test_every_family_has_a_default_status() -> void:
	for f in SliceContent.FAMILIES:
		var w := SliceContent.weapon(f)
		check(w.status != Enums.Status.NONE, "%s applies a status" % f)
		check(w.status_chance > 0.0 and w.status_chance <= 0.4, "%s at a low chance (%s)" % [f, w.status_chance])
	check(SliceContent.weapon("Rapier").status_on_crit, "Rapier rides crits")
	near(SliceContent.weapon("Honed Axe").status_chance, 0.25, 0.0001, "Honed Axe unchanged")
	near(SliceContent.weapon("Talons").status_chance, 0.15, 0.0001, "Talons unchanged")
	eq(SliceContent.weapon("Burner").status, Enums.Status.BURN, "Burner keeps Burn")


func test_family_status_lands_and_crit_only_waits_for_a_crit() -> void:
	var pc := _player("Honed Axe")
	var e := _enemy()
	pc._sync_build_rules()
	pc.build.fire(BuildEvents.HIT, {"enemy": e, "result": {"damage": 10, "blocked": false}})
	var landed := 0
	for i in 60:
		e.statuses.active.clear()
		pc.build.fire(BuildEvents.HIT, {"enemy": e, "result": {"damage": 10, "blocked": false}})
		if e.statuses.has(Enums.Status.BLEED):
			landed += 1
	check(landed > 5 and landed < 40, "Honed Axe bleeds about a quarter of hits (%d/60)" % landed)
	pc.build.fire(BuildEvents.HIT, {"enemy": e, "result": {"damage": 10, "blocked": true}})
	var rap := _player("Rapier")
	rap._sync_build_rules()
	e.statuses.active.clear()
	for i in 40:
		rap.build.fire(BuildEvents.HIT, {"enemy": e, "result": {"damage": 10, "blocked": false}})
	check(not e.statuses.has(Enums.Status.EXPOSED), "Rapier: a plain hit never applies Exposed")
	for i in 40:
		rap.build.fire(BuildEvents.CRIT, {"enemy": e, "result": {"damage": 10, "blocked": false}})
	check(e.statuses.has(Enums.Status.EXPOSED), "Rapier: crits do")
	_free([pc, rap, e])


func test_element_infusion_applies_its_status() -> void:
	var want := {Enums.Element.FIRE: Enums.Status.BURN, Enums.Element.WATER: Enums.Status.CHILL,
		Enums.Element.THUNDER: Enums.Status.SHOCK, Enums.Element.DARK: Enums.Status.POISON,
		Enums.Element.GROUND: Enums.Status.WEAKEN}
	for el in want:
		var pc := _player("Longblade")
		var chip := ChipDef.new()
		chip.family = ChipDef.Family.ELEMENT
		chip.element = el
		pc.weapon_item.chip_slots = 1
		pc.weapon_item.chips = [chip]
		pc._sync_build_rules()
		var e := _enemy()
		var landed := false   # asked after each hit: the stack that Jolts spends every Shock, so the last hit can leave none (step 705)
		for i in 80:
			pc.build.fire(BuildEvents.HIT, {"enemy": e, "result": {"damage": 10, "blocked": false}})
			landed = landed or e.statuses.has(want[el])
		check(landed, "element %d applies %d" % [el, want[el]])
		_free([pc, e])


func test_infusion_matching_the_family_rolls_once() -> void:
	var pc := _player("Burner")   # Fire, Burn 30%: the Fire infusion adds no second roll
	pc._sync_build_rules()
	var n := 0
	for r in pc.build.rules:
		if r.source == &"element":
			n += 1
	eq(n, 0, "no duplicate element rule")
	_free([pc])


# --- Reactions ------------------------------------------------------------------------------

func _react(pc: PlayerController, e: Enemy, a: Enums.Status, b: Enums.Status) -> void:
	pc.inflict(e, a, 40.0, false)
	pc.inflict(e, b, 40.0, false)


func test_the_five_pairs_consume_both() -> void:
	var S := Enums.Status
	var cases := [[S.CHILL, S.BURN], [S.SHOCK, S.CHILL], [S.POISON, S.BURN], [S.WEAKEN, S.EXPOSED], [S.SHOCK, S.BLEED]]
	for c in cases:
		for order in 2:
			Reactions.clock_override = 100.0
			var pc := _player()
			var e := _enemy()
			var hp0 := e.hp
			if order == 0:
				_react(pc, e, c[0], c[1])
			else:
				_react(pc, e, c[1], c[0])
			check(e.hp < hp0, "pair %s+%s (order %d) hurt" % [c[0], c[1], order])
			check(not e.statuses.has(c[0]) or c[0] == S.POISON or c[1] == S.BURN, "%s consumed" % c[0])
			check(not Reactions.ready(e), "cooldown set")
			_free([pc, e])


func test_shatter_splashes_half() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	var near_e := _enemy(FAR + Vector3(3.5, 0, 0))
	var far_e := _enemy(FAR + Vector3(12, 0, 0))
	_react(pc, e, Enums.Status.CHILL, Enums.Status.BURN)
	var main_loss := 100000.0 - e.hp
	var near_loss := 100000.0 - near_e.hp
	check(main_loss > 0.0, "target hit")
	near(near_loss, main_loss * 0.5, main_loss * 0.1, "splash is half")
	near(far_e.hp, 100000.0, 0.01, "out of range untouched")
	_free([pc, e, near_e, far_e])


func test_conduct_hits_and_numbs_chilled_only() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	var chilled := _enemy(FAR + Vector3(4, 0, 0))
	var plain := _enemy(FAR + Vector3(2, 0, 5))
	chilled.apply_status(Enums.Status.CHILL)
	_react(pc, e, Enums.Status.CHILL, Enums.Status.SHOCK)
	check(chilled.hp < 100000.0 and chilled.statuses.has(Enums.Status.NUMB), "chilled neighbour hit and Numbed")
	near(plain.hp, 100000.0, 0.01, "unchilled neighbour untouched (outside the 4 m burst)")
	check(e.statuses.has(Enums.Status.NUMB), "the target is Numbed")
	_free([pc, e, chilled, plain])


func test_blight_flare_burns_and_poisons_the_cloud() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	var mate := _enemy(FAR + Vector3(5, 0, 0))
	var outside := _enemy(FAR + Vector3(9, 0, 0))
	_react(pc, e, Enums.Status.POISON, Enums.Status.BURN)
	check(e.statuses.has(Enums.Status.BURN) and e.statuses.has(Enums.Status.POISON), "target ablaze and poisoned")
	check(mate.statuses.has(Enums.Status.BURN) and mate.statuses.has(Enums.Status.POISON), "neighbour in the cloud")
	check(not outside.statuses.has(Enums.Status.BURN), "outside the cloud")
	check(not pc.statuses.has(Enums.Status.BURN), "never you")
	_free([pc, e, mate, outside])


func test_blight_flare_does_not_chain() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var pack: Array = []
	for i in 5:
		pack.append(_enemy(FAR + Vector3(1.0 + i * 0.4, 0, 0)))
		pack[i].apply_status(Enums.Status.CHILL)   # every one holds an aura Burn would react with
	_react(pc, pack[0], Enums.Status.POISON, Enums.Status.BURN)
	var reacted := 0
	for e in pack:
		if not Reactions.ready(e):
			reacted += 1
	eq(reacted, 1, "only the first enemy reacted (the cloud's Burn cannot react)")
	_free([pc] + pack)


func test_sunder_staggers_and_exposes() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	_react(pc, e, Enums.Status.WEAKEN, Enums.Status.EXPOSED)
	check(e.statuses.has(Enums.Status.SUNDERED), "step 234: Sunder is a real status")
	near(e.statuses.taken_mult(), 1.3, 0.001, "+30% taken")
	e.statuses.tick(4.1)
	check(not e.statuses.has(Enums.Status.SUNDERED), "wears off after 4 s")
	near(e.statuses.taken_mult(), 1.0, 0.001, "and the extra damage with it")
	_free([pc, e])


## Step 234: every reaction leaves a status. The ones that read Tuning's "leaves" never leave one of their own
## pair (one status alone would re-fire them); Blight Flare and Arc Bleed spread their own on purpose (GDD 22).
func test_every_reaction_leaves_a_status() -> void:
	for p in Reactions.PAIRS:
		var left: Array = Reactions.LEAVES.get(p[0], [])
		check(not left.is_empty(), "%s leaves a status" % p[1])
		for st in left:
			check(Tuning.STATUSES.has(st), "%s leaves a real status" % p[1])
		var cfg: Dictionary = Tuning.REACTIONS[p[0]]
		if cfg.has("leaves"):
			check(cfg.leaves in left, "%s: LEAVES matches Tuning" % p[1])
			check(cfg.leaves != p[2] and cfg.leaves != p[3], "%s leaves none of its own pair" % p[1])


func test_shatter_leaves_exposed_on_the_target() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	var near_e := _enemy(FAR + Vector3(3.5, 0, 0))
	_react(pc, e, Enums.Status.CHILL, Enums.Status.BURN)
	check(e.statuses.has(Enums.Status.EXPOSED), "the target is cracked open")
	check(not near_e.statuses.has(Enums.Status.EXPOSED), "the splash only hurts")
	check(not e.statuses.has(Enums.Status.CHILL) and not e.statuses.has(Enums.Status.BURN), "the pair is consumed")
	_free([pc, e, near_e])


func test_overload_weakens_the_blast() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	var near_e := _enemy(FAR + Vector3(4.0, 0, 0))
	var far_e := _enemy(FAR + Vector3(12, 0, 0))
	_react(pc, e, Enums.Status.SHOCK, Enums.Status.BURN)
	check(e.statuses.has(Enums.Status.WEAKEN) and near_e.statuses.has(Enums.Status.WEAKEN), "target and blast Weakened")
	check(not far_e.statuses.has(Enums.Status.WEAKEN), "out of range untouched")
	check(Reactions.ready(near_e), "a status a reaction leaves sets nothing off (no chain)")
	_free([pc, e, near_e, far_e])


## A left status is an aura once the enemy can react again: Shatter's Exposed + Weaken = Sunder.
func test_left_status_sets_up_the_next_reaction() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	_react(pc, e, Enums.Status.CHILL, Enums.Status.BURN)
	Reactions.clock_override = 100.0 + Tuning.REACTION_CD + 0.1
	pc.inflict(e, Enums.Status.WEAKEN, 40.0, false)
	check(e.statuses.has(Enums.Status.SUNDERED), "Shatter then Weaken: Sundered")
	_free([pc, e])


func test_arc_bleed_jumps_to_two() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	var near_e: Array = []
	for i in 3:
		near_e.append(_enemy(FAR + Vector3(2.0 + i, 0, 1)))
	_react(pc, e, Enums.Status.SHOCK, Enums.Status.BLEED)
	var bleeding := 0
	for n in near_e:
		if n.statuses.has(Enums.Status.BLEED):
			bleeding += 1
	eq(bleeding, 2, "the bleed jumps to 2")
	_free([pc, e] + near_e)


func test_cooldown_blocks_a_second_reaction_then_lifts() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var e := _enemy()
	_react(pc, e, Enums.Status.CHILL, Enums.Status.BURN)
	var hp1 := e.hp
	_react(pc, e, Enums.Status.CHILL, Enums.Status.BURN)
	near(e.hp, hp1, 0.01, "within 3 s: no second reaction")
	check(e.statuses.has(Enums.Status.CHILL) and e.statuses.has(Enums.Status.BURN), "statuses just apply")
	Reactions.clock_override = 104.0
	e.statuses.active.clear()
	_react(pc, e, Enums.Status.CHILL, Enums.Status.BURN)
	check(e.hp < hp1, "reacts again after the cooldown")
	_free([pc, e])


func test_bosses_take_damage_but_not_control() -> void:
	Reactions.clock_override = 100.0
	var pc := _player()
	var boss := _enemy()
	boss.boss_rank = "boss"
	_react(pc, boss, Enums.Status.SHOCK, Enums.Status.CHILL)
	check(boss.hp < 100000.0, "boss takes the damage")
	check(not boss.statuses.has(Enums.Status.NUMB), "never Numbed")
	var mini := _enemy(FAR + Vector3(0, 0, 6))
	mini.boss_rank = "mini_boss"
	_react(pc, mini, Enums.Status.WEAKEN, Enums.Status.EXPOSED)
	check(mini.can_be_stunned() == false, "mini-boss can't be stunned")
	check(mini.hp < 100000.0, "mini-boss takes the damage")
	check(mini.statuses.has(Enums.Status.SUNDERED), "step 234: a mini-boss is Sundered (not control)")
	_free([pc, boss, mini])


func test_reactions_fire_only_through_inflict() -> void:
	Reactions.clock_override = 100.0
	var e := _enemy()
	e.apply_status(Enums.Status.CHILL)
	e.apply_status(Enums.Status.BURN, 30.0)   # a hazard or enemy field: no reaction
	near(e.hp, 100000.0, 0.01, "no reaction from a field")
	check(e.statuses.has(Enums.Status.CHILL) and e.statuses.has(Enums.Status.BURN), "both just sit there")
	_free([e])


func test_every_reaction_has_a_sound_a_shape_and_a_page() -> void:
	for p in Reactions.PAIRS:
		check(SfxSynth.SOUNDS.has(Reactions.sound(p[0])), "%s has a sound" % p[0])
		check(SfxSynth.render(Reactions.sound(p[0]), 0).size() > 100, "%s renders" % p[0])
		check(CompendiumText.REACTION_TEXT.has(p[0]), "%s has a Compendium text" % p[0])
		check(Tuning.REACTIONS.has(p[0]), "%s has numbers" % p[0])
