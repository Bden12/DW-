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
	check(e.reactor.active, "back on once the beam is down")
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
	var item := EvolutionRequirement.make(EvolutionRequirement.Kind.ITEM, 0, Tuning.ZERO_CORE)
	var kills := EvolutionRequirement.make(EvolutionRequirement.Kind.KILLS, 1, &"specimen_zero")
	var clear := EvolutionRequirement.make(EvolutionRequirement.Kind.DUNGEON_MODE, 0, AetherworksField.CRUCIBLE_ID)
	var stats := StatBlock.new()
	check(not EvolutionService.is_met(item, p, stats) and not EvolutionService.is_met(kills, p, stats), "not before")
	p.inventory.add_material(Tuning.ZERO_CORE)
	p.add_kill(&"specimen_zero")
	p.dungeon_records[AetherworksField.CRUCIBLE_ID] = {"best_time": 900.0, "best_mode": 0}
	check(EvolutionService.is_met(item, p, stats), "a Zero Core in the bag counts")
	check(EvolutionService.is_met(kills, p, stats), "the kill counts")
	check(EvolutionService.is_met(clear, p, stats), "the Crucible's clear counts")
	check(Goals.is_done(p, Goals.find(&"zero")), "the kill goal is done")
	check(Goals.is_done(p, Goals.find(&"crucible_fast")), "a 15:00 clear beats 17:00")
