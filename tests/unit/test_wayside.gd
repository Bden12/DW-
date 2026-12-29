extends TestCase
## Step 564: waysides (GDD 09 "Waysides"): where code places them, what keeps them off, that they pay once
## and that the walk along a field's route never springs one.

const KEYS := ["saltmere", "gloamfen", "aetherworks", "skyreach"]

var _paid: Array = []


func _field(key: String, seed_value: int = 11, forced: Array = []) -> FieldArea:
	var def := RegionDef.by_key(key)
	var f: FieldArea = def.field_script.new()
	f.def = def
	f.zone_min = def.field_band_for(f.mode).x
	f.zone_max = def.field_band_for(f.mode).y
	f.rng.seed = seed_value
	f.forced_hunt = 0
	f.forced_waysides = forced
	TestCase.tree.root.add_child(f)
	_paid = []
	f.event_reward.connect(func(s, g, _a): _paid.append([s, g]))
	return f


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	return pc


func _drop(f: FieldArea, pc: PlayerController = null) -> void:
	if pc:
		TestCase.tree.root.remove_child(pc)
		pc.free()
	TestCase.tree.root.remove_child(f)
	f.free()


func _paid_total() -> int:
	return _paid.reduce(func(a, b): return a + b[0], 0)


## Every point of a placed footprint against everything it must stay clear of.
func _keeps_off(f: FieldArea, got: Dictionary, who: String) -> void:
	var l := f.layout   # the survey remembers the ground on a half-metre grid: a spot may be that much nearer
	var solid: Array = got.layout.path if got.layout.has("path") else got.layout.points
	var letters := Wayside.OPEN if got.kind in [&"gust", &"herd", &"launch"] else Wayside.PADS
	for p in solid:
		var c := l.cell_of(p)
		var on := func(q: Vector3) -> bool:   # step 571's keep-out moved a ruin 0.3 m over a cell's edge: that same half metre
			var k := l.cell_of(q)
			return letters.contains(l.at(k.x, k.y)) and f.walkable(k.x, k.y)
		check([Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5)].any(func(o): return on.call(p + o)), "%s: stands on open ground at %s" % [who, c])
	var marks: Array = []   # [cell, how far off, what it is], looked up once: searching the map for every point was most of this test
	for ch in "paqzeM1234PS":
		for m in l.find(ch):
			marks.append([m, Tuning.WAYSIDE_CLEAR_SIEGE if ch in "M1234PS" else Tuning.WAYSIDE_CLEAR_PACK,
				"the event spot" if ch == "e" else "siege ground" if ch in "M1234PS" else "the pack"])
	var hazards := f.find_children("*", "Node3D", true, false).filter(func(h): return h is FloorHazard)
	for p in solid:
		for m in marks:
			if Wayside.flat(p, l.center_v(m[0])) < m[1] - 0.75:
				check(false, "%s: clear of %s at %s" % [who, m[2], m[0]])
		for n in f.npcs:
			check(Wayside.flat(p, n.position) >= Tuning.WAYSIDE_CLEAR_MARK - 0.75, "%s: clear of %s" % [who, n.display_name])
		for n in f.chests:
			check(Wayside.flat(p, n.position) >= Tuning.WAYSIDE_CLEAR_MARK - 0.75, "%s: clear of a chest" % who)
		check(Wayside.flat(p, f.arrival_point()) >= Tuning.WAYSIDE_CLEAR_HOME - 0.75, "%s: clear of the portal home" % who)
		if f.gate_door:
			check(Wayside.flat(p, f.gate_door.position) >= Tuning.WAYSIDE_CLEAR_MARK - 0.75, "%s: clear of the gate" % who)
		for h in hazards:
			var r := Rect2(h.position.x - h.size.x * 0.5, h.position.z - h.size.y * 0.5, h.size.x, h.size.y)
			check(not r.has_point(Vector2(p.x, p.z)), "%s: out of the hazard at %s" % [who, l.cell_of(p)])
		if f.has_method("route") and "courses" in f:
			for c in f.courses.values():
				var o: Vector3 = c.position
				check(not (c.pool as Rect2).grow(3.0).has_point(Vector2(p.x - o.x, p.z - o.z)), "%s: off the jump courses" % who)


func test_placement_on_many_seeds() -> void:
	var n := seeds(5, 50)
	for key in KEYS:
		var f := _field(key, 3, [""])
		var s := Wayside.Survey.of(f)
		var found: Array = []   # per seed
		for seed_value in n:
			var plan := Wayside.plan(s, seed_value + 100)
			found.append(plan.size())
			check(plan.size() >= Tuning.WAYSIDE_MIN and plan.size() <= Tuning.WAYSIDE_MAX,
				"%s seed %d: %d waysides" % [key, seed_value, plan.size()])
			for i in plan.size():
				if i > 0:
					check(plan[i].kind != plan[i - 1].kind, "%s seed %d: never the same kind twice in a row" % [key, seed_value])
				if seed_value % (n / 5) == 0:   # five trips point by point
					_keeps_off(f, plan[i], "%s seed %d %s" % [key, seed_value, plan[i].kind])
		check(found.min() >= Tuning.WAYSIDE_MIN, "%s: always at least three" % key)
		var again := Wayside.plan(s, 105)
		eq(str(again.map(func(g): return g.layout.points)), str(Wayside.plan(s, 105).map(func(g): return g.layout.points)),
			"%s: the same trip, the same places" % key)
		_drop(f)


## The longest quiet run each field may keep (GDD 09): the goal is 40 m; Gloamfen's causeways over water and
## Aetherworks' rock corridor have no room beside them for a wayside.
const QUIET_LEFT := {"saltmere": 40.0, "gloamfen": 100.0, "aetherworks": 50.0, "skyreach": 42.0}


func test_a_trip_covers_the_quiet_stretches() -> void:
	for key in KEYS:
		var f := _field(key, 7)
		check(f.waysides.size() >= Tuning.WAYSIDE_MIN, "%s: placed %d" % [key, f.waysides.size()])
		var samples := Wayside.route_samples(f)
		var runs := Wayside.stretches(samples, Wayside.busy(samples, Wayside.activity_points(f), Wayside.siege_points(f)))
		check(runs.is_empty() or runs[0].length <= QUIET_LEFT[key],
			"%s: no quiet run over %.0f m (%.0f)" % [key, QUIET_LEFT[key], runs[0].length if not runs.is_empty() else 0.0])
		# The walk itself never springs one: no launch pad or wind within reach of the route.
		for w in f.waysides:
			for s in samples:
				if s.flight:
					continue
				if w is WaysideLaunch:
					var close := false
					for p in (w as WaysideLaunch).course.platforms:
						if p.kind == JumpPlatform.Kind.LAUNCH and Wayside.flat(s.at, Wayside.where(p)) < 2.5:
							close = true
					check(not close, "%s: a launch pad on the route near %s" % [key, f.layout.cell_of(s.at)])
				elif w is WaysideHops or w is WaysideRuin:
					check(not Wayside.near_any(s.at, w.points(), 3.0), "%s: a %s on the route near %s" % [key, w.kind, f.layout.cell_of(s.at)])
				elif w is WaysideGust:
					var g := w as WaysideGust
					check(Wayside.flat(s.at, g.path[g.nearest(s.at)]) > Tuning.WAYSIDE_GUST_HALF + 1.0,
						"%s: the wind on the route near %s" % [key, f.layout.cell_of(s.at)])
		_drop(f)


func test_launch_lines_pass_the_jump_kit() -> void:
	for key in KEYS:
		var f := _field(key, 5, ["launch", "launch"])
		eq(f.waysides.size(), 2, "%s: two forced launch lines" % key)
		for w in f.waysides:
			var line := w as WaysideLaunch
			eq(line.course.validate(), [] as Array[String], "%s: sizing rules" % key)
			check(line.course.platforms.size() >= 3 and line.course.platforms.size() <= 5, "two to four pads and a landing")
			eq(line.shards.size(), (line.course.platforms.size() - 1) * WaysideLaunch.SHARD_SHARES.size(), "shards over every throw")
		_drop(f)


## A chain of throws must not add up how far off centre each began (a ride once missed the last landing by 2 m).
func test_a_launch_throws_you_at_the_middle_of_the_next_pad() -> void:
	var f := _field("saltmere", 5, ["launch"])
	var pads: Array = (f.waysides[0] as WaysideLaunch).course.platforms
	var pc := _player()
	var to: Vector3 = pads[1].global_position
	for off in [Vector3.ZERO, Vector3(1.0, 0, 0.4), Vector3(-0.9, 0, -0.8)]:
		pc.global_position = pads[0].global_position + off
		var a: Dictionary = pads[0].arc()
		var lands: Vector3 = pc.global_position + pads[0]._flat_from(pc, a) * a.time
		near(Wayside.flat(lands, to), 0.0, 0.01, "from %s off the middle it lands on the middle" % off)
	_drop(f, pc)


func test_none_and_forced_kinds() -> void:
	var none := _field("saltmere", 4, [""])
	eq(none.waysides.size(), 0, "[\"\"] places none")
	_drop(none)
	var gusts := _field("saltmere", 4, ["gust", "gust", "gust"])
	eq(gusts.waysides.map(func(w): return w.kind), [&"gust", &"gust", &"gust"], "the forced kinds")
	_drop(gusts)


func test_a_course_can_keep_them_off() -> void:
	var f := _field("saltmere", 3, [""])
	var s := Wayside.Survey.of(f)
	var was := Wayside.plan(s, 9)
	var spot: Vector3 = was[0].layout.points[0]
	var area := Rect2(spot.x - 20.0, spot.z - 20.0, 40.0, 40.0)
	f.keep_waysides_out(area)
	for got in Wayside.plan(Wayside.Survey.of(f), 9):
		for p in got.layout.points:
			check(not area.has_point(Vector2(p.x, p.z)), "nothing on the kept ground")
	_drop(f)


func test_launch_pays_each_shard_once() -> void:
	var f := _field("saltmere", 5, ["launch"])
	var line := f.waysides[0] as WaysideLaunch
	var pc := _player()
	var pads: Array = line.layout.pads
	for lap in 2:
		for i in line.shards.size():
			pc.global_position = line.shards[i] - Vector3(0, 0.9, 0)
			line.tick(0.016, [pc])
		pc.global_position = pads[-1] + Vector3(0, WaysideLaunch.TOP, 0)
		line.tick(0.016, [pc])
	check(line.done, "done on landing at the far end")
	eq(_paid.size(), line.shards.size() + 1, "each shard once, the bonus once")
	eq(_paid_total(), line.shards.size() * Tuning.WAYSIDE_SHARD_PAY + Tuning.WAYSIDE_ALL_BONUS, "what it pays")
	eq(line.paid, _paid_total(), "counted")
	check(_paid_total() < BloomSurge.SHARDS, "small beside a field event")
	_drop(f, pc)


func test_gust_carries_you_and_pays_once() -> void:
	var f := _field("saltmere", 5, ["gust"])
	var lane := f.waysides[0] as WaysideGust
	var pc := _player()
	# Against the wind: no push.
	var i := lane.path.size() / 2
	var along: Vector3 = ((lane.path[i + 1] as Vector3) - lane.path[i - 1]).normalized()
	pc.global_position = lane.path[i]
	pc.velocity = -along * 6.0
	lane.tick(0.016, [pc])
	near(pc.terrain_mult, 1.0, 0.001, "walking against it is as walking")
	pc.velocity = along * 6.0
	lane.tick(0.016, [pc])
	near(pc.terrain_mult, Tuning.WAYSIDE_GUST_MULT, 0.001, "with it you are carried faster")
	pc.global_position = lane.path[i] + Vector3(along.z, 0, -along.x) * (Tuning.WAYSIDE_GUST_HALF + 1.0)
	pc.terrain_mult = 1.0
	lane.tick(0.016, [pc])
	near(pc.terrain_mult, 1.0, 0.001, "beside the lane, nothing")
	for lap in 2:
		for p in lane.lights:
			pc.global_position = p
			lane.tick(0.016, [pc])
	check(lane.done, "every light lit")
	eq(_paid_total(), lane.lights.size() * Tuning.WAYSIDE_LIGHT_PAY + Tuning.WAYSIDE_ALL_BONUS, "each light once, the bonus once")
	check(_paid_total() < BloomSurge.SHARDS, "small beside a field event")
	_drop(f, pc)


## A place for `_pick` to choose, `at` m along the route (its spot only has to be far from the others).
func _place(kind: StringName, at: float) -> Dictionary:
	var p := Vector3(at, 0, 0)
	return {"kind": kind, "layout": {}, "points": [p], "d": at, "seen": [], "mid": p, "reach": 0.0}


func test_the_next_trip_opens_with_the_other_kind_where_it_can() -> void:
	var f := _field("saltmere", 3, [""])
	var s := Wayside.Survey.of(f)
	var bare := Wayside.busy(s.route, s.content, s.siege)
	var pool: Array = []
	for at in [150.0, 500.0, 850.0]:
		for kind in Wayside.KINDS:
			pool.append(_place(kind, at))
	var rng := RandomNumberGenerator.new()
	for avoid in Wayside.KINDS:
		var full := 0
		for i in 8:   # as plan() does: several choices, the whole ones count
			rng.seed = i
			var got: Array = Wayside._pick(s, bare, pool, [], 3, 5, avoid, rng, false, true).chosen
			check(got[0].kind != avoid, "%s led last trip and leads again" % avoid)
			for n in range(1, got.size()):
				check(got[n].kind != got[n - 1].kind, "taking turns")
			full += 1 if got.size() == 3 else 0
		check(full > 0, "three places, the other kind first")
	# The trip's opener is remembered under the field, only while memory is on.
	var was := EventStage.remember
	EventStage.remember = true
	var plan := Wayside.plan(s, 41, [], "test:place")
	eq(Wayside._last.get("test:place", &""), plan[0].kind, "remembered")
	EventStage.remember = was
	Wayside._last.erase("test:place")
	_drop(f)
