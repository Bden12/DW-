extends TestCase
## Step 434 (PLAN-knellborn row K2; GDD 18): Bellwether, the Rot Shepherd: the Drive and its ghost, the runner lanes of PatternMove, the tide's two
## halves, the flock's gap, the rot it leaves, and both echoes that are real now (its Drive for Tolmarrow, his roll for it).

const FAR := Vector3(-1150, 0, 1150)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = 1.0e7
	return pc


func _boss(target: Combatant, kind := "Bellwether") -> Knellborn:
	var e: Knellborn = SliceContent.make_enemy(kind)
	e.setup(kind, 72, Enums.Variant.NORMAL, 7, Enums.Mode.HARD)
	_root().add_child(e)
	e.global_position = Vector3.ZERO
	e.target = target
	e._physics_process(0.0)
	e._retarget = 1000.0
	return e


func _free(list: Array) -> void:
	for n in list:
		if n is Knellborn:
			n.clear_arena()
		n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is WaveRing or n is FloorHazard or n is GPUParticles3D or n is Label3D or n.get_class() == "Node3D":
			n.free()


func _run(e: Enemy, done: Callable, seconds := 40.0, dt := 0.05) -> bool:
	var t := 0.0
	while t < seconds:
		if done.call():
			return true
		e._physics_process(dt)
		t += dt
	return done.call()


func test_the_drive_runs_three_lanes_and_leaves_its_horns_in_the_wall() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p) as Bellwether
	var ends := []
	check(e.use("drive"), "starts")
	var m := e._cur as LaneRush
	var inner := m.on_leg
	m.on_leg = func(i, a, b):
		ends.append(b)
		inner.call(i, a, b)
	var beats := []
	_run(e, func():
		if m.running and m.leg < 3 and not beats.has(m.leg):
			beats.append(m.leg)
			eq(e.model._action, "be_charge", "leg %d runs with its head down" % m.leg)
		p.global_position = Vector3(8.0 if m.leg % 2 == 0 else -8.0, 0, 5)
		return e.is_open(), 20.0)
	eq(ends.size(), 3)
	for b in ends:
		check(maxf(absf(b.x), absf(b.z)) > 15.0 - Bellwether.WALL - 0.1, "to the wall: %s" % b)
		check(absf(b.x) <= 15.0 - Bellwether.WALL + 0.01 and absf(b.z) <= 15.0 - Bellwether.WALL + 0.01, "and no further: %s" % b)
	eq(e.bar_state_text(), "HORNS IN THE WALL  ·  STRIKE NOW")
	check(e._rot.is_empty(), "no rot in phase 1")
	_free([p, e])


func test_a_charge_runs_past_you_and_never_carries_you() -> void:
	for kind in ["Bellwether", "Tolmarrow"]:
		var pc := _player(Vector3(0, 0, 8))
		var b := _boss(pc, kind)
		var rush: LaneRush = Knellborn.signature(kind, b)
		rush.start(b, pc)
		b._cur = rush
		b._pass_players()
		check(pc not in b.get_collision_exceptions(), "%s: solid while it only marks the lane" % kind)
		for i in 200:
			if rush.running:
				break
			rush.tick(0.05)
		b._pass_players()
		check(pc in b.get_collision_exceptions(), "%s: at a run it goes through whoever it hits" % kind)
		rush.cancel()
		b._cur = null
		b.global_position = pc.global_position
		b._pass_players()
		check(pc in b.get_collision_exceptions(), "%s: standing in it, you can still walk out" % kind)
		check(pc._shove.length() >= 6.0, "%s: and it slides you out from under it" % kind)
		b.global_position = b.center + Vector3(11, 0, 0)
		pc.global_position = b.global_position + Vector3(1.5, 0, 0)
		b._pass_players()
		check(absf(pc._shove.z) > absf(pc._shove.x), "%s: along the wall when you are behind it" % kind)
		b.global_position = pc.global_position + Vector3(8, 0, 0)
		b._pass_players()
		check(pc not in b.get_collision_exceptions(), "%s: clear of it, it is solid again" % kind)
		_free([b, pc])


func test_a_ghost_runs_beside_it_from_phase_two_and_hurts_only_where_it_is() -> void:
	var p := _player(FAR)
	var e := _boss(p)
	var m := PatternMove.new("t")
	m.shot({"tell": 1.0, "shape": "run", "speed": 10.0, "len": 20.0, "w": 3.0, "pos": Vector3.ZERO, "dir": Vector3.RIGHT, "blow": 1.0,
		"runner": Bellwether.ram_of_light})
	m.start(e, p)
	m.tick(0.9)
	check(not m.hits(Vector3(0.5, 0, 0)), "a warning first")
	m.tick(0.2)
	check(m.hits(Vector3(0.5, 0, 0)), "it sets out")
	check(not m.hits(Vector3(10, 0, 0)), "not where it has yet to come")
	m.tick(0.9)
	check(m.hits(Vector3(10, 0, 0)) and not m.hits(Vector3(5, 0, 0)), "only where it is now")
	check(not m.hits(Vector3(10, 0, 2.2)), "and only in its lane")
	for i in 30:
		m.tick(0.1)
	check(m.is_done(), "gone at the end")
	e.phase = 2
	e.use("drive")
	var ghosts := e.moves.running.filter(func(r): return r.id == "ghost")
	eq(ghosts.size(), 1, "one ghost a leg")
	var rush := e._cur as LaneRush
	var off: Vector3 = ghosts[0].shots[0].pos - rush.from
	near(absf(off.dot(rush.dir.cross(Vector3.UP))), Bellwether.GHOST_SIDE, 0.01, "in its own lane")
	check(Bellwether.GHOST_SIDE > (Tuning.KB_ROLL_WIDTH + 3.4) * 0.5, "a strip between them is clear")
	_free([p, e])


func test_the_tide_takes_one_half_then_the_other() -> void:
	var p := _player(Vector3(6, 0, 4))
	var e := _boss(p)
	e.phase = 2
	e.use("tide")
	var m := e._cur as PatternMove
	e.moves.tick(1.5)
	var a: Dictionary = m.shots[0]
	var b: Dictionary = m.shots[1]
	check(PatternMove.shot_hits(a, p.global_position), "first where you stand")
	for x in range(-14, 15, 4):
		for z in range(-14, 15, 4):
			var at := Vector3(x, 0, z)
			check(PatternMove.shot_hits(a, at) != PatternMove.shot_hits(b, at) or x == 0 or z == 0, "every spot is in just one half (%s)" % at)
	check(b.at + b.tell - a.at - a.tell >= 1.2, "time to cross the middle")
	_free([p, e])


func test_the_flock_leaves_a_gap_you_can_walk_to() -> void:
	var p := _player(Vector3(-9, 0, 2))
	var e := _boss(p) as Bellwether
	e.phase = 3
	for s in 30:
		e.rng.seed = s
		p.global_position = Vector3(-14 + s, 0, 14 - s)
		e.gaps.clear()
		var m := e._flock(Bellwether.FLOCK_WAVES, Bellwether.FLOCK_TELL)
		eq(e.gaps.size(), 2)
		var n: Vector3 = m.shots[0].dir.cross(Vector3.UP).abs()
		var open_at := func(g: int) -> float: return (g + Bellwether.FLOCK_GAP * 0.5) * Bellwether.LANE - 15.0
		var me: float = p.global_position.dot(n)
		check(absf(open_at.call(e.gaps[0]) - me) <= 9.0,
			"the first gap is near (%.1f from %.1f)" % [open_at.call(e.gaps[0]), me])
		check(absi(e.gaps[1] - e.gaps[0]) == 2, "the second is two lanes on (%s)" % [e.gaps])
		for w in 2:
			var spot: Vector3 = n * open_at.call(e.gaps[w])
			for s2 in m.shots:
				if is_equal_approx(s2.at, Bellwether.FLOCK_BETWEEN * w):
					check(absf(s2.pos.dot(n) - open_at.call(e.gaps[w])) >= Bellwether.LANE * 1.4, "nothing runs through the gap (%s)" % spot)
	eq(TestCase.tree.get_nodes_in_group("enemies").filter(func(x): return x != e).size(), 0, "no adds")
	_free([p, e])


func test_the_ground_sours_behind_it_and_is_cleared() -> void:
	var p := _player(Vector3(13, 0, 13))
	var e := _boss(p) as Bellwether
	e.phase = 2
	e._attack_timer = 1000.0
	_run(e, func():
		p.global_position = Vector3(13, 0, 13) if e.global_position.x < 5 else Vector3(-13, 0, -13)
		return false, 8.0)
	check(e._rot.size() >= 2, "rot where it trod (%d)" % e._rot.size())
	check(e._rot.size() <= Bellwether.ROT_MAX, "never more than it may")
	for i in 30:
		e.sour(Vector3(i, 0, 0))
	eq(e._rot.size(), Bellwether.ROT_MAX)
	e.clear_arena()
	eq(e._rot.size(), 0, "a retry starts clean")
	_free([p, e])


func test_every_move_of_every_phase_runs_to_its_end() -> void:
	var p := _player(Vector3(5, 0, 3))
	var e := _boss(p)
	for ph in [1, 2, 3]:
		e.phase = ph
		for which in ["hook", "drive", "rain", "roots", "tide", "flock"]:
			check(e.use(which), which)
			check(_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 20.0), "%s in phase %d ends" % [which, ph])
	check(p.statuses.has(Enums.Status.POISON), "its rot poisons")
	e._begin_knell()
	_run(e, func(): return e.moves.running.any(func(r): return r.id == "flock"), 6.0)
	check(e.moves.running.any(func(r): return r.id == "flock"), "the flock crosses while it tolls")
	_free([p, e])


func test_both_echoes_are_real_now() -> void:
	var p := _player(Vector3(5, 0, 0))
	for pair in [["Tolmarrow", "Bellwether", "drive"], ["Bellwether", "Tolmarrow", "bell_roll"]]:
		var e := _boss(p, pair[0])
		e.phase = 2
		e.echoes = [pair[1]]
		check(e.use("echo"), "%s borrows from %s" % [pair[0], pair[1]])
		var m := e._cur as LaneRush
		eq(m.id, pair[2])
		eq(m.legs, 2)
		for beat in ["tell", "strike", "recover"]:
			check(CreatureModel.keys_of(e.clip(m.id, beat)).size() > 0, "%s has a pose for the %s of %s" % [pair[0], beat, m.id])
		if pair[0] == "Tolmarrow":
			check(e.moves.running.any(func(r): return r.id == "ghost"), "with the ghost beside it")
			_run(e, func(): return m.running, 3.0)
			for i in 6:
				e._physics_process(0.05)
			near(e._angle, 0.0, 0.01, "a crab drives on its feet, it doesn't roll")
		check(_run(e, func(): return e.is_open(), 12.0), "and it ends open")
		check(_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 12.0), "and is over")
		_free([e])
	_free([p])


func test_it_is_registered_everywhere_a_boss_must_be() -> void:
	var made := SliceContent.make_enemy("Bellwether")
	check(made is Bellwether, "its own class")
	for pair in [["hook", "tell"], ["hook", "strike"], ["hook", "recover"], ["drive", "tell"], ["drive", "strike"], ["drive", "recover"], ["rain", "tell"], ["", "ready"],
			["", "roar"], ["", "knell"], ["", "toll"], ["", "topple"], ["", "up"]]:
		check(CreatureModel.keys_of(made.clip(pair[0], pair[1])).size() > 0, "a clip for %s" % [pair])
	made.free()
	eq(BossUniques.of_boss(&"bellwether").size(), 2)
	check(BlightSeeds.POOLS.has(&"bellwether"), "seeds")
	check(HardMove.DATA.has("Bellwether"), "a Hard move")
	check(UnderTrip.PHASE_LINES.has("Bellwether"), "words as its phases turn")
	eq(Knellborn.echoes_for("Bellwether", {&"tolmarrow": 1}), ["Tolmarrow"])
