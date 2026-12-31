extends TestCase
## Step 246 (PLAN-region3 R3-15): Patient Nine, the Crucible's first mini-boss. A grafted Gristlehop in a pen of
## six tanks: the pipe run (a real path, a red circle at the exit tank, stuck when the burst misses), the pounce
## chain with Shock puddles, the graft surge (heal from an unbroken tank; smashing it denies the heal), the break
## gauge, and phase 2's coolant vents.

func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _tanks(c: Vector3) -> Array:
	var out: Array = []
	for i in 6:
		var a := TAU * i / 6.0
		var t := EggCluster.place_tank(_root(), c + Vector3(cos(a), 0, sin(a)) * 8.5, 1, 1, Enums.Mode.NORMAL, PatientNine.TANK_TAG)
		t.count = 0
		out.append(t)
	return out


func _nine(at: Vector3, target: Combatant, tanks: Array) -> PatientNine:
	var e := PatientNine.new()
	e.axis_lock_linear_y = true   # no floor here: stepping it must not drop it
	e.setup("Patient Nine", 20, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.tanks = tanks
	e.center = Vector3(at.x, 0, at.z)
	e.gates = false   # its Elite gates and its room: test_step664.gd
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()
	for h in _root().get_children().filter(func(n): return n is FloorHazard):
		h.free()


func _run(e: Enemy, done: Callable, steps: int = 200, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _telegraphs():
			t._process(dt)


func test_data_profile_moves_and_model() -> void:
	check(SliceContent.BOSSES.has("Patient Nine"), "it is a boss-table kind")
	eq(SliceContent.BOSSES["Patient Nine"].boss, "mini_boss")
	check(own(SliceContent.make_enemy("Patient Nine")) is PatientNine, "it gets its own brain")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Patient Nine")), "it has a rig")
	check(ModelLibrary.art_path(ModelLibrary.id_for("Patient Nine")) != "", "it has its Blender model")
	eq(EnemyProfiles.family("Patient Nine"), &"experiment")
	eq(EnemyProfiles.of("Patient Nine").special, "boss")
	for a in ["pn_ready", "pn_swipe", "pn_crouch", "pn_leap", "pn_burst", "pn_stuck", "pn_gulp", "pn_topple"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["pn_ready", "pn_crouch", "pn_stuck", "pn_gulp"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	for a in ["pn_swipe", "pn_burst"]:
		check(EnemyMoves.CONTACT.has(a), "%s lands on its contact frame" % a)
	eq(EnemyMoves.basic("Patient Nine", "strike", ""), "pn_swipe")
	eq(PatientNine.MOVES[0], "pipe")   # the move that makes the opening comes first
	check(&"patient_nine" in BossUniques.MINI, "its unique rolls at the mini-boss rate")
	eq(BossUniques.boss_for_kind("Patient Nine"), &"patient_nine")


func test_pipe_run_travels_warns_and_a_miss_leaves_it_stuck() -> void:
	var c := Vector3(0, 0, 1200)
	var tanks := _tanks(c)
	var pc := _player(c + Vector3(-16, 0, 0))   # beyond the west tank, out of reach of its circle
	var e := _nine(c + Vector3(7.0, 0, 0), pc, tanks)
	e._start_special()
	eq(e.pipe_runs, 0, "a tell before the dive")
	var seen := {"hidden": false, "circle": false, "path_steps": 0}
	var last := e.global_position
	for i in 200:
		e._physics_process(0.05)
		for t in _telegraphs():
			t._process(0.05)
		if e.is_hidden():
			seen.hidden = true
			check(e.hit_radius() < 0.0, "nothing reaches it in the pipes")
			check(not e.is_in_group("enemies"), "out of the enemies group while hidden")
			check(e.global_position.distance_to(last) <= PatientNine.PIPE_SPEED * 0.05 + 0.01, "it moves along the pipes, never a jump")
		if not _telegraphs().is_empty():
			seen.circle = true
		last = e.global_position
		if e.pn == PatientNine.Pn.STUCK:
			break
	check(seen.hidden, "it dove into a tank")
	check(seen.circle, "a red circle warned at the exit tank")
	eq(e.pipe_runs, 1)
	eq(e.pn, PatientNine.Pn.STUCK, "a burst that catches nobody leaves it stuck")
	check(e.is_open(), "stuck is the opening")
	check(not e.is_hidden() and e.is_in_group("enemies"), "it is out and can be hit")
	var west: Node3D = tanks[3]
	check(e.global_position.distance_to(e.mouth(west)) < 0.6, "it came out at the tank nearest you")
	var raw := e.modify_incoming(100.0, {"damage": 100.0})
	check(absf(raw - 100.0 * Tuning.PN_OPEN_MULT) < 0.5, "x1.5 while stuck (%.1f)" % raw)
	_free([pc, e] + tanks)


func test_a_burst_that_lands_hurts_and_no_opening() -> void:
	var c := Vector3(0, 0, 1300)
	var tanks := _tanks(c)
	var pc := _player(c + Vector3(-5.5, 0, 0))   # on the west mouth's circle
	var e := _nine(c + Vector3(7.0, 0, 0), pc, tanks)
	var hp0 := pc.hp
	e._start_special()
	_run(e, func(): return e.pipe_runs == 1 and not e.is_hidden() and e.pn != PatientNine.Pn.BURST)
	check(pc.hp < hp0, "the burst hit you")
	eq(e.stuck_count, 0, "no opening when it lands")
	_free([pc, e] + tanks)


func test_broken_tanks_still_carry_the_pipe_run() -> void:
	var c := Vector3(0, 0, 1400)
	var tanks := _tanks(c)
	for t in tanks:
		t.smash()
	var pc := _player(c + Vector3(-16, 0, 0))
	var e := _nine(c + Vector3(7.0, 0, 0), pc, tanks)
	e._start_special()
	_run(e, func(): return e.pn == PatientNine.Pn.STUCK)
	eq(e.stuck_count, 1, "the opening survives all six tanks being broken")
	_free([pc, e] + tanks)


func test_graft_surge_heals_drains_the_tank_and_can_be_denied() -> void:
	var c := Vector3(0, 0, 1500)
	var tanks := _tanks(c)
	var pc := _player(c + Vector3(0, 0, 30))
	var e := _nine(c + Vector3(6.5, 0, 0), pc, tanks)
	e.hp = e.max_hp * 0.4
	e._start_special()
	_run(e, func(): return e.pn == PatientNine.Pn.GULP)
	eq(e.pn, PatientNine.Pn.GULP, "below half it goes to drink")
	var before := e.hp
	_run(e, func(): return e.heals > 0)
	eq(e.heals, 1)
	check(absf(e.hp - before - e.max_hp * Tuning.PN_HEAL) < 1.0, "it healed a tenth")
	eq(e.live_tanks().size(), 5, "the tank it drank from is drained")
	# Smash the next tank mid-gulp: no heal.
	e._surge_cd = 0.0
	e.hp = e.max_hp * 0.4
	e._start_special()
	_run(e, func(): return e.pn == PatientNine.Pn.GULP)
	e._gulp_tank.smash()
	before = e.hp
	_run(e, func(): return e.pn == PatientNine.Pn.NONE, 40)
	eq(e.denied, 1, "a smashed tank denies the heal")
	eq(e.hp, before)
	for t in tanks:
		t.smash()
	e._surge_cd = 0.0
	e._move_index = 1   # a pounce is next: no tanks, no surge
	e._start_special()
	check(e.pn != PatientNine.Pn.GULP and e._gulp_tank != null and not e._gulp_tank.is_live(), "with all six broken it stops healing")
	_free([pc, e] + tanks)


func test_pounce_chain_leaves_shock_puddles() -> void:
	var c := Vector3(0, 0, 1600)
	var pc := _player(c + Vector3(0, 0, 30))
	var e := _nine(c, pc, [])
	e._move_index = 1
	e._start_special()
	check(_telegraphs().size() == 1, "a red line before the first pounce")
	_run(e, func(): return e._state == Enemy.State.RECOVER)
	var puddles := _root().get_children().filter(func(n): return n is FloorHazard and n.charged)
	eq(puddles.size(), 6, "three pounces, two Shock puddles each")
	_free([pc, e])


func test_break_gauge_topples_and_phase_two_wakes_the_vents() -> void:
	var c := Vector3(0, 0, 1700)
	var pc := _player(c + Vector3(0, 0, 30))
	var e := _nine(c, pc, [])
	var vent := FloorHazard.make(FloorHazard.Kind.COOLANT, c + Vector3(5, 0, 5), Vector2(5, 5), 0.0, Enums.Mode.NORMAL)
	vent.tag = PatientNine.VENT_TAG
	vent.set_active(false)
	_root().add_child(vent)
	e.receive({"damage": e.max_hp * 0.25})
	eq(e.topples, 1, "a fifth of its health in hits topples it")
	check(e.is_open(), "toppled is open too")
	e.receive({"damage": e.max_hp * 0.3})
	check(e.phase2 and vent.active, "at half health the pen's vents wake")
	_free([pc, e, vent])


func test_hp_is_five_times_and_phase_two_charges_the_pipes() -> void:
	var c := Vector3(0, 0, 1800)
	var pc := _player(c + Vector3(0, 0, 30))
	var tanks := _tanks(c)
	var e := _nine(c, pc, tanks)
	check(Tuning.PN_HP_MULT >= 10.0, "HP x10 (x5 until step 374)")
	var before := _root().get_children().filter(func(n): return n is FloorHazard).size()
	e.receive({"damage": e.max_hp * 0.55})
	check(e.phase2, "half health is phase 2")
	var after := _root().get_children().filter(func(n): return n is FloorHazard).size()
	eq(after - before, 3, "three mouths hold a Shock puddle")
	eq(e._move_index, 0, "the phase 2 rotation starts over")
	_free([pc, e] + tanks)


func test_pipe_burst_warns_three_mouths_then_blasts_and_leaves_puddles() -> void:
	var c := Vector3(0, 0, 1900)
	var tanks := _tanks(c)
	var pc := _player(c + Vector3(-5.5, 0, 0))   # on the west mouth
	var e := _nine(c + Vector3(7.0, 0, 0), pc, tanks)
	var hp0 := pc.hp
	e._move_index = 2
	e._start_special()
	eq(_telegraphs().size(), 3, "three red circles before the blasts")
	eq(e.bursts, 1)
	_run(e, func(): return e._state == Enemy.State.RECOVER)
	check(pc.hp < hp0, "standing in a circle hurts")
	var puddles := _root().get_children().filter(func(n): return n is FloorHazard and n.charged)
	eq(puddles.size(), 3, "each blast leaves a Shock puddle")
	_free([pc, e] + tanks)


func test_hub_slam_hops_to_the_hub_warns_then_slams() -> void:
	var c := Vector3(0, 0, 2000)
	var tanks := _tanks(c)
	var pc := _player(c + Vector3(0, 0, 30))
	var e := _nine(c + Vector3(7.0, 0, 0), pc, tanks)
	e.center = c
	e._move_index = 4
	e._start_special()
	_run(e, func(): return e.slams == 1 and not _telegraphs().is_empty(), 100)
	eq(e.slams, 1, "it hopped to the hub and started the slam")
	_run(e, func(): return e._state == Enemy.State.RECOVER, 100)
	var puddles := _root().get_children().filter(func(n): return n is FloorHazard and n.charged)
	eq(puddles.size(), 3, "three spoke puddles")
	_free([pc, e] + tanks)
