extends TestCase
## Step 511: only a charged blow's own hits count as charged. The mark used to stay on after the first one, so every
## "charged blows ..." perk, relic and tree node worked on every blow from then on.

const FAR := Vector3(900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(weapon: String) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon_item = GearItem.of_weapon(SliceContent.weapon(weapon, Enums.Grade.ALPHA))
	pc.weapon = pc.weapon_item.weapon
	own(pc)
	_root().add_child(pc)
	pc.model = null   # blows land at once, with no wind-up to wait for
	pc.global_position = FAR
	return pc


func _enemy(at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	own(e)
	_root().add_child(e)
	e.global_position = at
	return e


## [charged?] of every hit the player lands, in order.
func _hits(pc: PlayerController) -> Array:
	var got := []
	pc.build.fired.connect(func(t, c): if t == BuildEvents.HIT: got.append(c.charged))
	return got


## Every round in the air, and none of an earlier test's.
func _rounds() -> Array:
	return _root().get_children().filter(func(c): return c is Projectile and not c.is_queued_for_deletion())


func _fly(rounds: Array) -> void:
	for i in 60:
		for r in rounds:
			if is_instance_valid(r) and not r.is_queued_for_deletion():
				r._physics_process(1.0 / 30.0)


func test_the_blow_after_a_charged_one_is_not_charged() -> void:
	var pc := _player("Longblade")
	_enemy(FAR + pc.forward() * 1.5)
	var got := _hits(pc)
	pc.swing()
	pc.charge_attack()
	pc.swing()
	eq(got, [false, true, false])
	check(not pc._charged_blow, "off again")


func test_a_charged_miss_leaves_nothing_behind() -> void:
	var pc := _player("Longblade")
	pc.charge_attack()
	_enemy(FAR + pc.forward() * 1.5)
	var got := _hits(pc)
	pc.swing()
	eq(got, [false])


func test_each_round_keeps_its_own_mark() -> void:
	for r in _rounds():
		r.free()
	for fam in ["Rifle", "Launcher"]:
		var pc := _player(fam)
		_enemy(FAR + pc.forward() * 5.0)
		var got := _hits(pc)
		pc.charge_attack()
		var charged := _rounds()
		pc.shoot()   # fired while the charged one is in the air, and landing first
		_fly(_rounds().filter(func(r): return not charged.has(r)))
		eq(got, [false], "%s: the plain round" % fam)
		_fly(charged)
		eq(got, [false, true], "%s: the charged round" % fam)
		check(not pc._charged_blow, "%s: off again" % fam)
		for r in _rounds():
			r.free()
		free_owned()
