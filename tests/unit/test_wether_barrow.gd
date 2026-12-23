extends TestCase
## Step 434 (PLAN-knellborn row K2; GDD 09 "Second floors"): the Wether Barrow. Its map, its three puzzles (the Lost Flock, the Grave
## Lanterns, the Rootways) and the stair that leads to it.


func _floor(m: Enums.Mode = Enums.Mode.HARD) -> WetherBarrow:
	var d := WetherBarrow.new()
	d.mode = m
	d.entry_level = 66
	d.rng.seed = 4
	TestCase.tree.root.add_child(d)
	return d


## As much of TestArena as a boss's death asks of UnderTrip.
class Scene:
	extends RefCounted
	var dungeon: DungeonBase
	var hud = null
	func current_def() -> RegionDef:
		return RegionDef.gloamfen()


func _reach(d: WetherBarrow, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dv
			if not seen.has(n) and d.layout.is_floor(n.x, n.y) and not d.is_blocked(n):
				seen[n] = true
				todo.append(n)
	return seen


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


# --- The floor ----------------------------------------------------------------------------------------------

func test_the_map_and_its_pieces() -> void:
	var d := _floor()
	check(d.layout.rooms_are_rectangles(), "rooms are rectangles")
	eq(d.rooms.size(), 4, "three sealing rooms and the boss hall")
	eq(d.triggers.size(), 2, "two path ambushes")
	eq(d.chimes.size(), 3, "three chimes")
	eq(d.secret_walls.size(), 2, "two secrets")
	check(d.chests.size() >= 6, "a chest behind each puzzle and secret (%d)" % d.chests.size())
	var kinds := {}
	for h in d.hazards:
		kinds[h.kind] = true
		check(d.layout.is_floor(d.layout.cell_of(h.position).x, d.layout.cell_of(h.position).y), "a hazard lies on the floor at %s" % h.position)
	eq(kinds.size(), 3, "pools, roots and spores")
	var foes := {}
	for r in d.rooms + d.triggers:
		for w in r.waves:
			for e in w:
				foes[e.kind] = true
	check(foes.size() >= 7, "at least seven kinds (%s)" % [foes.keys()])
	eq(d.boss_room.level_bonus, Tuning.KB_FLOOR_LEVELS + 3, "the boss stands over its floor")
	for r in [d.hall, d.fold_room, d.ways_room]:
		eq(r.level_bonus, Tuning.KB_FLOOR_LEVELS, "%s: over the floor above" % r.room_id)
	for c in d.chimes + d.chests:
		check(d.layout.is_floor(d.layout.cell_of(c.position).x, d.layout.cell_of(c.position).y), "%s stands on the floor" % c)
	for p in d.find_child("BarrowProps", false, false).points:
		check(not d.chests.any(func(c): return c.position.distance_to(p) < 1.5), "no prop on a chest")
	d.free()


func test_each_puzzle_guards_its_chime() -> void:
	var d := _floor()
	var start: Vector2i = d.layout.find("E")[0]
	var sees := func(room: String) -> bool: return _reach(d, start).has(d.layout.cell_of(d.layout.room_center(room)))
	for room in ["H", "F", "R", "L"]:
		check(sees.call(room), "%s is open from the start" % room)
	for room in ["C", "S", "U", "M", "N", "V"]:
		check(not sees.call(room), "%s is behind something" % room)
	d.flock_gate.open()
	check(sees.call("C") and not sees.call("S"), "the flock opens its chamber and no other")
	d.ways_gate.open()
	check(sees.call("S") and not sees.call("M"), "the sap opens the third; the great door is still shut")
	d.chimes[1].interact(null)
	check(d.back_gate.is_open and d.graves.done, "the graves' chime makes the plot safe and opens the way round it")
	d.chimes[0].interact(null)
	check(not d.boss_gate.is_open, "two chimes are not enough")
	d.chimes[2].interact(null)
	check(sees.call("M"), "three chimes open the great door")
	d.free()


func test_a_live_puzzle_is_framed_whole() -> void:
	var d := _floor()
	eq(d.puzzle_frame(d.ways.position), [], "asleep: the room's own camera")
	d.ways.wake()
	d.flock.wake()
	eq(d.puzzle_frame(d.ways.position + Vector3(0, 0, 3))[0], d.ways.position)
	eq(d.puzzle_frame(d.flock.position)[0], d.flock.position)
	var last := -INF
	for leg in 3:
		var f := d.puzzle_frame(d.graves.position + GraveLanterns.lamp_point(leg))
		check(f[0].x > last and f[1].x <= 20.0, "a stretch at a time (%s)" % [f])
		last = f[0].x
	d.ways.done = true
	eq(d.puzzle_frame(d.ways.position), [], "solved: let go")
	d.free()


# --- The Lost Flock ----------------------------------------------------------------------------------------

func _flock() -> LostFlock:
	var f := LostFlock.new()
	TestCase.tree.root.add_child(f)
	return f


func test_the_flock_sleeps_then_runs_from_you() -> void:
	var f := _flock()
	var at: Vector3 = f.lambs[0].at
	f.advance(0.1, [at + Vector3(3, 0, 0)])
	eq(f.lambs[0].at, at, "asleep until the room is won")
	f.wake()
	for i in 10:
		f.advance(0.05, [at + Vector3(4, 0, 0)])
	check(f.lambs[0].at.x < at.x, "it trots away from you")
	eq(f.bolts, 0, "a proper distance: no bolt")
	f.advance(0.05, [f.lambs[0].at + Vector3(1.0, 0, 0)])
	check(f.bolts >= 1, "crowded, it bolts")
	check(not f.lambs.any(func(l): return l.node is Enemy), "lambs are no enemies")
	f.free()


func test_the_flock_can_be_driven_in_and_never_leaves_the_yard() -> void:
	for s in 4:
		var f := _flock()
		f.wake()
		var me := Vector3(12, 0, -4.0 + 3.0 * s)
		var t := 0.0
		while not f.done and t < 240.0:
			var to := f.herd_spot(me) - me
			me = f._keep_out(me + to.limit_length(5.5 * 0.05))   # the hurdles stop you too
			f.advance(0.05, [me])
			t += 0.05
			for l in f.lambs:
				if absf(l.at.x) > f.half.x or absf(l.at.z) > f.half.y:
					check(false, "out of the yard at %s" % l.at)
		check(f.done, "all six in by %.0f s (start %d; %d in, %d bolts)" % [t, s, f.count_in(), f.bolts])
		check(t < 150.0, "in a fair time (%.0f s)" % t)
		f.free()


func test_a_cornered_lamb_gets_out_by_itself() -> void:
	var f := _flock()
	f.wake()
	var l: LostFlock.Lamb = f.lambs[0]
	l.at = Vector3(14.4, 0, 11.9)
	for i in 200:
		f.advance(0.05, [Vector3(10.5, 0, 8.5)])
	check(l.at.distance_to(Vector3(14.4, 0, 11.9)) > 4.0, "it slipped out along the wall (%s)" % l.at)
	f.free()


# --- The Grave Lanterns ------------------------------------------------------------------------------------

func test_every_safe_way_is_whole_and_crosses_its_stretch() -> void:
	for s in 40:
		var ways := GraveLanterns.compose(_rng(s))
		eq(ways.size(), 3)
		for k in 3:
			var way: Array = ways[k]
			eq(way[0].x, GraveLanterns.LEGS[k][0], "starts at the first hollow column")
			check(way[-1].x == GraveLanterns.LEGS[k][1], "ends at the last")
			check(way.size() >= 7, "and winds (%d slabs)" % way.size())
			for i in range(1, way.size()):
				eq(absi(way[i].x - way[i - 1].x) + absi(way[i].y - way[i - 1].y), 1, "each slab touches the last")
				check(way[i].y >= 1 and way[i].y <= GraveLanterns.ROWS - 2, "off the edges")
			var span: float = (GraveLanterns.LEGS[k][1] - GraveLanterns.LEGS[k][0] + 1) * GraveLanterns.SLAB
			check(span <= 20.0, "a stretch fits the screen (%.0f m)" % span)
	for k in 3:
		check(not GraveLanterns.is_hollow_col(GraveLanterns.cell_at(GraveLanterns.lamp_point(k)).x), "each lantern stands on whole ground")


func test_a_hollow_slab_hisses_then_bursts_and_the_way_never_does() -> void:
	var d := _floor()
	var g := d.graves
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	pc.max_hp = 1000.0
	pc.hp = 1000.0
	for w in g.paths:
		for c in w:
			pc.global_position = g.to_global(GraveLanterns.centre(c))
			g.advance(1.0, [pc])
	eq(g.bursts, 0, "the way is safe")
	eq(pc.hp, 1000.0)
	var bad := Vector2i(g.paths[0][0].x, 0)
	pc.global_position = g.to_global(GraveLanterns.centre(bad)) + Vector3(0, 1.0, 0)
	g.advance(0.1, [pc])
	check(g._hiss.is_empty(), "jumped over: nothing")
	pc.global_position.y = 0.0
	g.advance(0.01, [pc])
	eq(pc.hp, 1000.0, "a hiss first")
	g.advance(GraveLanterns.HISS + 0.01, [pc])
	eq(g.bursts, 1, "then it bursts")
	check(pc.hp < 1000.0 and pc.hp > 700.0, "a share of max HP (%s)" % pc.hp)
	check(pc.statuses.has(Enums.Status.POISON), "and poison")
	g.open_all()
	g.advance(2.0, [pc])
	eq(g.bursts, 1, "rung through, the plot is safe")
	pc.free()
	d.free()
	for n in TestCase.tree.root.get_children():   # the damage numbers
		if n is Label3D:
			n.free()


func test_the_lamb_shows_the_way_then_it_goes_dark() -> void:
	var d := _floor()
	var g := d.graves
	for leg in 3:
		g.light(leg)
		var seen := []
		for i in 400:
			g.advance(0.02, [])
			for c in g._glow:
				if not seen.has(c):
					seen.append(c)
		eq(seen, g.way_shown(leg), "stretch %d: every slab of the way in turn, and no other" % leg)
		check(g._glow.is_empty() and g._run.is_empty(), "dark again")
	eq(g.way_shown(2)[0], g.paths[2][-1], "the third comes from the far side")
	d.free()


# --- The Rootways ------------------------------------------------------------------------------------------

func test_every_board_can_be_solved_and_none_starts_solved() -> void:
	for s in 60:
		var b := Rootways.compose(_rng(s))
		eq(b.shape.size(), Rootways.COLS * Rootways.ROWS, "twelve stumps")
		check(not Rootways.flows(b).ok, "board %d is not solved as it lies" % s)
		eq(b.galls.size(), 2)
		check(b.galls[0] != b.galls[1], "two galls")
		for a in b.answer:
			b.turn[a[0]] = a[1]
		check(Rootways.flows(b).ok, "board %d: its answer works" % s)
		check(b.answer.size() >= Rootways.MIN_WAY, "a way worth finding")


func test_sap_runs_live_spills_at_a_break_and_must_wash_both_galls() -> void:
	var d := _floor()
	var w := d.ways
	w.open_tap()
	check(w.sap.is_empty(), "asleep until its room is won")
	d.ways_room.cleared.emit(d.ways_room)
	for a in w.answer:
		while w.stumps[a[0]].turned != a[1]:
			w.stumps[a[0]].interact(null)
	var last: Vector2i = w.answer[-1][0]
	w.stumps[last].interact(null)   # broken at the last stump
	w.open_tap()
	check(not w.tap.enabled, "one run at a time")
	var first: RootStump = w.stumps[Rootways.START]
	var was := first.turned
	first.interact(null)
	eq(first.turned, was, "a stump with sap in it won't turn")
	while w.stumps[last].turned != w.answer[-1][1]:
		w.stumps[last].interact(null)   # mended ahead of the sap
	for i in 400:
		w.advance(0.1)
	check(w.done and d.ways_gate.is_open, "it reaches the bell")
	eq(w.spills, 0)
	d.free()


func test_a_spill_costs_leeches_but_not_the_board() -> void:
	var d := _floor()
	var w := d.ways
	d.ways_room.cleared.emit(d.ways_room)
	var before := w.stumps.values().map(func(s): return s.turned)
	for k in 4:
		w.open_tap()
		for i in 400:
			w.advance(0.1)
	eq(w.spills, 4, "it starts unsolved, so it spills")
	eq(w.stumps.values().map(func(s): return s.turned), before, "the stumps stay as you left them")
	check(w.tap.enabled, "and you may try again")
	check(d.spilled_leeches.size() <= WetherBarrow.SPILL_MAX, "never more than a handful")
	check(d.spilled_leeches.all(func(e): return e.reward_mult == 0.0), "worth nothing: no farming a wrong answer")
	d.free()


# --- The way down -----------------------------------------------------------------------------------------

func test_the_hollow_knows_its_lower_floor() -> void:
	var g := RegionDef.gloamfen()
	check(g.lower != null and g.dungeon(UnderTrip.KEY) == g.lower, "the Hollow has one")
	check(g.lower.dungeon_script == WetherBarrow and g.lower.records_id == WetherBarrow.ID, "the Wether Barrow")
	check(Records.TIMES.has(WetherBarrow.ID), "its clears are ranked")
	check(not g.dungeons.has(g.lower), "and it is not one of the region's dungeons")
	# The stair stands clear of the Matriarch's pillars and of the portal.
	var at: Vector3 = Vector3(0, 0, 9.0) + UnderTrip.STAIR_AT[BlightrootHollow.ID]
	for p in GloamMatriarch.pillar_points(Vector3.ZERO):
		check(at.distance_to(p) > 4.5, "clear of the pillar at %s" % p)
	check(at.distance_to(Vector3(0, 0, 9)) > 6.0 and absf(at.x) < 12.0, "clear of the portal and the tide")


func test_the_matriarchs_death_opens_the_stair() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var up := BlightrootHollow.new()
		up.mode = m
		up.entry_level = 66
		TestCase.tree.root.add_child(up)
		var arena := Scene.new()
		arena.dungeon = up
		var toad: Enemy = SliceContent.make_enemy("Gloam Matriarch")
		toad.setup("Gloam Matriarch", 66, Enums.Variant.NORMAL, 0, m)
		UnderTrip.after_kill(arena, toad, [], Vector3.ZERO)
		eq(up.find_children("*", "UnderStair", true, false).size(), 0, "no portal yet, no stair")
		up.open_portal()
		UnderTrip.after_kill(arena, toad, [], Vector3.ZERO)
		var stairs := up.get_children().filter(func(c): return c is UnderStair)
		eq(stairs.size(), 1 if m == Enums.Mode.HARD else 0, "from Hard up (mode %d)" % m)
		if m == Enums.Mode.HARD:
			eq(stairs[0].floor_name, "the Wether Barrow")
			var c := up.layout.cell_of(stairs[0].position)
			check(up.layout.is_floor(c.x, c.y), "on the hall's floor")
		toad.free()
		up.free()
