extends TestCase
## Step 522: cheaper crowds. An ordinary enemy on the move decides every other tick, a calm far sentry every
## CALM_TICKS, and both move and turn every tick as before; the HUD restyles its lines only when something changed.

const TICK := 1.0 / 60.0


class Counted:
	extends Enemy
	var decided := 0
	var watched := 0

	func _decide(to: Vector3, dist: float) -> void:
		decided += 1
		super(to, dist)

	func _sentry(delta: float) -> void:
		watched += 1
		super(delta)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> Combatant:
	var pl := Combatant.new()
	pl.add_to_group("players")
	_root().add_child(own(pl))
	pl.global_position = at
	return pl


func _enemy(kind: String) -> Counted:
	var e := Counted.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 3)
	e.axis_lock_linear_y = true
	_root().add_child(own(e))
	e.global_position = Vector3.ZERO
	e.can_leash = false
	e._special_cd = 1000.0
	e._bolt_cd = 1000.0
	return e


func test_a_walker_decides_every_other_tick() -> void:
	_player(Vector3(0, 0, -200))
	var e := _enemy("Rustcarapace")
	for i in 40:
		e._physics_process(TICK)
	check(e.decided >= 20 and e.decided <= 21, "20 decisions in 40 ticks, got %d" % e.decided)


func test_it_walks_and_turns_every_tick() -> void:
	_player(Vector3(-200, 0, 0))   # a quarter turn away
	var e := _enemy("Rustcarapace")
	var gap := absf(wrapf(PI * 0.5 - e.rotation.y, -PI, PI))
	var keep := 1.0 - MoveFeel.smooth(e._turn(), TICK)
	for i in 12:
		e._physics_process(TICK)
		gap *= keep
		check(absf(absf(wrapf(PI * 0.5 - e.rotation.y, -PI, PI)) - gap) < 0.01, "tick %d: the turn is one tick's worth" % i)
	for i in 240:   # a brute walks at full speed once it faces where it goes
		e._physics_process(TICK)
	for i in 6:
		e._physics_process(TICK)
		check(Vector2(e.velocity.x, e.velocity.z).length() > 0.95 * e._speed(), "tick %d: it never slows between decisions" % i)


func test_its_countdowns_keep_time() -> void:
	_player(Vector3(0, 0, -200))
	var e := _enemy("Gullrake")
	e._strafe_timer = 10.0
	e._attack_cd = 10.0
	for i in 60:
		e._physics_process(TICK)
	check(absf(e._strafe_timer - 9.0) < 0.04, "a second of circling is a second, left %.3f" % e._strafe_timer)
	check(absf(e._attack_cd - (10.0 - e.cd_rate * Tuning.ENEMY_CD_RATE)) < 0.01, "cooldowns too, left %.3f" % e._attack_cd)


func test_bosses_and_rampagers_decide_every_tick() -> void:
	_player(Vector3(0, 0, -200))
	var e := _enemy("Rustcarapace")
	e.boss_rank = "miniboss"
	for i in 20:
		e._physics_process(TICK)
	eq(e.decided, 20)
	var r := _enemy("Rustcarapace")
	r.rampager = true
	check(not r._paced(), "nor a rampager")


func test_a_stun_ends_the_course() -> void:
	_player(Vector3(0, 0, -200))
	var e := _enemy("Rustcarapace")
	while not e._hold:
		e._physics_process(TICK)
	e.stun(0.5)
	e._physics_process(TICK)
	check(not e._hold, "nothing is left to hold")
	eq(Vector2(e.velocity.x, e.velocity.z), Vector2.ZERO, "and it stands")


## is_on_floor() needs a floor under it, so the calm sentry stands on one.
func test_a_far_calm_sentry_watches_less_often() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	_root().add_child(own(floor_body))
	var pl := _player(Vector3(Enemy.CALM_DIST + 5.0, 0, 0))
	var e := _enemy("Rustcarapace")
	e.axis_lock_linear_y = false
	e.floor_block_on_wall = false
	e.make_sentry()
	for i in 20:
		e._physics_process(TICK)
	check(e.is_on_floor(), "it stands")
	e._sleep_check()
	check(e._calm_far and not e.is_asleep(), "calm and far, not asleep")
	e.watched = 0
	for i in 40:
		e._physics_process(TICK)
	eq(e.watched, 10, "it looks about every fourth tick")
	pl.global_position.x = 20.0
	e._sleep_check()
	e.watched = 0
	for i in 8:
		e._physics_process(TICK)
	eq(e.watched, 8, "someone is closer: every tick")
	pl.global_position.x = Enemy.CALM_DIST + 5.0
	e._sleep_check()
	e.hp = e.max_hp - 1.0
	e._physics_process(TICK)
	check(not e._dormant(), "hurt from afar, it wakes on that very tick")


func test_the_hud_at_rest_restyles_nothing() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(own(pc))
	var hud := Hud.new()
	_root().add_child(own(hud))
	hud.player = pc
	hud._process(TICK)
	var n := [0]
	for c in [hud._hp_text, hud._weapon, hud._spells[0].name, hud._slots[0][0], hud._slots[1][3], hud._slots[1][4]]:
		(c as Control).theme_changed.connect(func(): n[0] += 1)
	for i in 5:
		hud._process(TICK)
	eq(n[0], 0, "five frames, nothing changed")
	pc.disk_slot = 1 if pc.disk_slot == 0 else 0
	hud._process(TICK)
	check(n[0] > 0, "another disk chosen: its box changes at once")
	pc.hp = pc.max_hp * 0.2
	hud._process(TICK)
	eq(hud._hp_text.get_theme_color("font_color"), UiStyle.danger().lightened(0.2), "low HP turns red at once")
	eq(hud._hp.fill, UiStyle.hp_color(float(pc.hp) / pc.max_hp), "and so does the bar")


func test_the_second_relic_slot_still_opens_with_its_goal() -> void:
	var p := PlayerProgress.new()
	check(not RelicDef.slot2_open(p), "locked at first")
	p.kills[&"spire_leviathan"] = 1
	check(RelicDef.slot2_open(p), "open once the Leviathan has fallen")
	check(not RelicDef.slot2_open(PlayerProgress.new()), "and it is each profile's own")
