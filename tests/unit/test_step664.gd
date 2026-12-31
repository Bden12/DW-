extends TestCase
## Step 664 (playtest 6 row B1; GDD 18 "The boss arena standard"): Patient Nine's pen is awake from the start (PenLasers), stays awake while it is open,
## and two Elite gates stop the fight at 75% and 25%, once each, whatever the blow.

const HALF := Vector2(15, 12.5)
const RING := 8.5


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


## The pen as the Crucible builds it: six tanks, two sleeping vents, the wall lasers; and it in the middle, which casts nothing by itself.
func _nine(pc: PlayerController, mode: int = Enums.Mode.NORMAL) -> PatientNine:
	var tanks: Array = []
	for i in 6:
		var a := TAU * i / 6.0
		var t := EggCluster.place_tank(_root(), Vector3(cos(a), 0, sin(a)) * RING, 1, 1, mode, PatientNine.TANK_TAG)
		t.count = 0
		tanks.append(t)
	for off in PatientNine.VENT_AT:
		var v := FloorHazard.make(FloorHazard.Kind.COOLANT, off, Vector2(5, 5), 0.0, mode)
		v.tag = PatientNine.VENT_TAG
		v.set_active(false)
		_root().add_child(v)
	PenLasers.build(_root(), Vector3.ZERO, HALF, mode)
	var e := PatientNine.new()
	e.axis_lock_linear_y = true   # no floor here
	e.setup("Patient Nine", 20, Enums.Variant.NORMAL, 13, mode)
	_root().add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector3.ZERO
	e.target = pc
	e._retarget = 1.0e6
	_quiet(e)
	e._physics_process(0.01)   # finds its tanks and its room
	return e


func _quiet(e: PatientNine) -> void:
	e._special_cd = 1.0e6
	e._attack_cd = 1.0e6


func _free() -> void:
	for n in _root().get_children():
		if n is PlayerController or n is Enemy:
			n.free()
	for n in _root().get_children():
		if n is EggCluster or n is FloorHazard or n is PenLasers or n is AttackTelegraph or n is BossAdds or n is SpawnStyle or n is GPUParticles3D \
				or n is Label3D or n is MeshInstance3D or n.get_class() == "Node3D":
			n.free()


func _run(e: PatientNine, seconds: float, until := Callable()) -> float:
	var t := 0.0
	while t < seconds and not (until.is_valid() and until.call()):
		e._physics_process(0.05)
		t += 0.05
	return t


func _hit(e: PatientNine, share: float) -> void:
	e.receive({"damage": e.max_hp * share})


## Its Elites fall.
func _end_gate(e: PatientNine) -> void:
	var g := e.gate_adds
	g._owed = 0
	for s in g._spawners:
		if is_instance_valid(s):
			s.free()
	for a in g.adds:
		if is_instance_valid(a):
			a.free()
	g.adds.assign([null])
	g._physics_process(0.05)


func _looks(e: PatientNine, what: StringName) -> Array:
	return e.lasers.lines.filter(func(l): return l.look() == what)


# --- The room ------------------------------------------------------------------------------------------

func test_the_room_is_awake_from_phase_one_without_a_cast() -> void:
	for mode in Enums.Mode.values():
		var e := _nine(_player(Vector3(0, 0, 5)), mode)
		var t := ArenaStandard.wakes(e)
		check(t <= 10.0, "mode %d: a line warns within 10 s (%.1f)" % [mode, t])
		eq(e.pipe_runs + e.bursts + e.slams, 0, "and it cast nothing")
		check(e.vents.all(func(v): return not v.active), "the vents still sleep")
		_free()


func test_every_stage_adds_a_line_and_only_one_goes_through_you() -> void:
	var pc := _player(Vector3(4, 0, 3))
	var e := _nine(pc)
	for stage in 4:
		e.lasers.rest()
		e.lasers._volley(stage, pc.global_position)
		var up := _looks(e, &"warn")
		eq(up.size(), [1, 2, 2, 3][stage], "stage %d: its lines" % stage)
		var near := 0
		for l: PenLaser in up:
			var d := absf((4.0 if l.down else 3.0) - l.at)
			near += int(d < 0.01)
			check(d < 0.01 or d >= Tuning.PN_LINE_APART - 0.01, "the others keep off you (%.1f m)" % d)
		eq(near, 1, "stage %d: one goes through where you stand" % stage)
	eq(e.lasers.lines.filter(func(l): return l.down).size(), PenLasers.PER_AXIS)
	_free()


func test_a_line_warns_in_full_on_every_mode_then_hurts_you_and_not_it() -> void:
	for mode in Enums.Mode.values():
		var pc := _player(Vector3(0, 0, 4))
		var e := _nine(pc, mode)
		var hp := e.hp
		_run(e, 10.0, func(): return not _looks(e, &"warn").is_empty())
		pc.global_position = Vector3(0, 0, 4)
		var warned := 0.0
		while _looks(e, &"live").is_empty() and warned < 5.0:
			eq(pc.hp, pc.max_hp, "the warning never hurts")
			e._physics_process(0.05)
			warned += 0.05
		near(warned, Tuning.PN_LINE_WARN, 0.11, "mode %d: the whole warning" % mode)
		check(Tuning.PN_LINE_WARN >= LaserHazard.GATE_WARN, "no shorter than any gate's")
		_run(e, 0.2)
		check(pc.hp < pc.max_hp, "standing in it hurts")
		eq(e.hp, hp, "it isn't hurt by its own room")
		_free()


## Stuck at each mouth, toppled at the hub, by a wall, in a corner; every stage; at several moments of the room's clock.
func test_an_opening_is_never_quiet_and_there_is_always_a_place_to_hit_from() -> void:
	var pc := _player(Vector3.ZERO)
	var e := _nine(pc, Enums.Mode.HARD)
	for stage in 4:
		e.phase2 = stage >= 2
		e.gates_done = [0, 1, 1, 2][stage]
		for down in [false, true]:
			var spots: Array = [Vector3.ZERO, Vector3(0, 0, 11.3), Vector3(-13.8, 0, 0), Vector3(13.8, 0, -11.3)] if down else e.tanks.map(e.mouth)
			for i in spots.size():
				for w in seeds(1, 4):
					var wait: float = [0.4, 1.3, 2.2, 3.3][(i + w) % 4]
					var side := Vector3(2.0, 0, 0.6) if i % 2 == 0 else Vector3(0.6, 0, 2.0)
					e._pn_done(0.1)
					_quiet(e)
					pc.hp = pc.max_hp
					pc.global_position = spots[i] - side * Vector3(signf(spots[i].x), 0, signf(spots[i].z)) if spots[i] != Vector3.ZERO else side
					e.lasers.rest()
					e.lasers._next = 0.0
					e.lasers.run(0.01, stage, pc.global_position)
					for k in roundi(wait / 0.05):
						e.lasers.run(0.05, stage, pc.global_position)
					e.global_position = spots[i]
					if down:
						e._pn_topple()
					else:
						e._pn_stuck()
					var long := PatientNine.TOPPLE_TIME if down else Tuning.PN_STUCK
					var got := ArenaStandard.opening(e, long - 0.05)
					var where := "stage %d, %s at %s, %.1f s into a volley" % [stage, "toppled" if down else "stuck", spots[i], wait]
					check(got.was_open, "%s: open throughout" % where)
					check(got.events >= 1, "%s: a line reaches its side" % where)
					check(got.safe >= 1.0 / 3.0, "%s: a third of its edge is safe (%.2f)" % [where, got.safe])
	_free()


func test_a_topple_halves_the_rooms_pace_and_never_stops_it() -> void:
	var e := _nine(_player(Vector3(0, 0, 4)))
	e.phase2 = true
	for v in e.vents:
		v.set_active(true)
	e._pn_topple()
	var line: PenLaser = _looks(e, &"warn")[0]
	var t0: float = line._t
	var v0: float = e.vents[0]._t
	_run(e, 1.0)
	near(line._t - t0, Tuning.BOSS_TOPPLE_PACE, 0.03, "the lines")
	near(e.vents[0]._t - v0, Tuning.BOSS_TOPPLE_PACE, 0.03, "and the vents")
	_free()


func test_a_line_you_lead_through_its_tank_denies_the_drink() -> void:
	check(Tuning.PN_LINE_WARN + 0.1 <= Tuning.PN_GULP, "a line called as it starts to drink lands before it has drunk")
	for lined in [true, false]:
		var pc := _player(Vector3(0, 0, 0.5) if lined else Vector3(0, 0, 8.0))
		var e := _nine(pc)
		e.gates = false
		e.hp = e.max_hp * 0.4
		e._gulp_tank = e.tanks[0]   # due east: its row is z = 0
		e.global_position = e.mouth(e.tanks[0])
		e._pn_gulp_start()
		_run(e, 2.0, func(): return e.pn == PatientNine.Pn.NONE)
		eq(e.backfires, int(lined), "lined up %s" % lined)
		eq(e.denied, int(lined))
		eq(e.heals, int(not lined))
		check(not e._gulp_tank.is_live(), "the tank is spent either way")
		check(not lined or e.break_gauge >= e.break_max * Tuning.PN_BACKFIRE * 0.99, "a tank shot out shakes it")
		_free()


# --- The gates -----------------------------------------------------------------------------------------

func test_two_gates_once_each_with_the_right_elites() -> void:
	for mode in Enums.Mode.values():
		var e := _nine(_player(Vector3(0, 0, 4)), mode)
		_hit(e, 0.2)
		eq(e.gates_done, 0, "nothing above 75%")
		_hit(e, 0.06)
		eq(e.gates_done, 1)
		check(e.gated(), "shielded")
		eq(e.gate_adds.alive(), Tuning.PN_GATE1[mode], "Elites, mode %d" % mode)
		var hp := e.hp
		_hit(e, 0.5)
		eq(e.hp, hp, "immune")
		_run(e, 0.05)
		for s in e.gate_adds._spawners:
			s.set_physics_process(false)
		var add: Enemy = e.gate_adds._maker("Gristlehop", Enums.Variant.ELITE, 3).call(Vector3(6, 0, 6))
		eq(add.variant, Enums.Variant.ELITE)
		check(add._summoned_once, "none of them calls helpers that would gate nothing")
		_end_gate(e)
		check(not e.gated(), "the shield falls with the last of them")
		e.heal(e.max_hp)
		_hit(e, 0.3)
		check(not e.gated() and e.gates_done == 1, "healed back over the line: no second first gate")
		_hit(e, 0.5)
		eq(e.gates_done, 2)
		eq(e.gate_adds.alive(), Tuning.PN_GATE2[mode], "Super Elites, mode %d" % mode)
		_end_gate(e)
		_hit(e, 0.5)
		check(e.is_dead(), "then it can die")
		_free()
	eq(Tuning.PN_GATE1[0], 2)
	eq(Tuning.PN_GATE2[0], 1)


func test_no_blow_skips_a_gate_or_kills_past_one() -> void:
	var e := _nine(_player(Vector3(0, 0, 4)))
	_hit(e, 5.0)
	check(not e.is_dead(), "a blow worth five of it")
	near(e.hp / e.max_hp, 0.75, 0.002, "stops at the first gate")
	eq(e.gates_done, 1)
	check(not e.phase2, "half health is still ahead")
	_end_gate(e)
	_hit(e, 5.0)
	near(e.hp / e.max_hp, 0.25, 0.002, "and at the second")
	eq(e.gates_done, 2)
	check(e.phase2 and e.vents.all(func(v): return v.active), "with half health's vents awake")
	_end_gate(e)
	_hit(e, 5.0)
	check(e.is_dead(), "past both, it can die")
	_free()


func test_the_second_gates_is_a_super_elite_with_a_gates_health() -> void:
	var e := _nine(_player(Vector3(0, 0, 4)))
	e.gates_done = 1
	_hit(e, 0.9)
	var add: Enemy = null
	for i in 80:
		for s in e.gate_adds._spawners:
			if is_instance_valid(s) and not s.is_queued_for_deletion():
				s._process(0.05)
		if not e.gate_adds.adds.is_empty():
			add = e.gate_adds.adds[0]
			break
	check(add != null, "it came out")
	if add:
		eq(add.variant, Enums.Variant.SUPER_ELITE)
		var whole := own(SliceContent.make_enemy(add.kind)) as Enemy
		whole.setup(add.kind, add.level, Enums.Variant.SUPER_ELITE, 1, Enums.Mode.NORMAL)
		check(add.max_hp < whole.max_hp, "lighter than one you meet in the open (%.0f of %.0f)" % [add.max_hp, whole.max_hp])
	_free()


func test_a_gate_ends_its_opening_and_the_room_goes_on() -> void:
	var pc := _player(Vector3(0, 0, 4))
	var e := _nine(pc)
	e._pn_stuck()
	_hit(e, 0.3)
	check(e.gated() and not e.is_open(), "nothing is open behind a shield")
	eq(e.bar_state_text(), "")
	e.stun(1.0)
	eq(e.pn, PatientNine.Pn.NONE, "a parry doesn't topple it there")
	var n := e.lasers.volleys
	_quiet(e)
	_run(e, 12.0)
	check(e.lasers.volleys >= n + 2, "the lines go on (%d)" % (e.lasers.volleys - n))
	e._exit_tank = e.tanks[3]
	e.pn = PatientNine.Pn.BURST
	e._pn_burst_landed(Vector3(-6.9, 0, 0), 0.1)
	eq(e.stuck_count, 1, "a missed burst leaves it free while shielded")
	e.hp = e.max_hp * 0.3
	e._surge_cd = 0.0
	e._start_special()
	check(e._gulp_tank == null, "and it doesn't drink")
	_free()


# --- A clean retry ---------------------------------------------------------------------------------------

func test_when_it_goes_the_room_sleeps_and_the_elites_leave() -> void:
	for dies in [false, true]:
		var e := _nine(_player(Vector3(0, 0, 4)))
		_hit(e, 0.3)
		_end_gate(e)
		_hit(e, 0.7)
		e.lasers._volley(3, Vector3.ZERO)
		var rig := e.lasers
		var vents := e.vents
		var adds := e.gate_adds
		if dies:
			_end_gate(e)
			_hit(e, 1.0)
			check(e.is_dead(), "it falls")
		else:
			e.free()   # a knock-out resets the room
			check(adds.is_queued_for_deletion() and adds.alive() == 0, "its Elites go with it")
		check(rig.lines.all(func(l): return l.look() == &"idle"), "the lines are dark")
		eq(rig._next, Tuning.PN_LINE_FIRST, "their clock starts over")
		check(vents.all(func(v): return not v.active), "the vents sleep")
		_free()
	var t := EggCluster.place_tank(_root(), Vector3.ZERO, 1, 1, Enums.Mode.NORMAL, PatientNine.TANK_TAG)
	t.smash()
	t.restock()
	check(t.is_live() and t.is_in_group("breakables"), "and a smashed tank is whole again")
	check(t.smash(), "to be smashed again")
	_free()
