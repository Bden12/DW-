extends TestCase
## Step 623: Gloamfen's leaf skimmer (GDD 09 "The leaf skimmer"): where its lane runs, what it pays, and that no way of
## ending a ride leaves anything behind. tools/ride_play.gd rides it with real keys and physics.

const DT := 1.0 / 60.0

var _paid: Array = []


func _field(seed_value := 11) -> GloamfenField:
	var def := RegionDef.by_key("gloamfen")
	var f := GloamfenField.new()
	f.def = def
	f.zone_min = def.field_band_for(f.mode).x
	f.zone_max = def.field_band_for(f.mode).y
	f.rng.seed = seed_value
	f.forced_hunt = 0
	f.forced_waysides = [""]
	TestCase.tree.root.add_child(f)
	_paid = []
	f.event_reward.connect(func(s, g, _a): _paid.append([s, g]))
	return f


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	TestCase.tree.root.add_child(pc)
	return pc


func _drop(f: GloamfenField, pc: PlayerController) -> void:
	TestCase.tree.root.remove_child(pc)
	pc.free()
	TestCase.tree.root.remove_child(f)
	f.free()


func _total() -> int:
	return _paid.reduce(func(a, b): return a + b[0], 0)


## Rides from landing `end` as the player's own tick would: `steer` is asked for the push each tick, `feet` for the height.
func _ride(ride: MereRide, pc: PlayerController, end: int, steer: Callable, feet: Callable, secs := 20.0) -> float:
	pc.global_position = ride.landing_at(end)
	ride.board(pc, end)
	var t := 0.0
	while pc.ride != null and t < secs:
		var v := ride.drive(pc, steer.call(), DT)
		if pc.ride == null and ride.last_end == "in the water":
			break   # set down on the bank already
		pc.global_position += v * DT
		pc.global_position.y = feet.call()
		t += DT
	return t


func _no_push() -> Vector3:
	return Vector3.ZERO


func _clean(ride: MereRide, pc: PlayerController, how: String) -> void:
	ride.watch(3.0, [pc])
	ride.watch(3.0, [pc])
	check(pc.ride == null and ride.rider == null, "%s: nobody aboard" % how)
	eq(pc.get_collision_exceptions().size(), 0, "%s: every wall is solid again" % how)


func test_the_lane_keeps_to_the_mere() -> void:
	var f := _field()
	var ride := f.leaf_ride
	eq(f.rides, [ride] as Array[Wayside], "the field's one ride")
	check(not f.waysides.has(ride), "not one of the trip's waysides")
	for i in int(ride.length) + 1:
		var room := Tuning.RIDE_HALF * clampf(minf(i, ride.length - i) / 8.0, 0.0, 1.0)
		for side in [-room, 0.0, room]:
			var p := ride.spot(i, side)
			var c := f.layout.cell_of(p)
			eq(f.layout.at(c.x, c.y), "~", "%d m along, %.1f to the side is on the mere (cell %s)" % [i, side, c])
	for pack in f.layout.find("p"):
		for i in int(ride.length) + 1:
			check(Wayside.flat(f.layout.center_v(pack), ride.spot(i, 0.0)) > 12.0, "clear of the pack at %s" % pack)
	for end in 2:
		check(f.events.all(func(ev): return Wayside.flat(ev.at, ride.boarding(end)) > 14.0), "no event springs at landing %d" % end)
	_drop(f, _player())


func test_you_can_leap_ashore_all_the_way_and_never_past_a_course() -> void:
	var f := _field()
	var ride := f.leaf_ride
	# What can be walked to before any idol is lit: the same flood as test_gloamfen.
	var seen := {f.layout.find("C")[0]: true}
	var q: Array = seen.keys()
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if n.x >= 0 and n.y >= 0 and n.x < f.layout.width and n.y < f.layout.height and not seen.has(n) and f.walkable(n.x, n.y):
				seen[n] = true
				q.append(n)
	for i in ride.landing.size():
		var to := ride.landing[i]
		check(seen.has(f.layout.cell_of(to)), "%d m along: the bank at %s is one you could walk to" % [i, to])
		check(f.hazards.all(func(h): return absf(h.position.x - to.x) > h.size.x * 0.5 or absf(h.position.z - to.z) > h.size.y * 0.5), "%d m along: no pool there" % i)
		var room := Tuning.RIDE_HALF * clampf(minf(i, ride.length - i) / 8.0, 0.0, 1.0)
		var best := INF
		for side in [-room, room]:
			best = minf(best, Wayside.flat(ride.spot(i, side), to))
		check(best <= Tuning.RIDE_LEAP, "%d m along: %.1f m from the lane's edge to the bank" % [i, best])
	_drop(f, _player())


func test_both_ways_arrive_and_pay_once() -> void:
	var f := _field()
	var ride := f.leaf_ride
	var pc := _player()
	for lap in 3:
		var end := lap % 2
		var steer := func() -> Vector3:
			var want := 0.0
			var near := 12.0
			for i in ride.lights.size():
				var gap: float = (MereRide.LIGHTS[i][0] * ride.length - ride.s) * ride.way
				if not ride.caught[i] and gap > -0.4 and gap < near:
					near = gap
					want = MereRide.LIGHTS[i][1]
			var d := ride.along(ride.s)
			return Vector3(d.z, 0, -d.x) * clampf((want - ride.off) * 2.0, -1.0, 1.0)
		var feet := func() -> float:   # in the air over the low roots
			return 0.8 if MereRide.BAR_ROOTS.any(func(b): return absf(b * ride.length - ride.s) < 2.0) else 0.0
		var t := _ride(ride, pc, end, steer, feet)
		eq(ride.last_end, "landed", "lap %d lands" % lap)
		check(t > 5.0 and t < 10.0, "lap %d takes %.1f s" % [lap, t])
		near(Wayside.flat(pc.global_position, ride.landing_at(1 - end)), 0.0, 0.3, "lap %d ends on the far leaf" % lap)
		eq(ride.caught.count(true), ride.lights.size(), "lap %d: every light can be caught in one ride" % lap)
		pc.global_position = ride.boarding(1 - end) + (MereRide.LANDINGS[1 - end] as Vector3) * 1.0
		_clean(ride, pc, "lap %d" % lap)
	eq(_total(), ride.lights.size() * Tuning.RIDE_LIGHT_PAY + Tuning.RIDE_ALL_BONUS, "each light once a trip, the bonus once")
	check(ride.done, "done")
	check(_total() <= 44, "no more than the best wayside")
	_drop(f, pc)


func test_hands_off_still_arrives_and_two_roots_running_tip_you_in() -> void:
	var f := _field()
	var ride := f.leaf_ride
	var pc := _player()
	pc.hp = pc.max_hp
	for end in 2:
		_ride(ride, pc, end, _no_push, func(): return 0.0)
		eq(ride.last_end, "landed", "from landing %d, hands off" % end)
		pc.global_position = ride.boarding(end) + (MereRide.LANDINGS[end] as Vector3) * 1.0
		_clean(ride, pc, "hands off")
	eq(pc.hp, pc.max_hp, "roots slow you, they do not hurt")
	pc.global_position = ride.landing_at(0)
	ride.board(pc, 0)
	ride.s = 20.0
	pc.global_position = ride.spot(20.0, 0.0)
	check(ride._bump(pc, pc.global_position, 0), "the first root only slows")
	check(not ride._bump(pc, pc.global_position, 1), "the second, still reeling, tips you in")
	near(Wayside.flat(pc.global_position, ride.bank_near(20.0)), 0.0, 0.01, "put on the nearest bank")
	near(pc.hp, pc.max_hp * (1.0 - Tuning.FALL_HP_SHARE), 0.5, "a jump course fall's cost")
	_clean(ride, pc, "tipped in")
	_drop(f, pc)


func test_every_way_off_leaves_nothing_behind() -> void:
	var f := _field()
	var ride := f.leaf_ride
	var pc := _player()
	for how in ["leap", "teleport", "death"]:
		pc.hp = pc.max_hp
		pc.global_position = ride.landing_at(0)
		ride.board(pc, 0)
		check(pc.get_collision_exceptions().size() > 0, "%s: the rider passes the mere's walls" % how)
		for i in 150:
			pc.global_position += ride.drive(pc, Vector3.ZERO, DT) * DT
		check(pc.ride == ride, "%s: still riding" % how)
		match how:
			"leap":
				check(not ride.can_leap(Vector3.LEFT), "no leap from the middle of the lane")
				for i in 60:
					if not ride.can_leap(Vector3.LEFT):
						pc.global_position += ride.drive(pc, Vector3.LEFT, DT) * DT
				check(ride.can_leap(Vector3.LEFT), "from the edge by the bank, pushed at it")
				check(not ride.can_leap(Vector3.RIGHT), "never pushed away from it")
				var v := ride._leap(pc)
				var air: float = MoveFeel.launch_flight(0.0).time
				near(Wayside.flat(pc.global_position + v * air, ride.bank_near(ride.s)), 0.0, 0.2, "the arc ends on the bank")
				pc.global_position = ride.bank_near(ride.s)
			"teleport":
				pc.global_position = f.arrival_point()
				pc.snap_visual()
			"death":
				pc.hp = 0.0
				ride.watch(DT, [pc])
				check(pc.ride == null, "a knock-out lets go")
				pc.hp = pc.max_hp
				pc.global_position = f.arrival_point()
		_clean(ride, pc, how)
	# The field put away mid ride (the Gate Disk parks it).
	pc.global_position = ride.landing_at(0)
	ride.board(pc, 0)
	TestCase.tree.root.remove_child(f)
	check(pc.ride == null, "parking the field lets go")
	eq(pc.get_collision_exceptions().size(), 0, "and closes the walls")
	TestCase.tree.root.add_child(f)
	_drop(f, pc)


func test_walking_past_never_boards() -> void:
	var f := _field()
	var ride := f.leaf_ride
	var pc := _player()
	var from := f.layout.center_v(Vector2i(16, 2))
	for to in f.nav_path(from, f.layout.center_v(Vector2i(20, 13))):
		for i in 20:
			var at := from.lerp(to, i / 20.0)
			check(ride.gate(at) < 0, "the walk down the shore is clear of the leaves at %s" % at)
			pc.global_position = at
			ride.watch(DT, [pc])
		from = to
	check(pc.ride == null and pc.get_collision_exceptions().is_empty(), "never aboard, never through a wall")
	_drop(f, pc)
