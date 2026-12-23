extends TestCase
## Step 445 (PLAN-knellborn row K4; GDD 09 "Second floors"): the Nadir. Its map, its three puzzles (the Unseen Bridge, the Three Rings, the Eclipse
## Walk) and the stair that leads to it from the Orrery's mended disc.

const WALK := 5.1      # m/s, a player at a walk


func _floor(m: Enums.Mode = Enums.Mode.HARD, s := 4) -> Nadir:
	var d := Nadir.new()
	d.mode = m
	d.entry_level = 86
	d.rng.seed = s
	TestCase.tree.root.add_child(d)
	return d


func _reach(d: Nadir, from: Vector2i) -> Dictionary:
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


func _player() -> PlayerController:
	var p := PlayerController.new()
	p.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(p)
	p.max_hp = 1000.0
	p.hp = 1000.0
	own(p)
	return p


# --- The floor ----------------------------------------------------------------------------------------------

func test_the_map_and_its_pieces() -> void:
	var d := _floor()
	check(d.layout.rooms_are_rectangles(), "rooms are rectangles")
	eq(d.rooms.size(), 4, "three sealing rooms and the boss hall")
	eq(d.triggers.size(), 2, "two path ambushes")
	eq(d.chimes.size(), 3, "three chimes")
	eq(d.secret_walls.size(), 2, "two secrets")
	check(d.chests.size() >= 6, "a chest behind each puzzle and secret (%d)" % d.chests.size())
	check(d.suns.size() > 0 and d.moons.size() > 0 and d.stars.size() > 0, "all three of the Citadel's sets")
	for h in d.suns + d.moons + d.stars:
		check(d.layout.is_floor(d.layout.cell_of(h.position).x, d.layout.cell_of(h.position).y), "a hazard lies on the floor at %s" % h.position)
	var foes := {}
	for r in d.rooms + d.triggers:
		for w in r.waves:
			for e in w:
				foes[e.kind] = true
	check(foes.size() >= 8, "at least seven kinds and the boss (%s)" % [foes.keys()])
	eq(d.boss_room.level_bonus, Tuning.KB_FLOOR_LEVELS + 3, "the boss stands over its floor")
	for r in [d.hall, d.roost, d.rings_room]:
		eq(r.level_bonus, Tuning.KB_FLOOR_LEVELS, "%s: over the floor above" % r.room_id)
	for c in d.chimes + d.chests:
		check(d.layout.is_floor(d.layout.cell_of(c.position).x, d.layout.cell_of(c.position).y), "%s stands on the floor" % c)
	for wp in d.route():
		var cell := d.layout.cell_of(wp.at)
		check(d.layout.is_floor(cell.x, cell.y) and (d.layout.at(cell.x, cell.y) != "f" or d.bridge.holds(wp.at - d.bridge.position)),
			"the bot's way stays on the floor at %s" % wp.at)
	d.free()


func test_each_puzzle_guards_its_chime() -> void:
	var d := _floor()
	var start: Vector2i = d.layout.find("E")[0]
	var sees := func(room: String) -> bool: return _reach(d, start).has(d.layout.cell_of(d.layout.room_center(room)))
	for room in ["H", "W", "O", "A", "S"]:
		check(sees.call(room), "%s is open from the start" % room)
	for room in ["C", "D", "U", "M", "N", "V"]:
		check(not sees.call(room), "%s is behind something" % room)
	d.rings_gate.open()
	check(sees.call("D") and not sees.call("M"), "the light opens its chamber; the great door is still shut")
	check(d.is_blocked(d.layout.find("d")[0]), "the way round is barred from the hub's side")
	d.chimes[2].interact(null)
	check(d.back_gate.is_open and d.walk.stopped, "the walk's chime puts its star out and opens the way round it")
	d.chimes[0].interact(null)
	check(d.bridge.done, "the bridge's chime keeps the glass lit")
	check(not d.boss_gate.is_open, "two chimes are not enough")
	d.chimes[1].interact(null)
	check(sees.call("M"), "three chimes open the great door")
	d.free()


func test_a_live_puzzle_is_framed_whole() -> void:
	var d := _floor()
	eq(d.puzzle_frame(d.rings.position), [], "asleep: the room's own camera")
	d.rings.wake()
	eq(d.puzzle_frame(d.rings.position + Vector3(0, 0, 3))[0], d.rings.position)
	var z := INF
	for leg in 3:
		var f := d.puzzle_frame(d.bridge.position + UnseenBridge.centre(leg, Vector2i(3, 2)))
		check(f[0].z < z and f[1].x <= 24.0, "a stretch at a time (%s)" % [f])
		z = f[0].z
	var x := -INF
	for u in [5.0, 38.0, 60.0]:
		var f := d.puzzle_frame(d.walk.position + EclipseWalk.at_u(u))
		check(f[0].x > x and f[1].x <= 24.0, "a stretch at a time (%s)" % [f])
		x = f[0].x
	d.rings.done = true
	d.walk.stop()
	d.bridge.open_all()
	for at in [d.rings.position, d.walk.position, d.bridge.position + UnseenBridge.centre(1, Vector2i(3, 2))]:
		eq(d.puzzle_frame(at), [], "solved: let go")
	d.free()


# --- The Unseen Bridge ------------------------------------------------------------------------------------------

func test_every_way_over_holds_together() -> void:
	for s in 60:
		var ways := UnseenBridge.compose(rng(s))
		eq(ways.size(), 3)
		for leg in 3:
			var way: Array = ways[leg]
			eq(way[0].y, 0, "seed %d starts at its ledge" % s)
			eq(way[-1].y, UnseenBridge.ROWS - 1, "and ends at the next")
			var seen := {}
			var turns := 0
			for i in way.size():
				var c: Vector2i = way[i]
				check(c.x >= 0 and c.x < UnseenBridge.COLS and not seen.has(c), "seed %d: inside, never twice" % s)
				seen[c] = true
				if i > 0:
					eq(absi(c.x - way[i - 1].x) + absi(c.y - way[i - 1].y), 1, "seed %d: an edge shared" % s)
					turns += absi(c.x - way[i - 1].x)
			check(turns >= 5, "seed %d: never a straight way (%d)" % [s, turns])
		var third: Array = ways[2]
		check(third.any(func(c): return not third.has(UnseenBridge.fold(c))), "seed %d: walking the folded echo as it shows drops you" % s)


func _bridge(s := 5) -> UnseenBridge:
	var b := UnseenBridge.new()
	b.paths = UnseenBridge.compose(rng(s))
	TestCase.tree.root.add_child(b)
	b.set_physics_process(false)
	return b


func test_the_echo_shows_the_way_and_the_third_shows_it_folded() -> void:
	var b := _bridge()
	var lit := func(): return b._slabs.keys().filter(func(k): return b._slabs[k].node.visible)
	eq(lit.call(), [], "nothing shows before a bell")
	for leg in 3:
		b.ring(leg)
		var seen := {}
		var ghosts := {}
		for i in 200:
			b.advance(0.05, [])
			for k in lit.call():
				seen[k] = true
			for k in b._ghosts:
				if b._ghosts[k].node.visible:
					ghosts[Vector2i(k.y, k.z)] = true
		if leg < 2:
			eq(seen.size(), b.paths[leg].size(), "stretch %d: every slab of it, and no other" % leg)
			eq(ghosts.size(), 0)
		else:
			eq(seen.size(), 0, "the folded echo never shows the slabs themselves")
			eq(ghosts.size(), b.paths[2].size())
			for c in b.paths[2]:
				check(ghosts.has(UnseenBridge.fold(c)), "but each one's mirror image")
		eq(lit.call(), [], "and dark again")
	for n in b.find_children("*", "StaticBody3D", true, false):
		check(n.has_meta(UnseenBridge.HIDDEN) and n.has_meta(Projectile.SHOTS_PASS), "your landing marker does not give a slab away")
	b.free()


func test_a_fall_costs_a_little_and_returns_you_to_the_last_ledge() -> void:
	var b := _bridge()
	var p := _player()
	p.global_position = UnseenBridge.ledge(1)
	b.advance(0.05, [p])
	p.global_position = UnseenBridge.centre(1, Vector2i(2, 3)) + Vector3(0, UnseenBridge.FALL_Y - 0.2, 0)
	b.advance(0.05, [p])
	eq(b.falls, 1)
	check(p.hp < 1000.0 and p.hp > 800.0, "a little (%.0f)" % p.hp)
	check(p.global_position.distance_to(UnseenBridge.ledge(1)) < 1.5, "back on the ledge it left (%s)" % p.global_position)
	b.ring(1)
	check(not b._echo.is_empty(), "and the bell rings again")
	p.global_position = UnseenBridge.centre(1, b.paths[1][0])
	b.advance(0.05, [p])
	check(b._slabs[Vector3i(1, b.paths[1][0].x, 0)].node.visible, "the slab under you shows")
	b.free()


# --- The Three Rings ----------------------------------------------------------------------------------------------

func test_every_board_can_be_solved_and_none_starts_so() -> void:
	for s in 80:
		var b := ThreeRings.compose(rng(s))
		check(not ThreeRings.is_solved(b.turn), "seed %d starts apart" % s)
		var n := 0
		for l in 3:
			for k in b.answer[l]:
				n += 1
				for r in ThreeRings.PULLS[l]:
					b.turn[r] = (b.turn[r] + 1) % ThreeRings.NOTCHES
		check(ThreeRings.is_solved(b.turn) and n >= 4 and n <= 8, "seed %d: its answer, %d pulls" % [s, n])


func test_the_rings_turn_and_a_wrong_pull_costs_nothing() -> void:
	var r := ThreeRings.new()
	r.board = ThreeRings.compose(rng(3))
	TestCase.tree.root.add_child(r)
	r.set_physics_process(false)
	r.pull(0)
	eq(r.pulls, 0, "asleep")
	r.wake()
	var rang := [false]
	r.solved.connect(func(): rang[0] = true)
	var pull := func(i: int):
		r.pull(i)
		r.advance(ThreeRings.TURN_TIME + 0.01, [])
	for k in 4:                                  # wrong pulls first
		pull.call(k % 3)
	check(not r.done, "a wrong start")
	var wanted: Array = r.board.answer.duplicate()
	for i in 3:
		for k in wanted[i]:
			pull.call(i)
	check(rang[0] and r.done, "solved from wherever the wrong ones left it")
	check(r.levers.all(func(l): return not l.enabled), "and the levers let go")
	r.free()


func test_a_comet_stings_and_can_be_jumped() -> void:
	var r := ThreeRings.new()
	r.board = ThreeRings.compose(rng(3))
	TestCase.tree.root.add_child(r)
	r.set_physics_process(false)
	r.wake()
	var p := _player()
	p.global_position = ThreeRings.at(ThreeRings.RADII[1], r.comets[1]) + Vector3(0, 0.9, 0)
	r.advance(0.01, [p])
	eq(p.hp, 1000.0, "over it: unhurt")
	p.global_position.y = 0.0
	r.advance(0.01, [p])
	check(p.hp < 1000.0 and p.hp > 800.0, "it stings (%.0f)" % p.hp)
	for l in ThreeRings.LEVERS:
		for rad in ThreeRings.RADII:
			check(absf(Vector2(l.x, l.z + 1.2).length() - rad) > ThreeRings.COMET_R + 0.3, "no comet runs where you pull a lever")
	r.free()


# --- The Eclipse Walk -----------------------------------------------------------------------------------------------

func _walk() -> EclipseWalk:
	var w := EclipseWalk.new()
	TestCase.tree.root.add_child(w)
	w.set_physics_process(false)
	return w


## Someone who follows the shade: they stand at a point until the next one is covered.
func test_a_walker_can_cross_in_the_shade_unhurt() -> void:
	for start in 7:
		var w := _walk()
		w.clock = start * 1.9
		var p := _player()
		var way := EclipseWalk.stations()
		p.global_position = way[0]
		var i := 0
		var t := 0.0
		while i < way.size() - 1 and t < 90.0:
			if EclipseWalk.shaded(way[i + 1], w.clock + 0.2):
				i += 1
			while p.global_position.distance_to(way[i]) > 0.1 and t < 90.0:
				p.global_position = p.global_position.move_toward(way[i], WALK / 60.0)
				w.advance(1.0 / 60.0, [p])
				t += 1.0 / 60.0
			w.advance(1.0 / 60.0, [p])
			t += 1.0 / 60.0
		eq(p.hp, 1000.0, "start %d: unhurt" % start)
		check(t < 60.0, "start %d: in %.0f s" % [start, t])
		w.free()


func test_the_light_waits_then_burns_until_you_find_the_shade() -> void:
	var w := _walk()
	var p := _player()
	p.global_position = EclipseWalk.at_u(15.0, 4.6)      # beside the drifting shades' track
	w.advance(EclipseWalk.GRACE * 0.8, [p])
	eq(p.hp, 1000.0, "a moment to get back")
	w.advance(EclipseWalk.GRACE * 0.3, [p])
	check(p.hp < 1000.0 and p.hp > 800.0, "it burns (%.0f)" % p.hp)
	check(p.statuses.has(Enums.Status.BURN), "and it leaves you alight")
	var hp := p.hp
	p.global_position = EclipseWalk.at_u(26.0)
	for k in 20:
		w.advance(0.1, [p])
	eq(p.hp, hp, "a rest is always shaded")
	p.global_position = EclipseWalk.at_u(15.0, 4.6)
	w.stop()
	w.advance(3.0, [p])
	eq(p.hp, hp, "the star out: nothing burns")
	w.free()


# --- The way down, and the floor's own look -------------------------------------------------------------------------------

func test_the_floor_is_lit_by_its_own_kit() -> void:
	var d := _floor(Enums.Mode.VERY_HARD, 9)
	var props: NadirDressing = d.find_child("NadirProps", false, false)
	for kind in ["armillary", "chart", "telescope", "bobs", "roost", "globe", "lamp"]:
		check(props.counts.get(kind, 0) > 0, "%s somewhere (%s)" % [kind, props.counts])
	for p in props.points:
		check(not (d.chests + d.chimes).any(func(c): return c.position.distance_to(p) < 1.5), "no prop on a chest or a chime")
	d.free()


func test_it_hangs_under_the_orrery() -> void:
	var def := RegionDef.skyreach()
	eq(def.lower.dungeon_script, Nadir)
	check(not def.dungeons.has(def.lower), "never one of the region's own dungeons")
	eq(def.dungeon("citadel").records_id, &"orrery_citadel")
	check(UnderTrip.STAIR_AT.has(&"orrery_citadel"), "its stair has a place")


## The Sovereign's third phase drops the orrery's floor; its death mends it. The stair has to stand on something, clear of the portal and the rings.
func test_the_stair_stands_on_the_mended_disc() -> void:
	var d := OrreryCitadel.new()
	d.mode = Enums.Mode.HARD
	TestCase.tree.root.add_child(d)
	d.shatter()
	d.mend()
	var portal := d.open_portal()
	var at: Vector3 = portal.position + UnderTrip.STAIR_AT[&"orrery_citadel"]
	var off := at - d.arena_center()
	var r := Vector2(off.x, off.z).length()
	check(r > OrreryCitadel.RING_RADII[2] + 1.5 and r < OrreryCitadel.ARENA_RADIUS - 1.5, "between the outer ring's band and the edge (%.1f m)" % r)
	check(at.distance_to(portal.position) > 6.0, "clear of the portal")
	for corner in [Vector3.ZERO, Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)]:
		var held := false
		for n in d.get_children():
			if n is StaticBody3D and n.collision_layer != 0:
				for cs in n.get_children():
					if cs is CollisionShape3D and cs.shape is BoxShape3D:
						var l: Vector3 = at + corner + Vector3(0, -0.2, 0) - n.position - cs.position
						held = held or (absf(l.x) <= cs.shape.size.x * 0.5 and absf(l.y) <= cs.shape.size.y * 0.5 and absf(l.z) <= cs.shape.size.z * 0.5)
		check(held, "there is floor under it at %s" % (at + corner))
	d.free()
