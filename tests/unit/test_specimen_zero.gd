extends TestCase
## Step 247 (PLAN-region3 row R3-16): Specimen Zero, the Crucible's boss (GDD 18). Its loop (flare → sweep: a low turn,
## then a tall turn with a gap → vent), the lunge (slam and puddle, or pinned), the break gauge, the emitter array,
## phase 2 (the Breach: coolant channels, rails, prisms that bend the sweep into the receiver for a long vent).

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


## The boss at its start: the arena's middle is the world origin.
func _boss(target: Combatant) -> SpecimenZero:
	var e := SpecimenZero.new()
	e.setup("Specimen Zero", 40, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.global_position = SpecimenZero.START
	e.target = target
	e._physics_process(0.0)
	e._retarget = 100.0
	return e


func _telegraphs() -> Array:
	return _root().get_children().filter(func(n): return n is AttackTelegraph)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			if n is SpecimenZero:
				n.clear_arena()
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is FloorHazard or n is JumpPlatform or n is PrismRelay:
			n.free()


func _run(e: Enemy, done: Callable, steps: int = 400, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _telegraphs():
			t._process(dt)


func test_data_moves_and_rig() -> void:
	check(SliceContent.BOSSES.has("Specimen Zero"), "a boss-table kind")
	eq(SliceContent.BOSSES["Specimen Zero"].boss, "boss")
	check(own(SliceContent.make_enemy("Specimen Zero")) is SpecimenZero, "its own brain")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Specimen Zero")), "it has a rig")
	for a in ["sz_ready", "sz_flare", "sz_sweep", "sz_vent", "sz_recover", "sz_coil", "sz_lunge", "sz_slam", "sz_pinned", "sz_topple", "sz_roar"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	for a in ["sz_flare", "sz_coil", "sz_vent", "sz_pinned"]:
		check(a in EnemyMoves.HOLDS, "%s is held" % a)
	check(EnemyMoves.CONTACT.has("sz_slam"), "the slam has a contact frame")
	var e := SliceContent.make_enemy("Specimen Zero") as SpecimenZero
	e.setup("Specimen Zero", 40, Enums.Variant.NORMAL, 1)
	check(e.model == null or not e.model.find_children("*array*", "", true, false).is_empty(), "the array is a named part")
	check(e.model == null or not e.model.find_children("*core*", "", true, false).is_empty(), "the core is a named part")
	near(e.array_max, e.max_hp / Tuning.SZ_HP_MULT * Tuning.SZ_ARRAY_SHARE, 0.5)
	near(e.break_max, e.max_hp / Tuning.SZ_HP_MULT * SpecimenZero.BREAK_SHARE, 0.5)
	e.free()


func test_tells_are_tighter_than_the_matriarchs_but_fair() -> void:
	check(Tuning.SZ_FLARE_TELL < GloamMatriarch.CROAK_TELL, "the flare is shorter than the croak")
	check(Tuning.SZ_COIL_TELL < GloamMatriarch.TONGUE_TELL, "the coil is shorter than the tongue's aim")
	check(Tuning.SZ_FLARE_TELL >= LaserHazard.AHEAD and Tuning.SZ_COIL_TELL >= LaserHazard.AHEAD, "never under the laser warning")
	eq(Tuning.SZ_VENT.size(), 4)
	check(Tuning.SZ_VENT[1] == 3.0 and Tuning.SZ_VENT[2] == 3.0 and Tuning.SZ_VENT[3] == 2.5, "openings 3 / 3 / 2.5 s")
	check(Tuning.SZ_LONG_VENT == 5.0, "the long vent is the biggest opening")
	# D12: a step up in what it asks, not in stats; step 260 (owner): its blows hit at least 20% harder.
	var me: Dictionary = SliceContent.BOSSES["Specimen Zero"]
	var her: Dictionary = SliceContent.BOSSES["Gloam Matriarch"]
	for i in me.stats.size():
		check(me.stats[i] <= her.stats[i] and me.growth[i] <= her.growth[i], "stat %d is no higher than the Matriarch's" % i)
	eq(Tuning.SZ_DMG_MULT.size(), Enums.Mode.size(), "one for every mode")
	var least: float = Tuning.SZ_DMG_MULT.min()
	check(least >= 1.2, "its blows hit at least 20%% harder on every mode (x%.2f)" % least)
	var top := 0.0
	for k in SpecimenZero.BLOWS:
		top = maxf(top, SpecimenZero.BLOWS[k] * least)
	check(top >= GloamMatriarch.BLOWS.flop * 1.2 - 0.001, "its hardest blow is at least 20% over her flop")
	# The low beam crosses even a player hugging it fast enough to jump (the lab lasers' rule).
	var hug := float(me.radius) + LaserHazard.BODY_R
	check(TAU / SpecimenZero.SWEEP_TURN * hug >= LaserHazard.MIN_CROSS_SPEED, "the low beam crosses at %.1f m/s up close" % (TAU / SpecimenZero.SWEEP_TURN * hug))
	var mat := SpecimenZero.ATTACK_GAP
	for i in range(1, 4):
		# Step 577 cut the Matriarch's own quiet on purpose: hers is no longer the yardstick.
		check(i == 1 or mat[i] < mat[i - 1], "phase %d's gap is tighter than the last one's" % i)


func test_sweep_low_turn_spares_a_jump_and_tall_turn_spares_the_gap() -> void:
	var pc := _player(Vector3(0, 0, -6))   # 10 m north of the boss
	var e := _boss(pc)
	e._flare()
	eq(e.stage, SpecimenZero.Stage.FLARE)
	check(_telegraphs().size() >= 1, "the beam's start lies red on the floor")
	_run(e, func(): return e.stage == SpecimenZero.Stage.SWEEP)
	check(e.low_turn, "the first turn is low")
	# Airborne over the low beam: no hit for the whole low turn.
	pc.global_position = Vector3(0, 1.0, -6)
	_run(e, func(): return not e.low_turn or e.stage != SpecimenZero.Stage.SWEEP)
	eq(e.low_hits, 0)
	check(not e.low_turn, "then the tall turn")
	# Standing inside the gap ring: the tall beam misses.
	var r := e.gap_from + SpecimenZero.GAP_WIDTH * 0.5
	pc.global_position = SpecimenZero.START + Vector3(0, 0, -r)
	_run(e, func(): return e.stage != SpecimenZero.Stage.SWEEP)
	eq(e.tall_hits, 0)
	eq(e.stage, SpecimenZero.Stage.VENT)
	check(e.is_open(), "the vent is the opening its own sweep makes")
	eq(e.vents, 1)
	_free([pc, e])


func test_sweep_hits_the_grounded_and_the_ungapped() -> void:
	var pc := _player(Vector3(0, 0, -6))
	var e := _boss(pc)
	e._flare()
	_run(e, func(): return e.stage == SpecimenZero.Stage.SWEEP)
	var hp0 := pc.hp
	_run(e, func(): return not e.low_turn)
	eq(e.low_hits, 1)
	check(pc.hp < hp0, "standing on the floor, the low beam hits")
	pc.global_position = SpecimenZero.START + Vector3(0, 2.0, -(e.gap_from - 1.5))   # short of the gap, jumping: no use
	_run(e, func(): return e.stage != SpecimenZero.Stage.SWEEP)
	eq(e.tall_hits, 1)
	_free([pc, e])


func test_beam_is_measured_from_the_rail_under_you() -> void:
	var pc := _player(Vector3(0, 0, -6))
	var e := _boss(pc)
	e._breach()
	var rail: JumpPlatform = e.rails[0]
	var on := rail.global_position
	check(not e.beam_strikes(Vector3(on.x, rail.top_y() + 1.0, on.z), 5.0, true), "jumping off a rail clears the low beam")
	check(e.beam_strikes(Vector3(on.x, rail.top_y(), on.z), 5.0, true), "standing on a rail, the low beam still hits")
	_free([pc, e])


func test_lunge_slam_leaves_a_puddle_or_pins() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -9))
	var e := _boss(pc)
	e._coil()
	eq(e.stage, SpecimenZero.Stage.COIL)
	check(_telegraphs().size() >= 2, "a red lane and the slam's circle")
	var hp0 := pc.hp
	_run(e, func(): return e.stage not in [SpecimenZero.Stage.COIL, SpecimenZero.Stage.LUNGE])
	check(pc.hp < hp0, "standing at the lane's end, the slam hits")
	eq(e.lunges, 1)
	check(e.global_position.distance_to(SpecimenZero.START + Vector3(0, 0, -9)) < 0.8, "it travelled the lane (no teleport cut)")
	check(_root().get_children().any(func(n): return n is FloorHazard and n.charged), "a shock puddle is left")
	# A miss pins its arm in the floor.
	pc.global_position = SpecimenZero.START + Vector3(10, 0, 0)
	e._idle(1.0)
	e._coil()
	pc.global_position = SpecimenZero.START + Vector3(-12, 0, 6)   # stepped out of the lane
	_run(e, func(): return e.stage not in [SpecimenZero.Stage.COIL, SpecimenZero.Stage.LUNGE])
	eq(e.stage, SpecimenZero.Stage.PINNED)
	check(e.is_open(), "pinned is a short opening")
	eq(e.pins, 1)
	_free([pc, e])


func test_up_close_the_lunge_charges_through_you() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -2.5))   # hugging it
	var e := _boss(pc)
	e._move_index = 1   # "lunge" in Containment's rotation
	e._next_move()
	eq(e.stage, SpecimenZero.Stage.COIL)
	check(e.lunge_to.distance_to(SpecimenZero.START) >= SpecimenZero.LUNGE_MIN - 0.1, "it overshoots you")
	var hp0 := pc.hp
	_run(e, func(): return e.stage not in [SpecimenZero.Stage.COIL, SpecimenZero.Stage.LUNGE])
	check(pc.hp < hp0, "the lane itself hits whoever stays in it")
	check(e.stage != SpecimenZero.Stage.PINNED, "a lunge that hit is no pin")
	_free([pc, e])


func test_gauge_doubles_while_open_and_topple_grows() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -3))
	var e := _boss(pc)
	e.hold = true
	var r := {"damage": 100.0, "crit": false}
	e.receive(r.duplicate(), pc)
	var idle_gain := e.break_gauge
	e.break_gauge = 0.0
	e._enter(SpecimenZero.Stage.VENT, 3.0)
	e.receive(r.duplicate(), pc)
	check(e.break_gauge > idle_gain * 2.5, "venting: x1.5 damage and the gauge x2 (%f vs %f)" % [e.break_gauge, idle_gain])
	check(e.open_hits >= 1, "hits while open are counted")
	var first := e.break_max
	e.break_gauge = e.break_max - 1.0
	e.receive(r.duplicate(), pc)
	eq(e.stage, SpecimenZero.Stage.TOPPLED)
	eq(e.topples, 1)
	near(e.break_max, first * SpecimenZero.BREAK_GROWTH, 0.5)
	_free([pc, e])


func test_array_from_behind_or_open_and_its_break() -> void:
	var front := _player(SpecimenZero.START + Vector3(0, 0, -3))
	var e := _boss(front)
	e.hold = true
	e.rotation.y = 0.0   # facing -Z: the front player is ahead
	var back := _player(SpecimenZero.START + Vector3(0, 0, 3))
	check(not e.array_exposed(front), "not from the front while it is up")
	check(e.array_exposed(back), "from behind it is in reach")
	e._enter(SpecimenZero.Stage.VENT, 3.0)
	check(e.array_exposed(front), "from anywhere while it vents")
	e._enter(SpecimenZero.Stage.IDLE, 0.0)
	var a0 := e.array_hp
	e.receive({"damage": 100.0}, front)
	near(e.array_hp, a0, 0.01)
	e.receive({"damage": 100.0}, back)
	check(e.array_hp < a0, "from behind a hit wounds the array")
	var seen := {"broken": false}
	e.array_broken.connect(func(): seen.broken = true)
	e.array_hp = 1.0
	e.receive({"damage": 100.0}, back)
	check(e.is_array_broken and seen.broken, "the array shatters")
	# No more full sweeps: a short arc toward you instead, then the same vent.
	e.hold = false
	e.break_max = 1.0e9
	e._idle(0.0)
	e._flare()
	_run(e, func(): return e.stage == SpecimenZero.Stage.SWEEP)
	_run(e, func(): return e.stage != SpecimenZero.Stage.SWEEP)
	eq(e.arcs, 1)
	eq(e.stage, SpecimenZero.Stage.VENT)
	_free([front, back, e])


func test_breach_builds_channels_rails_and_prisms() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	e.hp = e.max_hp * 0.6
	e._idle(1.0)
	e._physics_process(0.05)
	eq(e.phase, 2)
	eq(e.stage, SpecimenZero.Stage.ROAR)
	check(e.coolant.size() >= 12, "coolant channels split the floor (%d vents)" % e.coolant.size())
	check(e.coolant.all(func(h): return h.safe_above <= SpecimenZero.RAIL_Y), "the rails ride above the coolant")
	eq(e.rails.size(), 2)
	check(e.relay != null and e.relay.prism_at.size() == 4, "four prisms ring the arena")
	# At first no prism reaches the receiver.
	for i in 4:
		var others: Array = []
		var faces: Array = []
		for j in 4:
			if j != i:
				others.append(e.relay.prism_at[j])
				faces.append(e.relay.facings[j])
		check(not PrismRelay.trace(e.relay.prism_at[i], e.relay.facings[i], others, faces, e.relay.receiver).hit,
			"prism %d starts off the receiver" % i)
	_free([pc, e])


func test_turned_prism_bends_the_sweep_into_a_long_vent() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 1.0, -6))   # airborne the whole time: never hit
	var e := _boss(pc)
	e.phase = 2
	e._breach()
	e.relay.turn_prism(1)
	e.relay.turn_prism(1)   # the north-east prism now faces east, at the receiver
	eq(e.relay.facings[1], 1)
	eq(e.prism_turns, 2)
	e._flare()
	_run(e, func(): return e.stage not in [SpecimenZero.Stage.FLARE, SpecimenZero.Stage.SWEEP], 600)
	check(e.receiver_hits >= 1, "the sweep crossed the prism and the beam reached the receiver")
	eq(e.stage, SpecimenZero.Stage.LONG_VENT)
	eq(e.long_vents, 1)
	check(e.is_open(), "the long vent is an opening")
	_free([pc, e])


func test_broken_array_uses_the_arena_emitter() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := _boss(pc)
	e.phase = 2
	e._breach()
	e._break_array()
	e.relay.facings[1] = 1   # emitter → SW → SE → NE (east) → receiver
	var tr := e.relay.fire()
	check(tr.hit and tr.bends == 3, "the emitter's chain runs through three prisms (%s)" % [tr])
	e.hold = false
	e._enter(SpecimenZero.Stage.RECOVER, 100.0)
	_run(e, func(): return e.emitter_shots > 0, 400)
	eq(e.emitter_shots, 1)
	eq(e.stage, SpecimenZero.Stage.LONG_VENT)
	_free([pc, e])


func test_hard_shortens_gaps_not_tells() -> void:
	var pc := _player(SpecimenZero.START + Vector3(0, 0, -6))
	var e := SpecimenZero.new()
	e.setup("Specimen Zero", 40, Enums.Variant.NORMAL, 7, Enums.Mode.HARD)
	check(e.gap() < SpecimenZero.ATTACK_GAP[1], "Hard shortens the gap")
	e.free()
	_free([pc])
