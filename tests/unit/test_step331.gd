extends TestCase
## Step 331 (PLAN-region4 R4-20): the Astrarch, the Starfall Sanctum's Royal (GDD 18). Starfall and Constellation Lines are
## kit moves (they run on a bare stub host, so the Zenith Sovereign can borrow them); the boss runs them with its own
## openings (the kneel, the pinned antlers), a break gauge, the antler crown a pulled star can break, and three phases.

const FAR := Vector3(-1150, 0, 1150)


class Host:
	extends Node3D
	var dealt: Array = []
	var beats: Array = []
	var players: Array = []
	var pieces: Array = []
	var pos := Vector3.ZERO

	func move_origin() -> Vector3:
		return pos

	func move_parent() -> Node:
		return self

	func move_players() -> Array:
		return players

	func move_deal(p, mult: float, element, can_block: bool) -> void:
		dealt.append([p, mult, element, can_block])

	func move_beat(name: String, seconds: float) -> void:
		beats.append([name, seconds])

	func move_set_pos(p: Vector3) -> void:
		pos = p

	func move_clamp(p: Vector3) -> Vector3:
		return p

	func move_add_piece(n: Node) -> void:
		pieces.append(n)
		add_child(n)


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


func _host() -> Host:
	var h := Host.new()
	_root().add_child(h)
	return h


func _tick(m: BossMove, steps: int, dt: float = 0.05) -> void:
	for i in steps:
		if m.is_done():
			return
		m.tick(dt)


func _boss(target: Combatant) -> Astrarch:
	var e := Astrarch.new()
	e.setup("Astrarch", 40, Enums.Variant.NORMAL, 7)
	_root().add_child(e)
	e.global_position = Astrarch.START
	e.target = target
	e._physics_process(0.0)
	e._retarget = 100.0
	return e


func _free(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			if n is Astrarch:
				n.clear_arena()
			n.free()
	for n in _root().get_children():
		if n is AttackTelegraph or n is StarCrater:
			n.free()


func _run(e: Enemy, done: Callable, steps: int = 400, dt: float = 0.05) -> void:
	for i in steps:
		if done.call():
			return
		e._physics_process(dt)
		for t in _root().get_children().filter(func(n): return n is AttackTelegraph):
			t._process(dt)


# --- The kit moves, on a bare host ------------------------------------------------------------------

func test_starfall_rings_are_the_hit_and_the_tell_is_fixed() -> void:
	var h := _host()
	var p := _player(Vector3(3, 0, 3))
	h.players = [p]
	var m := StarfallMove.new()
	m.start(h, p, 3.0)   # a fast boss: the tell stays
	eq(m.points.size(), Tuning.RK_STARFALL_COUNT)
	check(m.points[0].distance_to(Vector3(3, 0, 3)) < 0.01, "the first ring lies on the target")
	check(not m.hits(p.global_position), "nothing hurts during the tell")
	var t := 0.0
	while m.beat == BossMove.Beat.TELL and t < 5.0:
		m.tick(0.05)
		t += 0.05
	check(absf(t - Tuning.RK_STARFALL_TELL) < 0.11, "tell %.2f s, never shortened by speed" % t)
	check(m.hits(p.global_position), "the ring's shape is the hit")
	check(not m.hits(Vector3(40, 0, 40)), "and only the ring")
	_tick(m, 40)
	eq(h.dealt.size(), 1, "one blow lands, once")
	eq(h.dealt[0][2], Enums.Element.THUNDER)
	eq(m.craters.size(), Tuning.RK_STARFALL_COUNT, "a crater under every star")
	eq(h.pieces.size(), Tuning.RK_STARFALL_COUNT, "the host holds them")
	m.cancel()
	_free([p, h])


func test_starfall_kneel_is_the_opening_and_a_trickle_has_none() -> void:
	var h := _host()
	var p := _player(FAR)
	var m := StarfallMove.new()
	var got: Array = []
	m.finished.connect(func(hit, open): got.append(open))
	m.start(h, p)
	var seen := false
	for i in 300:
		m.tick(0.05)
		seen = seen or m.is_open()
		if m.is_done():
			break
	eq(got[0], Tuning.RK_STARFALL_KNEEL)
	check(seen, "the host kneels")
	var tr := StarfallMove.new()
	tr.kneel = 0.0
	tr.start(h, p, 1.0, false)
	var open := false
	for i in 300:
		tr.tick(0.05)
		open = open or tr.is_open()
		if tr.is_done():
			break
	check(not open, "a trickle never opens the boss")
	_free([p, h])


func test_a_burning_star_is_pulled_once_then_the_crater_is_an_anchor() -> void:
	var c := StarCrater.new()
	var got: Array = []
	c.on_pulled = func(pl, at): got.append(at)
	_root().add_child(c)
	c.position = Vector3(5, 0, 5)
	check(c.can_hook_pull(), "burning")
	check(c.is_in_group(ShellPlate.GROUP), "the pull sees it")
	check(c.hook_pulled(null), "the pull takes it")
	eq(got.size(), 1)
	check(not c.can_hook_pull() and not c.is_in_group(ShellPlate.GROUP), "pulled once only")
	check(c.anchor != null and c.anchor.active and c.anchor.is_in_group(StarAnchor.GROUP), "yet still a Starhook anchor")
	c._age = Tuning.RK_CRATER_BURN + 0.1
	var c2 := StarCrater.new()
	_root().add_child(c2)
	c2._age = Tuning.RK_CRATER_BURN + 0.1
	check(not c2.can_hook_pull(), "a cooled star is anchor only (the press zips)")
	c.free()
	c2.free()


func _grid() -> Array[Vector3]:
	return StarfallSanctum.arena_node_points(Vector3.ZERO)


func test_lines_low_are_jumped_tall_are_not_and_come_in_sequence() -> void:
	var h := _host()
	var p := _player(FAR)
	h.players = [p]
	var m := ConstellationLines.new()
	m.node_points = _grid
	m.start(h, p)
	var pts := _grid()
	var mid := (pts[0] + pts[1]) * 0.5
	eq(m.groups.size(), 3, "7 lines, 3 at once: three groups")
	while m.beat != BossMove.Beat.ACTIVE:
		m.tick(0.05)
	for i in 3:
		m.tick(0.05)   # group 0 live now
	eq(m.groups[0].state, 2)
	check(m.hits(mid + Vector3(0, 0, 0)), "a low line hurts a body on the floor")
	check(not m.hits(mid + Vector3(0, 1.0, 0)), "a jump clears it")
	check(not m.hits(Vector3(0, 0, 0)), "the middle of the court is clear")
	var t := 0.0
	while m.groups[1].state != 2 and t < 4.0:
		m.tick(0.05)
		t += 0.05
	check(m.groups[0].state == 3, "the first group is gone when the second burns")
	var mid2: Vector3 = (pts[3] + pts[4]) * 0.5   # group 1 = pairs 3, 4, 5
	check(m.hits(mid2 + Vector3(0, 1.0, 0)), "a tall line is not jumped")
	m.cancel()
	_free([p, h])


func test_lines_freeze_where_the_nodes_were_when_warned() -> void:
	var h := _host()
	var p := _player(FAR)
	var turn := [0.0]
	var m := ConstellationLines.new()
	m.node_points = func(): return StarfallSanctum.arena_node_points(Vector3.ZERO, turn[0])
	m.start(h, p)
	var first: Vector3 = m.groups[0].segs[0][0]
	turn[0] = 1.0   # the nodes move on while the first group is warned
	check(m.groups[0].segs[0][0].is_equal_approx(first), "a drawn line never moves")
	m.cancel()
	_free([p, h])


func test_broken_crown_runs_the_lines_two_at_a_time() -> void:
	var h := _host()
	var m := ConstellationLines.new()
	m.node_points = _grid
	m.at_once = Tuning.AS_LINES_BROKEN
	m.start(h, null)
	eq(m.groups.size(), 4, "7 lines, 2 at once: four groups, each with fewer lines live")
	m.cancel()
	_free([h])


func test_comet_to_wall_pins_only_when_the_lane_ended_at_a_wall() -> void:
	var h := _host()
	var p := _player(FAR)
	var wall := CometCharge.new()
	wall.to_wall = true
	wall.pin_needs_wall = true
	h.set_meta("x", 0)
	# A host that clamps like an arena: 20 m each way.
	var arena := ArenaHost.new()
	_root().add_child(arena)
	var m := CometCharge.new()
	m.to_wall = true
	m.pin_needs_wall = true
	var got: Array = []
	m.finished.connect(func(hit, open): got.append([hit, open]))
	m.start(arena, p)
	check(m.wall_cut, "the lane runs on into the wall")
	_tick(m, 300)
	eq(got[0][1], Tuning.RK_COMET_PIN, "a miss at the wall pins the antlers")
	var open_wall := CometCharge.new()
	open_wall.pin_needs_wall = true
	var free := _host()
	var got2: Array = []
	open_wall.finished.connect(func(hit, open): got2.append(open))
	open_wall.start(free, p)
	_tick(open_wall, 300)
	eq(got2[0], 0.0, "a miss that never met a wall pins nothing")
	_free([p, h, arena, free])


class ArenaHost:
	extends Host

	func move_clamp(p: Vector3) -> Vector3:
		return Vector3(clampf(p.x, -20, 20), 0, clampf(p.z, -20, 20))


# --- The boss -------------------------------------------------------------------------------------------

func test_data_rig_and_moves() -> void:
	check(SliceContent.BOSSES.has("Astrarch"), "a boss-table kind")
	check(own(SliceContent.make_enemy("Astrarch")) is Astrarch, "its own brain")
	check(ModelLibrary.has_recipe(ModelLibrary.id_for("Astrarch")), "it has a rig")
	for a in ["as_ready", "as_starfall", "as_stamp", "as_kneel", "as_lines", "as_recover", "as_coil", "as_dash", "as_pinned", "as_topple", "as_roar"]:
		check(EnemyMoves.KEYS.has(a), "%s is keyed" % a)
	check(not BossUniques.of_boss(&"astrarch").is_empty(), "it has uniques")


func test_at_least_1_3x_specimen_zero() -> void:
	var z := SpecimenZero.new()
	z.setup("Specimen Zero", 40, Enums.Variant.NORMAL, 7)
	var a := Astrarch.new()
	a.setup("Astrarch", 40, Enums.Variant.NORMAL, 7)
	check(a.max_hp >= z.max_hp * 1.3, "HP x%.2f of Specimen Zero" % (a.max_hp / z.max_hp))
	# Step 651: Zero's share is by mode now, raised below Nightmare (GDD 09 "Playtest 6"); step 666 (row B3) measured the Astrarch and left it: GDD 18.
	var zero: float = Tuning.SZ_DMG_MULT[Enums.Mode.NIGHTMARE]
	check(Tuning.AS_DMG_MULT >= zero * 1.3, "blows x%.2f" % (Tuning.AS_DMG_MULT / zero))
	near(a.break_max, a.max_hp / Tuning.AS_HP_MULT * Tuning.AS_BREAK_SHARE, 0.5)
	near(a.crown_max, a.max_hp / Tuning.AS_HP_MULT * Tuning.AS_CROWN_SHARE, 0.5)
	z.free()
	a.free()


func test_the_kneel_after_starfall_opens_it_and_pays_more() -> void:
	var pc := _player(Vector3(6, 0, 0))
	var e := _boss(pc)
	check(not e.is_open(), "closed at rest")
	e._start_move("starfall")
	_run(e, func(): return e.is_open(), 200)
	check(e.is_open(), "kneeling is the opening")
	eq(e.kneels, 1)
	var plain := e.modify_incoming(100.0, {})
	check(plain > e.modify_incoming(100.0, {"dot": true}) * (Tuning.AS_OPEN_MULT - 0.01), "x%.2f while kneeling" % Tuning.AS_OPEN_MULT)
	check(e.modify_incoming(100.0, {"dot": true}) < plain, "a damage-over-time tick is not boosted")
	check(not e.crown_exposed(), "the kneel doesn't expose the crown (a star, a pin or a topple does)")
	_free([pc, e])


func test_comet_charge_pin_exposes_the_crown() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	e._start_move("comet")
	_run(e, func(): return e._cur != null and e._cur.beat == BossMove.Beat.ACTIVE, 100)
	pc.global_position = Vector3(10, 0, 18)   # stepped out of the lane
	_run(e, func(): return e._pinned, 200)
	check(e._pinned, "a miss into the wall pins the antlers")
	check(e.is_open() and e.crown_exposed(), "open, and the crown in reach")
	eq(e.pins, 1)
	var before := e.crown_hp
	e.receive({"damage": 100, "crit": false, "blocked": false}, pc)
	check(e.crown_hp < before, "a blow while pinned hurts the crown")
	_free([pc, e])


func test_a_pulled_star_breaks_the_crown_and_the_lines_slow() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	var shat := {"n": 0}
	e.crown_shattered.connect(func(): shat.n += 1)
	var hp0 := e.hp
	e.star_hit()
	check(e.hp < hp0, "a star takes HP off")
	near(e.crown_hp, e.crown_max * (1.0 - Tuning.AS_STAR_CROWN), 1.0)
	check(not e.crown_broken, "one star is half the crown")
	e.star_hit()
	check(e.crown_broken and shat.n == 1, "two shatter it")
	var m := e._start_move("lines") as ConstellationLines
	eq(m.at_once, Tuning.AS_LINES_BROKEN, "broken: lines two at a time")
	e.star_hit()
	eq(shat.n, 1, "it shatters once")
	_free([pc, e])


func test_break_gauge_topples_it_between_moves() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	e.break_gauge = e.break_max
	_run(e, func(): return e.stage == Astrarch.Stage.TOPPLED, 20)
	eq(e.stage, Astrarch.Stage.TOPPLED)
	check(e.is_open() and e.crown_exposed(), "toppled: open, crown in reach")
	eq(e.topples, 1)
	check(e.break_gauge == 0.0 and e.break_max > e.max_hp / Tuning.AS_HP_MULT * Tuning.AS_BREAK_SHARE, "the gauge grows")
	_free([pc, e])


func test_phases_move_the_nodes_then_never_stop_the_stars() -> void:
	var pc := _player(Vector3(8, 0, 0))
	var e := _boss(pc)
	var seen := {"phase": 0, "nodes": 0.0}
	e.phase_changed.connect(func(p): seen.phase = p)
	e.nodes_moved.connect(func(a): seen.nodes = a)
	e.hp = e.max_hp * 0.6
	e._attack_timer = 0.0
	_run(e, func(): return seen.phase == 2, 40)
	eq(seen.phase, 2)
	eq(e.stage, Astrarch.Stage.ROAR)
	_run(e, func(): return e.stage == Astrarch.Stage.IDLE, 60)
	for i in 20:
		e._physics_process(0.1)
	check(seen.nodes > 0.0 and e.rim_angle > 0.0, "phase 2: the nodes circle the rim")
	check(e.node_points()[0].distance_to(StarfallSanctum.arena_node_points(e.center)[0]) > 0.1, "and the lines will follow them")
	e.hp = e.max_hp * 0.25
	e._attack_timer = 0.0
	_run(e, func(): return seen.phase == 3, 200)
	eq(seen.phase, 3)
	_run(e, func(): return e.trickles >= 1, 400)
	check(e.trickles >= 1, "phase 3: a trickle of stars that never kneels")
	_free([pc, e])
