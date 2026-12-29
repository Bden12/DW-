extends TestCase
## Step 511 (docs/PLAN-armor-builds.md row CB4): the gun hooks and the Longsight Board.

const GUNS := ["Rifle", "Scattergun"]
const FAR := Vector3(900, 0, 900)
const S := Enums.Status


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


## A Cindrel holding `weapon` and wearing `perk` on a `family` piece ("" = nothing). Blows land at once.
func _player(weapon: String, family: String = "", perk: StringName = &"") -> PlayerController:
	for c in _root().get_children():
		if c is Projectile:
			c.free()
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon, Enums.Grade.ALPHA))
	pc.weapon = pc.weapon_item.weapon
	if family != "":
		var g := GearItem.of_armor(SliceContent.armor(family))
		g.perk = perk
		pc.progress.inventory.add_gear(g)
		pc.progress.equipment.equip(g, pc.progress)
	pc._sync_chip_rules()
	pc.rng.seed = 511   # blocks are dice, and never under 5%
	own(pc)
	_root().add_child(pc)
	pc.model = null
	pc.build.rng.seed = 511
	pc.global_position = FAR
	return pc


## An enemy `metres` ahead of the player, to its edge.
func _enemy(pc: PlayerController, metres: float = 1.5, variant: Enums.Variant = Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, variant, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	own(e)
	_root().add_child(e)
	e.global_position = FAR + pc.forward() * (metres + e.hit_radius())
	return e


## `n` rounds of one pull of the trigger, all landing on `e`.
func _pull(pc: PlayerController, e: Combatant, n: int = 1, charged := false) -> Dictionary:
	var pull := {"charged": charged, "hit": false, "seen": {}}
	for i in n:
		pc._land_round(pull, pc._gun_hit.bind(e, 1.0, pc.forward(), false))
	return pull


## The hit-damage share the player's rules give on each HIT, in order.
func _shares(pc: PlayerController) -> Array:
	var got := []
	pc.build.fired.connect(func(t, c): if t == BuildEvents.HIT: got.append(snappedf(pc.build.mod(BuildEvents.MOD_HIT_DMG, c), 0.001)))
	return got


func _count(pc: PlayerController, trigger: StringName) -> Array:
	var got := []
	pc.build.fired.connect(func(t, _c): if t == trigger: got.append(1))
	return got


# --- The hooks --------------------------------------------------------------------------------

## Every real gun marks its rounds, and one pull is one shot however many pellets it has.
func test_every_gun_fires_one_shot_hit_a_pull() -> void:
	for fam in ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]:
		var pc := _player(fam)
		var e := _enemy(pc, 1.0)
		if pc.weapon.lob:
			e.global_position = FAR + pc.forward() * 3.0
		var shots := _count(pc, BuildEvents.SHOT_HIT)
		var hits := []   # was each hit blocked?
		pc.build.fired.connect(func(t, c): if t == BuildEvents.HIT: hits.append(c.result.blocked))
		pc.shoot()
		for i in 80:
			for r in _root().get_children():
				if r is Projectile and not r.is_queued_for_deletion():
					r._physics_process(1.0 / 60.0)
		check(hits.size() >= 1, "%s: it hits" % fam)
		eq(shots.size(), 1 if hits.has(false) else 0, "%s: one shot (hits blocked: %s)" % [fam, hits])
		check(pc._shot.is_empty(), "%s: nothing left behind" % fam)
		free_owned()


func test_melee_is_never_a_shot() -> void:
	var pc := _player("Longblade")
	_enemy(pc)
	var shots := _count(pc, BuildEvents.SHOT_HIT)
	var ctxs := []
	pc.build.fired.connect(func(t, c): if t == BuildEvents.HIT: ctxs.append(c))
	pc.swing()
	eq(ctxs.size(), 1)
	eq(shots.size(), 0)
	for k in ["gun", "shot_first", "shot_full_hp"]:
		check(not pc.build.conditions_hold([{"k": k}], ctxs[0]), k)


func test_distance_is_measured_to_the_edge() -> void:
	var pc := _player("Rifle")
	var holds := func(e, k, v): return pc.build.conditions_hold([{"k": k, "v": v}], {"enemy": e})
	var e := _enemy(pc, 4.9)
	check(holds.call(e, "enemy_within", 5.0) and not holds.call(e, "enemy_beyond", 5.0), "4.9 m is within 5")
	e.global_position += pc.forward() * 0.2
	check(not holds.call(e, "enemy_within", 5.0) and holds.call(e, "enemy_beyond", 5.0), "5.1 m is beyond 5")
	check(not holds.call(null, "enemy_within", 5.0) and not holds.call(null, "enemy_beyond", 5.0), "no enemy, no distance")


func test_with_no_rules_aiming_is_as_before() -> void:
	var pc := _player("Rifle")
	pc._aim_on = true
	near(pc.move_mult(), Tuning.AIM_STRAFE_SPEED)
	near(pc.build.mod(BuildEvents.MOD_CHARGE_COST), 0.0)


# --- Longsight Board --------------------------------------------------------------------------

func test_longsight_is_a_board_that_moves_while_aiming() -> void:
	var a := SliceContent.armor("Longsight Board", Enums.Grade.OMEGA)
	eq(a.slot, ArmorDef.Slot.BOARD)
	near(a.bonus_value(&"aim_speed"), 0.20)
	check(GearItem.of_armor(a).describe().contains("while aiming +20%"), "on the item page")
	var pc := _player("Rifle", "Longsight Board")
	near(pc.move_mult(), 1.0, 0.0001, "not aiming: nothing")
	pc._aim_on = true
	near(pc.move_mult(), Tuning.AIM_STRAFE_SPEED * 1.2)
	pc._lens_on = true
	near(pc.move_mult(), Tuning.AIM_STRAFE_SPEED, 0.0001, "a lens is no gun")


func test_steady_hand_counts_for_every_pellet_of_the_shot() -> void:
	for fam in GUNS:
		var pc := _player(fam, "Longsight Board", &"steady_hand")
		var e := _enemy(pc)
		var got := _shares(pc)
		_pull(pc, e, maxi(1, pc.weapon.pellets))
		check(e.hp < e.max_hp, "%s: hurt" % fam)
		eq(got.filter(func(v): return v != 0.4), [], "%s: all of the first shot" % fam)
		got.clear()
		_pull(pc, e, 2)
		eq(got, [0.0, 0.0], "%s: and none of the next" % fam)
		free_owned()


func test_point_blank_pushes_once_a_shot() -> void:
	for fam in GUNS:
		var pc := _player(fam, "Longsight Board", &"point_blank")
		var e := _enemy(pc, 4.0)
		_pull(pc, e, 5)
		near(e._knock.length(), 1.0, 0.001, "%s: 1 m, not one a pellet" % fam)
		check(e._knock.normalized().dot(pc.forward()) > 0.99, "%s: away from you" % fam)
		var far := _enemy(pc, 5.5)
		_pull(pc, far)
		near(far._knock.length(), 0.0, 0.001, "%s: too far" % fam)
		var elite := _enemy(pc, 3.0, Enums.Variant.ELITE)
		_pull(pc, elite)
		near(elite._knock.length(), Tuning.KNOCKBACK_ELITE_MULT, 0.001, "%s: an Elite, less" % fam)
		var boss := _enemy(pc, 3.0)
		boss.boss_rank = "boss"
		_pull(pc, boss)
		near(boss._knock.length(), 0.0, 0.001, "%s: never a boss" % fam)
		free_owned()


## The Burner's rounds burst instead of striking, and it is as short as the Scattergun.
func test_point_blank_works_for_the_burner() -> void:
	var pc := _player("Burner", "Longsight Board", &"point_blank")
	var e := _enemy(pc, 3.0)
	var pull := {"charged": false, "hit": false, "seen": {}}
	for i in 3:
		pc._land_round(pull, pc._blast.bind(e.global_position, 1.1, 1.0))
	near(e._knock.length(), 1.0, 0.001)


func test_spotter_is_one_roll_a_shot_from_far_away() -> void:
	var r: Dictionary = ArmorPerks.rules(&"spotter")[0]
	eq([r.trigger, r.chance], [BuildEvents.SHOT_HIT, 0.15])
	for fam in GUNS:
		for metres in [9.0, 7.0]:
			var pc := _player(fam, "Longsight Board", &"spotter")
			for rule in pc.build.rules:
				if rule.get("trigger", &"") == BuildEvents.SHOT_HIT:
					rule.chance = 1.0   # sure, to see where it can happen
			var e := _enemy(pc, metres)
			e.set_meta(&"react_until", INF)   # step 597: Exposed would react with the gun's own status now and then
			var landed := []   # only the Expose: the gun's own status lands too
			pc.build.fired.connect(func(t, c): if t == BuildEvents.STATUS and c.status == S.EXPOSED: landed.append(1))
			_pull(pc, e, 5)
			eq(e.statuses.has(S.EXPOSED), metres > 8.0, "%s at %.0f m" % [fam, metres])
			check(landed.size() <= 1, "%s: once" % fam)
			free_owned()


func test_a_melee_weapon_gets_nothing_from_the_perks() -> void:
	for perk in ArmorPerks.pool("Longsight Board"):
		var pc := _player("Longblade", "Longsight Board", perk)
		for rule in pc.build.rules:
			rule.chance = 1.0
		var e := _enemy(pc, 1.0)
		var got := _shares(pc)
		pc.swing()
		eq(got, [0.0], perk)
		near(e._knock.length(), 0.0, 0.001, perk)
		check(not e.statuses.has(S.EXPOSED), perk)
		free_owned()
