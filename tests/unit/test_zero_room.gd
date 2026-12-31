extends TestCase
## Step 665 (playtest 6 row B2): Specimen Zero's room against the boss arena standard (GDD 18; tests/arena_standard.gd), and what came with it: the
## containment line, one beam at a time, lunges in a string, a slam's sparks, and the prism that stands from phase 1.

const C := SpecimenZero.START
## From the arena's middle: near it, by a wall, in a corner.
const SPOTS := [Vector3.ZERO, Vector3(-6, 0, 5), Vector3(0, 0, -11.5), Vector3(14, 0, 11.5), Vector3(-14, 0, 0)]


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.set_physics_process(false)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	return pc


## Alone in its arena with nothing cast: the room's own work.
func _boss(target: Combatant, phase := 1, mode := Enums.Mode.NORMAL) -> SpecimenZero:
	var e := SpecimenZero.new()
	e.setup("Specimen Zero", 40, Enums.Variant.NORMAL, 7, mode)
	e.gates = false
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = C
	e.target = target
	e._retarget = 1.0e6
	e._attack_timer = 1.0e6
	e._physics_process(0.0)
	while e.phase < phase:
		e.hp = e.max_hp * (SpecimenZero.PHASE_HP[e.phase] - 0.01)
		e._advance_phase()
	e._idle(1.0)
	e._attack_timer = 1.0e6
	return e


func _free(list: Array) -> void:
	for n in list:
		if n is SpecimenZero:
			n.clear_arena()
		n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is FloorHazard or n is JumpPlatform or n is PrismRelay or n is LaserHazard or n is GPUParticles3D or n is Label3D or n is MeshInstance3D:
			n.free()


func test_the_room_is_awake_from_phase_one_without_a_cast() -> void:
	var p := _player(C + Vector3(0, 0, -5))
	var e := _boss(p)
	check(ArenaStandard.wakes(e) <= 10.0, "its room does something within 10 s")
	eq(e.stage, SpecimenZero.Stage.IDLE, "and it cast nothing")
	_free([p, e])


func test_an_opening_is_never_quiet_and_there_is_always_a_place_to_hit_from() -> void:
	for ph in [1, 2, 3]:
		var p := _player(C)
		var e := _boss(p, ph, [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.NIGHTMARE][ph - 1])
		var opens := [[SpecimenZero.Stage.VENT, Tuning.SZ_VENT[ph]], [SpecimenZero.Stage.TOPPLED, SpecimenZero.TOPPLE_TIME], [SpecimenZero.Stage.LONG_VENT, Tuning.SZ_LONG_VENT]]
		for i in SPOTS.size():
			for o in opens:
				for w in seeds(1, 3):
					var at: Vector3 = e.center + SPOTS[i]
					var wait: float = [0.0, 1.1, 2.3][(i + w) % 3]
					e._idle(1.0)
					e._attack_timer = 1.0e6
					p.global_position = at + Vector3(0, 0, -3.4 if at.z > e.center.z else 3.4)
					e.global_position = at
					for k in roundi((1.5 + wait) / 0.05):
						e._physics_process(0.05)
					if o[0] == SpecimenZero.Stage.VENT:   # the real one comes out of its sweep, when every beam has rested
						e._enter(SpecimenZero.Stage.SWEEP, 9.0)
						e._tick_room(0.05)
					e._enter(o[0], o[1])
					var got := ArenaStandard.opening(e, o[1])
					var where := "phase %d at %s after %.1f s, %s" % [ph, SPOTS[i], wait, SpecimenZero.Stage.keys()[o[0]]]
					check(got.was_open, "%s: open throughout" % where)
					check(got.events >= 1, "%s: something reaches its side" % where)
					check(got.safe >= 1.0 / 3.0, "%s: a third of its edge is safe (%.2f)" % [where, got.safe])
		_free([p, e])


func test_the_line_warns_whole_then_swings_over_it_fast_enough_to_jump() -> void:
	var p := _player(C + Vector3(4, 0, 0))
	var e := _boss(p)
	e._physics_process(0.05)
	eq(e.line.look(), &"warn")
	check(e.line.at < C.x, "it lights on the side away from you")
	near(absf(e.line.at - C.x), Tuning.SZ_LINE_FROM, 0.01)
	var lit := e.line.at
	var warned := 0.0
	while e.line.look() == &"warn":
		near(e.line.at, lit, 0.001, "it waits out its warning")
		e._physics_process(0.05)
		warned += 0.05
	check(warned >= LaserHazard.SWEEP_WARN - 0.06, "the whole warning (%.2f s)" % warned)
	var lo := INF
	var hi := -INF
	for i in 200:
		e._physics_process(0.05)
		lo = minf(lo, e.line.at)
		hi = maxf(hi, e.line.at)
	check(lo < C.x - 5.5 and hi > C.x + 5.5, "to and fro over it (%.1f .. %.1f)" % [lo, hi])
	check(hi - lo <= Tuning.SZ_LINE_SWING * 2.0 + 0.1, "no further")
	for v in Tuning.SZ_LINE_SPEED:
		check(v >= LaserHazard.MIN_CROSS_SPEED, "a jump on the spot clears it")
	_free([p, e])


func test_the_line_hurts_who_stands_and_spares_who_jumps() -> void:
	var p := _player(C + Vector3(3, 0, 0))
	var e := _boss(p)
	for i in 80:
		e._physics_process(0.05)
	check(e.line.hits >= 1, "standing, it hits")
	var before := e.line.hits
	p.global_position.y = 1.0
	for i in 160:
		e._physics_process(0.05)
	eq(e.line.hits, before, "in the air it passes under you")
	_free([p, e])


func test_one_beam_at_a_time_and_half_pace_in_a_topple() -> void:
	var p := _player(C + Vector3(0, 0, -5))
	var e := _boss(p, 3)
	e._physics_process(0.05)
	check(e.reactor.active and not e.line.active, "Meltdown between its moves: the scan")
	e._enter(SpecimenZero.Stage.PINNED, Tuning.SZ_PIN)
	e._physics_process(0.05)
	check(e.reactor.active and not e.line.active, "a short opening doesn't swap them")
	e._start_patterns(Tuning.SZ_PAT_AFTER)
	for s in SpecimenZero.Stage.values():
		e._enter(s, 5.0)
		e._tick_room(0.05)
		var on: int = ([e.line, e.reactor] + e.patterns).filter(func(h): return h.active).size()
		check(on <= 1, "%s: %d beams" % [SpecimenZero.Stage.keys()[s], on])
		eq(on == 0, s in [SpecimenZero.Stage.FLARE, SpecimenZero.Stage.SWEEP], "%s" % SpecimenZero.Stage.keys()[s])
	e._enter(SpecimenZero.Stage.TOPPLED, 5.0)
	e._tick_room(2.0 * LaserHazard.SWEEP_WARN + 0.1)
	var x := e.line.at
	e._tick_room(0.2)
	near(absf(e.line.at - x), 0.2 * Tuning.BOSS_TOPPLE_PACE * Tuning.SZ_LINE_SPEED[3], 0.001)
	_free([p, e])


func test_the_line_rests_through_a_string_of_lunges() -> void:
	var p := _player(C + Vector3(0, 0, -5))
	for ph in [1, 2]:
		var e := _boss(p, ph)
		e._physics_process(0.05)
		check(e.line.active, "phase %d: it runs" % ph)
		e._enter(SpecimenZero.Stage.COIL, 1.0)
		e._tick_room(0.05)
		check(not e.line.active, "and leaves the floor to the lane and the sparks")
		_free([e])
	p.free()


func test_lunges_come_in_a_string_and_only_the_last_can_pin() -> void:
	var p := _player(C + Vector3(0, 0, -9))
	var e := _boss(p)
	e._move_index = 1
	e._next_move()
	eq(e.stage, SpecimenZero.Stage.COIL)
	p.global_position = C + Vector3(12, 0, 5)   # out of every lane
	var coils := 0
	var last := e.stage
	for i in 200:
		e._physics_process(0.05)
		if e.stage == SpecimenZero.Stage.LUNGE:   # sidestep: well off the lane, whichever way it runs
			p.global_position = e.global_position + e.lunge_dir.cross(Vector3.UP) * 9.0
		if e.stage == SpecimenZero.Stage.COIL and last != SpecimenZero.Stage.COIL:
			coils += 1
			near(e._stage_t, Tuning.SZ_COIL_TELL, 0.06, "the whole tell again")
		last = e.stage
		if e.stage == SpecimenZero.Stage.PINNED:
			break
	eq(e.lunges, Tuning.SZ_LUNGES[1])
	eq(coils, Tuning.SZ_LUNGES[1] - 1)
	eq(e.pins, 1)
	_free([p, e])


func test_a_slam_spits_where_you_stand_and_leaves_puddles() -> void:
	var p := _player(C + Vector3(0, 0, -9))
	var e := _boss(p)
	e._lunge_from = C
	e.lunge_to = C + Vector3(0, 0, -4)
	p.global_position = C + Vector3(6, 0, -4)
	var hp := p.hp
	e._sz_slam()
	check(e._spits.size() >= 2 and e._spits[0].at.distance_to(p.global_position) < 0.1, "the first comes down on you")
	var marks := _root().get_children().filter(func(n): return n is AttackTelegraph).size()
	eq(marks, e._spits.size(), "each is marked red first")
	near(e._spits[0].t, Tuning.SZ_SPIT_TELL, 0.001)
	for i in 25:
		e._tick_spits(0.05)
	check(p.hp < hp, "stay and it lands")
	check(e._puddles.size() >= 3, "puddles where they fell")
	_free([p, e])


func test_the_first_prism_stands_from_phase_one_a_blow_from_the_receiver() -> void:
	var p := _player(C + Vector3(0, 1.0, -10))   # in the air: never hit
	var e := _boss(p)
	eq(e.relay.prism_at.size(), 1)
	check(not e.relay.primed(), "it leads nowhere yet")
	e.relay.turn_prism(0)
	check(e.relay.primed(), "one blow, and its blue line reaches the receiver")
	e._attack_timer = 0.0
	e._flare()
	for i in 300:
		e._physics_process(0.05)
		if e.stage == SpecimenZero.Stage.LONG_VENT:
			break
	eq(e.stage, SpecimenZero.Stage.LONG_VENT, "its own beam floods it in phase 1")
	check(not e.relay.primed(), "then the prism jolts away")
	e.relay.facings[0] = 3
	e._breach()
	eq(e.relay.prism_at.size(), 4)
	eq(e.relay.facings[1], 3, "it keeps its facing when the others rise")
	_free([p, e])


func test_a_retry_starts_clean() -> void:
	var p := _player(C + Vector3(0, 0, -9))
	var e := _boss(p, 3)
	for i in 20:
		e._physics_process(0.05)
	e._spit(C)
	e.clear_arena()
	check(e.line == null and e._spits.is_empty() and e.relay == null, "line, sparks and prisms are gone")
	_free([p, e])
