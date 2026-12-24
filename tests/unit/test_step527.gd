extends TestCase
## Step 527 (docs/PLAN-new-forms.md row F1): the gun pieces Flarelock's tree is built from.

const FAR := Vector3(900, 0, 900)
const GUNS := ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(weapon: String, rules: Array = []) -> PlayerController:
	for c in _root().get_children():
		if c is Projectile:
			c.free()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon, Enums.Grade.ALPHA))
	pc.weapon = pc.weapon_item.weapon
	pc._sync_chip_rules()
	pc.rng.seed = 527
	own(pc)
	_root().add_child(pc)
	pc.model = null
	pc.build.rng.seed = 527
	pc.global_position = FAR
	for r in rules:
		pc.build.add_rule(r)
	return pc


func _enemy(pc: PlayerController, metres: float = 1.5, side: float = 0.0) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	e.stats.speed = 0   # no lucky blocks beyond the floor
	own(e)
	_root().add_child(e)
	e.global_position = FAR + pc.forward() * (metres + e.hit_radius()) + Vector3.RIGHT.rotated(Vector3.UP, pc.rotation.y) * side
	return e


## The pull a real trigger press makes (the round itself is thrown away).
func _pull_of(pc: PlayerController) -> Dictionary:
	return {"charged": false, "aimed": pc.is_aiming_gun(), "crit": pc._take_window_shot(), "hit": false, "seen": {}}


func _land(pc: PlayerController, pull: Dictionary, at: Array) -> void:
	for e in at:
		pc._land_round(pull, func(): pc.weapon_strike(e, 1.0, false))


## Lets go of (or takes up) Aim the way play does.
func _aim(pc: PlayerController, on: bool) -> void:
	if on:
		pc._aim_on = true
	else:
		pc._update_aim(0.016)   # no button is held in a test


const WATCH := {"trigger": &"hit", "conds": [{"k": "aimed"}], "effect": {"kind": "focus", "v": 0.06, "max": 5}}
const SNAP := {"trigger": &"aim_end", "effect": {"kind": "crit_window", "secs": 1.0, "cd": 4.0}}


func test_with_no_rules_guns_are_as_before() -> void:
	var pc := _player("Launcher")
	var e := _enemy(pc)
	near(pc.blast_mult(), 1.0)
	near(float(pc.aim_target().radius), pc.weapon.blast_radius)
	_aim(pc, true)
	_land(pc, _pull_of(pc), [e])
	near(pc.focus_bonus(e), 0.0)
	_aim(pc, false)
	check(not pc._take_window_shot(), "no sure crit")


func test_aiming_and_aimed() -> void:
	var pc := _player("Rifle")
	var is_so := func(k, ctx = {}): return pc.build.conditions_hold([{"k": k}], ctx)
	check(not is_so.call("aiming"), "not yet")
	_aim(pc, true)
	check(is_so.call("aiming"), "aiming")
	var pull := _pull_of(pc)
	_aim(pc, false)
	check(not is_so.call("aiming"), "let go")
	check(is_so.call("aimed", {"shot": pull}), "a round fired while aiming stays an aimed one")
	check(not is_so.call("aimed", {"shot": _pull_of(pc)}) and not is_so.call("aimed"), "from the hip, or no shot at all")
	pc._aim_on = true
	pc._lens_on = true
	check(not is_so.call("aiming"), "a lens is no gun")


## The real trigger press writes what these tests write by hand.
func test_a_real_shot_knows_it_was_aimed_and_sure() -> void:
	for fam in GUNS:
		var pc := _player(fam, [SNAP])
		var e := _enemy(pc, 1.0)
		if pc.weapon.lob:
			e.global_position = FAR + pc.forward() * 3.0
		var got := []
		pc.build.fired.connect(func(t, c): if t == BuildEvents.HIT: got.append([c.shot.aimed, c.result.crit or c.result.blocked]))
		_aim(pc, true)
		_aim(pc, false)
		pc.shoot()
		for i in 80:
			for r in _root().get_children():
				if r is Projectile and not r.is_queued_for_deletion():
					r._physics_process(1.0 / 60.0)
		check(got.size() >= 1, "%s: it hits" % fam)
		for g in got:
			eq(g, [false, true], "%s: fired after letting go, every pellet a crit unless blocked" % fam)
		free_owned()


func test_the_sure_crit_runs_out_and_waits() -> void:
	var pc := _player("Rifle", [SNAP])
	var release := func(): _aim(pc, true); _aim(pc, false)
	release.call()
	pc._tick_perks(1.1)
	check(not pc._take_window_shot(), "too late")
	release.call()
	check(pc._take_window_shot(), "an unused one costs no pause")
	pc._tick_perks(0.8)
	check(pc._take_window_shot(), "every shot in the window (step 534)")
	pc._tick_perks(0.3)
	check(not pc._take_window_shot(), "it closes")
	release.call()
	check(not pc._take_window_shot(), "not again so soon")
	pc._tick_perks(3.0)   # 4.1 s after its FIRST shot, not its last
	release.call()
	check(pc._take_window_shot(), "after the pause")


## A round already in the air when you let go must not use the crit up.
func test_rounds_in_the_air_leave_the_sure_crit_alone() -> void:
	var pc := _player("Rifle", [SNAP])
	var e := _enemy(pc)
	_aim(pc, true)
	var early := _pull_of(pc)
	_aim(pc, false)
	_land(pc, early, [e])
	check(pc._take_window_shot(), "still ready")


func test_focus_builds_a_step_a_shot() -> void:
	var pc := _player("Scattergun", [WATCH])
	var e := _enemy(pc)
	_land(pc, _pull_of(pc), [e])
	near(pc.focus_bonus(e), 0.0, 0.0001, "from the hip: nothing")
	_aim(pc, true)
	_land(pc, _pull_of(pc), [e, e, e, e])
	near(pc.focus_bonus(e), 0.06, 0.0001, "four pellets, one step")
	for i in 7:
		_land(pc, _pull_of(pc), [e])
	near(pc.focus_bonus(e), 0.30, 0.0001, "five steps at most")
	_aim(pc, false)
	near(pc.focus_bonus(e), 0.0, 0.0001, "letting go loses it")


func test_focus_moves_with_the_target() -> void:
	var pc := _player("Launcher", [WATCH])
	var a := _enemy(pc)
	var b := _enemy(pc, 1.5, 2.0)
	_aim(pc, true)
	for i in 3:
		_land(pc, _pull_of(pc), [a])
	near(pc.focus_bonus(a), 0.18)
	_land(pc, _pull_of(pc), [b, a])
	near(pc.focus_bonus(a), 0.24, 0.0001, "a burst that also hits another keeps building")
	near(pc.focus_bonus(b), 0.0)
	_land(pc, _pull_of(pc), [b])
	near(pc.focus_bonus(a), 0.0, 0.0001, "a shot at another starts over")
	near(pc.focus_bonus(b), 0.06)


## The built-up share really is in the damage.
func test_focus_hits_harder() -> void:
	var pc := _player("Rifle")
	pc.weapon.crit_chance = 0.0
	var e := _enemy(pc)
	var total := func():
		var sum := 0.0
		for i in 400:
			sum += pc.weapon_strike(e, 5.0, false).damage
			pc.progress.tech.values[pc.weapon.type] = 0.0   # hits raise it, and it raises damage
		return sum
	var plain: float = total.call()
	pc._focus = {"id": e.get_instance_id(), "n": 5, "v": 0.06}
	near(total.call() / plain, 1.3, 0.05)


func test_wide_blasts() -> void:
	var wide := {"mod": BuildEvents.MOD_BLAST_WIDTH, "v": 0.25}
	for fam in ["Launcher", "Lobber"]:
		var pc := _player(fam, [wide])
		near(float(pc.aim_target().radius), pc.weapon.blast_radius * 1.25, 0.001, "%s: the ring on the ground shows it" % fam)
		pc.shoot()
		var rounds := _root().get_children().filter(func(c): return c is Projectile and not c.is_queued_for_deletion())
		near(rounds[0].burst_radius, pc.weapon.blast_radius * 1.25, 0.001, "%s: so does the round" % fam)
		free_owned()
	# Only novas marked as blasts grow.
	for marked in [true, false]:
		var pc := _player("Rifle", [wide])
		var hit := _enemy(pc, 1.0)
		var near_by := _enemy(pc, 1.0, 4.5)
		BuildEvents.nova(pc, {"at": "enemy", "radius": 4.0, "mult": 1.0, "blast": marked}, {"enemy": hit, "result": {"damage": 50}})
		eq(near_by.hp < near_by.max_hp, marked)
		free_owned()


func test_a_gate_on_any_of_several_types() -> void:
	var r := EvolutionRequirement.make(EvolutionRequirement.Kind.TECH_ANY, 150)
	r.weapon_types = [Enums.WeaponType.SHOT, Enums.WeaponType.BLAST] as Array[Enums.WeaponType]
	eq(r.describe(), "Shot or Blast tech 150")
	var p := PlayerProgress.new()
	var met := func(): return EvolutionService.is_met(r, p, StatBlock.new())
	p.tech.values[Enums.WeaponType.SLASH] = 900.0
	check(not met.call(), "blades don't count")
	p.tech.values[Enums.WeaponType.SHOT] = 100.0
	p.tech.values[Enums.WeaponType.BLAST] = 100.0
	check(not met.call(), "nor does the sum")
	p.tech.values[Enums.WeaponType.BLAST] = 150.0
	check(met.call(), "one of them is enough")
