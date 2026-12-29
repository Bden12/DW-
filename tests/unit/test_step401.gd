extends TestCase
## Step 401: Aether Faults (GDD 11). The clock, the meter and the key; every map a seed can draw is walkable and fair;
## the built place runs on its tier and never writes a dungeon's record.


func _all() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(FaultRooms.DATA.keys())
	return out


func _open() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.overload_open = true
	return p


func test_clearing_every_room_fills_the_meter_without_elites() -> void:
	var f := FaultRun.new(3)
	check(not f.clear_room(), "nothing counts before it starts")
	f.start()
	for i in Tuning.FAULT_ROOMS - 1:
		check(not f.clear_room(), "room %d leaves it short" % i)
	check(f.clear_room(), "the last room fills it")
	eq(f.meter(), 1.0, "full")
	eq(f.state, FaultRun.State.WARDEN, "the Warden wakes")
	var g := FaultRun.new()
	g.start()
	var n := 0
	while not g.clear_room(20, 20):
		n += 1
	check(n + 1 >= Tuning.FAULT_ROOMS - 2, "no pile of Elites skips more than two rooms (%d cleared)" % (n + 1))


func test_falls_cost_more_each_time_and_the_clock_never_ends_the_run() -> void:
	var f := FaultRun.new()
	f.start()
	var a := f.fall()
	var b := f.fall()
	check(a > 0.0 and b > a, "the second costs more")
	near(f.left(), Tuning.fault_time() - a - b, 0.001, "off the clock")
	f.tick(Tuning.fault_time() * 2.0)
	eq(f.left(), 0.0, "never below zero")
	for i in Tuning.FAULT_ROOMS:
		f.clear_room()
	eq(f.finish(), 0, "too late: no tiers")
	eq(f.fall(), 0.0, "a fall after the Warden costs nothing")
	check(f.panel_text().contains("Closed"), "and it still closes")


func test_tiers_by_the_time_left() -> void:
	eq([0.0, 0.01, 0.19, 0.2, 0.39, 0.4, 1.0].map(FaultRun.tiers_for), [0, 1, 1, 2, 2, 3, 3])


func _closed(p: PlayerProgress, tier: int, seconds: float) -> FaultRun:
	var f := FaultRun.new(tier)
	f.start()
	f.tick(seconds)
	for i in Tuning.FAULT_ROOMS:
		f.clear_room()
	f.finish()
	f.settle(p)
	return f


func test_the_key_climbs_and_never_falls() -> void:
	var p := PlayerProgress.new()
	eq(FaultRun.key_of(p), 0, "shut before Overload")
	check(not FaultRun.give_key(p, 9), "and no key can be given")
	p.overload_open = true
	eq(FaultRun.key_of(p), 1, "the first tier comes with Overload")
	_closed(p, 1, 1.0)
	eq(p.fault_key, 4, "three tiers for a fast one")
	_closed(p, 4, Tuning.fault_time() + 1.0)
	eq([p.fault_key, p.fault_best], [4, 1], "a late one changes nothing")
	eq(_closed(p, 1, 5.0).climbed, 0, "a tier far below moves nothing")
	near(p.fault_time, 1.0, 0.01, "the better time stands")
	check(FaultRun.give_key(p, 7) and not FaultRun.give_key(p, 6), "only a higher key replaces it")
	eq(p.fault_key, 7)


func test_saved_and_older_saves_load() -> void:
	var p := _open()
	_closed(p, 5, 100.0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(SaveService.to_dict(p)))
	var q := SaveService.from_dict(d)
	eq([q.fault_key, q.fault_best, roundi(q.fault_time)], [8, 5, 100], "kept")
	d.erase("fault")
	var old := SaveService.from_dict(d)
	eq([old.fault_key, old.fault_best, FaultRun.key_of(old)], [0, 0, 1], "a save from before starts at tier 1")


func test_every_map_is_walkable_and_the_hall_fits_the_warden() -> void:
	var looks := {}
	var wardens := {}
	for s in 300:
		var from := _all().slice(0, 1 + s % FaultRooms.DATA.size())
		var pool := FaultWardens.pool(from + (FaultWardens.all().filter(func(id): return not id in FaultRooms.DATA) as Array[StringName]))
		var plan := FaultMap.make(s, from, Tuning.FAULT_ROOMS, pool)
		looks[plan.look] = true
		var l := TileLayout.new(plan.rows, plan.origin, 10.0, FaultMap.room_chars())
		var why := "seed %d" % s
		check(plan.rows.all(func(r): return r.length() == FaultMap.COLS and r[0] == "#" and r[-1] == "#"), why + ": walled in")
		check(l.rooms_are_rectangles(), why + ": rooms are rectangles")
		eq(plan.rooms.size(), Tuning.FAULT_ROOMS, why + ": the same number of rooms every time")
		var w := FaultWardens.row(plan.warden)
		wardens[plan.warden] = true
		check(plan.warden in pool, why + ": a boss you have beaten")
		check(plan.twist in w.twists, why + ": a twist it knows")
		var size := {"Spire Leviathan": Vector2.ONE * SpireLeviathan.ARENA_HALF, "Specimen Zero": SpecimenZero.HALF, "Astrarch": Astrarch.HALF,
			"Gloam Matriarch": Vector2.ONE * GloamMatriarch.ARENA_HALF, "Solarch": Vector2.ONE * 22.5}
		eq(l.room_size(FaultMap.WARDEN), size.get(w.kind, Vector2(15, 15)) * 2.0, why + ": the hall is its own size")
		var hall_door: float = l.room_doors(FaultMap.WARDEN).s[0]
		if w.kind == "Spire Leviathan":
			check(SpireLeviathan.pipe_points(Vector3.ZERO).all(func(pp): return pp.pos.z < 10.0 or absf(pp.pos.x - hall_door) > 4.0),
				why + ": no pipe over the hall's door")
		elif w.kind == "Solarch":
			check(absf(hall_door) > 4.0 and absf(DawnSanctum.COURT_EYES[1].at.x - hall_door) > 4.0, why + ": no mirror or sun-eye in the door")
		elif w.kind == "Specimen Zero":
			check(absf(SpecimenZero.EMITTER_AT.x - hall_door) > 4.0, why + ": the emitter is clear of the door")
		var start: Vector2i = l.find("E")[0]
		var hall := l.cell_of(l.room_center(FaultMap.WARDEN) + Vector3(1, 0, 1))
		check(not l.path(start, hall).is_empty(), why + ": the Warden can be reached")
		check(l.path(start, hall, func(c): return l.at(c.x, c.y) == FaultMap.GATE).is_empty(), why + ": only through its gate")
		for r in plan.rooms:
			var doors := l.room_doors(r.ch)
			eq([doors.get("n", []).size(), doors.get("s", []).size(), doors.has("e"), doors.has("w")], [1, 1, false, false], why + ": one way in, one out")
			check(doors.n != doors.s, why + ": the way winds")
			check(r.source in from, why + ": only from cleared dungeons")
			check(r.waves.size() >= 2 and r.waves.size() <= 3, why + ": two or three waves")
	eq(looks.size(), FaultRooms.DATA.size(), "every look turns up")
	eq(wardens.size(), FaultWardens.DATA.size(), "and every Warden")


func test_the_same_seed_draws_the_same_fault() -> void:
	eq(var_to_str(FaultMap.make(77, _all())), var_to_str(FaultMap.make(77, _all())))
	check(var_to_str(FaultMap.make(77, _all())) != var_to_str(FaultMap.make(78, _all())), "another seed, another Fault")


func test_every_dungeon_lends_known_fights_and_hazards() -> void:
	var d := FaultDungeon.new()
	for id in FaultRooms.DATA:
		check(OverloadLadder.dungeons(_cleared(id)).size() == 1, "%s is a real dungeon's records id" % id)
		var row: Dictionary = FaultRooms.DATA[id]
		for r in row.recipes:
			check(r in WagerWaves.RECIPES, "%s needs nothing from the ground" % r)
		for h in row.room + [row.path]:
			var n := d.lay(h, Vector3.ZERO, 0.0)
			check(n != null, "%s can be laid" % h)
	d.free()


func _cleared(id: StringName) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.record_clear(id, 100.0, Enums.Mode.NIGHTMARE)
	return p


func test_built_on_its_tier_with_clear_doors() -> void:
	var ids := _all()
	for s in ids.size():
		var d := FaultDungeon.new()
		d.prepare(12, 1000 + s, ids)
		d.plan.look = ids[s]   # each look once
		d.theme = FaultRooms.theme(ids[s])
		tree.root.add_child(d)
		check(d.dressing is LabDressing if ids[s] == Crucible.ID else not d.dressing.prop_points.is_empty(), "%s dresses it" % ids[s])
		eq([d.mode, d.overload, d.rooms.size()], [Enums.Mode.NIGHTMARE, 12, Tuning.FAULT_ROOMS + 1])
		eq(d.warden_room.room_id, &"boss")
		var spots: Array = []
		for list in [d.hazards, d.suns, d.stars]:
			for h in list:
				eq(h.overload, 12, "hazards are on the tier")
				if not d.warden_room.contains(h.position):   # the Solarch's court brings its own
					spots.append(h.position)
		eq(spots.size(), Tuning.FAULT_ROOMS * 2 + Tuning.FAULT_ROOMS - 1, "two a room, one a passage between rooms")
		for r in d.rooms:
			var c: Vector3 = r.position
			for at in spots:
				check(at.distance_to(c) > 4.0 or r == d.warden_room, "nothing burns where a fall puts you back")
				if not r.contains(at):
					continue
				for side in ["n", "s"]:
					for x in r.doors.get(side, []):
						var door := c + Vector3(x, 0, r.size.y * 0.5 * (-1.0 if side == "n" else 1.0))
						check(at.distance_to(door) > 4.0, "a hazard keeps off the doors")
		check(not d.warden_room.waves[0].any(func(e): return e.kind != d.warden().kind), "the Warden stands alone")
		d.free()


func test_a_full_meter_opens_the_gate_and_rests_what_is_left() -> void:
	var d := FaultDungeon.new()
	d.prepare(1, 5, _all())
	tree.root.add_child(d)
	d.fault.start()
	var gate_cell: Vector2i = d.layout.find(FaultMap.GATE)[0]
	check(d.is_blocked(gate_cell), "shut")
	var at := d.arrival_point()
	eq(d.checkpoint_position(), at, "a first fall goes back to the mouth")
	for i in 5:
		d._tally[d.rooms[i].room_id] = [9, 9]
		d._on_cleared(d.rooms[i])
	check(d.fault.meter() >= 0.9999 and d.gate.is_open and not d.is_blocked(gate_cell), "open")
	check(not d.rooms[5].is_physics_processing() and d.warden_room.is_physics_processing(), "the last room sleeps, the hall doesn't")
	near(d.checkpoint_position().z, d.rooms[4].position.z, 0.01, "a fall goes back to the last room cleared")
	d.free()
