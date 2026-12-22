extends TestCase
## Step 249 (PLAN-region3 R3-15b): the Custodian, the Crucible's second mini-boss. A plated security mech: its
## Lockdown (a red circle, then four posts that close in; a post breaks in two blows), the low sweep (jump it),
## the vent it takes when a Lockdown ends (the opening), the break gauge (Shock short-circuits fill it) and
## phase 2.

func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _custodian(at: Vector3, target: Combatant) -> Custodian:
	var e := Custodian.new()
	e.setup("Custodian", 20, Enums.Variant.NORMAL, 13)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e.arena = Vector3(at.x, 0, at.z)
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.free()
	for t in _telegraphs():
		t.free()
	for r in _root().get_children().filter(func(n): return n is LockdownRing):
		r.free()


func _run(e: Enemy, done: Callable, steps: int = 200, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _telegraphs():
			t._process(dt)


func test_data_profile_moves_and_model() -> void:
	check(SliceContent.BOSSES.has("Custodian"), "it is a boss-table kind")
	eq(SliceContent.BOSSES["Custodian"].boss, "mini_boss")
	check(own(SliceContent.make_enemy("Custodian")) is Custodian, "it gets its own brain")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Custodian")), "it has a rig")
	check(ModelLibrary.art_path(ModelLibrary.id_for("Custodian")) != "", "it has its Blender model")
	eq(EnemyProfiles.family("Custodian"), &"robot")
	eq(EnemyProfiles.of("Custodian").special, "boss")
	for a in ["cu_ready", "cu_bash", "cu_plant", "cu_vent", "cu_topple"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["cu_ready", "cu_plant", "cu_vent"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	check(EnemyMoves.CONTACT.has("cu_bash"), "the bash lands on its contact frame")
	eq(EnemyMoves.basic("Custodian", "strike", ""), "cu_bash")
	eq(Custodian.MOVES[0], "lockdown")   # the move that makes the opening comes first
	check(&"custodian" in BossUniques.MINI, "its unique rolls at the mini-boss rate")
	eq(BossUniques.boss_for_kind("Custodian"), &"custodian")


func test_lockdown_warns_then_closes_in_and_the_vent_follows() -> void:
	var c := Vector3(0, 0, 1400)
	var pc := _player(c + Vector3(-14, 0, 0))   # outside the square: nothing reaches it
	var e := _custodian(c, pc)
	e._cu_lockdown()
	check(not _telegraphs().is_empty(), "a red circle warns first")
	check(not is_instance_valid(e.ring), "no post until the tell is over")
	_run(e, func(): return is_instance_valid(e.ring), 60)
	check(is_instance_valid(e.ring), "four laser posts rise")
	eq(e.ring.posts.size(), 4)
	var r0 := e.ring.radius
	for i in 40:
		e._physics_process(0.05)
	check(e.ring.radius < r0, "the square closes in")
	# Break one post: its two beams go dark.
	var post := e.ring.posts[0]
	post.strike()
	post.strike()
	check(e.ring.live_posts() == 3, "a post breaks")
	# The ring ends: the vent follows at once, and it is the opening.
	e.ring.end()
	check(e._vent_due, "a finished Lockdown owes a vent")
	e.cu = Custodian.Cu.NONE
	e._state = Enemy.State.MOVE
	e._physics_process(0.05)
	eq(e.cu, Custodian.Cu.VENT)
	check(e.is_open(), "venting is open: plates and shield down")
	check(not e.claw_guards(c + Vector3(0, 0, -5)), "the shield is down")
	eq(e.vents, 1)
	_run(e, func(): return e.cu != Custodian.Cu.VENT, 80)
	eq(e.cu, Custodian.Cu.NONE, "the vent ends")
	_free([e, pc])


func test_vent_takes_more_damage_and_fills_the_gauge_faster() -> void:
	var pc := _player(Vector3(0, 0, 1500))
	var e := _custodian(Vector3(3, 0, 1500), pc)
	e.hold = true
	var closed := e.modify_incoming(100.0, {})
	e.cu = Custodian.Cu.VENT
	var open := e.modify_incoming(100.0, {})
	check(open > closed * 1.4, "x1.5 while venting (%.1f vs %.1f)" % [open, closed])
	var dot := e.modify_incoming(100.0, {"dot": true})
	check(dot <= open / 1.4, "a DoT is not multiplied")
	var share := {}
	for state in [Custodian.Cu.NONE, Custodian.Cu.VENT]:
		e.cu = state
		e.break_gauge = 0.0
		var before := e.hp
		e.receive({"damage": int(e.max_hp * 0.02), "crit": false, "blocked": false, "dot": false})
		share[state] = e.break_gauge / maxf(before - e.hp, 0.001)
	check(is_equal_approx(share[Custodian.Cu.NONE], 1.0), "the gauge fills with the damage taken")
	check(is_equal_approx(share[Custodian.Cu.VENT], Tuning.CU_OPEN_GAUGE), "x2 while venting")
	_free([e, pc])


func test_sweep_is_low_and_a_jump_clears_it() -> void:
	var pc := _player(Vector3(0, 0, 1600))
	var e := _custodian(Vector3(6, 0, 1600), pc)
	e.hold = true
	var dir := Vector3(-1, 0, 0)
	check(e.beam_hits(Vector3(0, 0.0, 1600), dir), "on the ground in the beam: hit")
	check(not e.beam_hits(Vector3(0, LaserHazard.LOW_H + 0.1, 1600), dir), "a jump clears it")
	check(not e.beam_hits(Vector3(14, 0.0, 1600), dir), "behind it is safe")
	check(not e.beam_hits(Vector3(0, 0.0, 1603), dir), "off the beam is safe")
	check(not e.beam_hits(Vector3(6 - Custodian.SWEEP_REACH - 1.0, 0.0, 1600), dir), "past its reach is safe")
	# The special: a red circle first, then the beam turns once and hurts a grounded player at most once.
	e.hold = false
	e._cu_sweep()
	check(not _telegraphs().is_empty(), "a red circle warns first")
	_run(e, func(): return e.sweeps >= 1 and e.cu == Custodian.Cu.NONE, 160)
	eq(e.sweeps, 1)
	check(e.sweep_hits <= 1, "at most one hit per sweep")
	_free([e, pc])


func test_short_circuit_fills_the_break_gauge_and_a_full_gauge_topples() -> void:
	var pc := _player(Vector3(0, 0, 1700))
	var e := _custodian(Vector3(3, 0, 1700), pc)
	e.hold = true
	check(RobotRules.short_circuit(e), "Shock short-circuits a robot boss")
	eq(e.circuits, 1)
	check(e.break_gauge > 0.0, "into the break gauge, not a stun")
	e._cu_gauge(e.break_max)
	eq(e.cu, Custodian.Cu.TOPPLED)
	eq(e.topples, 1)
	check(e.is_open(), "toppled is open")
	var gm := e.break_max
	check(gm > e.max_hp * Custodian.BREAK_SHARE, "the gauge grows after a topple")
	_free([e, pc])


func test_phase_two_at_half_health() -> void:
	var pc := _player(Vector3(0, 0, 1800))
	var e := _custodian(Vector3(3, 0, 1800), pc)
	e.hold = true
	check(not e.phase2, "phase 1 first")
	e.hp = e.max_hp * 0.55
	e.receive({"damage": int(e.max_hp * 0.2), "crit": false, "blocked": false, "dot": false})
	check(e.phase2, "below half health: phase 2")
	_free([e, pc])


func test_half_health_gate_makes_it_immune_until_the_elites_die() -> void:
	var pc := _player(Vector3(0, 0, 1800))
	var e := _custodian(Vector3(3, 0, 1800), pc)
	e.hold = true
	e.hp = e.max_hp * 0.55
	e.receive({"damage": int(e.max_hp * 0.2), "crit": false, "blocked": false, "dot": false})
	check(e.gated(), "at half health the gate is up")
	check(e.gate_text() == "Destroy the elites: %d/%d" % [Tuning.CUSTODIAN_GATE[0], Tuning.CUSTODIAN_GATE[0]],
		"the bar line reads %s" % e.gate_text())
	check(Tuning.CUSTODIAN_GATE.size() == Enums.Mode.size(), "one gate size per mode")
	var hp := e.hp
	e.receive({"damage": 500, "crit": false, "blocked": false, "dot": false})
	check(e.hp == hp, "immune while gated")
	var opened := [0]
	e.gate_open.connect(func(): opened[0] += 1)
	e.gate_adds._owed = 0
	for a in e.gate_adds.adds:
		a.free()
	e.gate_adds.adds.clear()
	var t := e.gate_adds
	t.adds.append(null)   # a tracker with one add that has since died
	t._physics_process(0.05)
	check(opened[0] == 1 and not e.gated(), "the shield drops when the elites are gone")
	check(e._vent_due, "it vents at once")
	e.receive({"damage": 100, "crit": false, "blocked": false, "dot": false})
	check(e.hp < hp, "it takes damage again")
	_free([e, pc])


func test_stomp_and_rain_are_telegraphed_blows() -> void:
	var pc := _player(Vector3(0, 0, 1800))
	var e := _custodian(Vector3(8, 0, 1800), pc)
	e._cu_stomp()
	check(_telegraphs().size() == 3, "stomp: three red circles")
	_free([e])
	e = _custodian(Vector3(8, 0, 1800), pc)
	e._cu_rain()
	check(_telegraphs().size() == Tuning.CU_RAIN_COUNT, "rain: %d circles" % _telegraphs().size())
	_free([e, pc])
