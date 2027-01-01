extends TestCase
## Step 680 (playtest 6 row B6; GDD 18 "The boss arena standard"): the Thornwarden's room is awake from the start (BriarBed), stays awake while he is
## open, leaves hedges from half health, and can be turned on him: a charge into a hedge, a rot bulb burst beside him.

const HALF := Vector2(17.5, 17.5)
const SPOTS := [Vector3.ZERO, Vector3(0, 0, 15.8), Vector3(-15.8, 0, 0), Vector3(15.8, 0, -15.8), Vector3(6, 0, -4)]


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


func _warden(pc: PlayerController, mode: int = Enums.Mode.NORMAL) -> Thornwarden:
	BriarBed.build(_root(), Vector3.ZERO, HALF, mode)
	var e := Thornwarden.new()
	e.called = true   # the Elites have their own test
	e.axis_lock_linear_y = true
	e.setup("Thornwarden", 20, Enums.Variant.NORMAL, 13, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3.ZERO
	e.target = pc
	e._retarget = 1.0e6
	_quiet(e)
	e._tw_room(0.0)   # finds its room
	return e


func _quiet(e: Thornwarden) -> void:
	e._special_cd = 1.0e6
	e._attack_cd = 1.0e6


func _free() -> void:
	for n in _root().get_children():
		if n is PlayerController or n is Enemy:
			n.free()
	for n in _root().get_children():
		if n is BriarBed or n is AttackTelegraph or n is GPUParticles3D or n is Label3D or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


func _run(e: Thornwarden, seconds: float, until := Callable()) -> float:
	var t := 0.0
	while t < seconds and not (until.is_valid() and until.call()):
		e._physics_process(0.05)
		t += 0.05
	return t


func test_the_room_is_awake_from_the_start_without_a_cast() -> void:
	for mode in Enums.Mode.values():
		var e := _warden(_player(Vector3(0, 0, 5)), mode)
		var t := ArenaStandard.wakes(e)
		check(t <= 10.0, "mode %d: a briar warns within 10 s (%.1f)" % [mode, t])
		eq(e._move_index, 1, "and he cast nothing")
		_free()


func test_a_briar_warns_in_full_then_cuts_you_once_and_not_him() -> void:
	for mode in Enums.Mode.values():
		var pc := _player(Vector3(0, 0, 4))
		var e := _warden(pc, mode)
		_run(e, 10.0, func(): return not e.bed.briars.is_empty())
		var b: Dictionary = e.bed.briars[0]
		var warned := 0.0
		while not b.live and warned < 5.0:
			eq(pc.hp, pc.max_hp, "the warning never hurts")
			e._physics_process(0.05)
			warned += 0.05
		near(warned, Tuning.TW_BRIAR_WARN, 0.11, "mode %d: the whole warning" % mode)
		var hp := e.hp
		_run(e, 4.0, func(): return e.bed.briars.is_empty())
		eq(e.bed.hits, 1, "it cuts whoever stands in it, once")
		eq(e.hp, hp, "never him")
		_free()


func test_you_can_step_off_it_hop_it_and_a_bound_player_is_spared() -> void:
	for how in ["step", "hop", "bound"]:
		var pc := _player(Vector3(0, 0, 4))
		var e := _warden(pc)
		_run(e, 10.0, func(): return not e.bed.briars.is_empty())
		match how:
			"step": pc.global_position.x += Tuning.TW_BRIAR_WIDTH * 0.5 + 0.6
			"hop": pc.global_position.y = BriarBed.LOW + 0.1
			"bound": pc.statuses.apply(Enums.Status.BIND, 0.0, 0.0, false)
		_run(e, 5.0, func(): return e.bed.briars.is_empty())
		eq(e.bed.hits, 0, how)
		_free()


func test_none_starts_while_two_red_marks_are_on_you() -> void:
	var pc := _player(Vector3(0, 0, 4))
	var e := _warden(pc)
	for i in 2:
		AttackTelegraph.circle(_root(), pc.global_position, 2.0, 1000.0).set_process(false)
	_run(e, 8.0)
	eq(e.bed.ran, 0, "two are enough")
	_free()


## Stuck, tangled or on his knees; in the middle, at a wall, in a corner; before and after half health; at several moments of the room's clock.
func test_an_opening_is_never_quiet_and_there_is_always_a_place_to_hit_from() -> void:
	var pc := _player(Vector3.ZERO)
	var e := _warden(pc, Enums.Mode.HARD)
	for grown in [false, true]:
		e.grown = grown
		for rotted in [false, true]:
			for i in SPOTS.size():
				for w in seeds(1, 4):
					var wait: float = [0.4, 1.3, 2.4, 3.6][(i + w) % 4]
					var side := Vector3(2.0, 0, 0.6) if i % 2 == 0 else Vector3(0.6, 0, 2.0)
					e.stuck_t = 0.0
					e.rot_t = 0.0
					e._rot_cd = 0.0
					e._state = Enemy.State.MOVE
					_quiet(e)
					pc.hp = pc.max_hp
					pc.global_position = SPOTS[i] - side * Vector3(signf(SPOTS[i].x), 0, signf(SPOTS[i].z)) if SPOTS[i] != Vector3.ZERO else side
					e.bed.rest()
					e.bed._next = 0.0
					for k in roundi(wait / 0.05):
						e.bed.run(0.05, e, pc.global_position, grown)
					e.global_position = SPOTS[i]
					if rotted:
						e.bed.bulbs[0].global_position = SPOTS[i]
						e.bulb_burst(e.bed.bulbs[0])
						e.bed.bulbs[0].position = BriarBed.BULB_AT[0]
					else:
						e._get_stuck()
					var long := Tuning.TW_ROT_KNEEL if rotted else Tuning.THORNWARDEN_STUCK
					var got := ArenaStandard.opening(e, long - 0.05)
					var where := "%s at %s, %.1f s into a briar, grown %s" % ["kneeling" if rotted else "stuck", SPOTS[i], wait, grown]
					check(got.was_open, "%s: open throughout" % where)
					check(got.events >= 1, "%s: a briar reaches his side" % where)
					check(got.safe >= 1.0 / 3.0, "%s: a third of his edge is safe (%.2f)" % [where, got.safe])
	_free()


## Step 695: the one case of the sweep above that failed, in every run: an earlier briar crosses his corner just as he gets stuck in it.
func test_a_briar_already_crossing_his_corner_is_the_openings_own() -> void:
	var pc := _player(Vector3.ZERO)
	var e := _warden(pc, Enums.Mode.HARD)
	_quiet(e)
	pc.global_position = SPOTS[3] - Vector3(0.6, 0, -2.0)
	e.bed.rest()
	e.bed._next = 0.0
	for k in 48:
		e.bed.run(0.05, e, pc.global_position, false)
	eq(e.bed.briars.size(), 1, "one is running")
	e.global_position = SPOTS[3]
	e._get_stuck()
	eq(e.bed.briars.size(), 1, "and no second is sent across it")
	var got := ArenaStandard.opening(e, Tuning.THORNWARDEN_STUCK - 0.05)
	check(got.events >= 1 and got.safe >= 1.0 / 3.0, "it reaches his side, and a third of his edge is safe (%.2f)" % got.safe)
	_free()


func test_a_kneel_halves_the_rooms_pace_and_never_stops_it() -> void:
	var e := _warden(_player(Vector3(0, 0, 3)))
	e.bulb_burst(_bulb_at(e, Vector3(2, 0, 0)))
	check(e.is_rotted() and e.is_open(), "on his knees")
	eq(e.room_pace(), Tuning.BOSS_TOPPLE_PACE)
	_run(e, 1.0)
	near(e.bed.briars[0].t, Tuning.BOSS_TOPPLE_PACE, 0.06, "the briar keeps coming")
	_free()


func _bulb_at(e: Thornwarden, at: Vector3) -> RotBulb:
	e.bed.bulbs[0].global_position = at
	return e.bed.bulbs[0]


func test_a_bulb_struck_beside_him_rots_his_bark_and_one_far_off_does_not() -> void:
	for near_him in [true, false]:
		var pc := _player(Vector3(0, 0, 12))
		var e := _warden(pc)
		var r := _bulb_at(e, Vector3(0, 0, 3) if near_him else Vector3(0, 0, 9))
		r.strike()
		check(not e.is_open(), "the fuse first")
		for i in 30:
			r.advance(0.05)
		eq(e.rots, int(near_him))
		eq(e.is_open(), near_him)
		if near_him:
			check(not e.claw_guards(Vector3(0, 0, 3)) and not e.claw_guards(Vector3(3, 0, 0)), "open from every side")
			eq(e.modify_incoming(100.0, {}), 100.0 * Tuning.THORNWARDEN_OPEN_MULT)
			_run(e, Tuning.TW_ROT_KNEEL + 0.2)
			check(not e.is_open(), "then he is up")
			e.bulb_burst(r)
			check(not e.is_open(), "fresh bark holds against the next one")
			_run(e, Tuning.TW_ROT_REST)
			_quiet(e)
			e.bulb_burst(r)
			check(e.is_open(), "for a while")
		_free()


func _charge(e: Thornwarden) -> void:
	e._move_index = Thornwarden.MOVES.find("uproot")
	e._start_special()
	_quiet(e)


## A body doesn't get far outside a physics frame, so the test carries him.
func _run_charge(e: Thornwarden) -> void:
	for i in 240:
		if e.is_open():
			return
		var at := e.global_position
		var running := e._state == Enemy.State.TRAVEL
		e._physics_process(1.0 / 60.0)
		if running and not e.is_open():
			e.global_position = at + e.velocity / 60.0


func test_his_charge_through_a_bulb_rots_him_and_hurts_nobody_unwarned() -> void:
	var pc := _player(Vector3(0, 0, 7.5))
	var e := _warden(pc)
	e.bed.quiet = true
	_bulb_at(e, Vector3(0, 0, 6))
	_charge(e)
	var hp := pc.hp
	_run_charge(e)
	eq(e.rots, 1, "it bursts on him")
	eq(e.stuck_count, 0, "and the charge is over")
	eq(pc.hp, hp, "the burst has no ring to warn you, so it spares you")
	_run(e, 1.0)
	eq(e.stuck_count, 0, "nothing of the run comes after")
	_free()


func test_a_bulb_during_the_roar_only_puts_the_elites_off() -> void:
	var e := _warden(_player(Vector3(0, 0, 5)))
	e.called = false
	e._call_elites()
	e.bulb_burst(_bulb_at(e, Vector3(1, 0, 0)))
	check(e.is_rotted() and not e.called, "he will roar again")
	_free()


func test_marks_of_a_move_he_was_cut_off_in_go_with_it() -> void:
	var e := _warden(_player(Vector3(0, 0, 5)))
	e._move_index = Thornwarden.MOVES.find("roots")
	e._start_special()
	e.bulb_burst(_bulb_at(e, Vector3(1, 0, 0)))
	eq(_root().get_children().filter(func(n): return n is AttackTelegraph and not n.is_queued_for_deletion()).size(), 1, "only the briar's is left")
	_free()


func test_from_half_health_a_briar_leaves_a_hedge_that_withers() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _warden(pc)
	_run(e, 8.0, func(): return e.bed.ran > 0 and e.bed.briars.is_empty())
	eq(e.bed.raised, 0, "none before half health")
	e.receive({"damage": e.max_hp * 0.55})
	check(e.grown, "Overgrowth")
	pc.global_position = Vector3(8, 0, 0)
	var n := e.bed.ran
	_run(e, 10.0, func(): return e.bed.ran > n and e.bed.briars.is_empty())
	check(e.bed.clumps.size() >= 3, "a hedge stands (%d)" % e.bed.clumps.size())
	for c in e.bed.clumps:
		var at: Vector3 = c.node.global_position
		check(BriarBed._flat(at - pc.global_position) >= BriarBed.CLUMP_CLEAR and BriarBed._flat(at - e.global_position) >= BriarBed.CLUMP_CLEAR_HIM, "none on you or him")
		check(maxf(absf(at.x), absf(at.z)) <= HALF.x - BriarBed.CLUMP_WALL + 0.1, "a way round at the walls")
		for d in e.bed.clumps:
			check(c == d or BriarBed._flat(at - d.node.global_position) - BriarBed.CLUMP_R * 2.0 >= 1.8, "and a gap to walk through")
	e.bed.quiet = true
	_run(e, Tuning.TW_HEDGE_LIFE + 0.2)
	eq(e.bed.clumps.size(), 0, "it withers")
	_free()


func test_a_charge_into_the_hedge_tangles_him_for_longer() -> void:
	check(Tuning.TW_TANGLE > Tuning.THORNWARDEN_STUCK, "tangled is the longer opening")
	var pc := _player(Vector3(0, 0, 11))
	var e := _warden(pc)
	e.bed.quiet = true
	e.bed.bulbs[2].position = Vector3(0, 0, -9)   # a clump keeps off a bulb
	e.bed._raise(Vector3(0, 0, 7), e)
	eq(e.bed.clumps.size(), 1, "a clump stands")
	_charge(e)
	_run_charge(e)
	eq(e.tangles, 1, "he ran into it")
	near(e.stuck_t, Tuning.TW_TANGLE, 0.11)
	check(e.global_position.z < 7.0, "he never came through it (%.1f)" % e.global_position.z)
	eq(e.bed.clumps.size(), 0, "it breaks")
	_free()


func test_when_he_goes_the_room_sleeps_and_its_bulbs_are_whole() -> void:
	for dies in [false, true]:
		var e := _warden(_player(Vector3(6, 0, 0)))
		var bed := e.bed
		e.grown = true
		bed._raise(Vector3(-9, 0, 4), e)
		bed.call_through(Vector3.ZERO, Vector3(6, 0, 0), true)
		bed.bulbs[1].burst([])
		if dies:
			e.receive({"damage": e.max_hp * 2.0})
			check(e.is_dead(), "he falls")
		else:
			e.free()
		check(bed.briars.is_empty() and bed.clumps.is_empty(), "nothing is left on the floor")
		check(bed.bulbs.all(func(r): return r.state == RotBulb.State.READY), "the bulbs are whole")
		eq(bed._next, Tuning.TW_BRIAR_FIRST, "its clock starts over")
		_free()


func test_the_hollow_builds_it_over_the_whole_room_apart_from_the_puzzle_bulbs() -> void:
	var d := BlightrootHollow.new()
	d._build()
	eq(d.briar_bed.half * 2.0, d.layout.room_size("B"))
	eq(d.briar_bed.position, d.layout.room_center("B"))
	eq(d.bulbs.size(), d.vine_walls.size(), "the vine walls' bulbs are still their own")
	for at: Vector3 in BriarBed.BULB_AT:
		check(maxf(absf(at.x), absf(at.z)) < d.briar_bed.half.x - 3.0, "a bulb stands well inside")
	d.free()
