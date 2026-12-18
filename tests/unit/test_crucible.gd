extends TestCase
## Step 233 (PLAN-region3 row R3-13): the Crucible's map, wings, generators, lift, security sweeps, secrets and route.
## R3-14 adds the Reactor Climb, the combination room's puzzle, events, dressing and the full bot route.


func _crucible(m: Enums.Mode = Enums.Mode.NORMAL) -> Crucible:
	var d := Crucible.new()
	d.mode = m
	d._build()
	return d


func _reach(d: Crucible, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	var land: Vector2i = d.layout.find("<")[0]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dv
			if seen.has(n) or not d.layout.is_floor(n.x, n.y) or d.is_blocked(n):
				continue
			seen[n] = true
			todo.append(n)
		if d.layout.at(c.x, c.y) == ">" and not seen.has(land):   # the lift car carries you down
			seen[land] = true
			todo.append(land)
	return seen


func _has_room(d: Crucible, seen: Dictionary, ch: String) -> bool:
	return seen.has(d.layout.room_rect(ch).position)


func test_layout_parses_with_rectangle_rooms_and_the_plans_size() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var l := Crucible.make_layout(m)
		check(l.rooms_are_rectangles(), "rooms are rectangles (%s)" % Enums.MODE_NAMES[m])
		for ch in "AqBCDuHInmNlFGQOUzM":
			check(not l.find(ch).is_empty(), "room %s is on the map" % ch)
		eq(l.find("h").is_empty(), m < Enums.Mode.HARD, "the Elite room exists on Hard only")
	var l := Crucible.make_layout(Enums.Mode.NORMAL)
	var walk := 0
	for r in Crucible.MAP.size():
		for c in String(Crucible.MAP[0]).length():
			if l.is_floor(c, r) and l.at(c, r) != "f":
				walk += 1
	check(walk >= 560 and walk <= 700, "about 600 open cells (the plan said about 560; got %d)" % walk)
	eq(l.find("e").size(), 6, "six event spots for R3-14")
	for c in l.find("e"):
		for dr in [-1, 0, 1]:
			for dc in [-1, 0, 1]:
				check(l.is_floor(c.x + dc, c.y + dr) and not l.at(c.x + dc, c.y + dr) in Crucible.ROOM_CHARS,
					"event spot %s sits in a 3x3 alcove" % str(c))
	eq(l.find("q").size() + l.find("u").size() + l.find("z").size(), 27, "three 3x3 shrines")
	eq(l.find("E").size(), 1, "one entrance")
	eq(l.find("P").size(), 1, "one patrol")
	# The Climb's pool is one rectangle (R3-14's course fills it).
	var f := l.find("f")
	eq(f.size(), 35, "the Climb's pool is 7 x 5")


func test_markers_and_secrets_never_clash() -> void:
	for ch in FloorHazard.MARKERS:
		check(not ch in Crucible.ROOM_CHARS, "%s is a swamp marker, not a room" % ch)
		check(not Crucible.SECRETS.has(ch), "%s is not a secret passage" % ch)
	var marks := {}
	for mark in Crucible.SECRETS:
		marks[mark] = true
		check(Crucible.SECRETS[mark] in Crucible.ROOM_CHARS, "secret %s hides a room" % mark)
	eq(marks.size(), 4, "four distinct secret passages")
	var l := Crucible.make_layout(Enums.Mode.HARD)
	for mark in Crucible.SECRETS:
		eq(l.find(mark).size(), 1, "one passage %s" % mark)


func test_wings_open_in_order_and_the_gantry_waits_for_the_climb() -> void:
	var d := _crucible()
	var start: Vector2i = d.layout.find("E")[0]
	var seen := _reach(d, start)
	for ch in "AqBCDu":
		check(_has_room(d, seen, ch), "room %s is open from the start (wing 1)" % ch)
	for ch in "HIFGNQOU":
		check(not _has_room(d, seen, ch), "room %s is shut at first" % ch)
	check(seen.has(d.layout.find("g")[0] + Vector2i(0, 1)), "the atrium reaches the north door")
	d.generators[0].finish_turn()
	check(d.started[0] and d.north_door.is_open, "generator 1 opens the north door (forced backtrack 1)")
	seen = _reach(d, start)
	for ch in "HIFGNl":
		if ch == "l":
			continue
		check(_has_room(d, seen, ch), "room %s opens with generator 1" % ch)
	check(not _has_room(d, seen, "O"), "the key door shuts the Reactor")
	d.key_door.is_open = true
	seen = _reach(d, start)
	check(_has_room(d, seen, "Q") and _has_room(d, seen, "O"), "the Override Key opens the safe room and the lobby")
	check(not _has_room(d, seen, "U"), "the gantry waits for the Reactor Climb (R3-14)")
	check(not seen.has(d.layout.find(">")[0]), "the lift car is shut until generator 3")
	d.free()


func test_generators_lower_the_lift_and_wake_their_wings() -> void:
	var d := Crucible.new()
	TestCase.tree.root.add_child(d)
	eq(d.generators.size(), 3, "three generators")
	eq(d.stages_lowered(), 0, "the lift starts at the top")
	var dormant := 0
	for l in d.lasers:
		if String(l.tag).begins_with("rearm_"):
			check(not l.active, "%s sleeps until its generator starts" % l.tag)
			dormant += 1
	check(dormant >= 7, "the wings' re-armed gates are placed (%d)" % dormant)
	var center: Vector2i = d.layout.find(">")[0]
	check(d.is_blocked(center + Vector2i(2, 0)), "the outer ring of the shaft is shut")
	d._start_generator(0)
	eq(d.stages_lowered(), 1, "generator 1 lowers one stage")
	check(not d.is_blocked(center + Vector2i(2, 0)) and d.is_blocked(center + Vector2i(1, 0)), "stage 1 opens the ring, not the inside")
	for l in d.lasers:
		if l.tag == &"rearm_1":
			check(l.active, "generator 1 re-arms wing 1's lasers")
		elif String(l.tag).begins_with("rearm_"):
			check(not l.active, "the other wings sleep on")
	check(d.deployed >= 2, "generator 1 deploys Sentries")
	d._start_generator(1)
	check(not d.is_blocked(center + Vector2i(1, 0)), "generator 2 makes the lift a shortcut across the atrium")
	check(d.is_blocked(center), "the car itself waits")
	eq(d.stages_lowered(), 2, "two stages lowered")
	d._start_generator(2)
	check(not d.is_blocked(center) and d.lift_down.lock_text == "", "generator 3 wakes the lift car")
	d.queue_free()


func test_security_sweeps_sleep_until_their_room_seals() -> void:
	var d := _crucible()
	eq(d.sweeps.size(), 4, "four sweep rooms on Normal")
	var kinds := []
	for id in [&"lab1", &"lab2", &"cryo", &"reactor"]:
		check(d.sweeps.has(id), "room %s has a sweep" % id)
		check(not d.sweeps[id].active, "its sweep sleeps")
		kinds.append(d.sweeps[id].kind)
	eq(kinds, [LaserHazard.Kind.SCAN, LaserHazard.Kind.TWIN, LaserHazard.Kind.CROSS, LaserHazard.Kind.ROTOR],
		"scan bar, twin bars, cross, rotor in the plan's order")
	check(not d.sweeps.has(&"hall"), "never the first ambush of the region")
	for r in d.rooms:
		if r.room_id == &"lab1":
			r.sealed.emit(r)
			check(d.sweeps[&"lab1"].active, "the doors slam, the sweep wakes")
			r.cleared.emit(r)
			check(not d.sweeps[&"lab1"].active, "the room is clear, the sweep sleeps")
	d.free()


func test_waves_fit_the_budget_and_the_laser_rules() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var d := _crucible(m)
		var cap := Encounter.set_budget("aetherworks", m)
		var seen := {}
		for r in d.rooms:
			for w in r.waves:
				if m == Enums.Mode.NORMAL:
					check(Encounter.wave_cost(w) <= cap, "%s: a wave costs %.1f (cap %.1f)" % [r.room_id, Encounter.wave_cost(w), cap])
				for e in w:
					seen[e.kind] = true
			if m == Enums.Mode.NORMAL and d.sweeps.has(r.room_id):
				check(Encounter.lasers_allowed(r.waves, m), "%s: no Cablestalker in a sweep room" % r.room_id)
				for w in r.waves:
					for e in w:
						check(e.kind != "Voltoad", "%s: no Shock-applying Voltoad in a Normal sweep room" % r.room_id)
		for k in ["Gristlehop", "Voltoad", "Splicerling", "Cablestalker", "Sentry", "Bulwark", "Overseer"]:
			check(seen.has(k), "the Crucible casts %s (%s)" % [k, Enums.MODE_NAMES[m]])
		d.free()


func test_secrets_and_their_content() -> void:
	var d := _crucible(Enums.Mode.HARD)
	eq(d.secret_walls.size(), 4, "four secret walls on Hard")
	eq(d.eggs.size(), 4, "the Trial of the Swarm has four clutches")
	eq(d.grid_plates.plate_points.size(), 4, "the Trial of the Grid has four plates")
	check(d.hidden_room != null and d.hidden_chests.size() == 2, "Hard's Elite room and its chests")
	check(d.is_blocked(d.layout.find("Y")[0]), "a secret wall blocks until it is struck")
	d.free()
	var n := _crucible()
	eq(n.secret_walls.size(), 3, "three secret walls on Normal (the Elite room is rock)")
	check(n.hidden_room == null, "no Elite room on Normal")
	n.free()


func test_route_waypoints_stand_on_floor() -> void:
	var d := _crucible()
	var r := d.route()
	check(r.size() >= 20, "a route of about two dozen stops")
	for wp in r:
		var c: Vector2i = d.layout.cell_of(wp.at)
		check(d.layout.is_floor(c.x, c.y), "waypoint %s is on floor" % str(wp))
	check(r[-1].get("action", "") == "end", "it ends at the reactor lobby until R3-14")
	d.free()


func test_region_and_distortion_hooks() -> void:
	var def := RegionDef.by_key("aetherworks")
	check(def.dungeon_script == Crucible, "the region's dungeon is the Crucible")
	eq(Crucible.ID, AetherworksField.CRUCIBLE_ID, "id")
	eq(Crucible.NAME, AetherworksField.CRUCIBLE_NAME, "name")
	eq(Vector2i(Crucible.ZONE_MIN, Crucible.ZONE_MAX), AetherworksField.CRUCIBLE_BAND, "band")
	check(Distortion.DUNGEONS.has(Crucible.ID), "Distortion.DUNGEONS has the Crucible")
	check(Distortion.DUNGEONS[Crucible.ID].mix.size() == 3, "its Borrowed floor mixes shock, coolant and conveyors")
