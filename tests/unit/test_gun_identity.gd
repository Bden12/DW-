extends TestCase
## Step 163: the Handcannon pushes normal enemies back (never bosses or anything mid-travel), the
## Rifle's hit on an enemy mid wind-up is a sure crit, and only the Rifle's charged shot pierces.

const FAR := Vector3(-900, 0, 900)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(family: String) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon(family)
	pc.weapon_item = GearItem.of_weapon(pc.weapon)
	_root().add_child(pc)
	pc.global_position = FAR
	return pc


func _enemy(variant: Enums.Variant = Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup("Gristlehop", 5, variant, 11)
	e.max_hp = 100000.0
	e.hp = 100000.0
	_root().add_child(e)
	e.global_position = FAR + Vector3(3, 0, 0)
	return e


func _free(nodes: Array) -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()


func test_weapon_data() -> void:
	near(SliceContent.weapon("Handcannon").knockback, Tuning.HANDCANNON_KNOCKBACK, 0.001, "the Handcannon pushes")
	eq(SliceContent.weapon("Rifle").knockback, 0.0, "the Rifle doesn't")
	check(SliceContent.weapon("Rifle").pierce, "the Rifle pierces on its own")
	check(not SliceContent.weapon("Handcannon").pierce, "the Handcannon doesn't")
	near(SliceContent.weapon("Rifle").crit_chance, Tuning.RIFLE_CRIT_CHANCE, 0.001, "Rifle crit from Tuning")


func test_knock_rules() -> void:
	var e := _enemy()
	check(e.knock(Vector3(1, 0.7, 0), 0.5), "a normal enemy is pushed")
	near(e._knock.length(), 0.5, 0.001, "by the distance asked")
	near(e._knock.y, 0.0, 0.001, "flat")
	e._knock = Vector3.ZERO
	e._state = Enemy.State.WINDUP
	check(e.knock(Vector3.RIGHT, 0.5), "a push lands during a wind-up")
	eq(e._state, Enemy.State.WINDUP, "and never cancels the tell")
	e._knock = Vector3.ZERO
	for s in [Enemy.State.TRAVEL, Enemy.State.EMERGE, Enemy.State.LATCHED]:
		e._state = s
		check(not e.knock(Vector3.RIGHT, 0.5), "no push in state %d" % s)
	e._state = Enemy.State.MOVE
	e.boss_rank = "boss"
	check(not e.knock(Vector3.RIGHT, 0.5), "bosses never move")
	e.boss_rank = "mini"
	check(not e.knock(Vector3.RIGHT, 0.5), "nor mini-bosses")
	eq(e._knock, Vector3.ZERO, "nothing queued")
	_free([e])


func test_handcannon_push_by_shot() -> void:
	var pc := _player("Handcannon")
	var e := _enemy()
	pc._gun_hit(e, 1.0, Vector3.RIGHT, false)
	near(e._knock.length(), Tuning.HANDCANNON_KNOCKBACK, 0.001, "a plain shot")
	e._knock = Vector3.ZERO
	pc._gun_hit(e, 1.0, Vector3.RIGHT, true)
	near(e._knock.length(), Tuning.HANDCANNON_KNOCKBACK * Tuning.KNOCKBACK_HEAVY_MULT, 0.001, "a special round")
	e._knock = Vector3.ZERO
	pc._gun_hit(e, Tuning.CHARGE_MULT, Vector3.RIGHT, false)
	near(e._knock.length(), Tuning.HANDCANNON_KNOCKBACK * Tuning.KNOCKBACK_HEAVY_MULT, 0.001, "a charged shot")
	var el := _enemy(Enums.Variant.ELITE)
	pc._gun_hit(el, 1.0, Vector3.RIGHT, false)
	near(el._knock.length(), Tuning.HANDCANNON_KNOCKBACK * Tuning.KNOCKBACK_ELITE_MULT, 0.001, "Elites half as far")
	var rp := _player("Rifle")
	var r := _enemy()
	rp._gun_hit(r, 1.0, Vector3.RIGHT, false)
	eq(r._knock, Vector3.ZERO, "the Rifle never pushes")
	_free([pc, e, el, rp, r])


func test_rifle_tell_shot_always_crits() -> void:
	var pc := _player("Rifle")
	var e := _enemy()
	pc.rng.seed = 163
	e._state = Enemy.State.WINDUP
	check(e.is_telling(), "a wind-up is a tell")
	var crits := 0
	var landed := 0
	var got := {}
	pc.build.fired.connect(func(t, _c): got[t] = got.get(t, 0) + 1)
	for i in 40:
		pc._gun_hit(e, 1.0, Vector3.RIGHT, false)
	landed = got.get(BuildEvents.HIT, 0)
	crits = got.get(BuildEvents.CRIT, 0)
	check(landed == 40, "every shot hit")
	check(crits >= 30, "nearly every shot on a tell crits (all but blocks): %d" % crits)
	e._state = Enemy.State.MOVE
	check(not e.is_telling(), "moving is no tell")
	got.clear()
	for i in 40:
		pc._gun_hit(e, 1.0, Vector3.RIGHT, false)
	check(got.get(BuildEvents.CRIT, 0) < 15, "off a tell, crits stay rare: %d" % got.get(BuildEvents.CRIT, 0))
	var hc := _player("Handcannon")
	var h := _enemy()
	h._state = Enemy.State.WINDUP
	var hgot := {}
	hc.rng.seed = 163
	hc.build.fired.connect(func(t, _c): hgot[t] = hgot.get(t, 0) + 1)
	for i in 40:
		hc._gun_hit(h, 1.0, Vector3.RIGHT, false)
	check(hgot.get(BuildEvents.CRIT, 0) < 15, "the tell shot is the Rifle's alone")
	_free([pc, e, hc, h])
