extends TestCase
## Step 156 (PLAN-region2 row 137): the Gloam Matriarch, Blightroot Hollow's boss (GDD 18). Her loop
## (croak → leap → flop → sunk), the tongue (lash or lodged), the break gauge, the venom sac and
## phases 1-2 (Lily, Bloom). Step 157 (row 138): the Rot Tide (tide, valves, root lines, double leap),
## the brood.

func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _boss(at: Vector3, target: Combatant) -> GloamMatriarch:
	var e := GloamMatriarch.new()
	e.setup("Gloam Matriarch", 30, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.global_position = at
	e.target = target
	e._physics_process(0.0)   # anchor: the arena's centre is where she starts
	e._retarget = 100.0
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			ModelLibrary.discard(n)
	for n in _root().get_children():
		if n is AttackTelegraph or n is FloorHazard:
			n.free()


func _run(e: Enemy, done: Callable, steps: int = 200, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _telegraphs():
			t._process(dt)


func test_data_profile_moves_and_rig() -> void:
	check(SliceContent.BOSSES.has("Gloam Matriarch"), "she is a boss-table kind")
	eq(SliceContent.BOSSES["Gloam Matriarch"].boss, "boss")
	check(own(SliceContent.make_enemy("Gloam Matriarch")) is GloamMatriarch, "she gets her own brain")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Gloam Matriarch")), "she has a rig")
	check(EnemyProfiles.lookup("Gloam Matriarch") != null, "her profile resolves (she drives herself)")
	for a in ["gm_ready", "gm_swell", "gm_leap", "gm_flop", "gm_sunk", "gm_rise", "gm_aim", "gm_lash", "gm_lodged", "gm_rain", "gm_topple", "gm_roar"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["gm_swell", "gm_aim", "gm_lodged", "gm_rain", "gm_sunk"]:
		check(a in EnemyMoves.HOLDS, "%s is a held tell" % a)
	check(EnemyMoves.CONTACT.has("gm_flop") and EnemyMoves.CONTACT.has("gm_lash"), "the flop and the lash have contact frames")
	var e := SliceContent.make_enemy("Gloam Matriarch") as GloamMatriarch
	e.setup("Gloam Matriarch", 30, Enums.Variant.NORMAL, 1)
	check(e.model == null or not e.model.find_children("*sac*", "", true, false).is_empty(), "the sac is a named part")
	near(e.sac_max, e.max_hp * Tuning.MATRIARCH_SAC_SHARE, 0.5)
	near(e.break_max, e.max_hp * GloamMatriarch.BREAK_SHARE, 0.5)
	e.free()


func test_leap_flop_and_sunk_opening() -> void:
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(Vector3.ZERO, pc)
	e._croak()
	eq(e.stage, GloamMatriarch.Stage.CROAK)
	check(_telegraphs().size() == 1, "a red shadow fills where you stand")
	near(e.land_point.distance_to(Vector3(0, 0, 8)), 0.0, 0.5)
	var hp0 := pc.hp
	_run(e, func(): return e.stage == GloamMatriarch.Stage.LEAP)
	eq(e.stage, GloamMatriarch.Stage.LEAP)
	check(e.hit_radius() < 0.0, "out of reach in the air")
	check(not e.is_in_group("enemies"), "and out of the enemies group")
	_run(e, func(): return e.stage != GloamMatriarch.Stage.LEAP, 40, 0.05)
	eq(e.stage, GloamMatriarch.Stage.SUNK)
	eq(e.sinks, 1)
	check(e.is_in_group("enemies") and e.hit_radius() > 0.0, "back in reach once down")
	check(pc.hp < hp0, "standing in the shadow, the flop hits")
	check(e.global_position.distance_to(Vector3(0, 0, 8)) < 0.6, "she landed on the shadow (an arc, not a jump cut)")
	check(e.is_open(), "sunk is the opening")
	near(e.modify_incoming(100.0, {}), e.modify_incoming(100.0, {}) , 0.01)
	var open_dmg := e.modify_incoming(100.0, {})
	e.stage = GloamMatriarch.Stage.IDLE
	var shut_dmg := e.modify_incoming(100.0, {})
	near(open_dmg / shut_dmg, GloamMatriarch.OPEN_MULT, 0.01)
	_free([e, pc])


func test_leap_lands_off_the_pillars_and_inside() -> void:
	var pc := _player(Vector3(8, 0, 8))   # on a pillar
	var e := _boss(Vector3.ZERO, pc)
	var land := e.leap_target(Vector3(8, 0, 8))
	for p in GloamMatriarch.pillar_points(e.center):
		check(land.distance_to(p) >= GloamMatriarch.PILLAR_SIZE.x * 0.75, "the landing keeps off pillar %s" % p)
	var far := e.leap_target(Vector3(40, 0, 0))
	check(far.x <= GloamMatriarch.ARENA_HALF - GloamMatriarch.WALL_MARGIN + 0.01, "and inside the arena")
	_free([e, pc])


func test_gauge_doubles_while_sunk_and_topple_grows() -> void:
	var pc := _player(Vector3(0, 0, 3))
	var e := _boss(Vector3.ZERO, pc)
	e.stage = GloamMatriarch.Stage.IDLE
	var r := {"damage": 100.0, "crit": false}
	e.receive(r.duplicate(), pc)
	var idle_gain := e.break_gauge
	e.break_gauge = 0.0
	e.stage = GloamMatriarch.Stage.SUNK
	e.receive(r.duplicate(), pc)
	check(e.break_gauge > idle_gain * 2.5, "sunk: x1.5 damage and the gauge x2 (%f vs %f)" % [e.break_gauge, idle_gain])
	check(e.open_hits >= 1, "hits while sunk are counted")
	var first := e.break_max
	e.break_gauge = e.break_max - 1.0
	e.receive(r.duplicate(), pc)
	eq(e.stage, GloamMatriarch.Stage.TOPPLED)
	eq(e.topples, 1)
	near(e.break_max, first * GloamMatriarch.BREAK_GROWTH, 0.5)
	_free([e, pc])


func test_sac_from_behind_or_open_and_its_burst() -> void:
	var front := _player(Vector3(0, 0, -3))
	var e := _boss(Vector3.ZERO, front)
	e.rotation.y = 0.0   # facing -Z: the front player is ahead
	var behind := _player(Vector3(0, 0, 3))
	check(not e.sac_exposed(front), "not from the front while she is up")
	check(e.sac_exposed(behind), "from behind it is in reach")
	e.stage = GloamMatriarch.Stage.SUNK
	check(e.sac_exposed(front), "from anywhere while she is sunk")
	e.stage = GloamMatriarch.Stage.IDLE
	var sac0 := e.sac_hp
	e.receive({"damage": 100.0}, front)
	near(e.sac_hp, sac0, 0.01)
	e.receive({"damage": 100.0}, behind)
	check(e.sac_hp < sac0, "a hit from behind wounds the sac")
	var seen := {"burst": false}
	e.sac_burst.connect(func(): seen.burst = true)
	e.sac_hp = 1.0
	e.receive({"damage": 100.0}, behind)
	check(e.sac_broken and seen.burst, "it bursts")
	# Broken: no poison rain in the Bloom.
	e.phase = 2
	e._move_index = 1   # "rain" in the Bloom's rotation
	e.target = front
	e._next_move()
	check(e.stage != GloamMatriarch.Stage.RAIN, "no rain once the sac has burst")
	eq(e.rains, 0)
	_free([e, front, behind])


func test_tongue_lash_and_lodged() -> void:
	var pc := _player(Vector3(0, 0, -10))
	var e := _boss(Vector3.ZERO, pc)
	e._aim_tongue()
	eq(e.stage, GloamMatriarch.Stage.AIM)
	check(_telegraphs().size() == 1, "a red lane fills first")
	_run(e, func(): return e.stage != GloamMatriarch.Stage.AIM)
	eq(e.stage, GloamMatriarch.Stage.LASH)
	eq(e.lashes, 1)
	_free([e, pc])
	var pc2 := _player(Vector3(0, 0, -10))
	var e2 := _boss(Vector3.ZERO, pc2)
	e2._aim_tongue()
	pc2.global_position = Vector3(6, 0, -10)   # stepped out of the lane
	_run(e2, func(): return e2.stage != GloamMatriarch.Stage.AIM)
	eq(e2.stage, GloamMatriarch.Stage.LODGED)
	eq(e2.lodges, 1)
	check(e2.is_open(), "a lodged tongue is a short opening")
	_free([e2, pc2])


func test_phase_two_bloom() -> void:
	var pc := _player(Vector3(0, 0, -6))
	var e := _boss(Vector3.ZERO, pc)
	var seen := {"phase": 0}
	e.phase_changed.connect(func(p): seen.phase = p)
	e.hp = e.max_hp * 0.6
	e._attack_timer = 50.0
	e._physics_process(0.05)
	eq(e.phase, 2)
	eq(seen.phase, 2)
	eq(e.stage, GloamMatriarch.Stage.ROAR)
	e._move_index = 1   # skip the Bloom's opening flood (it pauses the spores; its own test)
	eq(e.phase_name(), "Bloom")
	# Spore blooms come in waves on the islands, warned by red circles.
	_run(e, func(): return e.spore_waves >= 1, 200)
	check(e.spore_waves >= 1, "a spore wave opened")
	_free([e, pc])


func test_rain_only_in_bloom_rotation() -> void:
	check(not ("rain" in GloamMatriarch.ROTATION[1]), "no rain in the Lily")
	check("rain" in GloamMatriarch.ROTATION[2], "rain in the Bloom")
	eq(GloamMatriarch.ROTATION[1][0], "leap")   # the opening move comes first
	eq(GloamMatriarch.ROTATION[2][0], "flood")   # the Bloom opens with the flood: the roar, then the floor goes


func test_hard_shortens_gaps_not_tells() -> void:
	var n := GloamMatriarch.new()
	n.setup("Gloam Matriarch", 30, Enums.Variant.NORMAL, 1, Enums.Mode.NORMAL)
	var h := GloamMatriarch.new()
	h.setup("Gloam Matriarch", 30, Enums.Variant.NORMAL, 1, Enums.Mode.HARD)
	check(h.gap() < n.gap(), "Hard's gap is shorter (%.2f vs %.2f)" % [h.gap(), n.gap()])
	n._idle(1.0)
	h._idle(1.0)
	check(h._attack_timer < n._attack_timer, "and it is the gap she waits after a move")
	# The tells are constants: the same on every mode.
	var pc := _player(Vector3(0, 0, 6))
	_root().add_child(n)
	_root().add_child(h)
	for e in [n, h]:
		e.target = pc
		e._croak()
		near(e._stage_t, GloamMatriarch.CROAK_TELL, 0.001)
	_free([n, h, pc])


func test_poison_rain_falls_and_pools() -> void:
	var pc := _player(Vector3(0, 0, -4))
	var e := _boss(Vector3(0, 0, -10), pc)
	e.phase = 2
	var hp0 := pc.hp
	e._rain()
	eq(e.stage, GloamMatriarch.Stage.RAIN)
	eq(e.rains, 1)
	eq(_telegraphs().size(), GloamMatriarch.RAIN_DROPS)
	e.hold = true   # no next move: only the falling circles
	_run(e, func(): return _telegraphs().is_empty(), 80, 0.05)
	check(pc.hp < hp0, "the glob on your spot lands (%.0f -> %.0f)" % [hp0, pc.hp])
	var pools := _root().get_children().filter(func(n): return n is FloorHazard and n.kind == FloorHazard.Kind.TOXIC)
	check(pools.size() >= GloamMatriarch.RAIN_DROPS, "each glob leaves a pool (%d)" % pools.size())
	_free([e, pc])


func test_sac_glows_venom_green() -> void:
	var e := GloamMatriarch.new()
	e.setup("Gloam Matriarch", 30, Enums.Variant.NORMAL, 1)
	if e.model and e.model.imported == false and ModelLibrary.use_art and ModelLibrary.art_path(&"gloam_matriarch") != "":
		check(e.sac_tinted > 0, "the sac's glowing surfaces take the venom tint (%d)" % e.sac_tinted)
	e.free()


# --- Step 157 (row 138): the Rot Tide and the brood ------------------------------------------

func _free_arena(e: GloamMatriarch) -> void:
	for n in e.arena_valves + e.clutches + e.brood:
		if is_instance_valid(n):
			n.free()
	for n in _root().get_children():
		if n is EggCluster or n is Valve or (n is Enemy and n.kind == "Leechling"):
			n.free()


func test_rot_tide_rises_below_thirty() -> void:
	var pc := _player(Vector3(0, 0, -6))
	var e := _boss(Vector3.ZERO, pc)
	var seen := {"phase": 0}
	e.phase_changed.connect(func(p): seen.phase = p)
	e.hp = e.max_hp * 0.5
	e._physics_process(0.05)
	eq(e.phase, 2)
	e._enter(GloamMatriarch.Stage.IDLE, 0.0)
	e.hp = e.max_hp * 0.25
	e._physics_process(0.05)
	eq(GloamMatriarch.MAX_PHASE, 3)
	eq(e.phase, 3)
	eq(seen.phase, 3)
	eq(e.phase_name(), "Rot Tide")
	eq(e.stage, GloamMatriarch.Stage.ROAR)
	eq(e.tide.size(), 4)
	eq(e.arena_valves.size(), 4)
	# The tide swallows the outer islands; the middle, the pillars and the inner islands stay dry.
	var c := e.center
	var pts := GloamMatriarch.spore_points(c)
	for i in pts.size():
		check(e.in_tide(pts[i]) == (i % 2 == 1), "island %d: outer in the tide, inner dry" % i)
	check(not e.in_tide(c), "the middle stays dry")
	for p in GloamMatriarch.pillar_points(c):
		check(not e.in_tide(p), "the pillars stand on dry ground")
	for v in e.arena_valves:
		check(not e.in_tide(v.global_position), "each valve is reached without wading")
	_free_arena(e)
	_free([e, pc])


func test_valve_drains_only_its_side() -> void:
	var pc := _player(Vector3(0, 0, -6))
	var e := _boss(Vector3.ZERO, pc)
	e.phase = 3
	e._raise_tide()
	var north: FloorHazard = e.tide[0]
	var south: FloorHazard = e.tide[1]
	eq(north.kind, FloorHazard.Kind.TOXIC)
	var v: Valve = e.arena_valves[0]
	v.finish_turn()
	check(not north.active, "the north valve drains the north tide")
	check(south.active and e.tide[2].active and e.tide[3].active, "and only the north")
	eq(e.tide_drained, 1)
	check(not e.in_tide(north.global_position), "the drained side is safe ground (mire, no poison)")
	# A retry starts clean: clear_arena takes the tide and the valves down.
	e.clear_arena()
	eq(e.tide.size(), 0)
	eq(e.arena_valves.size(), 0)
	_free_arena(e)
	_free([e, pc])


func test_double_leap_sinks_only_after_the_second() -> void:
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(Vector3.ZERO, pc)
	e.phase = 3
	e._croak()
	pc.global_position = Vector3(12, 0, 0)   # out of the shadow: the test player is level 1
	_run(e, func(): return e.stage == GloamMatriarch.Stage.RISE, 80)
	eq(e.stage, GloamMatriarch.Stage.RISE)
	eq(e.sinks, 0)
	eq(e.double_leaps, 1)
	check(not e.is_open(), "the first flop is no opening")
	_run(e, func(): return e.stage == GloamMatriarch.Stage.CROAK, 40)
	eq(e.stage, GloamMatriarch.Stage.CROAK)   # straight into the second croak, its full tell
	near(e._stage_t, GloamMatriarch.CROAK_TELL, 0.06)
	_run(e, func(): return e.stage == GloamMatriarch.Stage.SUNK, 80)
	eq(e.stage, GloamMatriarch.Stage.SUNK)
	eq(e.sinks, 1)
	near(e._stage_t, Tuning.MATRIARCH_SUNK[3], 0.06)
	_free([e, pc])


func test_root_line_runs_toward_you() -> void:
	var pc := _player(Vector3(0, 0, 10))
	var e := _boss(Vector3.ZERO, pc)
	e.phase = 3
	check("roots" in GloamMatriarch.ROTATION[3] and not ("roots" in GloamMatriarch.ROTATION[2]), "roots: Rot Tide only")
	e._root_slam()
	eq(e.stage, GloamMatriarch.Stage.ROOTS)
	_run(e, func(): return e.root_lines >= 1, 60)
	eq(e.root_lines, 1)
	var snares := _root().get_children().filter(func(n): return n is FloorHazard and n.kind == FloorHazard.Kind.ROOTS)
	check(snares.size() >= 1, "the first snare springs on the contact frame")
	check(snares[0].global_position.z > 1.0, "toward the player")
	_run(e, func(): return e.stage == GloamMatriarch.Stage.IDLE, 60)
	eq(e.stage, GloamMatriarch.Stage.IDLE)
	_free([e, pc])


func test_brood_drops_as_she_rises_and_stops_with_the_sac() -> void:
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(Vector3.ZERO, pc)
	e.hp = e.max_hp * 0.75
	e.receive({"damage": 1.0, "crit": false}, null)
	eq(e._brood_due, 1)   # one 20% step crossed
	e._enter(GloamMatriarch.Stage.SUNK, 0.01)
	e._sunk_len = 0.01
	e._physics_process(0.05)
	eq(e.stage, GloamMatriarch.Stage.RISE)
	eq(e.clutches_dropped, 1)
	eq(e._brood_due, 0)
	var c: EggCluster = e.clutches[0]
	eq(c.phase, EggCluster.Phase.PULSING)   # the warning: smash it before it hatches
	c.advance(EggCluster.PULSE_TIME + 0.1)
	eq(c.phase, EggCluster.Phase.HATCHED)
	# Two more steps crossed; the sac bursts: nothing more is owed, the brood withers.
	e.hp = e.max_hp * 0.35
	e._count_brood()
	check(e._brood_due >= 1, "more clutches owed")
	e._burst_sac()
	eq(e._brood_due, 0)
	e._enter(GloamMatriarch.Stage.SUNK, 0.01)
	e._physics_process(0.05)
	eq(e.clutches_dropped, 1)
	eq(e.brood_alive(), 0)
	_free_arena(e)
	_free([e, pc])


func test_brood_pays_nothing() -> void:
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(Vector3.ZERO, pc)
	var add := e._hatch_one(Vector3(3, 0, 3))
	eq(add.kind, "Leechling")
	eq(add.reward_mult, 0.0)
	check(e.brood.has(add), "kept as her brood (freed with her)")
	_free_arena(e)
	_free([e, pc])


## Evolution requirements can point at her (step 157): the core in the bag, the kill, the Hollow's records.
func test_evolution_requirements_read_her_rewards() -> void:
	var p := PlayerProgress.new()
	var stats := StatBlock.new()
	var item := EvolutionRequirement.make(EvolutionRequirement.Kind.ITEM, 0, Tuning.GLOAM_CORE)
	var kill := EvolutionRequirement.make(EvolutionRequirement.Kind.KILLS, 1, &"gloam_matriarch")
	var clear := EvolutionRequirement.make(EvolutionRequirement.Kind.DUNGEON_MODE, 0, BlightrootHollow.ID)
	clear.mode = Enums.Mode.HARD
	check(not EvolutionService.is_met(item, p, stats), "no core yet")
	p.inventory.add_material(Tuning.GLOAM_CORE)
	check(EvolutionService.is_met(item, p, stats), "a Gloam Core in the bag meets an ITEM requirement")
	p.add_kill(&"gloam_matriarch")
	check(EvolutionService.is_met(kill, p, stats), "her kill counter meets a KILLS requirement")
	p.record_clear(BlightrootHollow.ID, 800.0, Enums.Mode.NORMAL)
	check(not EvolutionService.is_met(clear, p, stats), "a Normal clear is not a Hard one")
	p.record_clear(BlightrootHollow.ID, 900.0, Enums.Mode.HARD)
	check(EvolutionService.is_met(clear, p, stats), "the Hollow on Hard")
	eq(Records.rank(BlightrootHollow.ID, 590.0), "S")


# --- The Bog Flood: the floor turns harmful and the lily pads are the safe spots ---------------

func _flood_boss(pc: Combatant) -> GloamMatriarch:
	var e := _boss(Vector3.ZERO, pc)
	e.phase = 2
	e._begin_flood()
	e._flood_raise(e.flood_set(0))   # the deferred rise, run by hand (tests never reach idle)
	return e


func _flood_free(e: GloamMatriarch, pc: Node) -> void:
	e.clear_arena()
	_free([e, pc])


func test_flood_is_in_bloom_and_rot_tide_only() -> void:
	check("flood" in GloamMatriarch.ROTATION[2] and "flood" in GloamMatriarch.ROTATION[3], "Bloom and Rot Tide flood")
	check(not ("flood" in GloamMatriarch.ROTATION[1]), "the Lily phase teaches the loop first")


## Distance from point (qx, qz) to the axis-aligned square pad centred at `a` (0 inside it).
func _pad_dist(a: Vector3, qx: float, qz: float) -> float:
	var h := GloamMatriarch.FLOOD_PAD * 0.5
	return Vector2(maxf(absf(qx - a.x) - h, 0.0), maxf(absf(qz - a.z) - h, 0.0)).length()


func test_flood_pad_geometry_is_fair() -> void:
	var c := Vector3(3, 0, -2)
	var n := GloamMatriarch.FLOOD_PADS_N
	for i in n:
		var a := GloamMatriarch.flood_pad_point(c, i)
		var b := GloamMatriarch.flood_pad_point(c, (i + 1) % n)
		var gap := Vector2(maxf(absf(a.x - b.x) - GloamMatriarch.FLOOD_PAD, 0.0),
			maxf(absf(a.z - b.z) - GloamMatriarch.FLOOD_PAD, 0.0)).length()
		check(gap <= Tuning.JUMP_GAP_MAX and gap >= 1.5, "neighbouring pads need a hop but never too long (%.2f m)" % gap)
		check(GloamMatriarch.FLOOD_PAD >= Tuning.JUMP_LAND_DEPTH, "deep enough to land on")
		check(a.y <= Tuning.JUMP_RISE_MAX and a.y > GloamMatriarch.FLOOD_SAFE_ABOVE, "one jump up, and above the flood's reach")
		check(_pad_dist(a, c.x, c.z) >= GloamMatriarch.FLOP_RADIUS, "no pad sits inside her belly-flop circle")
		check(_pad_dist(a, c.x, c.z) + GloamMatriarch.FLOOD_PAD * 1.42 < GloamMatriarch.ARENA_HALF - GloamMatriarch.TIDE_DEPTH + 2.0, "pads stay on the Rot Tide's dry floor")
		for pp in GloamMatriarch.pillar_points(c):
			check(_pad_dist(a, pp.x, pp.z) > GloamMatriarch.PILLAR_SIZE.x * 0.5, "pads clear of pillars")
		for side in 4:
			var v := GloamMatriarch.valve_point(c, side)
			check(_pad_dist(a, v.x, v.z) > 0.25, "pads clear of the tide valves")


func test_flood_pattern_shift_always_has_a_neighbour() -> void:
	var e := GloamMatriarch.new()
	var n := GloamMatriarch.FLOOD_PADS_N
	for floods in [1, 2, 3]:
		e.floods = floods
		for beat in GloamMatriarch.FLOOD_BEATS - 1:
			var a: Array = e.flood_set(beat)
			var b: Array = e.flood_set(beat + 1)
			eq(a.size(), 3)
			check(a != b, "the pattern shifts")
			for i in a:
				var ok := false
				for j in b:
					if (int(i) - int(j) + n) % n in [0, 1, n - 1]:
						ok = true
				check(ok, "pad %d has a new pad beside it (flood %d, beat %d)" % [i, floods, beat])
	e.free()


func test_flood_leap_warns_then_floods_then_strands() -> void:
	var pc := _player(Vector3(0, 0, 14))
	var e := _flood_boss(pc)
	eq(e.stage, GloamMatriarch.Stage.CROAK)
	near(e.land_point.x, e.center.x, 0.01)
	eq(e.flood_pads.size(), GloamMatriarch.FLOOD_PADS_N)
	for p in e.flood_pads:
		check(p.raised == (e.flood_pads.find(p) in e.flood_set(0)), "the first set is up before she lands")
	_run(e, func(): return e.stage == GloamMatriarch.Stage.FLOOD, 80)
	eq(e.stage, GloamMatriarch.Stage.FLOOD)
	check(not e.is_open(), "the flood itself is no opening")
	check(is_instance_valid(e._flood_hazard) and not e._flood_hazard.active, "the floor is only warned at first (the red circle)")
	check(not _telegraphs().is_empty(), "a red circle fills the arena")
	# Live: ground is covered, a pad (or the air over it) is not.
	_run(e, func(): return e.flood_live, 80)
	check(e.flood_live and e._flood_hazard.active, "the floor goes live after FLOOD_WARN")
	check(e._flood_hazard.covers(Vector3(0, 0, 14)), "the ground is harmful")
	check(not e._flood_hazard.covers(GloamMatriarch.flood_pad_point(e.center, e.flood_set(0)[0])), "a pad is safe")
	check(not e._flood_hazard.covers(Vector3(0, 1.2, 14)), "so is the air of a jump")
	# The set shifts each beat and finally she is stranded.
	var first_set: Array = e.flood_set(0)
	_run(e, func(): return e.flood_pad_hits >= 1, 120)
	eq(e.flood_pad_hits, 1)
	for i in e.flood_set(1):
		check(e.flood_pads[i].raised, "the next set is up before the old one goes")
	_run(e, func(): return e.stage == GloamMatriarch.Stage.SUNK, 400)
	eq(e.stage, GloamMatriarch.Stage.SUNK)
	check(e.is_open(), "stranded: the opening her own move made")
	near(e._stage_t, Tuning.MATRIARCH_BEACHED, 0.1)
	check(not e.flood_live, "the flood has drained")
	check(first_set.size() == 3, "kept")
	_flood_free(e, pc)


func test_a_full_gauge_waits_out_the_flood() -> void:
	var pc := _player(Vector3(0, 0, 14))
	var e := _flood_boss(pc)
	_run(e, func(): return e.stage == GloamMatriarch.Stage.FLOOD, 80)
	e.break_gauge = e.break_max * 2.0
	e.stun(1.0)
	eq(e.stage, GloamMatriarch.Stage.FLOOD)
	_flood_free(e, pc)


## Step 289 (playtest 3 E2): the Brood call and the poison blob.
func test_brood_frog_kind_and_slowing_bite() -> void:
	check(SliceContent.ENEMIES.has("Brood Frog"), "a small kind")
	check(EnemyProfiles.lookup("Brood Frog") != null, "has a profile")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Brood Frog")), "has a rig")
	for a in ["bf_coil", "bf_bite"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	check(EnemyMoves.CONTACT.has("bf_bite"), "its bite has a contact frame")
	eq(Tuning.MATRIARCH_BROOD.size(), Enums.Mode.size())
	var pc := _player(Vector3(0, 0, 0))
	var f := SliceContent.make_enemy("Brood Frog")
	f.setup("Brood Frog", 30, Enums.Variant.NORMAL, 3)
	_root().add_child(f)
	f.global_position = Vector3(0, 0, 1.0)
	f.target = pc
	f.face(Vector3(0, 0, -1), 1.0, 1000.0)
	var hp0 := pc.hp
	f._melee()
	check(pc.hp < hp0, "the bite hurts a little")
	check(pc.hp > hp0 - pc.max_hp * 0.2, "a little")
	check(pc.statuses.active.has(Enums.Status.CHILL), "and slows")
	f.free()
	pc.free()


func test_brood_call_calls_frogs_and_caps_them() -> void:
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(Vector3.ZERO, pc)
	e._brood_call()
	eq(e.stage, GloamMatriarch.Stage.CALL)
	eq(e.frog_calls, 1)
	e._physics_process(GloamMatriarch.CALL_TELL + 0.1)
	eq(e.frog_sets.size(), 1)
	eq(e.frogs_alive(), Tuning.MATRIARCH_BROOD[e.mode])
	eq(e.stage, GloamMatriarch.Stage.IDLE)
	# A second call never passes the cap.
	e._spawn_frogs()
	check(e.frogs_alive() <= Tuning.MATRIARCH_FROG_MAX, "at most %d alive" % Tuning.MATRIARCH_FROG_MAX)
	_free_arena(e)
	_free([e, pc])


func test_brood_call_not_while_sunk_and_cooldown() -> void:
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(Vector3.ZERO, pc)
	e._call_t = 0.0
	e._blob_t = 99.0
	e._enter(GloamMatriarch.Stage.SUNK, 5.0)
	e._sunk_len = 5.0
	e._physics_process(0.05)
	eq(e.frog_calls, 0)   # sunk: no call
	e._enter(GloamMatriarch.Stage.IDLE, 0.0)
	e._attack_timer = 0.0
	e._physics_process(0.05)
	eq(e.stage, GloamMatriarch.Stage.CALL)
	near(e._call_t, Tuning.MATRIARCH_CALL_CD, 0.2)
	_free_arena(e)
	_free([e, pc])


func test_poison_blob_shows_circle_then_pools() -> void:
	var pc := _player(Vector3(0, 0, 8))
	var e := _boss(Vector3.ZERO, pc)
	e._call_t = 99.0
	e._blob_t = 0.0
	e._attack_timer = 0.0
	e._physics_process(0.05)
	eq(e.blobs, 1)
	check(_telegraphs().size() >= 1, "a red circle for the flight time")
	near(e._blob_t, Tuning.MATRIARCH_BLOB_CD, 0.2)
	var pools := _root().get_children().filter(func(n): return n is FloorHazard).size()
	_run(e, func(): return false, 60, 0.05)
	var after := _root().get_children().filter(func(n): return n is FloorHazard).size()
	check(after > pools, "it leaves a poison puddle")
	_free_arena(e)
	_free([e, pc])
