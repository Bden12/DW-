extends TestCase
## Step 39: the Brinecrab Sentinel (a guard brute: its big claw blocks blows from the front, its
## slam can be parried and leaves it open) and the Gullrake (a swarm flyer: a flock weaving round
## you that rakes down one at a time), with their models (GDD 17 F).

const FAR := Vector3(-1150, 0, 1150)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _enemy(kind: String, at: Vector3, target: Combatant) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()


func _run(e: Enemy, done: Callable, steps: int = 80, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


func test_data_profiles_and_moves() -> void:
	for k in ["Brinecrab Sentinel", "Gullrake"]:
		check(SliceContent.ENEMIES.has(k), "%s is in the roster" % k)
		check(ModelLibrary.has_recipe(ModelLibrary.id_for(k)), "%s has a rig" % k)
		check(ModelLibrary.art_path(ModelLibrary.id_for(k)) != "", "%s has its Blender model" % k)
	var bc := EnemyProfiles.of("Brinecrab Sentinel")
	eq(bc.pattern, "guard")
	eq(bc.special, "slam")
	check(float(bc.tell) >= 0.6, "the slam has a readable tell")
	check(float(bc.turn) < 2.5, "it turns slowly, so you can get round its claw")
	var gr := EnemyProfiles.of("Gullrake")
	eq(gr.pattern, "flock")
	eq(gr.special, "rake")
	check(gr.get("no_squad", false), "a flock follows its own lead, not a commander")
	for a in ["bc_ready", "bc_snip", "bc_block", "bc_slam", "bc_stuck", "gr_rear", "gr_rake", "gr_land"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["bc_ready", "gr_rear"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["bc_snip", "bc_slam", "gr_rake"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Brinecrab Sentinel", "strike", "strike"), "bc_snip")


func test_claw_guards_the_front_only() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.0))
	var b := _enemy("Brinecrab Sentinel", FAR, pc)
	b.rotation.y = 0.0   # facing -z, at you
	check(b.claw_guards(FAR + Vector3(0, 0, -2.0)), "from the front: the claw takes it")
	check(b.claw_guards(FAR + Vector3(1.0, 0, -2.0)), "a little off to one side: still the claw")
	check(not b.claw_guards(FAR + Vector3(2.0, 0, 0)), "from the side: it lands")
	check(not b.claw_guards(FAR + Vector3(0, 0, 2.0)), "from behind: it lands")
	var r := b.claw_block({"damage": 100, "crit": true, "blocked": false})
	eq(r.damage, roundi(100 * float(b.profile.guard_mult)), "a blocked blow does guard_mult")
	check(r.blocked and not r.crit and r.get("guarded", false), "blocked, never a crit")
	# Your weapon: the same blow from the front and from behind.
	var front := pc.weapon_strike(b, 1.0, false)
	check(front.blocked, "your blow from the front is blocked")
	pc.global_position = FAR + Vector3(0, 0, 2.0)
	var hp := b.hp
	var back := pc.weapon_strike(b, 1.0, false)
	check(not back.blocked and b.hp < hp, "from behind it lands in full")
	check(back.damage > front.damage, "and does far more")
	_free([b, pc])


func test_no_guard_while_reeling() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.0))
	var b := _enemy("Brinecrab Sentinel", FAR, pc)
	b.rotation.y = 0.0
	b.stun(1.0)
	check(not b.claw_guards(pc.global_position), "stunned: its front is open")
	_free([b, pc])


func test_slam_opens_it_up() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.0))
	var b := _enemy("Brinecrab Sentinel", FAR, pc)
	b.rotation.y = 0.0
	check(b._special_ready(pc.global_position - b.global_position), "you're in front: it can slam")
	var before := _telegraphs()
	b._start_special()
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	eq(t.size(), 1, "a red circle in front of it")
	eq(t[0].shape, AttackTelegraph.Shape.CIRCLE)
	check(t[0].global_position.z < b.global_position.z - 1.0, "in front, where the claw comes down")
	near(t[0].duration, float(b.profile.tell), 0.001, "filling for its tell")
	check(not b.claw_guards(pc.global_position), "the claw is up: its front is open all through the tell")
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, t[0].radius)
	check(pc.hp < hp, "the slam lands on you: you stayed on the circle")
	_run(b, func(): return b._state == Enemy.State.RECOVER)
	check(b._open_t > 0.0 and not b.claw_guards(pc.global_position), "the claw is stuck: its front is open")
	_run(b, func(): return b._open_t <= 0.0)
	check(b.claw_guards(pc.global_position), "until it wrenches it free")
	_free([b, pc])


func test_parry_the_slam() -> void:
	var pc := _player(FAR + Vector3(0, 0, -2.0))
	var b := _enemy("Brinecrab Sentinel", FAR, pc)
	b.rotation.y = 0.0
	var before := _telegraphs()
	b._start_special()
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	pc._press_age = 0.0
	pc._window_age = 10.0
	pc.guard_up()
	check(pc.parry_open(), "a fresh guard opens a parry window")
	var hp := pc.hp
	t[0].landed.emit(t[0].global_position, t[0].radius)
	eq(pc.hp, hp, "parried: nothing gets through")
	eq(b._state, Enemy.State.DAZED, "and it reels")
	check(not b.claw_guards(pc.global_position), "its front open while it does")
	_free([b, pc])


func test_gullrake_hovers_and_flocks() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var g := _enemy("Gullrake", FAR, pc)
	var h := _enemy("Gullrake", FAR + Vector3(0.4, 0, 0), pc)
	var r := _enemy("Reedlash", FAR + Vector3(30, 0, 0), pc)
	check(g.body_mesh.position.y > r.body_mesh.position.y + 0.5, "a flyer: it hovers")
	check(g.flock_mates().has(h), "its flock")
	var push := g._flock_spacing()
	check(push.x < 0.0, "it keeps apart from a mate too close")
	_free([g, h, r, pc])


func test_rakes_one_at_a_time() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var g := _enemy("Gullrake", FAR, pc)
	var h := _enemy("Gullrake", FAR + Vector3(3, 0, 0), pc)
	var to := pc.global_position - g.global_position
	check(g._special_ready(to) and h._special_ready(pc.global_position - h.global_position), "both could rake")
	var before := _telegraphs()
	g._start_special()
	check(g.raking, "one peels off")
	var t: Array = _telegraphs().filter(func(x): return not (x in before))
	eq(t.size(), 1, "a red line through you")
	eq(t[0].shape, AttackTelegraph.Shape.LINE)
	near(t[0].duration, float(g.profile.tell), 0.001, "filling for its tell")
	h._mates_t = 0.0
	check(not h._special_ready(pc.global_position - h.global_position), "its mate waits its turn")
	var r0 := Enemy.rakes
	_run(g, func(): return g._state == Enemy.State.TRAVEL)
	eq(Enemy.rakes, r0 + 1, "it swoops down the line")
	_run(g, func(): return g._state == Enemy.State.RECOVER)
	eq(g._state, Enemy.State.RECOVER, "then it lands (the punish)")
	_run(g, func(): return g._state == Enemy.State.MOVE)
	g._pattern(pc.global_position - g.global_position, 6.0, 0.05)
	check(not g.raking, "back with the flock")
	h._mates_t = 0.0
	check(h._special_ready(pc.global_position - h.global_position), "now the next may go")
	_free([g, h, pc])


func test_rake_hits_who_stays_on_the_line() -> void:
	var pc := _player(FAR + Vector3(0, 0, -4))
	var g := _enemy("Gullrake", FAR, pc)
	g._start_special()
	var hp := pc.hp
	# Drive it down the line by hand (no physics steps in unit tests).
	_run(g, func(): return g._state == Enemy.State.TRAVEL)
	g.global_position = pc.global_position + Vector3(0, 0, 0.3)
	g._physics_process(0.02)
	check(pc.hp < hp, "the rake lands on whoever is still on the line")
	_free([g, pc])


func test_a_woken_flock_comes_at_once() -> void:
	var pc := _player(FAR + Vector3(0, 0, -6))
	var g := _enemy("Gullrake", FAR, pc)
	g.make_sentry()
	g._special_cd = 3.0
	g.wake()
	check(g._special_cd <= float(g.profile.first_rake[1]), "the first rake comes moments after it wakes")
	_free([g, pc])
