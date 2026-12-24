extends TestCase
## Step 507 (docs/PLAN-armor-builds.md row CB1): the shared hooks for the new armor and the Scout Board's perks.

const FAR := Vector3(900, 0, 900)
const S := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## A Cindrel with a Longblade that never crits by itself, wearing `perk` on a `family` piece ("" = nothing).
func _player(family: String = "", perk: StringName = &"", bonus: StringName = &"") -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	if family != "":
		var g := GearItem.of_armor(SliceContent.armor(family))
		g.perk = perk
		if bonus != &"":
			g.armor.bonus = bonus
		pc.progress.inventory.add_gear(g)
		pc.progress.equipment.equip(g, pc.progress)
	pc._sync_chip_rules()
	own(pc)
	_root().add_child(pc)
	pc.global_position = FAR
	return pc


func _enemy(at: Vector3 = Vector3(2, 0, 0)) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	own(e)
	_root().add_child(e)
	e.global_position = FAR + at
	return e


## Listens to the player's bus: the triggers fired, in order.
func _heard(pc: PlayerController) -> Array:
	var got := []
	pc.build.fired.connect(func(t, _c): got.append(t))
	return got


func _scout(perk: StringName) -> PlayerController:
	return _player("Scout Board", perk)


func test_unused_hooks_change_nothing() -> void:
	var pc := _player()
	near(Reactions.burst_radius(pc), Tuning.REACTION_BURST_RADIUS)
	near(Reactions.react_cd(pc), Tuning.REACTION_CD)
	eq(pc._take_next_hit(), {"mult": 1.0, "crit": false}, "nothing waits on the next blow")
	eq(pc.build.rules.filter(func(r): return r.source == ArmorPerks.SOURCE).size(), 0, "no armor, no rules")
	near(pc.dodge_chance(), 0.0, 0.0001, "a Longblade can't dodge")
	near(pc.progress.equipment.crit_bonus(), 0.0)
	for id in [&"thornbark", &"slipstream", &"endurance"]:
		eq(ArmorPerks.rules(id), [], "%s keeps its own code" % id)


func test_rule_perks_are_valid() -> void:
	var n := 0
	for fam in SliceContent.ARMOR_FAMILIES:
		for id in ArmorPerks.pool(fam):
			for r in ArmorPerks.rules(id):
				n += 1
				check(r.has("mod") or (r.trigger in BuildEvents.ALL and r.effect.has("kind")), "%s: a real rule" % id)
				eq(r.source, ArmorPerks.SOURCE)
	check(n >= 6, "the Scout Board's rules are there")


func test_taking_it_off_drops_the_rules() -> void:
	var pc := _scout(&"skirmisher")
	eq(pc.build.rules.filter(func(r): return r.source == ArmorPerks.SOURCE).size(), 1)
	pc.progress.equipment.unequip(pc.progress.equipment.board)
	pc._sync_chip_rules()
	eq(pc.build.rules.filter(func(r): return r.source == ArmorPerks.SOURCE).size(), 0)


# --- Hooks ------------------------------------------------------------------------------------

func test_next_hit_is_used_once_and_runs_out() -> void:
	var pc := _player()
	pc.ready_next_hit("A", 0.25, false, 3.0)
	pc.ready_next_hit("A", 0.25, false, 3.0)   # renewed, not doubled
	pc.ready_next_hit("B", 0.40, true, 3.0)
	var got := pc._take_next_hit()
	near(got.mult, 1.65, 0.0001, "two names add up")
	check(got.crit, "one of them is a sure crit")
	near(pc._take_next_hit().mult, 1.0, 0.0001, "used up")
	pc.ready_next_hit("A", 0.25, false, 3.0)
	pc._tick_perks(2.9)
	check(pc._next_hit.has("A"), "still waiting")
	pc._tick_perks(0.2)
	check(pc._next_hit.is_empty(), "ran out")


func test_run_and_moving() -> void:
	var pc := _player()
	var got := _heard(pc)
	check(not pc.is_moving(), "standing")
	pc._walk_vel = Vector3(4, 0, 0)
	check(pc.build.conditions_hold([{"k": "moving"}], {}), "moving")
	pc._tick_run(1.5)
	eq(got.size(), 0)
	pc._swing_cd = 0.5   # a swing starts it over
	pc._tick_run(0.1)
	pc._swing_cd = 0.0
	pc._tick_run(1.5)
	eq(got.size(), 0, "the swing started it over")
	pc._tick_run(0.6)
	eq(got, [BuildEvents.RUN])
	pc._walk_vel = Vector3.ZERO
	pc._tick_run(5.0)
	eq(got.size(), 1, "stopped")
	check(not pc.build.conditions_hold([{"k": "moving"}], {}), "not moving")


## Damage over time that kills credits whoever put it there, and never counts as a normal kill.
func test_dot_kill() -> void:
	var pc := _player()
	var got := _heard(pc)
	var e := _enemy()
	pc.inflict(e, S.POISON, 1000.0)
	e.hp = 1.0
	e._process(1.0)
	check(e.is_dead(), "the poison killed it")
	eq(got.count(BuildEvents.DOT_KILL), 1)
	eq(got.count(BuildEvents.KILL), 0, "on-kill pieces stay as they were")
	var o := _enemy()
	o.apply_status(S.POISON, 1000.0)   # not yours (a hazard)
	o.hp = 1.0
	o._process(1.0)
	check(o.is_dead(), "killed by someone else's poison")
	eq(got.count(BuildEvents.DOT_KILL), 1, "not yours, no event")


func test_spread_status_keeps_its_strength() -> void:
	var pc := _player()
	pc.build.add_rule({"trigger": BuildEvents.DOT_KILL, "effect": {"kind": "spread_status", "status": S.POISON, "radius": 6.0}, "source": &"t"})
	pc.build.add_rule({"mod": BuildEvents.MOD_STATUS_DMG, "status": S.POISON, "v": 1.0, "source": &"t"})
	var e := _enemy()
	var near_one := _enemy(Vector3(5, 0, 0))
	var far_one := _enemy(Vector3(5, 0, 5))
	pc.inflict(e, S.POISON, 1000.0, true, true, 0.9)   # its last stack ends on the very tick that kills
	var dps := e.statuses.top_dps(S.POISON)
	check(dps > 0.0, "it hurts")
	e.hp = 1.0
	e._process(1.0)
	check(e.is_dead(), "the poison killed it")
	near(near_one.statuses.top_dps(S.POISON), dps, 0.01, "as strong as it was, your mods counted once")
	check(not far_one.statuses.has(S.POISON), "one enemy only")
	eq(near_one.dot_by, pc.get_instance_id(), "and it can go on from there")


func test_burst_radius_and_reaction_pause() -> void:
	Reactions.clock_override = 100.0
	for wide in [false, true]:
		var pc := _player()
		if wide:
			pc.build.add_rule({"mod": BuildEvents.MOD_BURST_RADIUS, "v": 2.0, "source": &"t"})
			pc.build.add_rule({"mod": BuildEvents.MOD_REACT_CD, "v": -1.0 / 3.0, "source": &"t"})
		var e := _enemy()
		var edge := _enemy(Vector3(2, 0, 5.0))   # 5 m from the target
		var before := edge.hp
		pc.inflict(e, S.WEAKEN)
		eq(pc.inflict(e, S.EXPOSED, 200.0), "reaction")
		eq(edge.hp < before, wide, "5 m away is hit only by the wide burst")
		near(float(e.get_meta(&"react_until")), 102.0 if wide else 103.0, 0.001, "the pause")
		free_owned()
	Reactions.clock_override = -1.0


func test_built_in_bonuses() -> void:
	var bare := _player("Scout Board")
	var crit := _player("Scout Board", &"", &"crit")
	near(crit.progress.equipment.crit_bonus(), 0.04, 0.0001, "shown and used through crit_bonus")
	var charge := _player("Scout Board", &"", &"charge")
	near(charge.charge_needed(), bare.charge_needed() / 1.08, 0.001)
	var secs := _player("Scout Board", &"", &"status_secs")
	var a := _enemy()
	var b := _enemy()
	bare.inflict(a, S.WEAKEN)
	secs.inflict(b, S.WEAKEN)
	near(b.statuses.active[S.WEAKEN].timers[0], a.statuses.active[S.WEAKEN].timers[0] * 1.1, 0.01)
	for k in Tuning.ARMOR_BONUS:
		eq(Tuning.ARMOR_BONUS[k].v.size(), Enums.Grade.size(), "%s has every grade" % k)
	check(crit.progress.equipment.board.describe().contains("Crit chance +4%"), "on the item page")


# --- The Scout Board --------------------------------------------------------------------------

func test_afterimage() -> void:
	var pc := _scout(&"afterimage")
	near(pc.dodge_chance(), 0.05, 0.0001, "any weapon dodges a little")
	var e := _enemy()
	pc.weapon.crit_chance = 0.0
	pc._dodged(e)
	check(pc.weapon_strike(e, 1.0, false).crit, "a dodge: the next blow crits")
	check(not pc.weapon_strike(e, 1.0, false).crit, "only the next one")


func test_tailwind() -> void:
	var pc := _scout(&"tailwind")
	near(pc.dodge_chance(), 0.0)
	pc.apply_status(S.HASTENED)
	near(pc.dodge_chance(), 0.10, 0.0001)


func test_hit_and_run() -> void:
	var pc := _scout(&"hit_and_run")
	var e := _enemy()
	pc.weapon_strike(e, 1.0, false)
	check(not pc.statuses.has(S.HASTENED), "a plain hit doesn't")
	pc._finishing = true
	pc.weapon_strike(e, 1.0, false)
	check(pc.statuses.has(S.HASTENED), "a finisher does")


func test_momentum() -> void:
	var pc := _scout(&"momentum")
	pc._walk_vel = Vector3(4, 0, 0)
	pc._tick_run(Tuning.RUN_TRIGGER_SECS)
	near(pc._take_next_hit().mult, 1.25, 0.0001)


func test_skirmisher() -> void:
	var pc := _scout(&"skirmisher")
	var still := pc.modify_incoming(100.0, {})
	pc._walk_vel = Vector3(4, 0, 0)
	near(pc.modify_incoming(100.0, {}), still * 0.85, 0.01)
