extends TestCase
## Step 668 (playtest 6 row B5): Tolmarrow stands on the floor and falls on its back, and the bells round its hall toll, are struck by it and by you.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = 1.0e7
	return pc


func _boss(target: Combatant, at := Vector3.ZERO) -> Tolmarrow:
	var e := Tolmarrow.new()
	e.setup("Tolmarrow", 70, Enums.Variant.NORMAL, 7, Enums.Mode.HARD)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	e.set_arena(Vector3.ZERO, Vector2(15, 15))
	e.target = target
	e._retarget = 1.0e6
	e._attack_timer = 1.0e6
	return e


func _free(list: Array) -> void:
	for n in list:
		if n is Knellborn:
			n.clear_arena()
		n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is WaveRing or n is LowRing or n is HallBell or n is FloorHazard or n is GPUParticles3D or n is Label3D \
				or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


func _run(e: Tolmarrow, seconds: float, done := Callable()) -> bool:
	for i in roundi(seconds / 0.05):
		e._physics_process(0.05)
		e._process(0.05)
		e.model._process(0.05)
		if done.is_valid() and done.call():
			return true
	return not done.is_valid()


## The lowest point of its shell over the floor, as it is drawn.
func _low(e: Tolmarrow) -> float:
	return Tolmarrow.shell_low(e.model.hips.global_transform * Transform3D(Basis(Vector3.RIGHT, Tolmarrow.SHELL_TIP), Tolmarrow.SHELL_AT))


func test_it_stands_on_the_floor_not_over_it() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p)
	_run(e, 1.0)
	near(e.model.global_position.y, 0.0, 0.05, "its feet are where its body is")
	_free([p, e])


func test_overturned_it_lies_on_its_shell_whatever_the_model_writes() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p)
	_run(e, 0.5)
	e._topple()
	_run(e, 0.6)
	var least := INF
	var most := -INF
	for i in 80:
		_run(e, 0.05)
		least = minf(least, _low(e))
		most = maxf(most, _low(e))
		check(e.model.global_basis.y.normalized().y < 0.05, "on its back, legs in the air (%.2f)" % e.model.global_basis.y.normalized().y)
	check(least > -0.35 and most < 0.35, "the shell stays on the floor (%.2f..%.2f)" % [least, most])
	check(_run(e, 4.0, func(): return e.stage == Knellborn.Stage.IDLE), "up again")
	_run(e, 1.0)
	near(e.model.global_position.y, 0.0, 0.08, "and on its feet")
	_free([p, e])


func test_the_bells_hang_round_the_hall_and_toll_in_turn() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p)
	_run(e, 14.0)
	eq(e.bells.size(), 6)
	check(e.tolls >= 2, "two tolls in 14 s (%d)" % e.tolls)
	for b in e.bells:
		check(absf(b.global_position.x) < 15.0 and absf(b.global_position.z) < 15.0, "inside the hall")
	e.phase = 2
	var before := e.tolls
	e._toll(0)
	_run(e, 1.2)
	eq(e.tolls - before, 2, "from phase 2 the one across follows")
	e._begin_knell()
	before = e.tolls
	_run(e, 4.0)
	eq(e.tolls, before, "silent in a Knell")
	_free([p, e])


func test_a_ring_is_jumped_and_can_be_walked_out_of() -> void:
	for c in [[Vector3(-8, 0, -6.45), true], [Vector3(-8, 0.9, -6.45), false], [Vector3(3, 0, -6.45), false]]:
		var p := _player(c[0])
		var e := _boss(p, Vector3(0, 0, 12))
		e._hang_bells()
		var hp := p.hp
		e._send_ring(0)
		var r: LowRing = e._rings[0]
		r._who = [p]
		while is_instance_valid(r) and not r.is_queued_for_deletion():
			r.advance(0.02)
		eq(p.hp < hp, c[1], "at %s" % c[0])
		_free([p, e])


func test_in_a_topple_the_room_runs_at_half_pace_warning_and_all() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p)
	_run(e, 0.2)
	e._topple()
	e._tick_bells(0.05)
	var r: LowRing = e._rings.back()
	near(r.warn_pace, Tuning.BOSS_TOPPLE_PACE, 0.001)
	var t := 0.0
	while r.radius() < 0.0 and t < 5.0:
		e._tick_bells(0.05)
		t += 0.05
	near(t, Tolmarrow.BELL_WARN / Tuning.BOSS_TOPPLE_PACE, 0.12, "a longer warning, never a shorter one")
	_free([p, e])


func test_it_strikes_the_nearest_bell_and_its_claw_goes_numb() -> void:
	for ph in [1, 2]:
		var p := _player(Vector3(0, 0, 9))
		var e := _boss(p, Vector3(-4, 0, -2))
		_run(e, 0.2)
		e.phase = ph
		check(e.use("bell"), "it can")
		var m := e._cur as BellBlow
		eq(m.bell, 0)
		check(m.tell_time >= Tolmarrow.BELL_CLAW_TELL, "the claw's own warning is whole")
		var big := {}
		check(_run(e, 6.0, func():
			for x in e.moves.running:
				if x is RingVolley:
					big[x.get_instance_id()] = x.centre
			return e.is_open()), "then it is open")
		_run(e, 0.2, func():
			for x in e.moves.running:
				if x is RingVolley:
					big[x.get_instance_id()] = x.centre
			return false)
		check(e.global_position.distance_to(e.bell_at(0)) < Tolmarrow.BELL_NEAR, "beside the bell")
		eq(e.bar_state_text(), "CLAW NUMB  ·  STRIKE NOW")
		eq(big.size(), ph, "one ring, from phase 2 the bell across the hall too")
		_free([p, e])


func test_a_roll_that_ends_at_a_bell_rings_it_and_a_siblings_does_not() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p)
	_run(e, 0.2)
	eq(e.rolled_into(Vector3(-12.6, 0, -6)), 0)
	eq(e.rolled_into(Vector3(12.6, 0, 12.6)), -1, "none in the near corner")
	var k: Knellborn = SliceContent.make_enemy("Klaxon")
	k.setup("Klaxon", 70, Enums.Variant.NORMAL, 7, Enums.Mode.HARD)
	_root().add_child(k)
	k.set_physics_process(false)
	var m := Tolmarrow.bell_roll(k, 3)
	m.on_leg.call(0, Vector3.ZERO, Vector3(-12.6, 0, -6))
	eq(k.moves.running.size(), 0, "phase 1: nothing rings for it")
	_free([p, e, k])


func test_your_blow_on_a_bell_beside_it_fills_its_gauge_once_a_while() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p, Vector3(-9, 0, -6))
	_run(e, 0.2)
	e.bells[3].strike()
	eq(e.break_gauge, 0.0, "across the hall: only a note")
	check(e.bells[0].offered and not e.bells[3].offered, "the one that would work says so")
	e.bells[0].strike()
	near(e.break_gauge / e.break_max, Tolmarrow.BELL_GAUGE, 0.001)
	_run(e, 1.0)
	e.bells[0].strike()
	near(e.break_gauge / e.break_max, Tolmarrow.BELL_GAUGE, 0.001, "it has to hang still first")
	eq(e.bells_struck, 1)
	e.bells[0].rest = 0.0
	e._topple()
	e.bells[0]._since = 9.0
	e.bells[0].strike()
	eq(e.break_gauge, 0.0, "never while it is down")
	_free([p, e])


func test_the_bells_go_with_it() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p)
	_run(e, 5.0)
	e.clear_arena()
	check(e.bells.is_empty() and e._rings.is_empty(), "cleared")
	_free([p, e])
