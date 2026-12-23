extends TestCase
## Step 460 (GDD 20): hazard caves below the Drowned Gate. The chart keeps every road and every other cave; bad ground lies across the beetle's
## road, and at every moment there is somewhere safe to stand in its light, and a way from there to the next such place.

const CELL := 0.75             # the walker's grid (m)
const STEP := 0.17             # and its step (s): 4.4 m/s, where you run at 6
const BODY := 0.4              # what it keeps clear of a hazard's edge
## Before this step: every cave of rows 1-45, its kind and its roads, by chart seed. (Retaken at step 477 with the kinds of rows 20, 30 and 40 left out:
## those are colossi now. Their roads are the same.)
const BEFORE := {402: 3310944448, 446001: 920357701, 7: 2098770636, 90210: 3024680889}


func _cave(seed_value: int, depth: int, biome: int) -> DeepSegment:
	var m := DeepMap.make(seed_value, depth, DeepChart.HAZARD)
	m.biome = DeepBiome.NAMES.keys()[biome]
	var s := DeepSegment.new()
	s.biome = m.biome
	s.prepare(m)
	return s


func test_no_road_and_no_other_cave_changes() -> void:
	for s: int in BEFORE:
		var c := DeepChart.make(s, 45)
		var ids := c.keys().filter(func(i: int) -> bool: return c[i].depth <= 45)      # another test may have drawn it deeper
		ids.sort()
		var all := ids.map(func(i: int) -> Array:
			return [i, "x" if c[i].depth in [20, 30, 40] else "road" if c[i].kind == DeepChart.HAZARD else String(c[i].kind), Array(c[i].links).filter(func(k: int) -> bool: return k < 460)])
		eq(hash(var_to_str(all)), BEFORE[s], "chart %d, but for old roads gone bad" % s)


func test_bad_ground_is_only_below_the_gate() -> void:
	var bad := 0
	var all := 0
	for s in 40:
		var c := DeepChart.make(460_000 + s, 60)
		for cave: Dictionary in c.values():
			if cave.depth <= DeepChart.LAST:
				check(cave.kind != DeepChart.HAZARD, "none at depth %d" % cave.depth)
				continue
			all += 1
			bad += int(cave.kind == DeepChart.HAZARD)
	var share := float(bad) / all
	check(share > 0.08 and share < 0.16, "about one cave in eight (%.3f)" % share)
	check(not DeepChart.title(DeepChart.HAZARD).is_empty() and not DeepChart.about(DeepChart.HAZARD).is_empty(), "it has its words")


func test_only_a_hazard_cave_has_it() -> void:
	for n in 30:
		var m := DeepMap.make(n * 77 + 1, 13 + n % 20)
		check(not m.has("bands"), "an ordinary cave keeps the safe road")
		var h := DeepMap.make(n * 77 + 1, 13 + n % 20, DeepChart.HAZARD)
		eq(h.sections.size(), m.sections.size() + 1, "one more section")
		check(h.sections[2] in DeepSections.GAUNTLETS.map(func(g: Dictionary) -> String: return g.id), "after the first stop: %s" % [h.sections])


func test_it_can_always_be_crossed_in_the_light() -> void:
	var seen := {}
	var ids := {}
	for n in 120:
		var s := _cave(n * 613 + 5, 13 + n % 24, n % 4)
		var who := "seed %d, %s, %s" % [s.map.seed, s.biome, s.map.sections[2]]
		var bands := s.hazards.filter(func(h: Dictionary) -> bool: return h.has("band"))
		ids[s.map.sections[2]] = true
		for h: Dictionary in bands:
			seen[h.what] = true
			check(h.what in DeepHazards.PAIR[s.biome], who + ": its own biome's")
			check(s.rock.edge_distance(h.at.x, h.at.z) < -0.5, who + ": %s on open floor" % h.what)
		for h: Dictionary in s.hazards:
			if not h.has("band"):
				check(DeepHazards.rim(h.what, h.at, h.along).all(func(p: Vector3) -> bool: return s.road.get_closest_point(p).distance_to(p) >= DeepHazards.ROAD),
					who + ": everything else keeps off the road")
		var mode := Enums.Mode.NIGHTMARE if n % 8 > 3 else Enums.Mode.NORMAL
		var left := _walk(s, bands, mode, n * 0.37)
		check(left == "", "%s, mode %d: %s" % [who, mode, left])
		s.free()
	eq(seen.size(), 8, "all eight cross a road somewhere: %s" % [seen.keys()])
	eq(ids.size(), DeepSections.GAUNTLETS.size(), "every passage turns up")


## The walk itself can fail: a band that never goes quiet is a wall, and it says so.
func test_the_walk_knows_a_wall_when_it_meets_one() -> void:
	var s := _cave(5, 13, DeepBiome.NAMES.keys().find(DeepBiome.WORKINGS))
	var bands := s.hazards.filter(func(h: Dictionary) -> bool: return h.has("band"))
	eq(_walk(s, bands, Enums.Mode.NORMAL, 0.0), "", "as built")
	var geysers: int = bands.filter(func(h: Dictionary) -> bool: return h.what == DeepHazards.GEYSER)[0].band
	check(_walk(s, bands, Enums.Mode.NORMAL, 0.0, geysers) != "", "with one row of geysers always up")
	s.free()


## Every place a walker could be, moment by moment, who stays in the unwidened lamp's circle and is never touched. "" if one gets across.
func _walk(s: DeepSegment, bands: Array, mode: Enums.Mode, t0: float, stuck := -1) -> String:
	var nodes: Array = []           # [node, [grid cells it can hurt]] by mark
	var lo := Vector3(INF, 0, INF)
	var hi := Vector3(-INF, 0, -INF)
	var from := s.road.get_closest_offset(s.place(s.map.bad_from)) - 8.0
	var last := s.road.get_closest_offset(s.place(s.map.bands[-1]))
	for v in range(int(from), int(last) + 10):
		var p := s.road.sample_baked(v)
		lo = lo.min(p)
		hi = hi.max(p)
	lo -= Vector3(10, 0, 10)
	hi += Vector3(10, 0, 10)
	var w := ceili((hi.x - lo.x) / CELL)
	var d := ceili((hi.z - lo.z) / CELL)
	var open := PackedByteArray()
	open.resize(w * d)
	for i in w * d:
		@warning_ignore("integer_division")
		open[i] = int(s.rock.edge_distance(lo.x + (i % w) * CELL, lo.z + (i / w) * CELL) < -0.45)
	for h: Dictionary in bands:
		for n in DeepHazards.build(h, mode):
			for k in (n as DeepFall).marks.size() if n is DeepFall else 1:
				var cells := PackedInt32Array()
				for i in w * d:
					@warning_ignore("integer_division")
					if open[i] and _touches(n, k, Vector3(lo.x + (i % w) * CELL, 0, lo.z + (i / w) * CELL)):
						cells.append(i)
				nodes.append([n, k, cells, h.band == stuck])
	var here := PackedByteArray()
	here.resize(w * d)
	var result := ""
	var t := 0.0
	while from + t * 1.7 < last + 8.0:
		var lamp := s.road.sample_baked(from + t * 1.7)
		var floor_now := open.duplicate()
		for q: Array in nodes:
			if q[3] or _live(q[0], q[1], t0 + t):
				for i: int in q[2]:
					floor_now[i] = 0
		var next := PackedByteArray()
		next.resize(w * d)
		var any := 0
		for z in range(maxi(1, int((lamp.z - 9.0 - lo.z) / CELL)), mini(d - 1, int((lamp.z + 9.0 - lo.z) / CELL) + 1)):
			for x in range(maxi(1, int((lamp.x - 9.0 - lo.x) / CELL)), mini(w - 1, int((lamp.x + 9.0 - lo.x) / CELL) + 1)):
				var i := z * w + x
				if floor_now[i] and (t == 0.0 or here[i] or here[i - 1] or here[i + 1] or here[i - w] or here[i + w]) \
						and Vector2(lo.x + x * CELL - lamp.x, lo.z + z * CELL - lamp.z).length() < Tuning.DEEP_LAMP.x:
					next[i] = 1
					any += 1
		here = next
		if any == 0:
			result = "nowhere left to stand %.0f m in" % (t * 1.7)
			break
		t += STEP
	if result == "":
		var past: float = s.place(s.map.bands[-1]).z - 2.5
		var over := false
		for i in w * d:
			@warning_ignore("integer_division")
			over = over or (here[i] and lo.z + (i / w) * CELL < past)
		if not over:
			result = "nobody gets past the last band"
	for q: Array in nodes:
		if is_instance_valid(q[0]):
			q[0].free()
	return result


func _touches(n: Node3D, k: int, p: Vector3) -> bool:
	if n is DeepBreath:
		return DeepHazards._off(p, n.position, n.rotation.y, DeepBreath.HALF) < BODY
	if n is DeepFall:
		return p.distance_to(n.position + n.marks[k]) < DeepFall.RADIUS[n.kind] + BODY
	var f := n as FloorHazard
	match f.kind:
		FloorHazard.Kind.GEYSER:
			return p.distance_to(f.position) < FloorHazard.GEYSER_RADIUS + BODY
		FloorHazard.Kind.POISON:      # the cloud only comes if you tread on it
			return absf(p.x - f.position.x) < f.size.x * 0.5 + BODY and absf(p.z - f.position.z) < f.size.y * 0.5 + BODY
	return DeepHazards._off(p, f.position, 0.0, f.size * 0.5) < BODY


## Whether it hurts at `t`, by its own clock, a little early and a little late. What lies still always counts: there must be a way round it.
func _live(n: Node3D, k: int, t: float) -> bool:
	n._t = t
	if n is DeepBreath:
		return n.clock() > n.land_at(0) - 0.15
	if n is DeepFall:
		return absf(n.clock() - n.land_at(k)) < 0.2
	var f := n as FloorHazard
	match f.kind:
		FloorHazard.Kind.GEYSER:
			return f._clock() > f.geyser_period() - 0.2 or f._clock() < 0.2
		FloorHazard.Kind.SHOCK:
			return f.phase() == FloorHazard.Phase.LIVE
	return true


func test_ordinary_caves_keep_their_hazards() -> void:
	var s := DeepSegment.new()
	s.prepare(DeepMap.make(4242, 14))
	eq(hash(var_to_str(s.hazards)), 4172496476, "seed 4242, as before this step")
	s.free()


func test_it_pays_and_shows_on_the_chart() -> void:
	check(int(Tuning.DEEP_DEPTH.bad) > 0, "extra deepglass")
	check(DeepChart.HAZARD in DeepChartView.LEGEND_BELOW and not DeepChart.HAZARD in DeepChartView.LEGEND, "in the legend only once you can meet it")
