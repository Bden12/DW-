extends TestCase
## Step 241 (passive tree rework, plan row T1): BuildEvents modifiers, the new conditions and effects, and the
## player hooks that read them. With no mod rules every hook must read as before.

const FAR := Vector3(700, 0, 700)
const St := Enums.Status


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


func _enemy(at: Vector3 = FAR + Vector3(2, 0, 0)) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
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


func _hit(dmg: int, guardable: bool = true) -> Dictionary:
	return {"damage": dmg, "crit": false, "blocked": false, "guardable": guardable}


# --- The channel ---------------------------------------------------------------------------------

func test_mods_sum_by_key_status_and_conditions() -> void:
	var b := BuildEvents.new()
	eq(b.mod(BuildEvents.MOD_DODGE), 0.0, "no rules: every mod reads 0")
	b.add_rule({"mod": BuildEvents.MOD_DODGE, "v": 0.1, "source": &"tree"})
	b.add_rule({"mod": BuildEvents.MOD_DODGE, "v": 0.05, "source": &"tree"})
	b.add_rule({"mod": BuildEvents.MOD_STATUS_SECS, "status": St.BURN, "v": -0.5, "source": &"tree"})
	b.add_rule({"mod": BuildEvents.MOD_HIT_DMG, "v": 0.25, "conds": [{"k": "charged"}], "source": &"tree"})
	near(b.mod(BuildEvents.MOD_DODGE), 0.15, 0.0001, "two dodge rules add up")
	near(b.mod(BuildEvents.MOD_STATUS_SECS, {}, St.BURN), -0.5, 0.0001, "a status key counts its own status")
	eq(b.mod(BuildEvents.MOD_STATUS_SECS, {}, St.BLEED), 0.0, "and not another")
	eq(b.mod(BuildEvents.MOD_HIT_DMG, {"charged": false}), 0.0, "Full Swing: not on a light hit")
	near(b.mod(BuildEvents.MOD_HIT_DMG, {"charged": true}), 0.25, 0.0001, "only on a charged blow")
	b.fire(BuildEvents.HIT, {})   # mod rules have no trigger: firing must not trip on them
	b.clear_source(&"tree")
	eq(b.mod(BuildEvents.MOD_DODGE), 0.0, "clear_source drops mods with the rules")


func test_timed_mods_run_out_and_can_be_used_up() -> void:
	Reactions.clock_override = 100.0
	var b := BuildEvents.new()
	b.run_effect({"kind": "timed_mod", "mod": BuildEvents.MOD_CHARGE, "v": 0.5, "secs": 3.0}, {})
	near(b.mod(BuildEvents.MOD_CHARGE), 0.5, 0.0001, "Quick Release: on for a while")
	Reactions.clock_override = 103.5
	eq(b.mod(BuildEvents.MOD_CHARGE), 0.0, "and gone after")
	Reactions.clock_override = 110.0
	b.run_effect({"kind": "timed_mod", "mod": BuildEvents.MOD_CHARGE_READY, "v": 1.0, "secs": 6.0}, {})
	check(b.locked(BuildEvents.MOD_CHARGE_READY), "Loaded Parry readies the next charge")
	b.consume(BuildEvents.MOD_CHARGE_READY)
	check(not b.locked(BuildEvents.MOD_CHARGE_READY), "used up by that charge")
	Reactions.clock_override = -1.0


func test_new_conditions() -> void:
	var pc := _player()
	var e := _enemy()
	var b := pc.build
	check(b.conditions_hold([{"k": "enemy_full_hp"}], {"enemy": e}), "Opening Strike: full HP")
	e.hp -= 10.0
	check(not b.conditions_hold([{"k": "enemy_full_hp"}], {"enemy": e}), "not once hurt")
	check(not b.conditions_hold([{"k": "has_barrier"}], {}), "no barrier yet")
	pc.barrier = 10.0
	check(b.conditions_hold([{"k": "has_barrier"}], {}), "Mana Coal: a barrier is up")
	check(not b.conditions_hold([{"k": "enemy_stunned"}], {"enemy": e}), "not stunned")
	e.stun(2.0)
	check(b.conditions_hold([{"k": "enemy_stunned"}], {"enemy": e}), "Faultline: stunned")
	check(b.conditions_hold([{"k": "spell"}], {"spell": null}), "a spell's ctx")
	check(not b.conditions_hold([{"k": "charging"}], {}), "not charging")
	check(not b.conditions_hold([{"k": "near", "status": St.BLEED, "radius": 6.0}], {}), "no Bleeding enemy near")
	e.apply_status(St.BLEED, 10.0)
	check(b.conditions_hold([{"k": "near", "status": St.BLEED, "radius": 6.0}], {}), "Heat Shimmer style: one near")
	_free([pc, e])


func test_per_near_scales_and_caps() -> void:
	var pc := _player()
	var foes: Array = []
	for i in 4:
		var e := _enemy(FAR + Vector3(1.5 + i, 0, 0))
		e.apply_status(St.BLEED, 10.0)
		foes.append(e)
	pc.build.add_rule({"mod": BuildEvents.MOD_DODGE, "v": 0.02, "per": {"status": St.BLEED, "radius": 6.0, "max": 3}, "source": &"tree"})
	near(pc.build.mod(BuildEvents.MOD_DODGE), 0.06, 0.0001, "Lean Hunter: +2% per Bleeding enemy, up to 3")
	_free([pc] + foes)


# --- Player hooks --------------------------------------------------------------------------------

func test_dodge_any_weapon_and_capped() -> void:
	var pc := _player("Longblade")
	eq(pc.dodge_chance(), pc.weapon.dodge_chance(), "no mods: the weapon's own")
	pc.build.add_rule({"mod": BuildEvents.MOD_DODGE, "v": 0.15, "source": &"tree"})
	near(pc.dodge_chance(), pc.weapon.dodge_chance() + 0.15, 0.0001, "Feral works on any weapon")
	pc.build.add_rule({"mod": BuildEvents.MOD_DODGE, "v": 0.9, "source": &"tree"})
	eq(pc.dodge_chance(), Tuning.DODGE_CAP, "never past the cap")
	pc.rng.seed = 1
	var e := _enemy()
	var hp0 := pc.hp
	var seen: Array = []
	pc.build.fired.connect(func(t, _c): seen.append(t))
	for i in 40:
		pc.receive(_hit(1, false), e)
	var dodged := seen.count(BuildEvents.DODGE)
	check(dodged > 5 and dodged < 35, "about half the blows miss (%d of 40)" % dodged)
	check(pc.hp < hp0, "the rest land")
	_free([pc, e])


func test_charge_and_parry_window_mods() -> void:
	var pc := _player()
	var base := pc.charge_needed()
	pc.build.add_rule({"mod": BuildEvents.MOD_CHARGE, "v": 0.4, "source": &"tree"})
	near(pc.charge_needed(), base / 1.4, 0.0001, "Avalanche: charges 40% faster")
	pc.build.add_rule({"mod": BuildEvents.MOD_PARRY, "v": 0.3, "source": &"tree"})
	pc._press_age = 0.0
	pc._window_age = 99.0
	pc.guard_up()
	near(pc._parry_t, Tuning.PARRY_WINDOW * 1.3, 0.0001, "Wide Window: 30% longer")
	pc.guard_down()
	_free([pc])


func test_damage_taken_mod_reads_the_attacker() -> void:
	var pc := _player()
	pc.max_hp = 100000.0
	pc.hp = 100000.0
	var e := _enemy()
	pc.receive(_hit(1000, false), e)
	var plain := 100000.0 - pc.hp
	pc.hp = 100000.0
	pc.build.add_rule({"mod": BuildEvents.MOD_DMG_TAKEN, "v": -0.15, "conds": [{"k": "enemy_has", "status": St.NUMB}], "source": &"tree"})
	pc.receive(_hit(1000, false), e)
	near(100000.0 - pc.hp, plain, 0.5, "Iron Calm: nothing off from a clear-headed attacker")
	pc.hp = 100000.0
	e.apply_status(St.NUMB)
	pc.receive(_hit(1000, false), e)
	near(100000.0 - pc.hp, plain * 0.85, 1.0, "15% off from a Numb one")
	_free([pc, e])


func test_damage_taken_mod_after_the_attacker_is_freed() -> void:
	# A burn tick or floor hazard lands after the last attacker died and was freed: the mod must read
	# "no enemy", not the freed one (a freed instance in a typed variable stopped the game in region 3).
	var pc := _player()
	pc.max_hp = 100000.0
	pc.hp = 100000.0
	var e := _enemy()
	pc.build.add_rule({"mod": BuildEvents.MOD_DMG_TAKEN, "v": -0.15, "conds": [{"k": "enemy_has", "status": St.NUMB}], "source": &"tree"})
	pc.receive(_hit(10, false), e)
	e.free()
	var dot := _hit(1000, false)
	dot["dot"] = true
	pc.hp = 100000.0
	pc.receive(dot, null)
	check(pc.hp < 100000.0, "the tick still lands, with no attacker to read")
	eq(BuildEvents.foe({"enemy": e}), null, "a freed enemy reads as none")
	_free([pc])


func test_feral_guard_and_fault_wall() -> void:
	var pc := _player()
	pc.max_hp = 100000.0
	pc.hp = 100000.0
	var e := _enemy()
	pc.guarding = true
	pc.receive(_hit(1000), e)
	var guarded := 100000.0 - pc.hp
	pc.hp = 100000.0
	pc.build.add_rule({"mod": BuildEvents.MOD_GUARD, "v": -0.5, "source": &"tree"})
	pc.receive(_hit(1000), e)
	var half := 100000.0 - pc.hp
	check(half > guarded * 1.5, "Fault Wall: the guard blocks half as much (%d vs %d)" % [half, guarded])
	pc.hp = 100000.0
	pc.build.clear_source(&"tree")
	pc.build.add_rule({"mod": BuildEvents.LOCK_NO_HOLD_GUARD, "v": 1.0, "source": &"tree"})
	pc.receive(_hit(1000), e)
	check(100000.0 - pc.hp > guarded * 2.5, "Feral: a held guard blocks nothing")
	pc.hp = 100000.0
	pc._parry_t = 0.2
	pc.receive(_hit(1000), e)
	eq(pc.hp, 100000.0, "but the parry still works")
	pc.guarding = false
	_free([pc, e])


func test_barrier_lock_and_stacks() -> void:
	var pc := _player()
	pc.gain_barrier(50.0)
	eq(pc.barrier, 50.0, "a barrier")
	pc.barrier = 0.0
	pc.build.add_rule({"mod": BuildEvents.LOCK_NO_BARRIER, "v": 1.0, "source": &"tree"})
	pc.build.run_effect({"kind": "barrier", "v": 0.2}, {})
	eq(pc.barrier, 0.0, "Kindled Fang: never a barrier")
	pc.add_dmg_stack(0.03, 4.0, 5)
	for i in 7:
		pc.add_dmg_stack(0.03, 4.0, 5)
	eq(pc._stack_n, 5, "Ashen Grit stacks to 5")
	_free([pc])


func test_spell_cost_mod() -> void:
	var pc := _player()
	var s: SpellDef = SliceContent.spell(pc.spell_pool()[0])
	pc.caster.cost_mult = 0.75
	near(pc.caster.cost(s), roundf(pc.caster.form_mp * s.mp_share) * 0.75, 0.0001, "Mana Coal: 25% less")
	_free([pc])


func test_inflict_reads_status_mods() -> void:
	var pc := _player()
	var e := _enemy()
	pc.inflict(e, St.BURN, 100.0, false, false)
	var plain_t := e.statuses.time_left(St.BURN)
	var plain_dot := e.statuses.remaining_dot(St.BURN)
	e.statuses.active.clear()
	pc.build.add_rule({"mod": BuildEvents.MOD_STATUS_SECS, "status": St.BURN, "v": -0.5, "source": &"tree"})
	pc.inflict(e, St.BURN, 100.0, false, false)
	near(e.statuses.time_left(St.BURN), plain_t * 0.5, 0.01, "Flash Point's drawback: Burn lasts half as long")
	e.statuses.active.clear()
	pc.build.clear_source(&"tree")
	pc.build.add_rule({"mod": BuildEvents.MOD_STATUS_DMG, "status": St.BLEED, "v": 0.3, "conds": [{"k": "enemy_hp_below", "v": 0.5}], "source": &"tree"})
	pc.inflict(e, St.BLEED, 100.0, false, false)
	var full_dot := e.statuses.remaining_dot(St.BLEED)
	e.statuses.active.clear()
	e.hp = e.max_hp * 0.4
	pc.inflict(e, St.BLEED, 100.0, false, false)
	near(e.statuses.remaining_dot(St.BLEED), full_dot * 1.3, 0.5, "Gnash: +30% on a wounded enemy")
	pc.build.add_rule({"mod": BuildEvents.MOD_STATUS_SLOW, "status": St.BLEED, "v": 0.2, "source": &"tree"})
	var m0 := e.statuses.move_mult()
	pc.inflict(e, St.BLEED, 100.0, false, false)
	near(e.statuses.move_mult(), m0 * 0.8, 0.0001, "Hamstring: Bleeding enemies move 20% slower")
	check(plain_dot > 0.0, "Burn has damage to detonate")
	_free([pc, e])


# --- Effects ---------------------------------------------------------------------------------------

func test_detonate_reflect_and_nova() -> void:
	var pc := _player()
	var e := _enemy()
	pc.inflict(e, St.BURN, 200.0, false, false)
	var left := e.statuses.remaining_dot(St.BURN)
	var hp0 := e.hp
	pc.build.run_effect({"kind": "detonate", "status": St.BURN}, {"enemy": e})
	check(not e.statuses.has(St.BURN), "Flash Point: the Burn is spent")
	near(hp0 - e.hp, left, maxf(2.0, left * 0.6), "and its damage lands at once")
	hp0 = e.hp
	pc.build.run_effect({"kind": "reflect", "v": 0.3}, {"enemy": e, "raw": 1000})
	check(hp0 - e.hp > 0.0, "Spiked Shell hurts the attacker")
	var other := _enemy(FAR + Vector3(0, 0, 3))
	pc.build.run_effect({"kind": "nova", "at": "self", "radius": 5.0, "status": St.NUMB}, {})
	check(other.statuses.has(St.NUMB) and e.statuses.has(St.NUMB), "Quake Step: Numb all round you")
	hp0 = other.hp
	pc.build.run_effect({"kind": "nova", "at": "self", "radius": 5.0, "mult": 1.0, "status": St.BURN}, {})
	check(other.hp < hp0 and other.statuses.has(St.BURN), "Comet: a fire burst")
	_free([pc, e, other])


func test_spell_status_swap() -> void:
	var pc := _player()
	var e := _enemy()
	pc.build.add_rule({"mod": BuildEvents.MOD_SPELL_SWAP, "status": St.BURN, "to": St.BLEED, "source": &"tree"})
	pc.build.run_effect({"kind": "apply_status", "status": St.BURN}, {"enemy": e, "spell": null, "result": {"damage": 10}})
	check(e.statuses.has(St.BLEED) and not e.statuses.has(St.BURN), "Hunter's Flame: spells Bleed instead")
	e.statuses.active.erase(St.BLEED)   # step 597: a Burn on a Bleed is a Cauterize
	pc.build.run_effect({"kind": "apply_status", "status": St.BURN}, {"enemy": e, "result": {"damage": 10}})
	check(e.statuses.has(St.BURN), "melee Burn is untouched")
	_free([pc, e])


func test_combo_cap_stops_before_the_finisher() -> void:
	var pc := _player("Longblade")
	check(pc.weapon.combo.size() > 2, "a long combo to cap")
	pc.build.add_rule({"mod": BuildEvents.LOCK_COMBO_CAP, "v": 2.0, "source": &"tree"})
	var seen: Array = []
	for i in 5:
		seen.append(pc._combo_index)
		pc.swing()
		pc._swing_cd = 0.0
	eq(seen, [0, 1, 0, 1, 0], "Avalanche: hits 1 and 2, then it restarts")
	_free([pc])


# --- Ember Trail (step 250, plan row T1b) --------------------------------------------------------

func test_ember_trail_only_while_hastened() -> void:
	var pc := _player()
	pc.build.add_rule({"mod": BuildEvents.MOD_EMBER_TRAIL, "v": 1.0, "conds": [{"k": "self_has", "status": St.HASTENED}], "source": &"tree"})
	eq(pc.build.mod(BuildEvents.MOD_EMBER_TRAIL), 0.0, "not Hastened: no trail")
	pc.apply_status(St.HASTENED, 0.0, false, 3.0)
	eq(pc.build.mod(BuildEvents.MOD_EMBER_TRAIL), 1.0, "Hastened: trail on")
	_free([pc])


func test_ember_trail_patch_burns_enemies_not_you() -> void:
	var pc := _player()
	var foe := _enemy(FAR + Vector3(0.5, 0, 0))
	var far_foe := _enemy(FAR + Vector3(9, 0, 0))
	var hp0 := pc.hp
	var t := EmberTrail.lay(pc, FAR)
	check(t != null and t.is_in_group("ember_trail"), "a patch is laid")
	t._physics_process(0.1)
	check(foe.statuses.has(St.BURN), "an enemy in the patch Burns")
	check(not far_foe.statuses.has(St.BURN), "one outside it does not")
	eq(pc.hp, hp0, "a friendly fire patch never hurts you, even standing in it")
	for i in EmberTrail.MAX_ALIVE + 3:
		EmberTrail.lay(pc, FAR + Vector3(0, 0, i))
	var live := 0
	for n in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("ember_trail"):
		if not n.is_queued_for_deletion():
			live += 1
	check(live <= EmberTrail.MAX_ALIVE, "at most MAX_ALIVE patches burn at once (%d)" % live)
	for n in (Engine.get_main_loop() as SceneTree).get_nodes_in_group("ember_trail"):
		n.free()
	_free([pc, foe, far_foe])
