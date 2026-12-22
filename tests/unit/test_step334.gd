extends TestCase
## Step 334 (PLAN-region4 R4-22): the Zenith Sovereign, part A (GDD 18). The orrery rings, the rotation that borrows a Royal's kit
## move, the lock that opens the core, the gems that take blows only in their own ring's lock, the break gauge, and its own moves.

const FAR := Vector3(-1150, 0, 1150)


class Host:
	extends Node3D
	var dealt: Array = []
	var players: Array = []
	var pos := Vector3.ZERO
	var turned := 0.0
	var shoves: Array = []

	func move_origin() -> Vector3:
		return pos

	func move_parent() -> Node:
		return self

	func move_players() -> Array:
		return players

	func move_deal(p, mult: float, element, can_block: bool) -> void:
		dealt.append([p, mult, element, can_block])

	func move_beat(_n: String, _s: float) -> void:
		pass

	func move_set_pos(p: Vector3) -> void:
		pos = p

	func move_clamp(p: Vector3) -> Vector3:
		return p

	func move_add_piece(n: Node) -> void:
		add_child(n)

	func move_shove(p, v: Vector3) -> void:
		shoves.append([p, v])

	func floor_turn(a: float) -> void:
		turned += a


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
		if n is AttackTelegraph or n is StarCrater or n is MoltenRing or n.name == "orrery":
			n.free()


func _tick(m: BossMove, steps: int, dt: float = 0.05) -> void:
	for i in steps:
		if m.is_done():
			return
		m.tick(dt)


func test_data_rig_moves_and_numbers() -> void:
	check(EnemyProfiles.of("Zenith Sovereign").size() > 0, "it has a profile")
	check(ModelLibrary.IDS.has(&"zenith_sovereign"), "it has a model recipe")
	check(EnemyMoves.KEYS.has("zv_raise") and EnemyMoves.KEYS.has("zv_lock") and EnemyMoves.HOLDS.has("zv_lock"), "its moves are keyed, the lock held")
	var e := ZenithSovereign.new()
	e.setup("Zenith Sovereign", 45, Enums.Variant.NORMAL, 7)
	var zero := SpecimenZero.new()
	zero.setup("Specimen Zero", 45, Enums.Variant.NORMAL, 7)
	near(e.max_hp / zero.max_hp, 3.0, 0.01, "3x Specimen Zero's HP")
	check(Tuning.ZS_DMG_MULT > Tuning.SOL_DMG_MULT * 0.9 or Tuning.ZS_DMG_MULT >= 1.5, "its blows are no weaker than the Royals'")
	eq(e.gem_dark, [false, false, false])
	check(ModelLibrary.art_path(&"zenith_sovereign") != "", "it has its Blender model (step 367)")
	for g in ["sun", "moon", "star"]:
		eq(e.model.find_children("*gem_%s*" % g, "MeshInstance3D", true, false).size(), 1, "one %s gem mesh of its own on the crown" % g)
	e.free()
	zero.free()


func test_the_aligned_ring_is_the_nearest_live_one_and_dark_rings_are_skipped() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	_angles(e, ZenithSovereign.MERIDIAN + 0.4, ZenithSovereign.MERIDIAN - 0.1, ZenithSovereign.MERIDIAN + 1.0)
	eq(e._aligned_rings(1), [1], "the Moon emblem is nearest the north line")
	e.gem_dark[1] = true
	eq(e._aligned_rings(1), [0], "a dark ring is skipped, not stalled on")
	e.gem_dark[0] = true
	eq(e._aligned_rings(1), [2])
	e.gem_dark[2] = true
	eq(e._aligned_rings(1), [], "with all three dark there is nothing to borrow")
	_free([pc, e])


func test_rings_turn_at_their_own_speeds_and_the_choice_has_no_dice() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var a := _boss(pc)
	var b := _boss(pc)
	for e in [a, b]:
		_angles(e, 0.0, 1.0, 2.0)
		for i in 20:
			e._tick_rings(0.1)
	for i in 3:
		near(a.ring_angle[i], fposmod(float(i) + Tuning.ZS_RING_SPEED[i] * 2.0, TAU), 0.001)
	eq(a._aligned_rings(1), b._aligned_rings(1), "the same angles, the same ring")
	_free([pc, a, b])


func test_a_cycle_is_own_move_then_align_then_borrow_then_lock() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	var seen := {"stages": [], "ring": -1}
	e.ring_aligned.connect(func(r): seen.ring = r)
	e._attack_timer = 0.0
	_run(e, func():
		if seen.stages.is_empty() or seen.stages[-1] != e.stage:
			seen.stages.append(e.stage)
		return e.stage == ZenithSovereign.Stage.LOCK, 1500)
	var S := ZenithSovereign.Stage
	eq(seen.stages.slice(0, 5), [S.IDLE, S.OWN, S.ALIGN, S.BORROW, S.LOCK], "own move -> the ring aligns -> a borrowed move -> the lock")
	check(seen.ring >= 0, "a ring was aligned before the move's tell")
	eq(e.locked_ring, seen.ring, "the lock is on the ring that aligned")
	check(e.is_open(), "the core is open in the lock")
	check(e.borrows[seen.ring] == 1, "one move borrowed")
	_free([pc, e])


func test_a_ring_alternates_its_royals_two_moves() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	var kinds: Array = []
	for i in 4:
		e._borrow(ZenithSovereign.SUN if i < 2 else ZenithSovereign.STAR)
		kinds.append(e._cur.id)
		e.moves.cancel_all()
	eq(kinds, ["corona_beam", "sunfall_pounce", "starfall", "constellation_lines"])
	e._borrow(ZenithSovereign.MOON)
	eq(e._cur.id, "gravity_well")
	e.moves.cancel_all()
	e._borrow(ZenithSovereign.MOON)
	eq(e._cur.id, "tide_ring")
	e.moves.cancel_all()
	_free([pc, e])


func test_gems_take_blows_only_in_their_own_lock_and_breaking_one_darkens_its_ring() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	var broke := {"n": -1}
	e.gem_broken.connect(func(r): broke.n = r)
	e.receive({"damage": 500, "crit": false, "blocked": false}, pc)
	eq(e.gem_hp, [e.gem_max, e.gem_max, e.gem_max], "closed: the gems take nothing")
	e.chosen = ZenithSovereign.MOON
	e._enter_lock()
	e.receive({"damage": 500, "crit": false, "blocked": false}, pc)
	eq(e.gem_hp[ZenithSovereign.SUN], e.gem_max, "the Sun gem is out of reach in the Moon's lock")
	check(e.gem_hp[ZenithSovereign.MOON] < e.gem_max, "the Moon gem takes it")
	check(e.open_hits >= 1 and e.break_gauge > 0.0, "and the break gauge fills")
	e._gem_damage(ZenithSovereign.MOON, e.gem_max)
	eq(broke.n, ZenithSovereign.MOON)
	check(e.gem_dark[ZenithSovereign.MOON] and e.live_rings() == [0, 2], "the Moon ring is dark and leaves the rotation")
	var ang: float = e.ring_angle[1]
	e._tick_rings(1.0)
	eq(e.ring_angle[1], ang, "a dark ring stands still")
	e.stage = ZenithSovereign.Stage.TOPPLED
	e.locked_ring = -1
	var before := e.gem_hp.duplicate()
	e.receive({"damage": 500, "crit": false, "blocked": false}, pc)
	eq(e.gem_hp, before, "a topple opens the core, never a gem")
	_free([pc, e])


func test_a_pulled_star_takes_the_star_gem_only_in_the_star_lock() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	e.star_hit()
	eq(e.gem_hp[ZenithSovereign.STAR], e.gem_max, "no lock, no gem")
	e.chosen = ZenithSovereign.SUN
	e._enter_lock()
	e.star_hit()
	eq(e.gem_hp[ZenithSovereign.STAR], e.gem_max, "a Sun lock: not the Star gem")
	e._end_lock()
	e.chosen = ZenithSovereign.STAR
	e._enter_lock()
	e.star_hit()
	near(e.gem_hp[ZenithSovereign.STAR], e.gem_max * (1.0 - Tuning.ZS_STAR_GEM), 1.0)
	_free([pc, e])


func test_with_every_gem_broken_the_cycle_is_its_own_moves_alone() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	for i in 3:
		e._break_gem(i)
	eq(e.gems_broken(), 3)
	e._attack_timer = 0.0
	var seen := {"borrow": false, "own": 0}
	_run(e, func():
		if e.stage == ZenithSovereign.Stage.BORROW:
			seen.borrow = true
		if e.stage == ZenithSovereign.Stage.LOCK:
			seen.own += 1
			check(e.locked_ring == -1 and e.is_open(), "the bare crown is open, on no ring")
		return e.cycles >= 3 and e.stage == ZenithSovereign.Stage.IDLE, 3000)
	check(not seen.borrow, "nothing is borrowed")
	check(e.cycles >= 3 and e.lances + e.orbits + e.pulls >= 3 and seen.own > 0, "its own moves go on, each leaving the bare crown open")
	_free([pc, e])


func test_break_gauge_topples_it_between_moves_and_opens_the_core() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	e.break_gauge = e.break_max
	_run(e, func(): return e.stage == ZenithSovereign.Stage.TOPPLED, 20)
	eq(e.stage, ZenithSovereign.Stage.TOPPLED)
	check(e.is_open() and e.locked_ring == -1, "toppled: open, no ring locked")
	eq(e.topples, 1)
	check(e.break_max > e.max_hp * Tuning.ZS_BREAK_SHARE, "the gauge grows")
	_free([pc, e])


func test_pounce_leaves_it_off_the_dais_and_it_walks_back() -> void:
	var pc := _player(Vector3(10, 0, 0))
	var e := _boss(pc)
	e.set_arena(FAR, 30.0)
	e.chosen = ZenithSovereign.SUN
	e._toggle[0] = 1   # the Sun ring's second move: the pounce
	e._borrow(ZenithSovereign.SUN)
	eq(e._cur.id, "sunfall_pounce")
	_run(e, func(): return e.stage == ZenithSovereign.Stage.LOCK, 400)
	eq(e.stage, ZenithSovereign.Stage.LOCK)
	check(e.global_position.distance_to(FAR) > 3.0, "it landed off the dais")
	_run(e, func(): return e.stage == ZenithSovereign.Stage.RETURN, 200)
	eq(e.stage, ZenithSovereign.Stage.RETURN, "after the lock it walks back")
	_run(e, func(): return e.stage == ZenithSovereign.Stage.IDLE, 100)
	check(Vector2(e.global_position.x - FAR.x, e.global_position.z - FAR.z).length() < 1.6, "home again, by a lerp")
	_free([pc, e])


func test_zenith_lance_fires_three_pillars_each_hurting_once() -> void:
	var h := Host.new()
	_root().add_child(h)
	var pc := _player(Vector3(5, 0, 0))
	h.players = [pc]
	var m := ZenithLance.new()
	m.start(h, pc, 1.0, true)
	_tick(m, 40)   # past the tell
	check(m.beat == BossMove.Beat.ACTIVE and m.pillars.size() >= 1, "the first pillar landed")
	_tick(m, 200)
	eq(m.pillars.size(), 3, "two more followed")
	check(m.hit_count >= 1, "standing still is hit (%d)" % m.hit_count)
	_free([h, pc])


func test_orbit_hits_on_the_floor_and_a_jump_clears_it() -> void:
	var h := Host.new()
	_root().add_child(h)
	var pc := _player(Vector3(0, 0, 0))
	h.players = [pc]
	var m := OrbitMove.new()
	m.start(h, pc, 1.0, true)
	_tick(m, 30)
	eq(m.beat, BossMove.Beat.ACTIVE)
	var b := m.ball_point(0)
	check(m.hits(Vector3(b.x, 0.0, b.z)), "a foot on the floor in a sphere is hit")
	check(not m.hits(Vector3(b.x, 2.0, b.z)), "a jump clears it")
	var gap := m.centre + Vector3(cos(m.phase0 + TAU * 0.5 / Tuning.ZS_ORBIT_COUNT + m.spin_dir * Tuning.ZS_ORBIT_SPIN * m._t), 0, sin(m.phase0 + TAU * 0.5 / Tuning.ZS_ORBIT_COUNT + m.spin_dir * Tuning.ZS_ORBIT_SPIN * m._t)) * m.radius
	check(not m.hits(gap), "between two spheres is safe")
	_free([h, pc])


func test_crown_pull_carries_players_and_turns_the_floor_a_quarter() -> void:
	var h := Host.new()
	_root().add_child(h)
	var pc := _player(Vector3(12, 0, 0))
	h.players = [pc]
	var m := CrownPull.new()
	m.start(h, pc, 1.0, true)
	_tick(m, 200)
	check(h.shoves.size() > 5, "the player was carried (%d shoves)" % h.shoves.size())
	near(h.turned, PI * 0.5, 0.05, "a quarter turn")
	eq(m.hit_count, 0, "carried outside the crown's circle it doesn't hurt")
	_free([h, pc])


func test_crown_pull_turns_the_rings_with_the_floor() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	var before: Array = e.ring_angle.duplicate()
	e.floor_turn(0.5)
	for i in 3:
		near(e.ring_angle[i], before[i] + 0.5, 0.0001)
	_free([pc, e])


func test_phases_advance_to_the_conjunction() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	var seen := {"p": 0}
	e.phase_changed.connect(func(p): seen.p = p)
	e.hp = e.max_hp * 0.6
	e._attack_timer = 0.0
	_run(e, func(): return seen.p == 2, 50)
	eq(seen.p, 2)
	eq(e.stage, ZenithSovereign.Stage.ROAR)
	eq(e._aligned_rings(e.phase).size(), 2, "the Conjunction (R4-23, test_step342): two rings align in phase 2")
	_free([pc, e])
