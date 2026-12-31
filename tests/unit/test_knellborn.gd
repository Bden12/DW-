extends TestCase
## Step 427 (PLAN-knellborn; GDD 18 "The Knellborn"): the bosses of the second floors. The pattern kit (PatternMove, RingVolley,
## LaneRush), the Knell, bell-wounds, echoes, and Tolmarrow's own fight.

const FAR := Vector3(-1150, 0, 1150)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3, hp := 1.0e7) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	pc.max_hp = hp
	pc.hp = hp
	return pc


func _boss(target: Combatant, at := Vector3.ZERO, mode := Enums.Mode.HARD) -> Tolmarrow:
	var e := Tolmarrow.new()
	e.setup("Tolmarrow", 70, Enums.Variant.NORMAL, 7, mode)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e._physics_process(0.0)
	e._retarget = 1000.0
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			if n is Knellborn:
				n.clear_arena()
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is WaveRing or n is FloorHazard or n is GPUParticles3D or n is Label3D:
			n.free()


func _run(e: Enemy, done: Callable, seconds := 40.0, dt := 0.05) -> bool:
	var t := 0.0
	while t < seconds:
		if done.call():
			return true
		e._physics_process(dt)
		t += dt
	return done.call()


func _hit(e: Enemy, damage: float, dot := false) -> void:
	e.receive({"damage": roundi(damage), "crit": false, "blocked": false, "dot": dot}, null)


# --- The kit -----------------------------------------------------------------------------------------------

func test_a_pattern_hits_where_it_drew_and_keeps_its_warnings() -> void:
	var p := _player(Vector3(3, 0, 0))
	var e := _boss(p, Vector3.ZERO)
	e.hold = true
	var m := PatternMove.new("t")
	m.opening = 2.0
	m.shot({"tell": 0.8, "pos": Vector3(3, 0, 0), "r": 2.0, "blow": 1.0})
	m.shot({"at": 0.5, "tell": 0.8, "pos": Vector3(30, 0, 0), "r": 2.0, "blow": 1.0})
	m.shot({"at": 0.6, "tell": 0.8, "pos": Vector3(3, 0, 0), "r": 2.0, "blow": 1.0, "low": true})
	m.start(e, p, 3.0)   # a fast boss
	var t := 0.0
	while p.hp == p.max_hp and t < 5.0:
		m.tick(0.02)
		t += 0.02
	check(absf(t - 0.8) < 0.05, "first shot lands after its whole warning (%.2f)" % t)
	eq(m.hit_count, 1)
	p.global_position.y = 1.0   # jumping: the low one passes under
	while not m.is_open() and t < 5.0:
		m.tick(0.02)
		t += 0.02
	eq(m.hit_count, 1, "the far circle and the jumped one miss")
	check(m.is_open(), "it leaves its opening")
	_free([p, e])


func test_rings_are_jumped_and_hurt_once_each() -> void:
	var p := _player(Vector3(6, 0, 0))
	var e := _boss(p, Vector3.ZERO)
	e.hold = true
	var m := RingVolley.new(2)
	m.start(e, p)
	while not m.is_done():
		m.tick(0.02)
	eq(m.hit_count, 2, "standing still: both")
	p.global_position.y = 0.9
	var n := RingVolley.new(2)
	n.start(e, p)
	while not n.is_done():
		n.tick(0.02)
	eq(n.hit_count, 0, "in the air: none")
	_free([p, e])


func test_the_bell_roll_runs_three_lanes_wall_to_wall_and_ends_overturned() -> void:
	var p := _player(Vector3(0, 0, 9))
	var e := _boss(p, Vector3.ZERO)
	var lanes: Array = []
	var m := Tolmarrow.bell_roll(e, 3)
	var inner := m.on_leg
	m.on_leg = func(i, a, b):
		lanes.append([a, b])
		inner.call(i, a, b)
	e.stage = Knellborn.Stage.MOVE
	e._cur = m
	check(e.moves.start(m, e, p), "starts")
	var side := 1.0
	var committed_while_drawing := false
	for i in 600:
		e._physics_process(0.02)
		if m.beat == BossMove.Beat.ACTIVE and not m.running and m.committed():
			committed_while_drawing = true
		if m.is_open():
			break
		p.global_position = Vector3(6.0 * side, 0, 0) if i % 50 == 0 else p.global_position
		side = -side if i % 50 == 0 else side
	eq(lanes.size(), 3)
	for l in lanes:
		check(maxf(absf(l[1].x), absf(l[1].z)) > 11.5, "to the wall: %s" % l[1])
	check(not committed_while_drawing, "it can be toppled between lanes")
	check(m.is_open() and e.is_open(), "overturned: open")
	eq(e.bar_state_text(), "OVERTURNED  ·  STRIKE NOW")
	for i in 60:
		e._tick_turn(0.05)
	check(e._angle <= -Tolmarrow.LIE and e._angle > -Tolmarrow.LIE - 0.6, "lying on its back, rocking (%.2f)" % e._angle)
	_free([p, e])


# --- The Knell ---------------------------------------------------------------------------------------------

func test_a_knell_broken_topples_it_and_statuses_help() -> void:
	var p := _player(Vector3(4, 0, 0))
	var e := _boss(p)
	var hp := e.hp
	e._begin_knell()
	eq(e.stage, Knellborn.Stage.KNELL)
	near(p.get_meta(&"knell_share"), Tuning.KB_KNELL_SHARE[1], 0.001)
	_hit(e, 100.0)
	eq(e.hp, hp, "the shell takes it, not the boss")
	var bare := e.knell.shell_max - e.knell.shell
	e.statuses.apply(Enums.Status.CHILL)
	e.statuses.apply(Enums.Status.WEAKEN)
	var left := e.knell.shell
	_hit(e, 100.0)
	near((left - e.knell.shell) / bare, 1.24, 0.02, "two statuses: +24%")
	_hit(e, e.knell.shell_max * 2.0)
	eq(e.stage, Knellborn.Stage.TOPPLED)
	eq(e.knells_broken, 1)
	eq(e.knell, null)
	check(not p.has_meta(&"knell_share"), "the line on the HP bar goes")
	eq(p.hp, p.max_hp, "nothing rang")
	_free([p, e])


func test_a_knell_not_broken_takes_a_fixed_share_that_you_can_heal_above() -> void:
	for start in [0.9, 0.2]:
		var p := _player(Vector3(4, 5, 0), 1000.0)   # up in the air: no ring reaches it
		var e := _boss(p, Vector3.ZERO, Enums.Mode.NIGHTMARE)
		p.hp = 1000.0 * start
		e.phase = 2
		e._begin_knell()
		check(_run(e, func(): return e.stage != Knellborn.Stage.KNELL, Knell.length() + 1.0), "it ends")
		if start > 0.5:
			near(p.hp, 900.0 - 450.0, 1.5, "45%, whatever the mode")
		else:
			check(p.is_dead(), "below the line you fall")
		_free([p, e])


func test_each_toll_but_the_last_sends_rings_in_pairs_from_phase_two() -> void:
	var p := _player(FAR)
	var e := _boss(p)
	e.phase = 2
	e._begin_knell()
	var seen := {}
	_run(e, func():
		for m in e.moves.running:
			if m is RingVolley:
				seen[m.get_instance_id()] = m.count
		return e.stage != Knellborn.Stage.KNELL, Knell.length() + 1.0)
	eq(seen.size(), 2)
	eq(seen.values(), [2, 2])
	_free([p, e])


func test_the_shell_is_breakable_in_a_knell_and_thinner_with_the_piece_broken() -> void:
	var p := _player(FAR)
	var e := _boss(p)
	var whole := Knell.new(e, 2, false)
	var thin := Knell.new(e, 2, true)
	near(thin.shell_max / whole.shell_max, Tuning.KB_KNELL_THIN, 0.001)
	near(whole.shell_max, e.max_hp * Tuning.KB_KNELL_SHELL, 1.0)
	eq(Knell.status_mult(9), Knell.status_mult(Tuning.KB_KNELL_STATUS_MAX), "four statuses are the most that count")
	_free([p, e])


# --- Bell-wounds -------------------------------------------------------------------------------------------

func test_a_wound_comes_back_unless_healed_and_never_kills() -> void:
	var p := _player(FAR, 1000.0)
	p.hp = 600.0
	BellWound.add(p, 200.0)
	var w := BellWound.on(p)
	check(w != null, "a wound")
	p.heal(150.0)
	near(w.left, 50.0, 0.5)
	w.tick(Tuning.KB_WOUND_TIME + 0.1)
	near(p.hp, 700.0, 1.0, "750 less the 50 not healed")
	eq(BellWound.on(p), null)
	p.hp = 30.0
	BellWound.add(p, 500.0)
	BellWound.on(p).tick(99.0)
	check(p.hp >= 1.0 and not p.is_dead(), "never kills (%s)" % p.hp)
	p.hp = p.max_hp
	BellWound.add(p, 100.0)
	p.heal(120.0)
	eq(BellWound.on(p), null, "healing over a full bar mends it too")
	_free([p])


func test_heavy_blows_wound_and_light_ones_do_not() -> void:
	var p := _player(FAR)
	var e := _boss(p)
	e.move_deal(p, Tuning.KB_WOUND_MIN - 0.1, Enums.Element.WATER, false)
	eq(BellWound.on(p), null)
	var before := p.hp
	e.move_deal(p, 2.7, Enums.Element.WATER, false)
	near(BellWound.on(p).left, (before - p.hp) * Tuning.KB_WOUND_SHARE, 1.0)
	_free([p, e])


# --- The fight ---------------------------------------------------------------------------------------------

func test_phases_turn_with_a_roar_then_a_knell_and_never_skip() -> void:
	var p := _player(Vector3(6, 0, 0))
	var e := _boss(p)
	_hit(e, e.max_hp * 5.0)
	check(e.hp > e.max_hp * 0.65, "one great blow stops at the phase (%.2f)" % (e.hp / e.max_hp))
	check(_run(e, func():
		if e.stage == Knellborn.Stage.IDLE:
			_hit(e, e.max_hp)
		return e.phase == 2, 90.0), "phase 2")
	check(e.flooded, "the hall floods")
	var ks := e.knells
	check(_run(e, func(): return e.stage == Knellborn.Stage.KNELL, 6.0), "a Knell opens the phase")
	eq(e.knells, ks + 1)
	_free([p, e])


func test_the_piece_breaks_only_while_it_is_open() -> void:
	var p := _player(FAR)
	var e := _boss(p)
	_hit(e, e.bell_max * 0.5)
	eq(e.bell_hp, e.bell_max, "closed: untouched")
	e._topple()
	_hit(e, e.bell_max)
	check(e.bell_broken, "broken while toppled")
	_free([p, e])


func test_beaten_siblings_ring_back() -> void:
	eq(Knellborn.echoes_for("Tolmarrow", {}), [])
	eq(Knellborn.echoes_for("Tolmarrow", {&"tolmarrow": 3, &"bellwether": 1, &"vesper": 2}), ["Bellwether", "Vesper"])
	var p := _player(Vector3(5, 0, 0))
	var e := _boss(p)
	e.phase = 2
	check(not e.use("echo"), "no sibling beaten: that turn is one of its own")
	e.echoes = ["Tolmarrow"]   # what a sibling would hear
	check(e.use("echo"), "a sibling answers")
	eq((e._cur as LaneRush).legs, 2, "the borrowed roll is two lanes")
	eq(e.echoes_played, 1)
	_free([p, e])


func test_every_move_of_every_phase_runs_to_its_end() -> void:
	var p := _player(Vector3(5, 0, 3))
	var e := _boss(p)
	for ph in [1, 2, 3]:
		e.phase = ph
		for which in ["slam", "geysers", "cross", "storm", "bell", "roll"]:
			check(e.use(which), which)
			p.hp = p.max_hp   # the hall's bells take a share of it each time, and it stops for the dead
			check(_run(e, func(): return e.stage == Knellborn.Stage.IDLE, 20.0), "%s in phase %d ends" % [which, ph])
	check(not e._waters.is_empty(), "phase 3 rolls leave water")
	e.clear_arena()
	check(e._waters.is_empty() and e._flood.is_empty(), "cleared")
	_free([p, e])


func test_it_stays_inside_any_arena_it_is_given() -> void:
	var p := _player(Vector3(106, 0, 100))
	var e := _boss(p, Vector3(100, 0, 100))
	e.set_arena(Vector3(100, 0, 100), Vector2(10, 12))
	_run(e, func():
		p.global_position = Vector3(100 + randf_range(-9, 9), 0, 100 + randf_range(-11, 11))
		check(absf(e.global_position.x - 100.0) <= 10.0 and absf(e.global_position.z - 100.0) <= 12.0, "inside: %s" % e.global_position)
		return false, 30.0, 0.1)
	_free([p, e])


func test_it_is_registered_everywhere_a_boss_must_be() -> void:
	var made := SliceContent.make_enemy("Tolmarrow")
	check(made is Tolmarrow, "its own class")
	made.free()
	eq(BossUniques.of_boss(&"tolmarrow").size(), 2)
	check(BlightSeeds.POOLS.has(&"tolmarrow"), "seeds")
	check(HardMove.DATA.has("Tolmarrow"), "a Hard move")
	var e := Tolmarrow.new()
	for pair in [["slam", "tell"], ["slam", "strike"], ["slam", "recover"], ["bell_roll", "tell"], ["bell_roll", "recover"], ["geysers", "tell"], ["", "ready"],
			["", "roar"], ["", "knell"], ["", "toll"], ["", "topple"], ["", "up"]]:
		check(CreatureModel.keys_of(e.clip(pair[0], pair[1])).size() > 0, "a clip for %s" % [pair])
	e.free()
