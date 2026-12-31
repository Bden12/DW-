extends TestCase
## Step 438 (PLAN-knellborn row K3; GDD 18): Klaxon, the Hammer-Tail: the hammer that follows you and its rings, the turning beam, vents that stay in
## the hall, the rails' two halves, the live floor's safe colour, the beat of phase 3, and all six echoes between the three Knellborn there are.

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


func _boss(target: Combatant, kind := "Klaxon") -> Knellborn:
	var e: Knellborn = SliceContent.make_enemy(kind)
	e.setup(kind, 80, Enums.Variant.NORMAL, 7, Enums.Mode.HARD)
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
		if n is AttackTelegraph or n is WaveRing or n is FloorHazard or n is GPUParticles3D or n is Label3D or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


func _run(e: Enemy, done: Callable, seconds := 40.0, dt := 0.05) -> bool:
	var t := 0.0
	while t < seconds:
		if done.call():
			return true
		e._physics_process(dt)
		t += dt
	return done.call()


func test_the_hammer_follows_you_and_the_last_blow_sticks() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p) as Klaxon
	check(e.use("hammerfall"), "starts")
	var m := e._cur as Hammerfall
	var at := []
	var times := []
	var clock := [0.0]
	var inner := m.on_blow
	m.on_blow = func(i, mark):
		at.append(mark)
		times.append(clock[0])
		inner.call(i, mark)
	_run(e, func():
		clock[0] += 0.05
		p.global_position = [Vector3(0, 0, 9), Vector3(6, 0, 6), Vector3(-6, 0, 2), Vector3(0, 0, -8)][mini(m.landed, 3)]
		return e.is_open(), 12.0)
	eq(at.size(), 3)
	check(at[0].distance_to(Vector3(0, 0, 9)) < 0.1 and at[1].distance_to(Vector3(6, 0, 6)) < 0.1 and at[2].distance_to(Vector3(-6, 0, 2)) < 0.1, "each where you were: %s" % [at])
	for i in 2:
		check(times[i + 1] - times[i] >= Tuning.KB_RING_GAP - 0.06, "room for the ring between two blows (%.2f)" % (times[i + 1] - times[i]))
	near(e.global_position.distance_to(m.mark), Tuning.KB_HAMMER_REACH, 0.15, "it stands its tail's length off")
	eq(e.bar_state_text(), "HAMMER STUCK  ·  STRIKE NOW")
	_free([p, e])


func test_wherever_you_stand_the_hammer_reaches_you_from_inside_the_hall() -> void:
	var p := _player(FAR)
	var e := _boss(p) as Klaxon
	for x in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		for z in [-14.0, -7.0, 0.0, 7.0, 14.0]:
			for from in [Vector3.ZERO, Vector3(11, 0, 11), Vector3(-11, 0, 3)]:
				e.global_position = from
				p.global_position = Vector3(x, 0, z)
				var m := Klaxon.hammerfall(e, 3)
				m.start(e, p)
				check(m._stand.distance_to(e.move_clamp(m._stand)) < 0.01, "inside")
				var off := m._stand.distance_to(m.mark)
				check(absf(off - m.reach) < 1.4, "near its reach at %s from %s: %.1f" % [m.mark, from, off])
				m.cancel()
	_free([p, e])


func test_step_off_and_jump_once_and_a_blow_costs_nothing() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p) as Klaxon
	e.use("hammerfall")
	var m := e._cur as Hammerfall
	_run(e, func(): return m.landed == 1, 5.0, 0.02)
	check(m.hits(m.mark + Vector3(2.0, 0, 0)), "on the mark it hits")
	check(m.hits(m.mark + Vector3(2.0, 1.2, 0)), "a hop doesn't clear a hammer")
	check(not m.hits(m.mark + Vector3(4.2, 0, 0)), "a step off it doesn't")
	var rings := e.moves.running.filter(func(r): return r is RingVolley)
	eq(rings.size(), 1, "one ring a blow")
	eq(rings[0].element, Enums.Element.NEUTRAL, "it adds no Shock")
	var r := rings[0] as RingVolley
	check(r.centre.distance_to(m.mark) < 0.01, "from where it fell")
	near(r.reach, Klaxon.RING_REACH, 0.01)
	_free([p, e])


func test_a_ring_never_pins_you_for_the_next_blow() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p) as Klaxon
	e.use("hammerfall")
	_run(e, func(): return e.is_open(), 8.0)   # it stands still and takes everything
	check(not p.statuses.has(Enums.Status.NUMB) and not p.statuses.rooted(), "never held for the next one")
	check(p.statuses.stacks(Enums.Status.SHOCK) <= 3, "one Shock a blow at most (%d)" % p.statuses.stacks(Enums.Status.SHOCK))
	_free([p, e])


func test_a_turning_beam_is_only_where_it_is() -> void:
	var p := _player(FAR)
	var e := _boss(p)
	var m := PatternMove.new("t")
	m.shot({"tell": 1.0, "shape": "turn", "len": 10.0, "w": 1.0, "rate": 1.0, "live": PI, "low": true, "pos": Vector3.ZERO, "dir": Vector3.FORWARD, "blow": 1.0,
		"beam": e._beam})
	m.start(e, p)
	m.tick(0.9)
	check(not m.hits(Vector3(0, 0, -5)), "a warning first")
	m.tick(0.15)
	check(m.hits(Vector3(0, 0, -5)), "then it is live")
	check(not m.hits(Vector3(0, 1.4, -5)), "jump it")
	for i in 30:
		m.tick(0.05)
	check(not m.hits(Vector3(0, 0, -5)), "gone from there")
	check(m.hits(Vector3(0, 0, -5).rotated(Vector3.UP, 1.55)), "a quarter turn on")
	for i in 60:
		m.tick(0.05)
	check(m.is_done(), "and over")
	_free([p, e])


func test_the_sweep_starts_away_from_you_and_comes_round() -> void:
	var p := _player(Vector3(4, 0, 6))
	var e := _boss(p) as Klaxon
	for s in 8:
		e.rng.seed = s
		e.moves.cancel_all()
		e._cur = null
		e.use("sweep")
		var m := e._cur as PatternMove
		eq(m.shots.size(), 2, "two arms")
		var met := [0]
		var was := [false]
		_run(e, func():
			var now := m.hits(p.global_position)
			if now and not was[0]:
				met[0] += 1
			was[0] = now
			return m.is_done(), 12.0)
		eq(met[0], 2, "each arm passes you once (seed %d)" % s)
	_free([p, e])


func test_the_vents_stay_in_the_hall_and_the_second_wave_fills_the_gaps() -> void:
	var p := _player(Vector3(5, 0, 5))
	var e := _boss(p) as Klaxon
	e.global_position = Vector3(10, 0, -9)
	e.use("vents")
	var m := e._cur as PatternMove
	check(_run(e, func(): return m.is_done(), 8.0), "ends")
	var fired := m.shots.filter(func(s): return not s.get("skip", false))
	check(fired.size() > 8, "some burst (%d)" % fired.size())
	for s in fired:
		check(absf(s.pos.x) <= 14.5 and absf(s.pos.z) <= 14.5, "inside: %s" % s.pos)
	_free([p, e])


func test_the_rails_take_every_second_lane_then_the_others() -> void:
	var p := _player(Vector3(3, 0, 4))
	var e := _boss(p) as Klaxon
	for s in 6:
		e.rng.seed = s
		var m := e._rails(2, 1.3)
		m.start(e, p)
		m.tick(0.01)
		for x in range(-14, 15, 2):
			for z in range(-14, 15, 2):
				var at := Vector3(x + 0.3, 0, z + 0.3)
				var a := m.shots.filter(func(q): return q.at < 0.1 and AttackTelegraph.point_in_line(at, q.pos, q.dir, q.len, q.w)).size()
				var b := m.shots.filter(func(q): return q.at > 0.1 and AttackTelegraph.point_in_line(at, q.pos, q.dir, q.len, q.w)).size()
				check(a + b == 1, "every spot is in one lane of one wave (%s: %d, %d)" % [at, a, b])
		m.cancel()
	_free([p, e])


func test_half_the_floor_never_goes_live() -> void:
	var p := _player(FAR)
	var e := _boss(p) as Klaxon
	e.phase = 2
	e._phase_began()
	eq(e.panels.size(), 12, "twelve of twenty-five")
	for h in e.panels:
		var ix := roundi((h.global_position.x + 12.0) / 6.0)
		var iz := roundi((h.global_position.z + 12.0) / 6.0)
		check((ix + iz) % 2 == 1, "one colour only (%d, %d)" % [ix, iz])
	var offs := {}
	for h in e.panels:
		offs[snappedf(h.phase_offset, 0.01)] = true
	eq(offs.size(), 2, "in two groups")
	e._phase_began()
	e._physics_process(0.05)
	eq(e.panels.size(), 12, "wired once")
	e.clear_arena()
	eq(e.panels.size(), 0, "a retry starts clean")
	_free([p, e])


## Step 663: six plates from the start, all twelve from phase 2, on through an opening, at half pace in a topple.
func test_the_floor_runs_from_the_start_and_through_an_opening() -> void:
	var p := _player(FAR)
	var e := _boss(p) as Klaxon
	e._attack_timer = 1000.0
	eq(e.panels.filter(func(h): return h.active).size(), 6, "half of them in phase 1")
	check(e.panels.all(func(h): return not h.is_physics_processing()), "nothing else drives them")
	var h: FloorHazard = e.panels.filter(func(q): return q.active)[0]
	var was := h._t
	_run(e, func(): return false, 1.0)
	near(h._t - was, 1.0, 0.051, "a second a second")
	e.phase = 2
	e._phase_began()
	var asleep := e.panels.filter(func(q): return not q.active)
	var wakes := []
	_run(e, func():
		for q in asleep:
			if q.active and not q in wakes:
				wakes.append(q)
				check(q._clock() < q.shock_off(), "it wakes at rest: a whole warning first")
		return wakes.size() == asleep.size(), 6.0)
	eq(wakes.size(), 6, "all twelve in phase 2")
	p.global_position = Vector3(0, 0, 6)
	e.use("snap")
	check(_run(e, func(): return e.is_open(), 5.0), "jammed")
	was = h._t
	_run(e, func(): return false, 1.0)
	near(h._t - was, 1.0, 0.051, "open: the current runs on")
	e._topple()
	was = h._t
	_run(e, func(): return false, 2.0)
	near(h._t - was, 1.0, 0.051, "toppled: half pace")
	check(e.panels.all(func(q): return q.active), "and never off")
	_free([p, e])


func test_it_beats_time_in_phase_three_but_not_while_it_is_open() -> void:
	var p := _player(Vector3(6, 0, 6))
	var e := _boss(p) as Klaxon
	e.phase = 3
	e._attack_timer = 1000.0
	_run(e, func(): return false, 8.0)
	near(e.beats, 3, 0, "a beat every %.1f s" % Tuning.KB_METRONOME)
	e._topple()
	var was := e.beats
	_run(e, func(): return false, Tuning.KB_TOPPLE - 0.2)
	eq(e.beats, was, "silent while it is down")
	_free([p, e])


func test_every_move_of_every_phase_runs_to_its_end() -> void:
	var p := _player(Vector3(5, 0, 3))
	var e := _boss(p)
	for ph in [1, 2, 3]:
		e.phase = ph
		e._phase_began()
		for which in ["snap", "hammerfall", "sweep", "vents", "rails"]:
			check(e.use(which), which)
			check(_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 20.0), "%s in phase %d ends" % [which, ph])
	p.global_position = Vector3(14, 0, 14)
	e.global_position = Vector3(-10, 0, -10)
	e.use("snap")
	eq(e._cur.id, "vents", "out of its pincers' reach it vents")
	_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 20.0)
	e._begin_knell()
	check(_run(e, func(): return e.moves.running.any(func(r): return r.id == "rails"), 6.0), "the rails light while it tolls")
	_free([p, e])


func test_all_six_echoes_are_real() -> void:
	var p := _player(Vector3(5, 0, 0))
	var sig := {"Tolmarrow": "bell_roll", "Bellwether": "drive", "Klaxon": "hammerfall"}
	for who in sig:
		for from in sig:
			if who == from:
				continue
			var e := _boss(p, who)
			e.phase = 2
			e.echoes = [from]
			check(e.use("echo"), "%s borrows from %s" % [who, from])
			var m := e._cur
			eq(m.id, sig[from])
			for beat in ["tell", "strike", "recover"]:
				check(CreatureModel.keys_of(e.clip(m.id, beat)).size() > 0, "%s has a pose for the %s of %s" % [who, beat, m.id])
			check(_run(e, func(): return e.is_open(), 14.0), "%s: %s ends open" % [who, m.id])
			check(e.open_text(m) != "", "and says why")
			check(_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 14.0), "and is over")
			_free([e])
	_free([p])


func test_it_is_registered_everywhere_a_boss_must_be() -> void:
	var made := SliceContent.make_enemy("Klaxon")
	check(made is Klaxon, "its own class")
	for pair in [["snap", "tell"], ["snap", "strike"], ["snap", "recover"], ["hammerfall", "tell"], ["hammerfall", "strike"], ["hammerfall", "recover"],
			["sweep", "tell"], ["vents", "tell"], ["rails", "tell"], ["", "ready"], ["", "roar"], ["", "knell"], ["", "toll"], ["", "topple"], ["", "up"]]:
		check(CreatureModel.keys_of(made.clip(pair[0], pair[1])).size() > 0, "a clip for %s" % [pair])
	made.free()
	eq(BossUniques.of_boss(&"klaxon").size(), 2)
	check(BlightSeeds.POOLS.has(&"klaxon"), "seeds")
	check(HardMove.DATA.has("Klaxon"), "a Hard move")
	check(UnderTrip.PHASE_LINES.has("Klaxon"), "words as its phases turn")
	check(CompendiumText.BOSS_TEXT.has("Klaxon"), "its page")
	eq(Knellborn.echoes_for("Klaxon", {&"tolmarrow": 1, &"bellwether": 1}), ["Tolmarrow", "Bellwether"])
