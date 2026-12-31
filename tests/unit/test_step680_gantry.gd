extends TestCase
## Step 680 (playtest 6 row B6; GDD 18 "The boss arena standard"): the Custodian's gantry is awake from the start (WashDown), comes to it whenever it is
## open, and can be turned on it: soaked by the curtain and lured onto a live plate it short-circuits.

const HALF := Vector2(15, 10)
const SPOTS := [Vector3.ZERO, Vector3(0, 0, 7.8), Vector3(-12.8, 0, 0), Vector3(12.8, 0, -7.8), WashDown.PLATE_AT[0], Vector3(6, 0, 4)]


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


func _custodian(pc: PlayerController, mode: int = Enums.Mode.NORMAL) -> Custodian:
	WashDown.build(_root(), Vector3.ZERO, HALF, mode)
	var e := Custodian.new()
	e.axis_lock_linear_y = true
	e.setup("Custodian", 20, Enums.Variant.NORMAL, 13, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3.ZERO
	e.arena = Vector3.ZERO
	e.target = pc
	e._retarget = 1.0e6
	_quiet(e)
	e._cu_room(0.0)   # finds its room
	return e


func _quiet(e: Custodian) -> void:
	e._special_cd = 1.0e6
	e._attack_cd = 1.0e6


func _free() -> void:
	for n in _root().get_children():
		if n is PlayerController or n is Enemy:
			n.free()
	for n in _root().get_children():
		if n is WashDown or n is LockdownRing or n is BossAdds or n is SpawnStyle or n is AttackTelegraph or n is GPUParticles3D or n is Label3D or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


func _run(e: Custodian, seconds: float, until := Callable()) -> float:
	var t := 0.0
	while t < seconds and not (until.is_valid() and until.call()):
		e._physics_process(0.05)
		t += 0.05
	return t


func test_the_room_is_awake_from_the_start_without_a_cast() -> void:
	for mode in Enums.Mode.values():
		var e := _custodian(_player(Vector3(0, 0, 5)), mode)
		var t := ArenaStandard.wakes(e)
		check(t <= 10.0, "mode %d: it warns within 10 s (%.1f)" % [mode, t])
		_run(e, 6.0, func(): return e.wash.passes > 0)
		eq(e.wash.passes, 1, "and the boom comes")
		eq(e._move_index, 0, "with nothing cast")
		_free()


func test_the_boom_warns_in_full_catches_you_once_and_spares_the_gap() -> void:
	for mode in Enums.Mode.values():
		for inside in [false, true]:
			var pc := _player(Vector3(3, 0, 4))
			var e := _custodian(pc, mode)
			var w := e.wash
			for h in w.plates:
				h.position.y = -50.0
				h.global_position.x = 500.0
			_run(e, 8.0, func(): return w.boom == WashDown.Boom.WARN)
			check(absf(w.gap - 4.0) > Tuning.CU_BOOM_GAP * 0.5, "you have to move")
			check(absf(w.gap - 4.0) <= Tuning.CU_BOOM_SHIFT + 0.01, "but not far")
			var warned := _run(e, 5.0, func(): return w.boom == WashDown.Boom.RUN)
			near(warned, Tuning.CU_BOOM_WARN, 0.11, "mode %d: the whole warning" % mode)
			eq(w.hits, 0, "which never hurts")
			if inside:
				pc.global_position.z = w.gap + 1.5
			var hp := e.hp
			_run(e, 10.0, func(): return w.boom == WashDown.Boom.PARKED)
			eq(w.hits, int(not inside), "in the gap: %s" % inside)
			eq(e.hp, hp, "it is never hurt by its own room")
			_free()


func test_the_next_pass_comes_back_the_other_way() -> void:
	var e := _custodian(_player(Vector3(0, 0, 4)))
	var ways := []
	for i in 2:
		_run(e, 20.0, func(): return e.wash.boom == WashDown.Boom.RUN)
		ways.append(e.wash.way)
		_run(e, 20.0, func(): return e.wash.boom == WashDown.Boom.PARKED)
	eq(ways, [1.0, -1.0])
	_free()


func test_it_shuts_for_a_lockdown_and_stays_shut_while_you_are_penned_in() -> void:
	var e := _custodian(_player(Vector3(0, 0, 4)))
	_run(e, 20.0, func(): return e.wash.boom == WashDown.Boom.RUN)
	e._cu_lockdown()
	e._physics_process(0.05)
	eq(e.wash.boom, WashDown.Boom.PARKED, "it shuts as the red circle shows")
	var n := e.wash.passes
	_run(e, 6.0)
	check(is_instance_valid(e.ring) and not e.ring.over, "the posts stand")
	eq(e.wash.passes, n, "and no pass starts")
	_free()


func test_two_plates_take_turns_and_four_from_half_health() -> void:
	var pc := _player(Vector3(0, 0, 9))
	var e := _custodian(pc)
	e.wash.quiet = true
	for late in [false, true]:
		e.phase2 = late
		var seen := {}
		var most := 0
		for i in 240:
			e.wash.run(0.05, e, pc.global_position)
			var live := e.wash.plates.filter(func(h): return h.look() == "live")
			most = maxi(most, live.size())
			for h in live:
				seen[h] = true
		eq(seen.size(), 4 if late else 2)
		check(most <= (2 if late else 1), "never all at once (%d)" % most)
	_free()


## Venting or toppled; in the middle, on a plate, at a wall, in a corner; both halves; at several moments of the room's clock.
func test_an_opening_is_never_quiet_and_there_is_always_a_place_to_hit_from() -> void:
	var pc := _player(Vector3.ZERO)
	var e := _custodian(pc, Enums.Mode.HARD)
	for late in [false, true]:
		e.phase2 = late
		for down in [false, true]:
			for i in SPOTS.size():
				for w in seeds(1, 4):
					var wait: float = [0.4, 2.1, 4.3, 6.4][(i + w) % 4]
					e._cu_done(0.1)
					_quiet(e)
					pc.hp = pc.max_hp
					pc.global_position = SPOTS[i] - Vector3(0.8, 0, 2.2) * Vector3(signf(SPOTS[i].x), 0, signf(SPOTS[i].z) if SPOTS[i].z != 0.0 else 1.0)
					e.global_position = SPOTS[i]
					e.wash.rest()
					e.wash._next = 0.0
					for k in roundi(wait / 0.05):
						e.wash.run(0.05, e, pc.global_position)
					if down:
						e._cu_topple()
					else:
						e._cu_vent()
					var got := ArenaStandard.opening(e, (Custodian.TOPPLE_TIME if down else Tuning.CU_VENT) - 0.05)
					var where := "%s at %s, %.1f s in, late %s" % ["toppled" if down else "venting", SPOTS[i], wait, late]
					check(got.was_open, "%s: open throughout" % where)
					check(got.events >= 1, "%s: the curtain reaches its side" % where)
					check(got.safe >= 1.0 / 3.0, "%s: a third of its edge is safe (%.2f)" % [where, got.safe])
	_free()


func test_a_topple_halves_the_rooms_pace_and_never_stops_it() -> void:
	var e := _custodian(_player(Vector3(0, 0, 4)))
	_run(e, 1.0)
	e._cu_topple()
	var far: FloorHazard = e.wash.plates[0]
	far.position.x = -14.0
	var t0 := far._t
	_run(e, 1.0)
	near(e.wash._t, Tuning.BOSS_TOPPLE_PACE, 0.03, "the boom")
	near(far._t - t0, Tuning.BOSS_TOPPLE_PACE, 0.03, "and the plates")
	_free()


func test_soaked_on_a_live_plate_it_short_circuits_and_only_then() -> void:
	for case in [[true, true, false, 1], [true, false, false, 0], [false, true, false, 0], [true, true, true, 0]]:
		var pc := _player(Vector3(0, 0, 9))
		var e := _custodian(pc)
		e.wash.quiet = true
		var h: FloorHazard = e.wash.plates[0]
		e.wash._run_plates(0.01, e)
		if case[0]:
			e.soak()
		if case[1]:
			e.global_position = WashDown.PLATE_AT[0]
		if case[2]:
			e.begin_elite_gate(Custodian.GATE_KINDS, 1)
		for i in 60:
			e.wash._run_plates(0.05, e)
		eq(e.circuits, case[3], "soaked %s, on it %s, shielded %s" % [case[0], case[1], case[2]])
		if case[3] > 0:
			near(e.break_gauge, e.break_max * Custodian.SHORT_CIRCUIT_GAUGE, 0.5, "its break gauge fills")
			check(not e.is_soaked() and not h.active, "it is dry again and the plate is blown")
		_free()


func test_the_curtain_soaks_it_unless_it_stands_in_the_gap() -> void:
	for dry in [false, true]:
		var e := _custodian(_player(Vector3(0, 0, 9)))
		e.wash._start(-6.0, 1.0, 0.0 if dry else 5.0)
		_run(e, 4.0)
		eq(e.is_soaked(), not dry)
		_free()


func test_when_it_goes_the_gantry_sleeps() -> void:
	for dies in [false, true]:
		var e := _custodian(_player(Vector3(0, 0, 4)))
		var w := e.wash
		_run(e, 5.0)
		if dies:
			e.receive({"damage": e.max_hp * 5.0})
			check(e.is_dead(), "it falls")
		else:
			e.free()
		eq(w.boom, WashDown.Boom.PARKED)
		check(w.shapes().is_empty() and w.plates.all(func(h): return not h.active), "nothing is left on the floor")
		eq(w._next, Tuning.CU_BOOM_FIRST, "its clock starts over")
		_free()


func test_the_crucible_builds_it_over_the_whole_gantry() -> void:
	eq(Tuning.CU_BOOM_REST.size(), Enums.Mode.size(), "one per mode")
	var d := Crucible.new()
	d._build()
	eq(d.wash_down.half * 2.0, d.layout.room_size("U"))
	eq(d.wash_down.position, d.layout.room_center("U"))
	for at: Vector3 in WashDown.PLATE_AT:
		check(absf(at.x) + WashDown.PLATE * 0.5 < d.wash_down.half.x and absf(at.z) + WashDown.PLATE * 0.5 < d.wash_down.half.y, "a plate lies inside")
		for solid: Vector3 in [Crucible.GEN_SPOTS.U, d.chute.position - d.wash_down.position]:
			var off := (at - solid).abs()
			check(off.x > WashDown.PLATE * 0.5 + 1.0 or off.z > WashDown.PLATE * 0.5 + 1.0, "and clear of what stands there")
	d.free()
