extends TestCase
## Step 144 (PLAN-region2 row 134): Blightroot Hollow's map, vat, valves, puzzles, secrets and route.
## Step 145 (row 135): the Rot Shaft and the combination room's crossing (BlightrootCourses).


func _hollow(m: Enums.Mode = Enums.Mode.NORMAL) -> BlightrootHollow:
	var d := BlightrootHollow.new()
	d.mode = m
	d._build()
	return d


func _reach(d: BlightrootHollow, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dv
			if seen.has(n) or not d.layout.is_floor(n.x, n.y) or d.is_blocked(n):
				continue
			seen[n] = true
			todo.append(n)
		for b in d.course_bridges():   # the jump courses join their banks
			for i in 2:
				if c == b[i] and not seen.has(b[1 - i]):
					seen[b[1 - i]] = true
					todo.append(b[1 - i])
	return seen


func _has_room(d: BlightrootHollow, seen: Dictionary, ch: String) -> bool:
	return seen.has(d.layout.room_rect(ch).position)


func test_layout_parses_with_rectangle_rooms_and_the_plans_size() -> void:
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
		var l := BlightrootHollow.make_layout(m)
		check(l.rooms_are_rectangles(), "rooms are rectangles (%s)" % Enums.MODE_NAMES[m])
		for ch in "AWNBDMquznlT":
			check(not l.find(ch).is_empty(), "room %s is on the map" % ch)
		eq(l.find("H").is_empty(), m < Enums.Mode.HARD, "the Elite room exists on Hard only")
	var l := BlightrootHollow.make_layout(Enums.Mode.NORMAL)
	var walk := 0
	var vat := 0
	for r in BlightrootHollow.MAP.size():
		for c in String(BlightrootHollow.MAP[0]).length():
			if l.is_floor(c, r) and l.at(c, r) != "f":
				walk += 1
				if l.at(c, r) in ["1", "2", "3", ">"]:
					vat += 1
	eq(vat, 81, "the vat is 9 x 9")
	check(walk - vat >= 400 and walk - vat <= 520, "about 440 open cells besides the vat, plus the event alcoves (%d)" % (walk - vat))
	for c in l.find("e"):
		for dr in [-1, 0, 1]:
			for dc in [-1, 0, 1]:
				check(l.is_floor(c.x + dc, c.y + dr) and not l.at(c.x + dc, c.y + dr) in BlightrootHollow.ROOM_CHARS,
					"event spot %s sits in a 3x3 alcove" % str(c))
	eq(l.find("e").size(), 6, "six event spots for row 135")
	eq(l.find("q").size() + l.find("u").size() + l.find("z").size(), 27, "three 3x3 shrines")


func test_markers_never_clash_with_the_hazard_letters() -> void:
	for ch in FloorHazard.MARKERS:
		check(not ch in BlightrootHollow.ROOM_CHARS, "%s is a hazard marker, not a room" % ch)
		check(not BlightrootHollow.SECRETS.has(ch), "%s is not a secret passage" % ch)
	var marks := {}
	for mark in BlightrootHollow.SECRETS:
		marks[mark] = true
		check(BlightrootHollow.SECRETS[mark] in BlightrootHollow.ROOM_CHARS, "secret %s hides a room" % mark)
	eq(marks.size(), 4, "four distinct secret passages")


func test_gates_shut_what_they_should_and_all_opens_in_order() -> void:
	var d := _hollow()
	var start := d.layout.find("E")[0]
	var seen := _reach(d, start)
	check(_has_room(d, seen, "A") and _has_room(d, seen, "q"), "the hall and shrine 1 are open")
	check(not _has_room(d, seen, "W"), "the vine wall shuts valve chamber 1")
	check(not _has_room(d, seen, "N"), "the rot pool shuts the north")
	check(not _has_room(d, seen, "B"), "the plates' gate shuts the Thornwarden")
	check(not _has_room(d, seen, "D"), "the key door shuts the shaft")
	check(not seen.has(d.layout.find(">")[0]), "the vat shuts the stair")
	# Solve in the route's order and everything above the stair opens.
	d.vine_walls[d.layout.find("w")[1]].is_rotted = true   # the ring's wall (reading order: side path first)
	seen = _reach(d, start)
	check(_has_room(d, seen, "W") and _has_room(d, seen, "u"), "the rotted wall opens the west")
	check(not _has_room(d, seen, "N"), "the north waits for valve 1")
	d._drain(0)
	seen = _reach(d, start)
	check(_has_room(d, seen, "N") and d.pool_drained, "valve 1 drains the north pool (backtrack 1)")
	check(not seen.has(d.layout.find(">")[0]), "one stage is not the stair")
	d.plate_gate.open_now()
	d.key_door.is_open = true
	seen = _reach(d, start)
	check(_has_room(d, seen, "B") and _has_room(d, seen, "D"), "plates and key open the east and the shaft")
	d._drain(1)
	d._drain(2)
	eq(d.stages_drained(), 3, "three stages drained")
	seen = _reach(d, start)
	check(seen.has(d.layout.find(">")[0]), "the drained vat bares the stair")
	check("brood" in d.stair_down.lock_text, "its brood holds it (step 710)")
	d.vat_brood.cleared.emit(d.vat_brood)
	eq(d.stair_down.lock_text, "", "and beaten, lets you down")
	check(not seen.has(d.layout.find("<")[0]), "the landing is below: only the stair reaches it")
	d.free()


func test_valves_link_their_stages_and_hazards() -> void:
	var d := _hollow()
	eq(d.valves.size(), 3, "three valves")
	eq(d.valves[0].hazard_tags, [&"pool_north"] as Array[StringName], "valve 1 drains the north pool")
	var tags := {}
	for h in d.hazards:
		if h.tag != &"":
			tags[h.tag] = tags.get(h.tag, 0) + 1
	eq(tags.get(&"pool_north", 0), 2, "two pool cells")
	eq(tags.get(&"n_spores", 0), 4, "valve 2 stops four spore traps")
	eq(tags.get(&"d_pool", 0), 1, "valve 3 drains its room's pool")
	d.valves[2].finish_turn()
	check(d.drained[2] and not d.drained[0], "a turned valve drains its own stage")
	d.free()


func test_hazards_teach_alone_and_follow_the_bind_rule() -> void:
	var d := _hollow()
	var kinds := {}
	for h in d.hazards:
		kinds[h.kind] = true
	for k in [FloorHazard.Kind.POISON, FloorHazard.Kind.TOXIC, FloorHazard.Kind.ROOTS]:
		check(kinds.has(k), "the swamp set has %s" % FloorHazard.Kind.keys()[k])
	# Pressure plates need an area to step on (a zero size never springs).
	for h in d.hazards:
		if h.kind == FloorHazard.Kind.POISON:
			check(h.size.x >= 4.0 and h.size.y >= 4.0, "spore trap at %s has a plate to step on" % h.position)
	# The first hazard you meet is a spore trap on the quiet entrance corridor.
	var s: Vector2i = d.layout.find("s")[-1]
	check(s.y > d.layout.room_rect("A").end.y, "a spore trap waits south of the hall, alone")
	# Bind rule (Normal): no roots inside a room whose waves hold a Rootstalker.
	for r in d.rooms:
		if Encounter.roots_allowed(r.waves, Enums.Mode.NORMAL):
			continue
		for h in d.hazards:
			check(not (h.kind == FloorHazard.Kind.ROOTS and r.contains(h.position)), "no roots in Rootstalker room %s" % r.room_id)
	d.free()


func test_waves_fit_the_budget_and_cast_every_regular_kind() -> void:
	var d := _hollow()
	var cast := {}
	for r in d.rooms + d.triggers:
		for w in r.waves:
			check(Encounter.wave_cost(w) <= 11.0, "%s wave within 11 points (%.1f)" % [r.room_id, Encounter.wave_cost(w)])
			for e in w:
				cast[e.kind] = true
	for k in Encounter.REGION2_KINDS:
		if k == "Hollowstump":
			continue   # the mimic among the urns
		check(cast.has(k), "%s is cast somewhere" % k)
	check(d.mimics.size() == 1, "a Hollowstump waits among the urns")
	d.free()


func test_secrets_are_paired_roofed_and_off_the_map() -> void:
	var n := _hollow()
	eq(n.secrets_total(), 3, "three secrets on Normal")
	n.free()
	var h := _hollow(Enums.Mode.HARD)
	eq(h.secrets_total(), 4, "four on Hard (the Elite room)")
	for mark in h.secret_walls:
		var rect := h._area(h.layout.room_rect(BlightrootHollow.SECRETS[mark]))
		for r in h.map_rects:
			if rect.grow(-0.5).encloses(r.rect):
				check(r.get("hidden", false), "%s's room is off the map until found" % mark)
	eq(h.hidden_chests.size(), 2, "the Elite room holds two chests")
	h.free()


func test_swarm_trial_pays_once() -> void:
	var d := _hollow()
	eq(d.eggs.size(), 4, "four clutches")
	d._swarm_start()
	for e in d.eggs:
		e.smash()
	eq(d.swarm_state, "won", "all smashed in time wins")
	check(d.swarm_chest != null and d.swarm_chest.loot_table == "hidden_chest", "the rich chest")
	d.free()


func test_route_visits_every_puzzle_and_shrine() -> void:
	var d := _hollow()
	var actions := {}
	for wp in d.route():
		actions[wp.get("action", "")] = actions.get(wp.get("action", ""), 0) + 1
	eq(actions.get("valve", 0), 4, "three vat valves and the shaft valve")
	eq(actions.get("shrine", 0), 3, "three shrines")
	eq(actions.get("bulb", 0), 2, "both rot bulbs")
	eq(actions.get("plates", 0), 3, "all three plate groups")
	eq(actions.get("secret", 0), 3, "three secrets on Normal")
	check(actions.has("stair") and actions.has("door") and actions.has("key"), "key, door and stair")
	var links := {}
	for wp in d.route():
		if wp.get("action", "") == "jump":
			links["%s:%d" % [wp.course.get_instance_id(), wp.link]] = true
	var total := 0
	for c in d.courses.values():
		total += c.links.size()
	eq(links.size(), total, "the route takes every link of both courses (the hard course too)")
	d.free()


func test_region_two_now_has_its_dungeon() -> void:
	var def := RegionDef.by_key("gloamfen")
	eq(def.dungeon_script, BlightrootHollow, "Gloamfen's dungeon is the Hollow")
	eq(def.dungeon_band, Vector2i(16, 30), "the plan's band")
	eq(def.records_id, &"blightroot_hollow", "records id kept")


func test_path_ambushes_stay_off_the_vat() -> void:
	# The vat's cells count as floor: a trigger beside it would spawn its wave behind the rim.
	var d := _hollow()
	var vat := d._area(BlightrootHollow.STAGES[0])
	for t in d.triggers:
		if t == d.vat_brood:
			continue   # it fights in the dry vat itself (step 710)
		var box := Rect2(t.position.x - t.size.x * 0.5, t.position.z - t.size.y * 0.5, t.size.x, t.size.y)
		check(not box.intersects(vat), "%s's spawn box is clear of the vat" % t.room_id)
	d.free()


func test_valves_wake_the_ways_back_and_the_brood_holds_the_stair() -> void:   # step 710
	var d := _hollow()
	check(d.wakes.all(func(w): return w.dormant) and d.vat_brood.dormant, "all asleep on the way in")
	d.valves[0].finish_turn()
	check(not d.wakes[0].dormant and d.wakes[1].dormant, "valve 1 wakes the north path only")
	check("stirs" in d.drain_line(), "and the line says so")
	d.valves[2].finish_turn()
	check(d.vat_brood.dormant and "Drain the vat" in d.stair_down.lock_text, "valve 3 before valve 2: a stage still shuts the stair off, so no brood yet")
	d.valves[1].finish_turn()
	check(not d.wakes[1].dormant and not d.vat_brood.dormant, "the dry vat wakes its brood")
	check("brood" in d.stair_down.lock_text, "which holds the stair")
	check(d.vat_brood.holds and not d.vat_brood.seals, "no gates, but nobody in it leaves or gives up")
	var vat := d._area(BlightrootHollow.STAGES[0])
	check(vat.encloses(Rect2(d.vat_brood.position.x - d.vat_brood.size.x * 0.5, d.vat_brood.position.z - d.vat_brood.size.y * 0.5,
		d.vat_brood.size.x, d.vat_brood.size.y)), "it stays on the vat's floor")
	d.vat_brood.cleared.emit(d.vat_brood)
	eq(d.stair_down.lock_text, "", "beaten, the stair is open")
	var saved := GateReturn.make(GloamfenField.ID, Vector3.ZERO, d.run)
	d.free()
	var e := _hollow()
	GateReturn.apply_run(saved, e.run)
	e.restore_run()
	check(e.vat_brood.dormant and e.stair_down.lock_text == "", "and stays so in a saved run")
	e.free()
	var f := _hollow()
	for v in f.valves:
		v.finish_turn()
	saved = GateReturn.make(GloamfenField.ID, Vector3.ZERO, f.run)
	f.free()
	var g := _hollow()
	GateReturn.apply_run(saved, g.run)
	g.restore_run()
	check(not g.vat_brood.dormant and g.stair_down.lock_text != "", "a run saved before the brood fell still owes it")
	g.free()


func test_a_knock_out_never_brings_you_back_into_a_woken_fight() -> void:   # step 710
	var d := _hollow()
	for v in d.valves:
		v.finish_turn()
	for r in d.wakes + [d.vat_brood]:
		var half: Vector2 = r.size * 0.5
		var box := Rect2(r.position.x - half.x, r.position.z - half.y, r.size.x, r.size.y)
		for s in [d.shrine, d.shrine2, d.shrine3]:
			check(not box.grow(2.0).has_point(Vector2(s.position.x, s.position.z)), "%s stands outside %s" % [s.name, r.room_id])
		check(r in d.triggers, "%s starts again after a knock-out" % r.room_id)
	d.free()


func test_more_enemies_share_out_the_same_pay() -> void:   # step 710
	var d := _hollow()
	for r in d.rooms + d.triggers:
		var want := 1.0 if r in [d.thornwarden_room, d.matriarch_room] else (BlightrootHollow.WAKE_REWARD if r in d.wakes + [d.vat_brood] else BlightrootHollow.ROOM_REWARD)
		eq(r.reward, want, "%s pays its share" % r.room_id)
	d.free()
	var v := _hollow(Enums.Mode.VERY_HARD)
	var n := _hollow()
	near(Encounter.wave_cost(v.vat_brood.waves[0]), Encounter.wave_cost(n.vat_brood.waves[0]), 0.01, "the brood is no bigger on Very Hard")
	v.free()
	n.free()


func test_a_saved_run_restores_its_puzzles_on_a_rebuilt_hollow() -> void:
	# A Gate Disk saved below the stair: after a quit the Hollow is built fresh and the run laid back on it.
	var d := _hollow()
	for v in d.valves:
		v.finish_turn()
	for w in d.vine_walls.values():
		w.rot()
		w.advance(Tuning.VINE_DECAY_SECONDS + 0.1)
	d.plates._solve(false)
	d.run.start()   # a run not begun keeps no checkpoint
	d.run.set_checkpoint(&"shrine3")
	var saved := GateReturn.make(GloamfenField.ID, d.landing_point(), d.run)
	d.free()
	var e := _hollow()
	GateReturn.apply_run(saved, e.run)
	e.restore_run()
	eq(e.stages_drained(), 3, "the vat stays drained")
	check(e.pool_drained, "the north pool stays drained")
	check(e.vine_walls.values().all(func(w): return w.is_rotted), "the vine walls stay rotted")
	check(e.plates.is_solved and e.plate_gate.is_open, "the plates stay solved and their gate open")
	eq(e.stair_down.lock_text, "", "the stair stays open")
	var seen := _reach(e, e.layout.find("E")[0])
	check(seen.has(e.layout.find(">")[0]), "from the entrance the stair is reachable again")
	e.free()
	var fresh := _hollow()
	eq(fresh.stages_drained(), 0, "a new run starts with the vat full")
	fresh.free()


# --- Step 145: the Rot Shaft and the crossing ------------------------------------------------------

func test_course_pools_are_the_maps_f_cells() -> void:
	var l := BlightrootHollow.make_layout(Enums.Mode.HARD)
	var total := 0
	for key in BlightrootCourses.SITES:
		var s: Dictionary = BlightrootCourses.SITES[key]
		for r in range(s.rows[0], s.rows[1] + 1):
			for c in range(s.cols[0], s.cols[1] + 1):
				eq(l.at(c, r), "f", "%s cell %d,%d is a pool cell" % [key, c, r])
				total += 1
	eq(l.find("f").size(), total, "no stray f cells")


func test_courses_pass_the_kit_rules_clear_of_the_hazards() -> void:
	var d := _hollow()
	for key in d.courses:
		var c: JumpCourse = d.courses[key]
		var near: Array = []
		for h in d.hazards:
			var r := Rect2(h.position.x - h.size.x * 0.5 - c.position.x, h.position.z - h.size.y * 0.5 - c.position.z,
				h.size.x, h.size.y)
			near.append(r)
		eq(c.validate(near), [] as Array[String], "%s validates, no hazard on a pad" % key)
		eq(c.shape_issues(), [] as Array[String], "%s has a good shape" % key)
		for r in BlightrootCourses.RAMPS[key]:
			var low: Vector3 = r[0] + c.position
			check(not c.pool.has_point(Vector2(r[0].x, r[0].z)), "%s: a ramp's foot is off the pool" % key)
			check(d.layout.is_floor(d.layout.cell_of(low).x, d.layout.cell_of(low).y)
				and d.layout.at(d.layout.cell_of(low).x, d.layout.cell_of(low).y) != "f", "%s: the ramp lands on floor" % key)
		for i in 2:
			var cell := d.layout.cell_of(d.ramp_base(key, i))
			check(d.layout.is_floor(cell.x, cell.y) and not d.is_blocked(cell), "%s: ramp %d's foot is walkable" % [key, i])
	for key in d.courses:
		var c: JumpCourse = d.courses[key]
		for i in c.platforms.size():
			for ch in d.chests:
				var m := c.mark(i)
				check(Vector2(ch.position.x - m.x, ch.position.z - m.z).length() > 1.0,
					"%s pad %d's landing spot is clear of chests (the bot landed on one)" % [key, i])
	var hard: Array = BlightrootCourses.legs(d.courses.shaft).hard
	for k in range(hard[0], hard[1]):
		var gap: float = d.courses.shaft.measure(k).gap
		check(gap >= 3.8 and gap <= Tuning.JUMP_GAP_OPTIONAL, "hard course link %d is a long hop (%.2f m)" % [k, gap])
	d.free()


## Platforms reachable from `from` over the shaft's links as they stand: a jump works both ways when
## the far side is no more than a rise up, a lift only up and only while its vent lives.
func _course_reach(c: JumpCourse, from: int) -> Dictionary:
	var seen := {from: true}
	var todo: Array[int] = [from]
	while not todo.is_empty():
		var i: int = todo.pop_back()
		for l in c.links:
			for dir in 2:
				var a: int = l.from if dir == 0 else l.to
				var b: int = l.to if dir == 0 else l.from
				if a != i or seen.has(b) or not c.platforms[b].raised:
					continue
				if l.kind == "lift":
					if dir == 1 or not c.platforms[a].active:
						continue
				elif c.platforms[b]._home.y - c.platforms[a]._home.y > Tuning.JUMP_RISE_MAX + 0.001:
					continue
				seen[b] = true
				todo.append(b)
	return seen


func test_the_shaft_valve_kills_the_vent_and_raises_the_way_down_and_back() -> void:
	var d := _hollow()
	var c: JumpCourse = d.courses.shaft
	var ledge: int = c.get_meta("ledge")
	var goal: int = c.links[BlightrootCourses.legs(c).down[1] - 1].to
	var before := _course_reach(c, 0)
	check(before.has(ledge), "the vent lifts you to the ledge")
	check(not before.has(goal), "no way down to valve chamber 3 before the valve")
	check(before.has(c.get_meta("chest")), "the hard course's chest ledge is there from the start")
	d.shaft_valve.finish_turn()
	check(d.shaft_open and not c.platforms[c.get_meta("vent")].active, "the valve stops the vent")
	check(BlightrootCourses.sunk_pads(c).is_empty(), "every root pad is up")
	check(d.run.has_key(StringName(d.shaft_valve.save_key)), "the run remembers the valve")
	var from_door := _course_reach(c, 0)
	check(from_door.has(goal), "after the valve the key door side still reaches the goal pad")
	check(_course_reach(c, goal).has(0), "and the goal pad reaches the start: the way back")
	check(not _course_reach(c, goal).has(ledge), "the dead vent no longer reaches the ledge")
	var saved := GateReturn.make(GloamfenField.ID, d.landing_point(), d.run)
	d.free()
	var e := _hollow()
	GateReturn.apply_run(saved, e.run)
	e.restore_run()
	check(e.shaft_open and BlightrootCourses.sunk_pads(e.courses.shaft).is_empty(), "a reloaded run keeps the shaft open")
	e.free()


func test_the_crossing_plates_raise_its_pads() -> void:
	var d := _hollow()
	var c: JumpCourse = d.courses.crossing
	eq(BlightrootCourses.sunk_pads(c).size(), 2, "two sinking pads wait under the channel")
	check(not _course_reach(c, 0).has(c.platforms.size() - 1), "no way over before the plates")
	d.crossing_plates._solve(false)
	check(BlightrootCourses.sunk_pads(c).is_empty(), "the plates raise them")
	check(_course_reach(c, 0).has(c.platforms.size() - 1) and _course_reach(c, c.platforms.size() - 1).has(0),
		"the crossing goes over and back")
	var island := d.layout.cell_of(d.valves[1].position)
	eq(d.layout.at(island.x, island.y), ".", "valve 2 stands on the island")
	check(not d.layout.room_rect("N").has_point(island), "the island is off the room (its fight stays out of the pool)")
	d.free()


func test_events_roll_on_the_alcoves_never_on_the_way_back() -> void:
	var d := BlightrootHollow.new()
	d.rng.seed = 145
	TestCase.tree.root.add_child(d)   # _ready builds the Hollow, then its events
	check(d.events != null and d.events.is_inside_tree(), "the Hollow has an event host")
	eq(d.events.events.size(), Tuning.DEVENT_PER_RUN, "it rolls the usual number of events")
	for ev in d.events.events:
		eq(d.layout.at(ev.cell.x, ev.cell.y), "e", "event %s stands on an e spot" % ev.kind)
		check(not d.event_backtrack.has(ev.cell), "event %s is off the way back" % ev.kind)
	check(d.dressing != null, "the Hollow is dressed")
	d.free()
