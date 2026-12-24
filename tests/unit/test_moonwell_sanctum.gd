extends TestCase
## Step 323 (PLAN-region4 row R4-17): the Moonwell Sanctum's map, hazards taught alone then combined, the moon-phase plate,
## the Sunlens-only chasm anchor, hook sizing, secrets, the empty five-isle arena and the route.


func _moonwell(m: Enums.Mode = Enums.Mode.NORMAL) -> MoonwellSanctum:
	var d := MoonwellSanctum.new()
	d.mode = m
	d._build()
	return d


func _reach(d: MoonwellSanctum, from: Vector2i, hook: bool) -> Dictionary:
	var seen := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for dv in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dv
			if seen.has(n) or not d.layout.is_floor(n.x, n.y) or d.is_blocked(n) and not (hook and d.layout.at(n.x, n.y) == "v"):
				continue
			seen[n] = true
			todo.append(n)
	return seen


func test_layout_parses_with_rectangle_rooms_and_the_plans_shape() -> void:
	var l := MoonwellSanctum.make_layout(Enums.Mode.NORMAL)
	check(l.rooms_are_rectangles(), "rooms are rectangles")
	for ch in "ALNSWRzqpncm":
		check(not l.find(ch).is_empty(), "room %s is on the map" % ch)
	eq(l.find("e").size(), 3, "three event spots")
	eq(l.find("Y").size() + l.find("V").size(), 2, "two secret walls")
	for ch in "gtl":
		check(not l.find(ch).is_empty(), "%s is taught on its own corridor" % ch)


func test_everything_is_reachable_and_the_chasm_needs_the_hook() -> void:
	var d := _moonwell()
	var start: Vector2i = d.layout.find("E")[0]
	var plain := _reach(d, start, false)
	var hooked := _reach(d, start, true)
	check(plain.has(d.layout.room_rect("A").position), "the hall is on foot")
	check(plain.has(d.layout.room_rect("q").position), "shrine q is on foot")
	check(plain.has(d.layout.room_rect("p").position), "the plate ledge is on foot (over the spans)")
	check(not plain.has(d.layout.room_rect("z").position), "shrine z is beyond the chasm: not on foot")
	check(not plain.has(d.layout.room_rect("L").position), "nor the arena")
	for ch in "zLNSWR":
		check(hooked.has(d.layout.room_rect(ch).position), "room %s is reached once the chasm is crossed" % ch)
	check(not plain.has(d.layout.room_rect("n").position) and not plain.has(d.layout.room_rect("m").position),
		"secret rooms stay shut until their walls break")
	d.free()


func test_the_hazards_are_taught_alone_then_combined() -> void:
	var d := _moonwell()
	var kinds := {}
	for h in d.moons:
		kinds[h.kind] = kinds.get(h.kind, 0) + 1
	eq(kinds.size(), 4, "all four moon hazards")
	check(kinds[MoonHazard.Kind.WELL] >= 3, "a well alone, then two in the hall")
	var alone := d.layout.find("g")[0]
	check(not d.layout.is_room(alone.x, alone.y), "the first well stands on a quiet corridor")
	var in_hall := d.moons.filter(func(h): return h.kind == MoonHazard.Kind.WELL and d.layout.room_rect("A").has_point(d.layout.cell_of(h.position)))
	eq(in_hall.size(), 2, "the hall's two wells (combined with the fight)")
	for h in d.moons:
		if h.kind == MoonHazard.Kind.WELL:
			var cell := d.layout.cell_of(h.position)
			check(d.layout.is_floor(cell.x, cell.y), "a well stands on floor")
	check(d.hall != null and d.rooms == [d.hall, d.lunarch_room], "the hall, and the Lunarch's open isle (step 330)")
	for w in d.hall.waves:
		var cost := Encounter.wave_cost(w)
		check(cost <= Encounter.BUDGET[0], "a wave costs %.1f (budget %.0f)" % [cost, Encounter.BUDGET[0]])
	d.free()


func test_bridges_have_no_floor_and_each_span_is_named() -> void:
	var d := _moonwell()
	for nm in ["arena_n", "arena_w", "arena_r", "arena_s", "entry", "phase_a", "phase_b", "east"]:
		check(d.spans.has(nm), "span %s" % nm)
	eq(d.spans.size(), 8, "eight spans")
	for h in d.spans.values():
		var cell := d.layout.cell_of(h.position - Vector3((h.size.x - 5.0) * 0.5, 0, (h.size.y - 5.0) * 0.5))
		eq(d.layout.at(cell.x, cell.y), "b", "span %s sits on bridge cells" % h.tag)
		eq(h.kind, MoonHazard.Kind.BRIDGE, "a bridge")
	check(d.chasm.chasm and d.chasm.look() == &"live" and not d.chasm.is_solid(), "the chasm is never solid")
	eq(d.chasm.size, Vector2(5, 20), "four cells long")
	var starts := {}
	for h in d.spans.values():
		starts[h.phase_offset] = true
	check(starts.size() >= 2, "spans begin a cycle apart")
	d.free()


func test_the_plate_flips_every_bridge_by_half_a_cycle() -> void:
	var d := _moonwell()
	eq(d.plate.bridges.size(), d.spans.size(), "the plate turns the whole floor's bridges")
	var b: MoonHazard = d.spans["phase_a"]
	var before := b.phase_offset
	var look_before := b.look()
	d.plate.flip()
	near(b.phase_offset - before, b.bridge_period() * 0.5, 0.0001, "half a period on")
	eq(d.plate.phase, 1, "flipped")
	d.plate.flip()
	near(b.phase_offset - before, b.bridge_period(), 0.0001, "two flips are a whole cycle")
	eq(b.look(), look_before, "and the same moment again")
	# A bridge that was solid for 2 s more is, half a cycle on, in its flicker or gone.
	var c := MoonHazard.bridge(Vector3.ZERO, Vector2(5, 10))
	own(c)
	c.advance(1.0)
	check(c.is_solid(), "solid early in its cycle")
	c.phase_offset += c.bridge_period() * 0.5
	check(not c.is_solid() or c.look() == &"warn", "half a cycle on it is fading")
	d.free()


func test_hook_chains_follow_the_sizing_rules_and_the_lens_is_required() -> void:
	var d := _moonwell()
	for chain in d.hook_chains():
		eq(Starhook.validate(chain), [] as Array[String], "chain sizes: %s" % [chain])
	var edge := d.chasm.size.y
	check(d.chasm_anchors[0].position.distance_to(d.chasm_anchors[2].position) > Tuning.HOOK_RANGE,
		"the two visible anchors are out of range of each other: the hidden one is the only way")
	check(d.chasm_anchors[1].hidden_until_lens and not d.chasm_anchors[0].hidden_until_lens, "the middle anchor is the lens's")
	check(edge > 15.0, "the chasm is too wide to hook in one go")
	for nm in ["east", "entry"]:
		var rims := d.span_rims(d.spans[nm])
		for a in d.anchors:
			check(Vector2(a.position.x - rims[0].x, a.position.z - rims[0].z).length() > 0.5, "no anchor on the %s span's rim" % nm)
	d.free()


func test_two_secrets_two_shrines_and_the_empty_royal_arena() -> void:
	var d := _moonwell()
	eq(d.secret_walls.size(), 2, "two secret walls")
	check(d.shrine != null and d.shrine2 != null, "two shrines")
	for ch in "LNSWR":
		check(d.layout.room_size(ch).x >= 15.0, "isle %s" % ch)
	eq(d.layout.room_rect("L").size, Vector2i(5, 5), "the centre isle")
	var l := d.layout
	check(d.in_boss_arena(l.room_center("L")) and d.in_boss_arena(l.room_center("N")) and not d.in_boss_arena(l.room_center("A")),
		"the five isles are the arena")
	check(d.lunarch_room != null and d.lunarch_room.room_id == &"boss" and not d.lunarch_room.seals, "the Lunarch's ambush on the centre isle, ungated")
	var arena := d.lunarch_arena()
	eq(arena.isles.size(), 5, "the arena gives its five isles")
	eq(arena.spans.size(), 4, "and the four bridges")
	eq(d.event_set, "skyreach", "its event spots are switched on (step 514)")
	d._build_events()
	eq(d.events.events.size(), 3, "an event on each")
	d.free()


func test_the_route_visits_everything_in_order() -> void:
	var d := _moonwell()
	var route := d.route()
	var acts := route.map(func(w): return w.get("action", ""))
	for a in ["secret", "chests", "span", "shrine", "event", "plate", "lens", "hook", "shrine2", "end"]:
		check(acts.has(a), "route has %s" % a)
	check(acts.find("plate") < acts.find("lens") and acts.find("lens") < acts.find("hook") and acts.find("hook") < acts.find("shrine2"),
		"plate, then lens, then hooks, then the second shrine")
	for w in route:
		if w.get("action", "") == "span":
			check(d.spans.has(w.span), "span %s exists" % w.span)
	d.free()
