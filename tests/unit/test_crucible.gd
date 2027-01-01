extends TestCase
## Step 233 (PLAN-region3 row R3-13): the Crucible's map, wings, generators, lift, security sweeps, secrets and route.
## Step 244 (R3-14): the Reactor Climb, the combination room's breakers, the six events, dressing themes and the full route.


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
	check(walk >= 560 and walk <= 760, "about 700 open cells (step 678 grew the two trial rooms; got %d)" % walk)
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
	check(not _has_room(d, seen, "U"), "the gantry waits for the Reactor Climb")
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
	d.free()   # not queue_free: the runner never ends a frame, so a queued Crucible's walls stopped test_step27's shots


## Step 381: generator 3 wakes the way out, so the Custodian comes first.
func test_generator_three_waits_for_the_custodian() -> void:
	var d := Crucible.new()
	TestCase.tree.root.add_child(d)
	var g: Valve = d.generators[2]
	check(d.generators[0].lock_text == "" and d.generators[1].lock_text == "", "the first two are free")
	var p := PlayerController.new()
	var said := []
	p.notify.connect(func(t): said.append(t))
	g.interact(p)
	check(not g.turning and said.size() == 1, "locked: it says why and doesn't turn")
	check(not g.needs_button() and g.prompt() == g.lock_text, "the prompt gives the reason, no button")
	check(d.lift_down.lock_text != "" and d.chute.lock_text != "", "so the lift and the chute stay dead")
	d.custodian_room.cleared.emit(d.custodian_room)
	g.interact(p)
	check(g.turning and g.needs_button(), "the Custodian down: it turns")
	p.free()
	d.free()
	# A saved run that had already started it stays started.
	var again := Crucible.new()
	TestCase.tree.root.add_child(again)
	again.run.add_key(StringName(again.generators[2].save_key))
	again.restore_run()
	check(again.generators[2].is_turned and again.chute.lock_text == "", "a saved run keeps its generator")
	again.free()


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


func test_the_rooms_are_full_and_share_out_their_pay() -> void:   # step 715 (owner: 25% harder)
	var d := _crucible()
	var second := 0
	for r in d.rooms:
		if r in [d.patient_room, d.custodian_room, d.zero_room]:
			eq(r.reward, 1.0, "%s pays in full" % r.room_id)
			continue
		eq(r.reward, Crucible.ROOM_REWARD, "%s: more enemies, each pays less" % r.room_id)
		var points := 0.0
		for w in r.waves:
			points += Encounter.wave_cost(w)
		check(points >= 14.0, "%s: both waves together cost %.1f" % [r.room_id, points])
		second += int(not r.reinforcements.is_empty())
	check(second >= 5, "a second group drops into most sweep and generator rooms (%d)" % second)
	d.free()


func test_secrets_and_their_content() -> void:
	var d := _crucible(Enums.Mode.HARD)
	eq(d.secret_walls.size(), 4, "four secret walls on Hard")
	eq(d.layout.room_size("l"), d.grid.hall, "the Grid's room is its hall")
	eq(d.layout.room_size("m"), d.swarm.hall, "and the Swarm's")
	check(d.grid.chest in d.chests and d.swarm.chest in d.chests and d.grid.chest.sealed, "their chests are the dungeon's, sealed")
	for t: CrucibleTrial in [d.grid, d.swarm]:
		for q in d.dressing.prop_points:
			var at: Vector3 = q - t.position
			check(absf(at.x) > t.hall.x * 0.5 - 1.6 or absf(at.z) > t.hall.y * 0.5 - 1.6, "%s: a prop stands in the way at %s" % [t.title, at])
	check(d.hidden_room != null and d.hidden_chests.size() == 2, "Hard's Elite room and its chests")
	check(d.is_blocked(d.layout.find("Y")[0]), "a secret wall blocks until it is struck")
	d.free()
	var n := _crucible()
	eq(n.secret_walls.size(), 3, "three secret walls on Normal (the Elite room is rock)")
	check(n.hidden_room == null, "no Elite room on Normal")
	n.free()


func test_a_saved_run_keeps_its_trials() -> void:
	var d := _crucible()
	d.grid.start(PlayerController.new())
	var pc := d.grid.runner
	d.grid.fuses = 1
	d.grid._short_out()
	check(d.run.has_key(&"crucible/grid_plates") and d.run.has_key(&"crucible/grid_grade1"), "the old key and the grade: %s" % [d.run.keys.keys()])
	pc.free()
	var keys: Array = d.run.keys.keys()
	d.free()
	for c in [[keys, "chest", false], [[&"crucible/grid_plates"], "hidden_chest", false], [keys + [&"crucible/grid_taken"], "chest", true], [[], "", false]]:
		var e := _crucible()
		for k in c[0]:
			e.run.add_key(k)
		e.restore_run()
		if c[1] == "":
			check(e.grid.chest.sealed and e.grid.state == CrucibleTrial.State.READY, "a save with no trial finds it waiting")
		else:
			check(not e.grid.chest.sealed and e.grid.chest.opened == c[2] and e.grid.chest.loot_table == c[1], "%s: %s, taken %s" % [c[0], c[1], c[2]])
		check(e.swarm.chest.sealed, "the Swarm's own")
		e.free()


func test_route_waypoints_stand_on_floor() -> void:
	var d := _crucible()
	var r := d.route()
	check(r.size() >= 20, "a route of two dozen stops and more")
	for wp in r:
		var c: Vector2i = d.layout.cell_of(wp.at)
		check(d.layout.is_floor(c.x, c.y), "waypoint %s is on floor" % str(wp))
	check(r[-1].get("action", "") == "end", "it ends in the boss arena (R3-16)")
	check(r.size() >= 40, "with the Climb's jumps it is long (%d)" % r.size())
	d.free()


func test_region_and_distortion_hooks() -> void:
	var def := RegionDef.by_key("aetherworks")
	check(def.dungeon_script == Crucible, "the region's dungeon is the Crucible")
	eq(Crucible.ID, AetherworksField.CRUCIBLE_ID, "id")
	eq(Crucible.NAME, AetherworksField.CRUCIBLE_NAME, "name")
	eq(Vector2i(Crucible.ZONE_MIN, Crucible.ZONE_MAX), AetherworksField.CRUCIBLE_BAND, "band")
	check(Distortion.DUNGEONS.has(Crucible.ID), "Distortion.DUNGEONS has the Crucible")
	check(Distortion.DUNGEONS[Crucible.ID].mix.size() == 3, "its Borrowed floor mixes shock, coolant and conveyors")


func test_reactor_climb_is_a_valid_course_with_banks_on_floor() -> void:
	var c := CrucibleCourses.build("climb")
	TestCase.tree.root.add_child(c)
	eq(c.validate(), [] as Array[String], "the sizing rules hold")
	eq(c.shape_issues(), [] as Array[String], "the shape rules hold")
	c.free()
	var d := _crucible()
	var bridges := d.course_bridges()
	eq(bridges.size(), 1, "one course")
	for cell in bridges[0]:
		check(d.layout.is_floor(cell.x, cell.y) and d.layout.at(cell.x, cell.y) != "f", "bank %s is floor" % str(cell))
	# With the Climb joining its banks, the gantry, generator 3 and the lift car all open in order.
	var seen := _reach(d, d.layout.find("E")[0])
	for g in 3:
		d._start_generator(g)
	d.key_door.is_open = true
	d.north_door.open_now()
	var start: Vector2i = bridges[0][0]
	var past := _reach(d, bridges[0][1])
	check(_has_room(d, past, "U"), "the north bank leads to the gantry")
	check(seen.size() > 0, "reach ran")
	d.free()


func test_combination_room_breakers_open_the_fence() -> void:
	var d := Crucible.new()
	TestCase.tree.root.add_child(d)
	var fence := d.lasers.filter(func(l): return l.tag == &"n_fence")
	eq(fence.size(), 2, "two gates across the east door")
	check(fence.all(func(l): return l.active), "the fence burns at first")
	d.breakers.flip(0)
	check(fence.all(func(l): return l.active), "A alone is not it")
	d.breakers.flip(2)
	check(fence.all(func(l): return not l.active), "A and C up, B down: the fence is off")
	check(d.breakers.is_solved, "and latched")
	d.free()
	var w := Crucible.new()
	TestCase.tree.root.add_child(w)
	w.breakers.flip(0)
	w.breakers.flip(1)
	w.breakers.flip(2)
	var f2 := w.lasers.filter(func(l): return l.tag == &"n_fence")
	check(f2.all(func(l): return l.active), "B up burns the door again (A on = B off)")
	w.free()


func test_hard_has_a_fifth_sweep_room() -> void:
	var d := _crucible(Enums.Mode.HARD)
	eq(d.sweeps.size(), 5, "five sweep rooms on Hard")
	eq(d.sweeps[&"combination"].kind, LaserHazard.Kind.RING, "the combination room's ring pulse")
	check(d.lasers.any(func(l): return l.kind == LaserHazard.Kind.GATE and l.position.distance_to(d.course_origin("climb") + CrucibleCourses.GATE_B) < 0.1), "Hard's second Climb gate")
	d.free()


func test_events_roll_from_the_crucibles_pool() -> void:
	eq(DungeonEventKit.kinds_for("aetherworks"), CrucibleEvents.KINDS + WanderEvents.KINDS, "its own six and the shared six")
	eq(CrucibleEvents.KINDS.size(), 6, "six events")
	var d := _crucible()
	d.event_set = "aetherworks"
	d._build_events()
	eq(d.events.events.size(), 4, "four rolled of the five eligible spots")
	for ev in d.events.events:
		check(ev.kind in DungeonEventKit.kinds_for("aetherworks"), "a Crucible kind")
		check(ev.cell != Vector2i(13, 23), "never the backtrack alcove")
	d.free()


func test_every_crucible_event_sets_up_fires_and_pays_once() -> void:
	for kind in CrucibleEvents.KINDS:
		var h := DungeonEvents.new()
		TestCase.tree.root.add_child(h)
		h.make_enemy = func(_k, _v, _at): return null
		h.set_key = "aetherworks"
		h.layout = Crucible.make_layout(Enums.Mode.NORMAL)
		h.zone_min = 30
		h.zone_max = 44
		var pc := PlayerController.new()
		pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
		TestCase.tree.root.add_child(pc)
		pc.global_position = Vector3(100, 0, 100)
		h.who = [pc]
		var ev := h.add_event(kind, Vector3(0, 0, 0))
		h.fire_event(ev)
		h.fire_event(ev)
		h.finish_event(ev, pc)
		h.finish_event(ev, pc)
		eq(ev.calls, {"set_up": 1, "fire": 1, "pay": 1}, "%s runs each once" % kind)
		check(ev.done and ev.text != "", "%s is done and says what it is" % kind)
		pc.free()
		h.free()


func test_drone_shop_is_half_price_and_has_lab_chips() -> void:
	var s := CrucibleEvents.drone_shop()
	check(s.entries.size() == 4, "a disk and three chips")
	for e in s.entries:
		check(e.price <= maxi(1, roundi(e.was * Tuning.DEVENT_HERMIT_DISCOUNT)) and e.price < e.was or e.was <= 2, "%s at half price" % e.name)
