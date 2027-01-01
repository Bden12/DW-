extends TestCase
## Step 258 (PLAN-region3 row R3-17): Specimen Zero finished (GDD 18). Meltdown (phase 3: feral, Burn on its blows,
## the reactor lasers resting while its own beam is up, belts toward the coolant, the vent still opens), the repair
## drones (puppets that tether and reseal, pay nothing, leave with the array), and the rewards around it: the Zero
## Core, goals, records, uniques and the evolution requirements that read them.

func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	pc.max_hp = 1.0e7
	pc.hp = pc.max_hp
	return pc


func _boss(target: Combatant) -> SpecimenZero:
	var e := SpecimenZero.new()
	e.setup("Specimen Zero", 40, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.global_position = SpecimenZero.START
	e.target = target
	e._physics_process(0.0)
	e._retarget = 100.0
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			if n is SpecimenZero:
				n.clear_arena()
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is FloorHazard or n is JumpPlatform or n is PrismRelay or n is LaserHazard \
				or n is Enemy or n is MeshInstance3D or n is RobotWreck:
			n.free()


func _run(e: Enemy, done: Callable, steps: int = 400, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _root().get_children():
			if t is AttackTelegraph:
				t._process(dt)


## Brings it to phase 3 the way a fight does: the Breach first, then Meltdown.
func _to_meltdown(e: SpecimenZero) -> void:
	e.hp = e.max_hp * 0.25
	e._idle(1.0)
	e._physics_process(0.05)
	e._physics_process(0.05)
	e.hold = false


func test_meltdown_tears_free_and_brings_every_hazard() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	eq(SpecimenZero.MAX_PHASE, 3)
	_to_meltdown(e)
	eq(e.phase, 3)
	check(e.feral, "feral")
	check(e.coolant.size() >= 12, "the Breach's coolant stays")
	check(e.reactor != null and e.reactor.kind == LaserHazard.Kind.SCAN, "the reactor lasers cross the floor")
	eq(e.belts.size(), 4)
	for b in e.belts:
		var to_channel := -signf(b.global_position.x - e.center.x)
		check(signf(b.conveyor_dir().x) == to_channel, "a belt drags toward the north-south coolant channel")
	# Faster, never a shorter warning: the dash quickens, the tells and the D12 stat row stay.
	check(e.dash_time() < SpecimenZero.LUNGE_TIME, "a feral dash")
	check(Tuning.SZ_COIL_TELL >= 0.7 and Tuning.SZ_FLARE_TELL >= 0.7, "tells at or above the warning floor")
	check(e.gap() < SpecimenZero.ATTACK_GAP[2], "shorter gaps than the Breach")
	_free([pc, e])


func test_meltdown_still_vents_and_the_reactor_rests_under_its_beam() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 1.0, -6))   # airborne: the low turn never hits
	var e := _boss(pc)
	_to_meltdown(e)
	_run(e, func(): return e.stage == SpecimenZero.Stage.IDLE, 200)
	check(e.reactor.active, "the reactor lasers run between moves")
	e._flare()
	e._physics_process(0.05)
	check(not e.reactor.active, "they rest while its own beam is up")
	_run(e, func(): return e.stage not in [SpecimenZero.Stage.FLARE, SpecimenZero.Stage.SWEEP], 600)
	check(e.stage in [SpecimenZero.Stage.VENT, SpecimenZero.Stage.LONG_VENT], "the vent still opens in Meltdown")
	if e.stage == SpecimenZero.Stage.VENT:
		near(e._stage_t, Tuning.SZ_VENT[3], 0.1)
	e._physics_process(0.05)
	check(e.line.active and not e.reactor.active, "the containment line has the vent, the scan waits")
	_run(e, func(): return e.stage == SpecimenZero.Stage.IDLE, 200)
	e._physics_process(0.05)
	check(e.reactor.active and not e.line.active, "the scan is back between its moves")
	_free([pc, e])


func test_feral_blows_burn() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -9))
	pc.max_hp = 1.0e5
	pc.hp = pc.max_hp
	var e := _boss(pc)
	_to_meltdown(e)
	e._enter(SpecimenZero.Stage.IDLE, 0.0)
	e._coil()
	_run(e, func(): return e.stage not in [SpecimenZero.Stage.COIL, SpecimenZero.Stage.LUNGE])
	check(pc.hp < pc.max_hp, "the lunge landed")
	check(e.burns >= 1, "a feral blow sets you burning")
	_free([pc, e])


func test_repair_drones_tether_and_reseal_once_a_pair() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -9))
	var e := _boss(pc)
	e.hp = e.max_hp * 0.79
	e._physics_process(0.05)
	eq(e.drone_calls, 1)
	eq(e.drones_alive(), Tuning.SZ_DRONE_COUNT)
	for d in e.drones:
		var dr: Enemy = d.e
		eq(dr.kind, "Repair Drone")
		eq(dr.reward_mult, 0.0)
		check(not dr.is_physics_processing(), "a puppet: its own brain (a Mender's heal) stays off")
	e.hold = true   # the boss stands; drones still tick through _tick_drones
	e.break_gauge = 100.0
	for i in int((Tuning.SZ_DRONE_FLY + Tuning.SZ_DRONE_TETHER) / 0.05) + 4:
		e._tick_drones(0.05)
	eq(e.reseals, 1)
	near(e.break_gauge, 100.0 * Tuning.SZ_DRONE_DRAIN, 0.01)
	eq(e.drones_alive(), 0)
	_free([pc, e])


func test_killed_drones_reseal_nothing_and_the_array_sends_them_off() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -9))
	var e := _boss(pc)
	e.hp = e.max_hp * 0.79
	e._physics_process(0.05)
	for d in e.drones:
		var dr: Enemy = d.e
		dr.receive({"damage": dr.max_hp * 10.0, "crit": false, "blocked": false}, pc)
	e.break_gauge = 100.0
	for i in 140:
		e._tick_drones(0.05)
	eq(e.reseals, 0)
	near(e.break_gauge, 100.0, 0.01)
	e.hp = e.max_hp * 0.59
	e._count_drones()
	eq(e.drone_calls, 2)
	e._break_array()
	e._tick_drones(0.05)
	eq(e.drones_alive(), 0)
	e.hp = e.max_hp * 0.3
	e._count_drones()
	eq(e.drone_calls, 2, "no drones once the array is gone")
	_free([pc, e])


func test_goals_records_uniques_and_evolution_requirements() -> void:
	for id in [&"zero", &"zero_array", &"crucible_clear", &"crucible_hard", &"crucible_fast"]:
		check(not Goals.find(id).is_empty(), "goal %s" % id)
	check(Records.TIMES.has(AetherworksField.CRUCIBLE_ID), "the Crucible has rank times")
	eq(Records.rank(AetherworksField.CRUCIBLE_ID, 700.0, 0), "S")
	eq(BossUniques.boss_for_kind("Specimen Zero"), &"specimen_zero")
	var p := PlayerProgress.new()
	var item := EvolutionRequirement.make(EvolutionRequirement.Kind.ITEM, 0, Tuning.PRIME_MATERIAL)
	var kills := EvolutionRequirement.make(EvolutionRequirement.Kind.KILLS, 1, &"specimen_zero")
	var clear := EvolutionRequirement.make(EvolutionRequirement.Kind.DUNGEON_MODE, 0, AetherworksField.CRUCIBLE_ID)
	var stats := StatBlock.new()
	check(not EvolutionService.is_met(item, p, stats) and not EvolutionService.is_met(kills, p, stats), "not before")
	p.inventory.add_material(Tuning.PRIME_MATERIAL)
	p.add_kill(&"specimen_zero")
	p.dungeon_records[AetherworksField.CRUCIBLE_ID] = {"best_time": 900.0, "best_mode": 0}
	check(EvolutionService.is_met(item, p, stats), "a Prime Heart in the bag counts")
	check(EvolutionService.is_met(kills, p, stats), "the kill counts")
	check(EvolutionService.is_met(clear, p, stats), "the Crucible's clear counts")
	check(Goals.is_done(p, Goals.find(&"zero")), "the kill goal is done")
	check(Goals.is_done(p, Goals.find(&"crucible_fast")), "a 15:00 clear beats 17:00")


# --- Playtest 3 E5 (Step 292): the elite gates, the heal, the stun and the laser patterns -------------------

func _hit(e: SpecimenZero, pc: Node, frac: float) -> void:
	e.receive({"damage": e.max_hp * frac, "crit": false, "blocked": false, "dot": false}, pc)


## Every Elite of the gate is dead (the tracker reports it: the shield drops).
func _kill_gate(e: SpecimenZero) -> void:
	e.gate_adds._owed = 0
	for a in e.gate_adds.adds:
		if is_instance_valid(a):
			a.free()
	e.gate_adds.adds.clear()
	e.gate_adds.adds.append(null)
	e.gate_adds._physics_process(0.05)


func test_tankier_and_tables_per_mode() -> void:
	check(Tuning.SZ_HP_MULT >= 2.5 and Tuning.SZ_DEF_MULT > 1.0, "x2.5 HP and more defense")
	eq(Tuning.SZ_GATE1.size(), Enums.Mode.size())
	eq(Tuning.SZ_GATE2.size(), Enums.Mode.size())
	eq(Tuning.SZ_GATE1[0], 3)
	eq(Tuning.SZ_GATE2[0], 6)
	for m in Enums.Mode.size():
		check(Tuning.SZ_GATE2[m] > Tuning.SZ_GATE1[m], "gate 2 calls more than gate 1")
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	near(e.break_max, e.max_hp / Tuning.SZ_HP_MULT * SpecimenZero.BREAK_SHARE, 0.5)   # the gauge keeps the old HP's share
	_free([pc, e])


func test_gate_one_shields_heals_to_ninety_and_ends_with_the_elites() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	e.hold = true
	e.hp = e.max_hp * 0.8
	_hit(e, pc, 0.06)
	check(e.gated() and e.gates_done == 1, "the gate is up at 75%")
	eq(e.gate_text(), "Destroy the elites: %d/%d" % [Tuning.SZ_GATE1[0], Tuning.SZ_GATE1[0]])
	var hp := e.hp
	_hit(e, pc, 0.2)
	check(e.hp == hp, "immune")
	e._physics_process(10.0)
	near(e.hp / e.max_hp, 0.75 + 0.1, 0.01, "10 s heal 1% max HP/s")
	e._physics_process(30.0)
	near(e.hp / e.max_hp, Tuning.SZ_HEAL_CAP, 0.001, "capped at 90%")
	_kill_gate(e)
	check(not e.gated(), "the shell is down")
	var healed := e.hp
	e._physics_process(5.0)
	check(e.hp == healed, "no heal once they are dead")
	_hit(e, pc, 0.3)
	check(e.hp < healed and e.gates_done == 1, "hurt again; healing past 75% never re-gates")
	_hit(e, pc, 0.1)
	check(not e.gated() and e.gates_done == 1, "dropping through 75% again is no new gate")
	_free([pc, e])


func test_gate_two_stuns_with_six_elites_and_lasers_then_opens_five_seconds() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	e.hold = true
	e.gates_done = 1   # gate 1 came and went
	e.hp = e.max_hp * 0.31   # one blow across Meltdown's line and gate 2's
	_hit(e, pc, 0.1)
	eq(e.phase, 3, "Meltdown's floor stands first")
	check(e.reactor != null and e.feral, "reactor and feral are in")
	eq(e.gates_done, 2)
	check(e.gated(), "shielded")
	eq(e.stage, SpecimenZero.Stage.STUNNED)
	eq(e.gate_text(), "Destroy the elites: %d/%d" % [Tuning.SZ_GATE2[0], Tuning.SZ_GATE2[0]])
	eq(e.patterns.size(), 3)
	var kinds := e.patterns.map(func(h): return h.kind)
	check(LaserHazard.Kind.CROSS in kinds and LaserHazard.Kind.PAIR in kinds and LaserHazard.Kind.BOX in kinds,
		"cross, rotating pair and closing box")
	e._physics_process(0.05)
	check(e.patterns[0].active and not e.reactor.active, "the patterns run; the Meltdown scan rests")
	check(e.patterns[0].speed_mult > 1.0 and e.patterns[0].rest_mult < 1.0, "faster, shorter gaps")
	check(e.patterns[0].sweep_rest() >= LaserHazard.SWEEP_WARN or e.mode >= Enums.Mode.HARD, "the warning stays whole")
	var hp := e.hp
	e._enter(SpecimenZero.Stage.STUNNED, 999.0)
	e._physics_process(20.0)
	eq(e.stage, SpecimenZero.Stage.STUNNED, "no attack of its own while stunned")
	check(e.hp == hp, "and no heal")
	_hit(e, pc, 0.2)
	check(e.hp == hp, "immune")
	_kill_gate(e)
	eq(e.stage, SpecimenZero.Stage.DAZED)
	check(e.is_open(), "open")
	near(e._stage_t, Tuning.SZ_STUN_OPEN, 0.01)
	check(e.patterns[0].speed_mult <= 1.0 and e.patterns[0].rest_mult > 0.5, "the patterns slow once it falls")
	var before := e.hp
	_hit(e, pc, 0.01)
	check(before - e.hp > e.max_hp * 0.01 * 1.4, "x1.5 while dazed")
	e.hold = false
	e._physics_process(Tuning.SZ_STUN_OPEN + 0.1)
	eq(e.stage, SpecimenZero.Stage.RECOVER)
	e._physics_process(0.6)
	eq(e.stage, SpecimenZero.Stage.IDLE)
	check(e.patterns[0].active or e.patterns[1].active or e.patterns[2].active, "patterns still running")
	_free([pc, e])


func test_patterns_one_at_a_time_and_rest_under_its_beam() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	e.hold = true
	e.gates_done = 1
	e.hp = e.max_hp * 0.26
	_hit(e, pc, 0.02)
	e._physics_process(0.05)
	var live := e.patterns.filter(func(h): return h.active)
	eq(live.size(), 1, "one pattern at a time")
	var first: LaserHazard = live[0]
	first._t = first.sweep_period() + 0.01
	e._physics_process(0.05)
	var next := e.patterns.filter(func(h): return h.active)
	check(next.size() == 1 and next[0] != first, "after one pass the next pattern's rails light")
	e._enter(SpecimenZero.Stage.SWEEP, 1.0)
	e._physics_process(0.05)
	check(e.patterns.filter(func(h): return h.active).is_empty(), "all rest while its own beam is up")
	_free([pc, e])


func test_box_and_pair_beams() -> void:
	var box := LaserHazard.security(LaserHazard.Kind.BOX, Vector3.ZERO, Vector2(20, 20), Enums.Mode.NORMAL)
	var b0: Array = box._sweep_beams(0.0)
	var b1: Array = box._sweep_beams(1.0)
	eq(b0.size(), 4)
	near((b0[0]["b"] as Vector2).x, 10.0, 0.01)
	near((b1[0]["b"] as Vector2).x, LaserHazard.BOX_INNER, 0.01)
	var pair := LaserHazard.security(LaserHazard.Kind.PAIR, Vector3.ZERO, Vector2(20, 20), Enums.Mode.NORMAL)
	eq(pair._sweep_beams(0.3).size(), 2)
	pair.speed_mult = 2.0
	var slow := LaserHazard.security(LaserHazard.Kind.PAIR, Vector3.ZERO, Vector2(20, 20), Enums.Mode.NORMAL)
	check(pair.travel_time() < slow.travel_time(), "speed_mult shortens a pass")
	pair.rest_mult = 0.5
	check(pair.sweep_rest() < slow.sweep_rest(), "rest_mult shortens the quiet gap")
	box.free()
	pair.free()
	slow.free()


## Step 388: a drone freed outside the fight (its corpse went) used to stop the drones' tick with an error every frame.
func test_a_freed_drone_is_dropped() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	e._call_drones()
	var n := e.drones.size()
	check(n > 0, "drones are called")
	e.drones[0].e.free()
	e._tick_drones(0.1)
	eq(e.drones.size(), n - 1, "the freed one is let go")
	e.drones[0].e.free()
	e._free_drones()
	eq(e.drones.size(), 0, "and clearing the rest is clean")
	_free([pc, e])


func test_clear_arena_frees_the_gate_and_the_patterns() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	e.hold = true
	e.gates_done = 1
	e.hp = e.max_hp * 0.26
	_hit(e, pc, 0.02)
	var t := e.gate_adds
	e.clear_arena()
	check(e.patterns.is_empty() and e.gate_adds == null, "retry starts clean")
	check(t == null or t.is_queued_for_deletion() or not is_instance_valid(t), "the tracker goes")
	_free([pc, e])
