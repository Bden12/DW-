extends TestCase
## Step 529 (docs/PLAN-new-forms.md row F2): Flarelock's stats, gate, traits, tree and ascendancy at work.

const FAR := Vector3(900, 0, 900)
const GUNS := ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]
const St := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## A Flarelock with a gun, its signature trait off unless asked for, holding these tree nodes' rules.
func _player(weapon: String, nodes: Array = [], extra: Array = []) -> PlayerController:
	var pc := PlayerController.new()
	var p := PlayerProgress.new()
	p.form_id = &"flarelock"
	pc.setup(p, SliceContent.form(&"flarelock"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon, Enums.Grade.ALPHA))
	pc.weapon = pc.weapon_item.weapon
	pc.weapon.crit_chance = 0.0
	pc.rng.seed = 529
	own(pc)
	_root().add_child(pc)
	pc.model = null
	pc.build.rng.seed = 529
	pc.global_position = FAR
	pc._sync_build_rules()
	pc.build.rules = []
	var t := PassiveTrees.for_form(&"flarelock")
	for id in nodes:
		for r in PassiveTree.node_rules(t.nodes[StringName(id)]):
			pc.build.add_rule(r)
	for r in extra:
		pc.build.add_rule(r)
	return pc


func _enemy(pc: PlayerController, metres: float = 1.5, hp := 100000.0) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = hp
	e.hp = hp
	own(e)
	_root().add_child(e)
	e.global_position = FAR + pc.forward() * (metres + e.hit_radius())
	return e


func _pull(pc: PlayerController, at: Array, n := 1, charged := false) -> void:
	var pull := {"charged": charged, "aimed": pc.is_aiming_gun(), "crit": false, "hit": false, "seen": {}}
	for i in n:
		for e in at:
			if not e.is_dead():
				pc._land_round(pull, func(): pc.weapon_strike(e, 1.0, false))


## The hit-damage share the rules give a hit on `e` from this gun.
func _share(pc: PlayerController, e: Enemy, aimed := false) -> float:
	return pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e, "shot": {"aimed": aimed, "seen": {}}})


func test_stats_are_the_sturdier_draft() -> void:
	var f := SliceContent.form(&"flarelock")
	var py := SliceContent.form(&"pyrefang")
	eq(int(f.base_stats.defense), 100)
	eq(int(f.base_stats.speed), 80)
	check(f.base_stats.hp < py.base_stats.hp and f.base_stats.defense < py.base_stats.defense, "still softer than Pyrefang")
	for fam in SliceContent.FAMILIES:
		var w := SliceContent.weapon(fam)
		eq(f.is_specialist(fam), w.type in [Enums.WeaponType.SHOT, Enums.WeaponType.BLAST], "%s" % fam)


func test_gate() -> void:
	var evo := SliceContent.flarelock_evolution()
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.level = 15
	p.record_clear(&"drowned_spire", 5000.0, Enums.Mode.NORMAL)
	p.tech.values[Enums.WeaponType.SLASH] = 2000.0
	check(not EvolutionService.can_evolve(evo, p, StatBlock.new()), "a blade master has not earned it")
	for t in [Enums.WeaponType.SHOT, Enums.WeaponType.BLAST]:
		p.tech.values[t] = 150.0
		check(EvolutionService.can_evolve(evo, p, StatBlock.new()), "150 %s" % Enums.WEAPON_TYPE_NAMES[t])
		p.tech.values[t] = 149.0


## Same bargain for a many-pelleted gun as for a rifle: the burst is what the whole shot can do (step 540; half of it before).
func test_ember_load_is_every_fifth_shot_and_sized_by_the_shot() -> void:
	for fam in ["Rifle", "Scattergun"]:
		var pc := _player(fam, [], [FormTraits.signature(&"flarelock").rule])
		var e := _enemy(pc)
		var by := _enemy(pc, 3.0)   # within the burst, never shot at
		var last := {"d": 0}
		pc.build.fired.connect(func(t, c): if t == BuildEvents.SHOT_HIT: last.d = c.result.damage)
		var pellets := maxi(pc.weapon.pellets, 1)
		for i in 4:
			_pull(pc, [e], pellets)
		near(by.hp, by.max_hp, 0.01, "%s: four shots, nothing yet" % fam)
		_pull(pc, [e], pellets)
		var burst: float = by.max_hp - by.hp
		near(burst, float(last.d) * pellets, float(last.d) * pellets * 0.05 + 1.5, "%s: the whole shot" % fam)
		check(by.statuses.has(St.BURN), "%s: and Burns" % fam)
		free_owned()


func test_hubs_work_for_every_gun() -> void:
	for fam in GUNS:
		var pc := _player(fam, ["sight_a", "powder_b", "point_a"])
		var e := _enemy(pc, 4.0)
		near(_share(pc, e), 0.20, 0.001, "%s: close" % fam)
		e.apply_status(St.BURN, 10.0)
		near(_share(pc, e), 0.35, 0.001, "%s: close and Burning" % fam)
		e.global_position = FAR + pc.forward() * (9.0 + e.hit_radius())
		near(_share(pc, e), 0.30, 0.001, "%s: far and Burning" % fam)
		near(pc.build.mod(BuildEvents.MOD_HIT_DMG, {"enemy": e}), 0.0, 0.001, "%s: only gun hits" % fam)
		free_owned()


func test_backblast_pushes_once() -> void:
	var pc := _player("Scattergun", ["point_b"])
	var pushes := []
	var e := _enemy(pc, 2.0)
	pc.build.fired.connect(func(t, c): if t == BuildEvents.HIT: pushes.append(pc.build.conditions_hold(PassiveTrees.for_form(&"flarelock").nodes[&"point_b"].rule.conds, c)))
	_pull(pc, [e], 5)
	eq(pushes.count(true), 1, "one push a shot, not one a pellet")


func test_long_watch() -> void:
	var pc := _player("Rifle", ["key_0"])
	var e := _enemy(pc)
	pc._aim_on = true
	for i in 6:
		_pull(pc, [e])
	near(pc.focus_bonus(e), 0.30)
	near(pc.build.mod(BuildEvents.MOD_DMG_TAKEN, {"enemy": e}), 0.18, 0.001, "the drawback")
	pc._update_aim(0.016)
	near(pc.focus_bonus(e), 0.0)
	near(pc.build.mod(BuildEvents.MOD_DMG_TAKEN, {"enemy": e}), 0.0)


func test_powder_keg_bursts_once_and_does_not_chain() -> void:
	var pc := _player("Rifle", ["key_1"])
	var e := _enemy(pc, 1.5, 1.0)
	var by := _enemy(pc, 3.0, 1.0)      # dies to the burst
	var far := _enemy(pc, 6.6)          # out of reach of the first, in reach of a second
	_pull(pc, [e])
	check(e.is_dead() and by.is_dead(), "the kill bursts")
	near(far.hp, far.max_hp, 0.01, "what the burst kills does not burst")


## Step 540: with all five pellets in it, one kill took the whole group along (3-5 times any other kit's damage).
func test_powder_keg_is_one_pellet_strong() -> void:
	var pc := _player("Scattergun", ["key_1"])
	var e := _enemy(pc, 1.5, 1.0)
	var by := _enemy(pc, 3.0)
	var killed := {"d": 0.0}
	pc.build.fired.connect(func(t, c): if t == BuildEvents.KILL: killed.d = float(c.result.damage))
	_pull(pc, [e])
	check(e.is_dead() and killed.d > 0.0, "killed")
	near(by.max_hp - by.hp, killed.d, killed.d * 0.05 + 1.5, "the burst is the killing hit's")


func test_snap_shot_makes_aimed_shots_weaker() -> void:
	var pc := _player("Handcannon", ["key_2"])
	var e := _enemy(pc)
	near(_share(pc, e, true), -0.10)
	near(_share(pc, e, false), 0.0)
	pc._aim_on = true
	pc._update_aim(0.016)
	check(pc._take_window_shot(), "ready on letting go")


func test_bore_sight_is_for_aimed_shots() -> void:
	var pc := _player("Rifle")
	var e := _enemy(pc)
	pc.build.add_rule(Ascendancy.tree_for(&"flarelock").nodes[&"fa2"].rule)
	var chance := func(aimed: bool) -> float: return pc.build.mod(BuildEvents.MOD_CRIT_CHANCE, {"enemy": e, "shot": {"aimed": aimed, "seen": {}}})
	near(chance.call(true) - chance.call(false), 0.10, 0.001)


func test_chain_reaction_passes_the_burn_on() -> void:
	var pc := _player("Rifle", ["point_powder_3"])
	var e := _enemy(pc, 1.5, 1.0)
	var by := _enemy(pc, 3.0)
	_pull(pc, [e])
	check(not by.statuses.has(St.BURN), "nothing to pass on")
	var f := _enemy(pc, 1.5, 1.0)
	f.apply_status(St.BURN, 50.0)
	_pull(pc, [f])
	check(by.statuses.has(St.BURN), "the Burn moves over")


func test_minor_traits() -> void:
	eq(FormTraits.minors(&"flarelock").size(), 3)
	var pc := _player("Rifle", [], [FormTraits.minor(&"flarelock", &"last_cartridge").rule])
	near(pc.build.mod(BuildEvents.MOD_CHARGE_READY), 0.0)
	_pull(pc, [_enemy(pc, 1.5, 1.0)])
	near(pc.build.mod(BuildEvents.MOD_CHARGE_READY), 1.0, 0.001, "a kill readies the next charge")


## Every rule of the trees and traits says something different from its neighbours and runs without an error on all six guns.
func test_the_whole_kit_fires_on_every_gun() -> void:
	for fam in GUNS:
		var t := PassiveTrees.for_form(&"flarelock")
		var rules: Array = [FormTraits.signature(&"flarelock").rule] + FormTraits.minors(&"flarelock").map(func(m): return m.rule)
		var asc := Ascendancy.tree_for(&"flarelock")
		for id in asc.nodes:
			if not asc.nodes[id].rule.is_empty():
				rules.append(asc.nodes[id].rule)
		var pc := _player(fam, t.nodes.keys(), rules)
		pc.weapon.crit_chance = 0.5
		pc._aim_on = true
		var e := _enemy(pc)
		for i in 12:
			_pull(pc, [e], 1, i % 2 == 0)
		check(e.hp < e.max_hp and e.statuses.has(St.BURN), "%s hits and burns" % fam)
		var weak := _enemy(pc, 1.5, 1.0)
		_pull(pc, [weak])
		check(weak.is_dead(), "%s kills" % fam)
		free_owned()
