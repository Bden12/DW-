extends TestCase
## Step 342 (PLAN-region4 R4-23): the Zenith Sovereign, part B (GDD 18). Phase 2's Conjunction (two rings, a fixed combination
## per pair, only the lead ring locks, combined blows cut), the Royal echoes at 50% and 20%, the soft enrage in phase 3 (D9),
## and phase 3's broken orrery: the isles, the carry and the fall catch, the isle shove rule, the last shield that only
## reflected sunlight opens, and the quick rotation without Crown Pull.

const FAR := Vector3(-1150, 0, 1150)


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


func _boss(target: Combatant) -> ZenithSovereign:
	var e := ZenithSovereign.new()
	e.setup("Zenith Sovereign", 45, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.global_position = FAR
	e.target = target
	e._physics_process(0.0)
	e._retarget = 100.0
	return e


func _angles(e: ZenithSovereign, a: float, b: float, c: float) -> void:
	e.ring_angle[0] = a
	e.ring_angle[1] = b
	e.ring_angle[2] = c


func _run(e: Enemy, done: Callable, steps: int = 600, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _root().get_children().filter(func(n): return n is AttackTelegraph):
			t._process(dt)


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			if n is ZenithSovereign:
				n.clear_arena()
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is StarCrater or n is MoltenRing or n is RoyalEcho or n is SunMirror or n.name == "orrery":
			n.free()


## A boss already in phase `ph` (HP just under its line), between moves.
func _in_phase(pc: PlayerController, ph: int) -> ZenithSovereign:
	var e := _boss(pc)
	e.phase = ph
	e.hp = e.max_hp * (ZenithSovereign.PHASE_HP[ph - 1] - 0.01)
	if ph >= 2:
		e.echoes_called.assign([0, 0])   # these tests watch one thing at a time; the echo tests call them
	return e


## Phase 3 with the floor already broken.
func _shattered(pc: PlayerController) -> ZenithSovereign:
	var e := _in_phase(pc, 3)
	e._on_phase_start(3)
	e._shatter()
	return e


func test_the_conjunction_aligns_the_two_nearest_live_rings_lead_first() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _boss(pc)
	var m := ZenithSovereign.MERIDIAN
	_angles(e, m + 0.9, m + 0.2, m - 0.5)
	eq(e._aligned_rings(1), [1], "phase 1: the nearest ring alone")
	eq(e._aligned_rings(2), [1, 2], "phase 2: the two nearest, the nearest (the lead) first")
	eq(e._aligned_rings(3), [1], "phase 3: one ring again (the quick rotation)")
	e.gem_dark[1] = true
	eq(e._aligned_rings(2), [2, 0], "a dark ring is skipped")
	e.gem_dark[2] = true
	eq(e._aligned_rings(2), [0], "one live ring: a single borrow")
	_free([pc, e])


func test_every_pair_has_one_combination_with_at_most_one_body_move() -> void:
	var e := ZenithSovereign.new()
	var keys := ZenithSovereign.CONJUNCTIONS.keys()
	keys.sort()
	eq(keys, ["moon_star", "sun_moon", "sun_star"], "one row per pair of rings")
	eq(ZenithSovereign.pair_key(2, 0), "sun_star", "the key ignores which ring leads")
	for k in keys:
		var row: Array = ZenithSovereign.CONJUNCTIONS[k]
		var a := e._make_move(row[0])
		var b := e._make_move(row[1])
		check(not (a.moves_body and b.moves_body), "%s: at most one move carries the body" % k)
		check(float(row[2]) >= 0.0, "%s: the stagger is not negative" % k)
	eq(ZenithSovereign.CONJUNCTIONS.sun_moon.slice(0, 2), ["well", "corona"], "a Gravity Well that drags you into a Corona Beam")
	eq(ZenithSovereign.CONJUNCTIONS.moon_star.slice(0, 2), ["tide", "starfall"], "Starfall over a Tide Ring")
	eq(ZenithSovereign.CONJUNCTIONS.sun_star.slice(0, 2), ["lines", "comet"], "a Comet Charge through Constellation Lines")
	e.free()


func test_a_conjunction_runs_both_moves_and_only_the_lead_ring_locks() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _in_phase(pc, 2)
	var seen := {"held": true, "join_a": INF, "both": false, "aligned": []}
	e.ring_aligned.connect(func(r): seen.aligned.append(r))
	e._attack_timer = 0.0
	_run(e, func():
		if e.stage == ZenithSovereign.Stage.BORROW and e.joined >= 0:
			if seen.join_a == INF:
				seen.join_a = e.ring_angle[e.joined]
			elif absf(e.ring_angle[e.joined] - seen.join_a) > 0.001:
				seen.held = false
			seen.both = seen.both or e.moves.running.size() == 2
		return e.stage == ZenithSovereign.Stage.LOCK, 2000)
	eq(e.stage, ZenithSovereign.Stage.LOCK)
	eq(seen.aligned.size(), 2, "two rings aligned (two chimes)")
	var lead: int = seen.aligned[0]
	var join: int = seen.aligned[1]
	eq(e.conjunctions, 1)
	eq(int(e.conj_pairs.get(ZenithSovereign.pair_key(lead, join), 0)), 1, "that pair cast its combination")
	check(seen.both, "both moves ran at once")
	check(seen.held, "the joined ring stood on the meridian through the cast")
	eq(e.locked_ring, lead, "the lead ring (nearest the meridian) locks")
	eq(e.joined, -1, "the joined ring is let go at the lock")
	var before: Array = e.gem_hp.duplicate()
	e.receive({"damage": 400, "crit": false, "blocked": false}, pc)
	check(e.gem_hp[lead] < before[lead], "the lead ring's gem takes the blow")
	eq(e.gem_hp[join], before[join], "the joined ring's gem does not")
	_free([pc, e])


func test_combined_blows_are_cut_so_two_never_stack_whole() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _boss(pc)
	pc.hp = pc.max_hp
	e.move_deal(pc, 2.0, Enums.Element.NEUTRAL, false)
	var alone := pc.max_hp - pc.hp
	pc.hp = pc.max_hp
	e.stage = ZenithSovereign.Stage.BORROW
	e.joined = ZenithSovereign.MOON
	check(e.in_conjunction(), "two borrowed moves at once")
	e.move_deal(pc, 2.0, Enums.Element.NEUTRAL, false)
	var combined := pc.max_hp - pc.hp
	check(alone > 0.0, "a blow lands")
	check(combined > 0.0 and combined <= alone * Tuning.ZS_CONJ_MULT + 1.0, "a combined cast's blow is cut by ZS_CONJ_MULT at least (%.2f)" % (combined / alone))
	_free([pc, e])


func test_the_sun_star_comet_runs_on_the_sovereign_and_stops_at_the_rim() -> void:
	var pc := _player(FAR + Vector3(0, 0, 60))
	var e := _boss(pc)
	var c := e._make_move("comet") as CometCharge
	check(e.moves.start(c, e, pc, 1.0, false), "the Sovereign hosts the Astrarch's charge")
	for i in 200:
		if c.is_done():
			break
		e.moves.tick(0.05)
	check(c.is_done(), "the charge ends")
	check(Vector2(e.global_position.x - e.center.x, e.global_position.z - e.center.z).length() <= e.radius, "it stops inside the arena")
	_free([pc, e])


func test_an_echo_comes_at_half_hp_and_dies_before_its_move_if_you_kill_it() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _boss(pc)
	e.phase = 2
	e.hp = e.max_hp * 0.49
	e._attack_timer = 0.0
	_run(e, func(): return e.echo_live(), 20)
	check(e.echo_live(), "the echo stands at 50%")
	eq(e.echoes_called.size(), 1)
	var echo := e.echo
	check(echo.max_hp <= e.max_hp * Tuning.ZS_ECHO_HP + 1.0, "it has little HP")
	check(echo.reward_mult == 0.0 and echo.boss_rank == "", "it pays nothing")
	eq(echo.kind, RoyalEcho.KINDS[e.echoes_called[0]], "an afterimage of that ring's Royal")
	var t := e._attack_timer
	e._physics_process(0.5)
	eq(e._attack_timer, t, "the Sovereign waits on its echo")
	echo.receive({"damage": echo.max_hp * 3.0, "crit": false, "blocked": false}, pc)
	check(echo.is_dead(), "killed")
	eq(e.echoes_cast, 0, "killed first: the move never comes")
	check(not _root().get_children().any(func(n): return n.name.begins_with("Corpse")), "an afterimage leaves no corpse")
	check(echo.cast_move == null, "it never started")
	_run(e, func(): return false, 10)
	check(not e.echo_live(), "gone")
	e.hp = e.max_hp * 0.45
	e._idle(0.0)
	_run(e, func(): return e.stage != ZenithSovereign.Stage.IDLE, 20)
	eq(e.echoes_called.size(), 1, "one echo per threshold")
	_free([pc, e])


func test_an_echo_left_alone_casts_its_royals_signature_once_and_vanishes() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _boss(pc)
	e.phase = 2
	e.hp = e.max_hp * 0.49
	var m := ZenithSovereign.MERIDIAN
	_angles(e, m + 2.0, m + 0.1, m + 1.0)   # the Moon is nearest: a Lunarch echo, its Gravity Well
	e._attack_timer = 0.0
	_run(e, func(): return e.echo_live(), 20)
	eq(e.echoes_called, [ZenithSovereign.MOON])
	var echo := e.echo
	_run(e, func(): return not e.echo_live(), 400)
	eq(e.echoes_cast, 1, "it cast once")
	check(echo.cast_move is GravityWell, "the Lunarch's signature")
	check(echo.channel_left <= 0.0, "after the whole channel (never shortened)")
	_free([pc, e])


func test_the_soft_enrage_starts_in_phase_3_and_stops_at_the_modes_cap() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _in_phase(pc, 2)
	e.enrage_t = 500.0
	eq(e.orrery_speed(), 1.0, "no enrage before phase 3")
	e.phase = 3
	e.enrage_t = 0.0
	eq(e.orrery_speed(), 1.0)
	e.enrage_t = Tuning.ZS_ENRAGE_EVERY * 2.0 + 1.0
	check(absf(e.orrery_speed() - (1.0 + Tuning.ZS_ENRAGE_STEP * 2.0)) < 0.001, "+10% every 30 s")
	e.enrage_t = 9999.0
	eq(e.orrery_speed(), Tuning.ZS_ENRAGE_CAP[Enums.Mode.NORMAL], "capped on Normal")
	eq(e.align_time(), Tuning.ZS_ALIGN, "the align glow is never shortened")
	var g := e.gap()
	e.enrage_t = 0.0
	check(e.gap() > g, "the gap shrinks with it")
	eq(Tuning.ZS_ENRAGE_CAP.size(), Enums.Mode.size(), "one cap per mode")
	e.shield_up = true
	var t0 := e.enrage_t
	e._physics_process(0.5)
	eq(e.enrage_t, t0, "the clock stands still behind the shield")
	_free([pc, e])


func test_the_orrery_breaks_after_a_warning_and_carries_you_to_an_isle() -> void:
	var gap_spot := FAR + Vector3(-10, 0, -10)   # between the dais and the isles, on no bridge
	var pc := _player(gap_spot)
	var e := _boss(pc)
	e.hp = e.max_hp * 0.29
	e.phase = 2
	e.echoes_called.assign([0])
	e._attack_timer = 0.0
	_run(e, func(): return e.phase == 3, 50)
	eq(e.phase, 3)
	check(not e.shattered, "it warns first")
	check(e._crack_decals.size() == OrreryCitadel.ISLES.size(), "a blue (safe) rim round every isle")
	check(e._crack_decals.all(func(r): return not (r is AttackTelegraph)), "no red danger decal on the safe ground")
	_run(e, func(): return e.shattered, int(Tuning.ZS_SHATTER_WARN / 0.05) + 5)
	check(e.cracks >= 3, "the floor cracked aloud through the warning (%d)" % e.cracks)
	eq(e._crack_decals.size(), 0, "the rims go when it falls")
	check(e.shattered, "then the floor falls")
	eq(e.stage, ZenithSovereign.Stage.ROAR, "it held its roar through the warning")
	check(e.isle_at(pc.global_position) >= 0, "the player over the gap was set on an isle")
	eq(e.carried, 1)
	check(e.shield_up, "the last shield rose")
	_free([pc, e])


func test_on_the_isles_no_shove_carries_you_off_and_a_fall_never_kills() -> void:
	var pc := _player(FAR + Vector3(0, 0, 18))   # the Sun isle's middle
	var e := _shattered(pc)
	var sun := 1
	eq(e.isle_at(pc.global_position), sun)
	pc.global_position = FAR + Vector3(0, 0, 18 + 4.5 - ZenithSovereign.WARN_INSET - 0.2)
	pc.velocity = Vector3.ZERO
	e.move_shove(pc, Vector3(0, 0, 6))
	check(pc.velocity.length() < 0.01, "a shove over the rim's warn line is not carried")
	pc.global_position = FAR + Vector3(0, 0, 18)
	e.move_shove(pc, Vector3(4, 0, 0))
	check(pc.velocity.length() > 0.1 or pc.get("_shove") != null, "a shove inside the isle is carried")
	pc.global_position = FAR + Vector3(0, 0, 10.5)   # on the dais-Sun bridge
	pc.velocity = Vector3.ZERO
	check(e.on_span(pc.global_position), "a bridge")
	e.move_shove(pc, Vector3(0, 0, 3))
	check(pc.velocity.length() < 0.01, "on a bridge a shove does nothing")
	var far_in := e.move_clamp(FAR + Vector3(-9, 0, -9))
	check(e.isle_at(far_in) >= 0, "a move's point is clamped onto an isle")
	# a fall: back on the last isle point, a little HP, never the killing blow
	pc.global_position = FAR + Vector3(0, 0.0, 18)
	e._catch_falls()
	pc.global_position = FAR + Vector3(-9, -5, -9)
	pc.hp = 5.0
	e._catch_falls()
	eq(e.falls, 1)
	check(e.isle_at(pc.global_position) == sun, "back on the Sun isle")
	check(pc.hp >= 1.0 and not pc.is_dead(), "never the killing blow")
	_free([pc, e])


func test_blows_spark_on_the_last_shield_until_reflected_sunlight_opens_it() -> void:
	var pc := _player(FAR + Vector3(0, 0, 6))
	var e := _shattered(pc)
	e._idle(5.0)
	var hp0 := e.hp
	e.receive({"damage": 5000, "crit": false, "blocked": false}, pc)
	eq(e.hp, hp0, "a blow only sparks")
	# The Sunlens: straight at the crown does nothing; off the Sun isle's mirror it opens the shield.
	var mirror := SunMirror.new()
	_root().add_child(mirror)
	mirror.global_position = FAR + Vector3(OrreryCitadel.SUN_MIRROR.x, 0, OrreryCitadel.SUN_MIRROR.y)
	mirror.look_at(mirror.global_position + OrreryCitadel.SUN_MIRROR_NORMAL, Vector3.UP)
	var shield := e._shield
	check(shield != null and shield.is_in_group(SunLens.TARGETS), "the shield is a sun target")
	var direct := SunLens.trace(null, FAR + Vector3(0, 1.2, 8), Vector3(0, 0, -1), [mirror], [shield], [])
	check(not (shield in direct.hits), "a direct beam is not reflected sunlight")
	var spot := FAR + Vector3(OrreryCitadel.LENS_SPOT.x, 1.2, OrreryCitadel.LENS_SPOT.y)
	check(e.isle_at(spot, 0.5) == 1, "the lens spot stands on the Sun isle")
	var bounced := SunLens.trace(null, spot, OrreryCitadel.LENS_AIM, [mirror], [shield], [])
	eq(int(bounced.bounces), 1)
	check(shield in bounced.hits, "the beam off the mirror reaches the crown within the lens' range")
	# Step 646: what says so while it is up.
	check(e.bar_state_text().contains("MIRROR"), "the boss bar says what to do")
	shield._process(0.1)
	check(shield.chevrons.any(func(c): return c.visible), "chevrons run from the mirror to the crown")
	check(shield.stand_mark.visible and Vector2(shield.stand_mark.global_position.x - spot.x,
		shield.stand_mark.global_position.z - spot.z).length() < 1.5, "the marked spot is where the beam is fired from")
	var lens := SunLens.new()
	var t := 0.0
	while e.shield_up and t < 5.0:
		lens.apply(bounced, 0.05)
		t += 0.05
	check(not e.shield_up, "reflected sunlight opened it")
	check(t >= Tuning.ZS_SHIELD_SUN - 0.06, "after ZS_SHIELD_SUN s of light")
	eq(e.stage, ZenithSovereign.Stage.TOPPLED, "the light staggers it")
	e.receive({"damage": 5000, "crit": false, "blocked": false}, pc)
	check(e.hp < hp0, "blows land again")
	_free([pc, e, mirror])


func test_phase_3_is_the_quick_rotation_without_crown_pull() -> void:
	var pc := _player(FAR + Vector3(0, 0, 6))
	var e := _shattered(pc)
	e.shield_up = false
	var pulls := e.pulls
	var borrows := 0
	e._idle(0.0)
	for c in 6:
		_run(e, func(): return e.stage == ZenithSovereign.Stage.LOCK, 1500)
		borrows += 1
		e._end_lock()
		e.global_position = Vector3(e.center.x, 0, e.center.z)
		e._idle(0.0)
	eq(e.pulls, pulls, "no Crown Pull on a broken floor")
	check(e.lances + e.orbits <= 4, "its own move only every other cycle (%d own, %d borrows)" % [e.lances + e.orbits, borrows])
	_free([pc, e])


func test_one_gem_a_phase_so_the_conjunction_always_has_a_pair() -> void:
	var pc := _player(FAR + Vector3(8, 0, 0))
	var e := _boss(pc)
	check(not e.gems_sealed(), "phase 1: the gems are open")
	e.stage = ZenithSovereign.Stage.LOCK
	e.locked_ring = ZenithSovereign.SUN
	e._gem_damage(ZenithSovereign.SUN, e.gem_max * 2.0)
	check(e.gem_dark[0], "the Sun gem breaks")
	check(e.gems_sealed(), "the other two seal")
	e.locked_ring = ZenithSovereign.MOON
	e._gem_damage(ZenithSovereign.MOON, e.gem_max * 2.0)
	check(not e.gem_dark[1], "no second gem in phase 1")
	eq(e.gem_hp[1], e.gem_max, "a sealed gem takes nothing")
	eq(e._aligned_rings(2).size(), 2, "so phase 2 has a pair to combine")
	e.phase = 2
	check(not e.gems_sealed(), "the next phase opens them again")
	e._gem_damage(ZenithSovereign.MOON, e.gem_max * 2.0)
	check(e.gem_dark[1], "one more in phase 2")
	check(e.gems_sealed(), "and they seal again")
	_free([pc, e])


func test_the_citadel_shatters_and_mends_for_a_retry() -> void:
	var d := OrreryCitadel.new()
	_root().add_child(d)
	var floors := d.get_children().filter(func(n): return n is StaticBody3D and absf(n.position.y + 0.5) < 0.01 and d.in_boss_arena(n.position))
	check(floors.size() >= 1, "room O has floor strips")
	var layers := floors.map(func(b): return b.collision_layer)
	d.shatter()
	check(floors.all(func(b): return b.collision_layer == 0), "the floor's collision goes at once")
	eq(d.phase3_spans.size(), OrreryCitadel.SPANS.size(), "the moonlight bridges")
	eq(d.phase3_anchors.size(), OrreryCitadel.HOOKS.size(), "the rim anchors")
	check(is_instance_valid(d.shield_mirror), "the Sun isle's mirror")
	for i in OrreryCitadel.HOOKS.size():   # every anchor stands on an isle rim and every span joins two isles
		var o: Vector2 = OrreryCitadel.HOOKS[i]
		var on := OrreryCitadel.ISLES.any(func(il): return o.distance_to(il[0]) <= float(il[1]))
		check(on, "anchor %d stands on an isle" % i)
	var bodies := d._phase3_nodes.duplicate()
	d.mend()
	eq(floors.map(func(b): return b.collision_layer), layers, "the floor's collision is back")
	check(floors.all(func(b): return b.visible and absf(b.position.y + 0.5) < 0.01), "and the strips are back in place")
	check(d._bands.all(func(b): return b.visible), "the ring bands show again")
	check(bodies.all(func(n): return not is_instance_valid(n) or n.is_queued_for_deletion()), "the isles, bridges, anchors and mirror go")
	check(not is_instance_valid(d.shield_mirror), "no mirror left")
	d.free()
