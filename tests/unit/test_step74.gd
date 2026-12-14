extends TestCase
## Step 74 (batch C): the Siltmaw's tunnelling heave (every 2nd special: a red lane through you,
## the ground along it heaves at the end, it surfaces at the far end).

const FAR := Vector3(-950, 0, 950)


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
	e.setup(kind, 5, Enums.Variant.NORMAL, 11)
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


func _run(e: Enemy, done: Callable, steps: int = 120, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


func _begin(s: Enemy) -> void:
	s._set_buried(true)
	s._special_cd = 0.0
	s._start_special()


func test_second_special_is_the_heave() -> void:
	var pc := _player(FAR)
	var s := _enemy("Siltmaw", FAR + Vector3(-3, 0, 0), pc)
	var before := _telegraphs()
	_begin(s)
	var first: Array = _telegraphs().filter(func(t): return not (t in before))
	eq(first.size(), 1)
	eq(first[0].shape, AttackTelegraph.Shape.CIRCLE, "the first special is the surfacing circle")
	_run(s, func(): return not s.buried)
	var before2 := _telegraphs()
	s._set_buried(true)
	s._state = Enemy.State.MOVE
	s._special_cd = 0.0
	s._start_special()
	var lanes: Array = _telegraphs().filter(func(t): return not (t in before2))
	eq(lanes.size(), 1, "then a red lane")
	eq(lanes[0].shape, AttackTelegraph.Shape.LINE)
	check(lanes[0].duration >= float(s.profile.tell), "its tell is at least the surfacing's")
	check(s.buried, "still under the ground while the lane fills")
	_free([s, pc])


func test_heave_hits_the_lane_and_opens_it_up() -> void:
	var pc := _player(FAR)
	var s := _enemy("Siltmaw", FAR + Vector3(-3, 0, 0), pc)
	s._surface_turn = 1   # the next special is the heave
	var hp := pc.hp
	var h0 := Enemy.heaves
	_begin(s)
	_run(s, func(): return not s.buried)
	eq(Enemy.heaves, h0 + 1, "the ground heaves")
	check(pc.hp < hp, "you stayed in the lane: hurt")
	eq(s._state, Enemy.State.EMERGE, "it climbs out: the punish window")
	check(s.global_position.distance_to(FAR) > 1.0, "surfacing past you, at the far end of the lane")
	_free([s, pc])


func test_heave_misses_a_sidestep() -> void:
	var pc := _player(FAR + Vector3(0, 0, 0))
	var s := _enemy("Siltmaw", FAR + Vector3(-3, 0, 0), pc)
	s._surface_turn = 1
	var hp := pc.hp
	_begin(s)
	pc.global_position = FAR + Vector3(0, 0, 4.0)   # stepped out of the lane
	_run(s, func(): return not s.buried)
	check(pc.hp >= hp, "out of the lane: untouched")
	_free([s, pc])


func test_brinecrab_second_special_is_the_scuttle() -> void:
	var pc := _player(FAR)
	var c := _enemy("Brinecrab Sentinel", FAR + Vector3(0, 0, -2.5), pc)
	c.wall_probe = func(_f, _d, _l): return {}
	c._special_cd = 0.0
	var before := _telegraphs()
	c._start_special()
	var first: Array = _telegraphs().filter(func(t): return not (t in before))
	eq(first[0].shape, AttackTelegraph.Shape.CIRCLE, "the first special is the slam")
	for t in _telegraphs():
		t.free()
	c._queued = Callable()
	c._state = Enemy.State.MOVE
	var before2 := _telegraphs()
	c._start_special()
	var lane: Array = _telegraphs().filter(func(t): return not (t in before2))
	eq(lane.size(), 1)
	eq(lane[0].shape, AttackTelegraph.Shape.LINE, "then a red lane")
	check(lane[0].duration >= 0.6, "with a tell")
	# The lane runs sideways of the line to you.
	var d: Vector3 = lane[0].direction
	check(absf(d.dot(Vector3(0, 0, 1))) < 0.1, "round you, not at you")
	var h0 := Enemy.scuttles
	for i in 120:
		if Enemy.scuttles > h0:
			break
		c._physics_process(0.05)
		for t in _telegraphs():
			t._process(0.05)
	eq(Enemy.scuttles, h0 + 1, "it ends in the claw sweep")
	for i in 4:
		c._physics_process(0.05)
	check(c._open_t > 0.0 or c._state == Enemy.State.RECOVER, "and is left open")
	_free([c, pc])


func _guard(pc: Combatant) -> Sluiceguard:
	var g := Sluiceguard.new()
	g.setup("Sluiceguard", 5, Enums.Variant.NORMAL, 11)
	_root().add_child(g)
	g.global_position = FAR + Vector3(0, 0, -2)
	g.target = pc
	return g


func test_sluiceguard_armour_timer() -> void:
	var pc := _player(FAR)
	var g := _guard(pc)
	check(g.guarded(), "armoured to begin with")
	eq(g.modify_incoming(100.0, {}), 100.0 * Tuning.SLUICEGUARD_GUARD_MULT, "takes 50% while guarded")
	eq(g.modify_incoming(100.0, {"dot": true}), 100.0, "burning ticks are not halved")
	g.on_parried()
	check(not g.guarded(), "a parry opens it")
	eq(g.modify_incoming(100.0, {}), 100.0, "full damage in the window")
	for i in 70:
		g._physics_process(0.05)   # 3.5 s
	check(not g.guarded(), "still open at 3.5 s")
	for i in 12:
		g._physics_process(0.05)   # 4.1 s
	check(g.guarded(), "closed after 4 s")
	eq(g.modify_incoming(100.0, {}), 50.0)
	g.on_parried()
	g.on_parried()
	check(not g.guarded(), "a second parry refreshes it, no stacking")
	_free([g, pc])


func test_sluiceguard_parry_calls_it() -> void:
	var pc := _player(FAR)
	var g := _guard(pc)
	pc._parry(g)
	check(not g.guarded(), "the player's parry opens its guard")
	_free([g, pc])


func test_sluiceguard_swing_lands_on_the_contact_frame() -> void:
	var w := EnemyMoves.basic("Sluiceguard", "windup", "windup")
	check(EnemyMoves.KEYS.has(w) and EnemyMoves.CONTACT.has(w), "the wind-up is a keyed move with a contact frame")
	eq(float(EnemyMoves.CONTACT[w]), 0.9, "its contact is at the end of the wind-up (no long hold)")
	var keys: Array = EnemyMoves.KEYS[w]
	eq(float(keys[-2][0]), 0.9, "the contact pose is keyed there")


func test_lobbed_round_shows_its_landing() -> void:
	var holder := Node3D.new()
	_root().add_child(holder)
	var p := Projectile.fire_blast(holder, Vector3(0, 1.0, 0), Vector3(0, 0, -1), 14.0, 9.0, Callable(), Color.WHITE, true)
	var before := holder.get_children().filter(func(n): return n is AttackTelegraph)
	p.show_landing(3.0)
	var marks := holder.get_children().filter(func(n): return n is AttackTelegraph)
	eq(marks.size(), before.size() + 1, "one landing circle")
	var m: AttackTelegraph = marks[-1]
	eq(m.radius, 3.0, "as big as the real blast")
	check(m.color != AttackTelegraph.DANGER, "never the danger red")
	near(m.global_position.z, -9.0, 0.01, "at the landing spot")
	near(m.duration, 9.0 / 14.0, 0.01, "filling for the flight")
	var flat := Projectile.fire_blast(holder, Vector3(0, 1.0, 0), Vector3(0, 0, -1), 14.0, 9.0, Callable(), Color.WHITE, false)
	flat.show_landing(3.0)
	eq(holder.get_children().filter(func(n): return n is AttackTelegraph).size(), marks.size(), "a flat shot shows none")
	holder.free()
