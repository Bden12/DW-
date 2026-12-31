extends TestCase
## Step 671: the leaning ruin's three sizes (GDD 09 "Waysides"): every step in reach, room for each in all four fields, how often the big
## ones come, the tall one's ledge and chest. The real climbs, with the player's own legs, are tools/wayside_shot.gd's (SIZE=1|2).

const KEYS := ["saltmere", "gloamfen", "aetherworks", "skyreach"]

var _paid: Array = []


func _field(key: String, forced: Array, seed_value: int = 5) -> FieldArea:
	var def := RegionDef.by_key(key)
	var f: FieldArea = def.field_script.new()
	f.def = def
	f.zone_min = def.field_band_for(f.mode).x
	f.zone_max = def.field_band_for(f.mode).y
	f.rng.seed = seed_value
	f.forced_hunt = 0
	f.forced_waysides = forced
	f.forced_chain = 0
	TestCase.tree.root.add_child(f)
	_paid = []
	f.event_reward.connect(func(s, _g, _a): _paid.append(s))
	return f


func _drop(f: FieldArea) -> void:
	WaysideRuin.forced_size = -1
	TestCase.tree.root.remove_child(f)
	f.free()


func _ruin(size: int, hand: float) -> WaysideRuin:
	var plan := WaysideRuin.tower(size, hand)
	var w := Wayside.make(&"ruin") as WaysideRuin
	w.layout = {"mid": Vector3.ZERO, "steps": plan.steps, "ends": plan.ends, "size": size, "hand": hand, "points": plan.steps, "keep": []}
	return w


func test_every_step_is_in_reach_for_all_sizes_and_hands() -> void:
	var f := _field("saltmere", [""])
	for size in 3:
		for hand in [1.0, -1.0]:
			var w := _ruin(size, hand)
			f.add_child(w)
			w.set_up(f)
			var who := "size %d hand %d" % [size, int(hand)]
			eq(w.reach_issues(), [] as Array[String], "%s: every jump" % who)
			eq(w.course.validate(), [] as Array[String], "%s: the kit's own rules" % who)
			eq(w.steps.size(), [4, 7, 11][size], "%s: steps" % who)
			near(w.height(), [4.5, 7.2, 10.8][size], 0.01, "%s: how high" % who)
			# Nothing over your head within a jump's reach, and no step inside the tower or another step.
			for i in w.steps.size():
				var p := w.steps[i]
				for spot in ([p._home, p.end_b] if p.moves() else [p._home]):
					check(Wayside.flat(spot, Vector3.ZERO) - p.size.x * 0.5 > float(Tuning.WAYSIDE_RUIN_SIZES[size].core) + 0.9, "%s: step %d clear of the tower" % [who, i])
					for k in range(i + 1, w.steps.size()):
						var q := w.steps[k]
						for other in ([q._home, q.end_b] if q.moves() else [q._home]):
							if WaysideRuin.pad_gap(spot, other, (p.size.x + q.size.x) * 0.5) < 0.6:
								check(other.y - q.size.y - q.pillar - spot.y > 3.4, "%s: room to jump on step %d under step %d" % [who, i, k])
			w.free()
	_drop(f)


## True if nothing of the tower stands between the camera and `p`: its steps, the shaft and the crown, a little slimmer than they are.
func _seen(w: WaysideRuin, on: int, cam: Vector3, p: Vector3) -> bool:
	for k in 240:
		var at := cam.lerp(p, k / 240.0)
		if at.distance_to(p) < 0.35:
			return true
		var r := Wayside.flat(at, Vector3.ZERO)
		if at.y < w.height() and r < 1.3 or at.y < w.height() and at.y > w.height() - 0.4 and r < w.crown_half():
			return false
		for q in w.steps.slice(0, on + WaysideRuin.AHEAD + 1):   # the rest are folded away
			var d: Vector3 = at - q._home
			if absf(d.x) < q.size.x * 0.45 and absf(d.z) < q.size.z * 0.45 and d.y < -0.05 and d.y > -q.size.y:
				return false
	return true


func test_the_view_shows_you_and_the_next_step_all_the_way_round() -> void:
	var f := _field("saltmere", [""])
	for size in [1, 2]:
		for hand in [1.0, -1.0]:
			var w := _ruin(size, hand)
			f.add_child(w)
			w.set_up(f)
			var all: Array = w.steps + [w.crown]
			for turn in 8:
				var yaw := TAU * turn / 8.0
				for i in w.steps.size():
					var at: Vector3 = all[i]._home
					var v := w.view_of(at, Vector3.BACK.rotated(Vector3.UP, yaw))
					var p := deg_to_rad(v.pitch)
					var cam := at.lerp(v.center, 0.5) + Vector3(0, sin(p), cos(p)).rotated(Vector3.UP, yaw) * float(v.wide)
					var next: Vector3 = all[i + 1]._home
					var shows := [Vector3(0, 0.05, 0), Vector3(0.7, 0.05, 0.7), Vector3(-0.7, 0.05, 0.7), Vector3(0.7, 0.05, -0.7), Vector3(-0.7, 0.05, -0.7)].filter(
						func(o): return _seen(w, i, cam, next + o)).size()
					check(_seen(w, i, cam, at + Vector3(0, 1.2, 0)), "size %d hand %d, camera at %d: you show on step %d" % [size, int(hand), turn * 45, i])
					check(shows >= 3, "size %d hand %d, camera at %d: step %d shows from step %d (%d of 5)" % [size, int(hand), turn * 45, i + 1, i, shows])
			w.free()
	_drop(f)


func test_the_small_one_is_as_it_was() -> void:
	var small: Dictionary = Tuning.WAYSIDE_RUIN_SIZES[0]
	eq([small.steps, small.pay, small.crown, small.round, small.core], ["cccc", 36, 1.4, 3.7, 1.35], "its plan")
	eq(WaysideRuin.tower(0, 1.0).steps, WaysideRuin.climb(1.0), "its steps")
	var pays: Array = Tuning.WAYSIDE_RUIN_SIZES.map(func(s): return s.pay)
	check(pays[0] < pays[1] and pays[1] < pays[2] and pays[2] < BloomSurge.SHARDS, "pay grows with the climb, under an event's")


func test_the_bigger_ones_find_room_in_all_four_fields() -> void:
	for key in KEYS:
		var f := _field(key, [""])
		var s := Wayside.Survey.of(f)
		var found := [0, 0, 0]   # places by size, of all that placement looked at for a middle and for a tall one
		for size in [1, 2]:
			WaysideRuin.forced_size = size
			eq(Wayside.plan(s, 700 + size, ["ruin"]).size(), 1, "%s: always one that fits" % key)
		for got in s.places:
			if got.kind != &"ruin":
				continue
			found[got.layout.size] += 1
			eq(got.layout.steps.size(), [4, 7, 11][got.layout.size], "%s: a whole one" % key)
			for p in got.layout.points.slice(1):
				check(s.ok(p, 1.2, Tuning.WAYSIDE_OFF_ROUTE, Wayside.PADS), "%s: size %d on open ground" % [key, got.layout.size])
		if key == "gloamfen":   # its dry ground is taken (tools/ruin_room.gd): the small one stands in
			check(found[0] > 0 and found[2] == 0, "gloamfen: the small one stands in %s" % [found])
		else:
			check(found[1] > 0 and found[2] > 0, "%s: room for a middle and a tall one %s" % [key, found])
		_drop(f)


func test_harder_modes_and_later_regions_roll_bigger() -> void:
	eq(Tuning.WAYSIDE_RUIN_BIG.size(), Enums.Mode.size(), "a share for every mode")
	var share := func(region: int, mode: int, at_least: int) -> int:
		return range(200).filter(func(i): return WaysideRuin.roll_size(i / 200.0, region, mode) >= at_least).size()
	for size in [1, 2]:
		for region in 4:
			for mode in Enums.Mode.size():
				if mode > 0:
					check(share.call(region, mode, size) > share.call(region, mode - 1, size), "size %d: mode %d over the one before" % [size, mode])
				if region > 0:
					check(share.call(region, mode, size) > share.call(region - 1, mode, size), "size %d: region %d over the one before" % [size, region])
	check(share.call(0, 0, 2) <= 20 and share.call(3, 3, 2) <= 60, "the tall one stays rare")
	check(share.call(3, 3, 0) - share.call(3, 3, 1) > 30, "the small one never goes away")


func test_a_fall_on_the_tall_one_goes_back_to_the_ledge() -> void:
	var f := _field("saltmere", [""])
	WaysideRuin.forced_size = 2
	var s := Wayside.Survey.of(f)
	Wayside.plan(s, 7, ["ruin"])
	var r := Wayside.stand(f, s.places.filter(func(p): return p.layout.get("size", 0) == 2)[0]) as WaysideRuin
	eq(r.size, 2, "a tall one fits")
	var b := Node3D.new()
	f.add_child(b)
	var ledge := r.steps[r._ledge]
	eq(ledge.kind, JumpPlatform.Kind.STATIC, "the ledge holds")
	var stand := func(i: int) -> void:
		b.global_position = r.steps[i].global_position
		r.tick(0.016, [b])
	var fall := func(from: Vector3, up: float) -> void:   # up, then down to the grass
		b.global_position = from + Vector3(0, up, 0)
		r.tick(0.016, [b])
		for i in 200:
			if b.global_position.y <= 0.0 or b.global_position.distance_to(ledge.global_position) < 0.2:
				break
			b.global_position.y -= 0.15
			r.tick(0.016, [b])
	var beside := func(i: int, out: float) -> Vector3:
		var p: Vector3 = r.steps[i].global_position
		return p + ((p - (r.layout.mid as Vector3)) * Vector3(1, 0, 1)).normalized() * out
	var out := func() -> int: return r.steps.filter(func(p): return p.raised).size()
	eq(out.call(), WaysideRuin.AHEAD + 1, "the far steps are folded away")
	for i in 70:
		r.tick(0.016, [b])
	stand.call(3)
	eq(out.call(), 3 + WaysideRuin.AHEAD + 1, "and come out as you near them")
	# Under the ledge a fall costs the climb, as on the small one.
	stand.call(3)
	fall.call(beside.call(3, 1.7), 0.8)
	eq(r.falls, 0, "no ledge yet, no catch")
	check(b.global_position.y <= 0.1, "on the grass")
	stand.call(r._ledge)
	stand.call(8)
	fall.call(beside.call(8, 1.7), 0.8)
	eq(r.falls, 1, "caught")
	near(b.global_position.distance_to(ledge.global_position), 0.1, 0.05, "on the ledge")
	r.tick(0.016, [b])
	fall.call(beside.call(r._ledge, 2.6), 0.9)
	eq(r.falls, 2, "a missed first jump off the ledge too")
	r.tick(0.016, [b])
	fall.call(beside.call(r._ledge, 2.6), 0.0)
	eq(r.falls, 3, "and a step off it with the stick still held")
	for i in 130:
		r.tick(0.016, [b])
	fall.call(beside.call(r._ledge, 2.6), 0.0)
	eq(r.falls, 3, "walking off it is the way down")
	stand.call(r._ledge)
	stand.call(8)
	fall.call(beside.call(8, 4.2), 0.9)
	eq(r.falls, 3, "and so is a leap well clear of the tower")
	# The top.
	check(not r.chest.enabled and f.chests.has(r.chest) and Tuning.DROP_TABLE.has(r.chest.loot_table), "a real chest, shut until you are there")
	b.global_position = r.crown.global_position
	r.tick(0.016, [b])
	r.tick(0.016, [b])
	check(r.done, "the crown")
	eq(_paid, [Tuning.WAYSIDE_RUIN_SIZES[2].pay], "the prize, once")
	_drop(f)
