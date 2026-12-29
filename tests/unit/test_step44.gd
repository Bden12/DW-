extends TestCase
## Step 44: the Spire Leviathan rebuilt (GDD 18): a loop of dive → breach → string → lunge →
## stranded (the opening), a break gauge that topples it, a crown that breaks and weakens the
## storm, and three phases that change the arena.

const FAR := Vector3(-1250, 0, -1250)


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _player(at: Vector3) -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	_root().add_child(pc)
	pc.global_position = at
	return pc


func _boss(target: Combatant) -> SpireLeviathan:
	var e := SpireLeviathan.new()
	e.setup("Spire Leviathan", 8, Enums.Variant.NORMAL, 21)
	_root().add_child(e)
	e.global_position = FAR
	e.target = target
	return e


func _free(list: Array) -> void:
	for n in _root().get_children():
		if n is AttackTelegraph or n is FloorHazard or n is SerpentBody or n is SerpentBody.Splash:
			list.append(n)
	for n in list:
		if is_instance_valid(n):
			n.free()


func _run(e: SpireLeviathan, done: Callable, steps: int = 400, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)


func _hit(e: Combatant, amount: float) -> void:
	e.receive({"damage": amount, "crit": false, "blocked": false})


func test_arena_geometry() -> void:
	var c := Vector3(10, 0, 20)
	var wells := SpireLeviathan.well_centers(c)
	eq(wells.size(), 4)
	for w in wells:
		near(absf(w.x - c.x), SpireLeviathan.WELL_OFFSET, 0.001, "wells sit on tile centres")
	var spare := SpireLeviathan.spare_candidates(c)
	eq(spare.size(), 20, "25 tiles less the pylon's and the four wells'")
	for t in spare:
		for w in wells:
			check(t.distance_to(w) > 1.0, "a well is never a safe tile")
	check(SpireLeviathan.SAFE_TILES_BROKEN > SpireLeviathan.SAFE_TILES, "a broken crown spares more tiles")


func test_the_loop_and_its_opening() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc)
	e._physics_process(0.05)
	check(e.is_submerged(), "it starts under the water")
	check(e.hit_radius() < 0.0 and not e.is_in_group("enemies"), "nothing reaches it down there")
	var before := e.hp
	_hit(e, 100.0)
	eq(e.hp, before, "a blow on the water does nothing")
	_run(e, func(): return e.stage == SpireLeviathan.Stage.SURFACED)
	eq(e.stage, SpireLeviathan.Stage.SURFACED, "it breaches")
	check(e.hit_radius() > 1.0 and e.is_in_group("enemies"), "up, it can be hit")
	var w: Vector3 = SpireLeviathan.well_centers(e.obelisk)[e.well]
	near(Vector2(e.global_position.x - w.x, e.global_position.z - w.z).length(), SpireLeviathan.HEAD_OUT, 0.05,
		"the head hangs over its well's rim")
	e._string_left = 0
	e._attack_timer = 0.0
	_run(e, func(): return e.stage == SpireLeviathan.Stage.REAR, 5)
	eq(e.stage, SpireLeviathan.Stage.REAR, "the string ends in a held rear (the lunge's tell)")
	var lines := _root().get_children().filter(func(n): return n is AttackTelegraph and n.shape == AttackTelegraph.Shape.LINE)
	check(not lines.is_empty(), "the lunge is a red line before it lands")
	_run(e, func(): return e.stage == SpireLeviathan.Stage.STRANDED, 60)
	eq(e.stage, SpireLeviathan.Stage.STRANDED, "the lunge crashes it onto the floor")
	check(e.global_position.distance_to(w) > SpireLeviathan.HEAD_OUT + 2.0, "out on the stones, away from its well")
	check(e.is_open(), "stranded is the opening")
	near(e.modify_incoming(100.0, {}), 100.0 * SpireLeviathan.OPEN_MULT, 0.01, "it takes more while stranded")
	_run(e, func(): return e.stage == SpireLeviathan.Stage.SUBMERGED, 200)
	eq(e.stage, SpireLeviathan.Stage.SUBMERGED, "then it drags itself back and dives")
	_free([e, pc])


func test_break_gauge_topples_it() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc)
	e._physics_process(0.05)
	e._come_out()
	var need := e.break_max
	_hit(e, need * 0.4)
	check(e.break_gauge > 0.0 and e.stage != SpireLeviathan.Stage.TOPPLED, "the gauge fills")
	e._enter(SpireLeviathan.Stage.STRANDED, 3.0)
	_hit(e, need * 0.4)   # ×1.5 damage and ×2 gauge while stranded: over the top
	eq(e.stage, SpireLeviathan.Stage.TOPPLED, "full, it topples")
	eq(e.topples, 1)
	check(e.break_max > need, "the next topple needs more")
	near(e.modify_incoming(100.0, {}), 100.0 * SpireLeviathan.OPEN_MULT, 0.01, "toppled is an opening too")
	_free([e, pc])


func test_crown_breaks_and_the_storm_eases() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc)
	e._physics_process(0.05)
	e._come_out()
	_hit(e, e.crown_max * 2.0)
	check(not e.crown_broken, "the crown is out of reach while it's up at its well")
	e._enter(SpireLeviathan.Stage.STRANDED, 3.0)
	e.break_max = 1e9   # keep it from toppling: only the crown is tested
	_hit(e, e.crown_max)
	check(not e.crown_broken, "nor in the Tide, while it is dark (step 604)")
	e._light_crown()
	e.hp = e.max_hp   # clear of the hold at the phase's end
	_hit(e, e.crown_max * 1.01)
	check(e.crown_broken, "hit while stranded, the crown breaks")
	e.phase = 2
	e._lightning()
	eq(e.safe_tiles.size(), SpireLeviathan.SAFE_TILES_BROKEN, "the storm spares more tiles")
	_free([e, pc])


func test_phases_change_the_arena() -> void:
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc)
	e._physics_process(0.05)
	e._come_out()
	e.hp = e.max_hp * 0.6
	e._check_phase()
	eq(e.phase, 2)
	eq(e.phase_name(), "Storm")
	eq(e.stage, SpireLeviathan.Stage.ROAR, "it roars at each new phase")
	e.hp = e.max_hp * 0.2
	e._check_phase()
	eq(e.phase, 3)
	check(e.flooded, "the water rises in the Drowning")
	var bands := _root().get_children().filter(func(n): return n is FloorHazard and n.kind == FloorHazard.Kind.MIRE)
	eq(bands.size(), 4, "a band of mire along each wall")
	_free([e, pc])


func test_volley_leaves_mire_and_moves_have_keys() -> void:
	for k in ["lev_rise", "lev_snap", "lev_spit", "lev_call", "lev_rear", "lev_lunge", "lev_stranded",
			"lev_topple", "lev_retreat", "lev_dive", "lev_roar", "lev_sweep"]:
		check(EnemyMoves.KEYS.has(k), "%s is keyed" % k)
	for k in ["lev_snap", "lev_spit", "lev_lunge", "lev_sweep"]:
		check(EnemyMoves.CONTACT.has(k), "%s has a contact frame" % k)
	for k in ["lev_roar", "lev_breach", "lev_crash", "crystal_shatter"]:
		check(SfxSynth.SOUNDS.has(k), "%s is synthesised" % k)
	var pc := _player(FAR + Vector3(0, 0.1, 9))
	var e := _boss(pc)
	e._physics_process(0.05)
	for i in SpireLeviathan.MAX_MIRES + 2:
		e._mire(FAR + Vector3(i, 0, 0))
	eq(e._mires.size(), SpireLeviathan.MAX_MIRES, "puddles are capped")
	e._tick_mires(SpireLeviathan.MIRE_LIFE + 0.1)
	eq(e._mires.size(), 0, "and dry up")
	_free([e, pc])
