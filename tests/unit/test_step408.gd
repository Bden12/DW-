extends TestCase
## Step 408: generated caves for the Lantern Deep (GDD 20 Step B). Every section by itself, then many whole trips.

const SEEDS := 150


func _all_sections() -> Array:
	return DeepSections.ARRIVALS + DeepSections.GALLERIES + DeepSections.CAVERNS + DeepSections.WORKINGS + DeepSections.STEADS


func test_sections_fit_together() -> void:
	for s in _all_sections():
		var rows: Array = s.rows
		for r: String in rows:
			eq(r.length(), (rows[0] as String).length(), "%s: rows of one width" % s.id)
			check(r.begins_with("#") and r.ends_with("#"), "%s: closed at both sides" % s.id)
		for edge: String in [rows[0], rows[rows.size() - 1]]:
			var bare := edge.replace("#", "")
			check(bare == "" or (bare == ".." and edge.contains("..")), "%s: an opening is two cells and alone in its row" % s.id)
		eq(DeepMap.port(rows[0]) < 0.0, s.has("stead"), "%s: only a lampstead ends the road" % s.id)
		eq(DeepMap.port(rows[rows.size() - 1]) < 0.0, s.has("door"), "%s: only an arrival starts it" % s.id)
	for s in DeepSections.GALLERIES + DeepSections.CAVERNS:
		check(s.has("stop"), "%s halts the beetle" % s.id)


func test_mirror_is_its_own_inverse() -> void:
	for s in _all_sections():
		var back := DeepMap.mirrored(DeepMap.mirrored(s))
		eq(back.rows, s.rows, "%s: rows" % s.id)
		for i in s.way.size():
			check((back.way[i] as Vector2).is_equal_approx(s.way[i]), "%s: road" % s.id)


func test_same_seed_same_trip() -> void:
	eq(var_to_str(DeepMap.make(77, 1)), var_to_str(DeepMap.make(77, 1)), "the same trip twice")
	eq(DeepFights.roll(77, 2), DeepFights.roll(77, 2), "and the same fights")
	var shapes := {}
	for i in 60:
		shapes["\n".join(DeepMap.make(1000 + i).rows)] = true
	check(shapes.size() > 50, "sixty seeds give %d different caves" % shapes.size())


## Whole trips, as the game builds them: the beetle fits, fights have room, everything can be reached.
func test_every_trip_is_sound() -> void:
	var used := {}
	for n in SEEDS:
		var depth := 1 + n % 12
		var m := DeepMap.make(n * 7919 + 1, depth)
		var who := "seed %d (%s)" % [m.seed, ", ".join(m.sections)]
		for id in m.sections:
			used[id] = true
		var s := DeepSegment.new()
		s.prepare(m)
		eq(m.stops.size(), DeepMap.stops_at(depth), who + ": stops for its depth")
		var tight := 99.0
		var d := 2.0
		while d < s.road.get_baked_length():
			var p := s.road.sample_baked(d)
			tight = minf(tight, -s.rock.edge_distance(p.x, p.z))
			d += 1.5
		check(tight > 1.7, who + ": the beetle fits (%.1f m at the tightest)" % tight)
		var from := s.layout.cell_of(s.place(m.arrive))
		check(s.layout.is_floor(from.x, from.y), who + ": you arrive on floor")
		var whole := DeepMap._cluster(m.rows.map(func(r: String) -> String: return _flat(r)), from, "o").size()
		eq(whole, "".join(m.rows).replace("#", "").length(), who + ": every cell can be walked to")
		for k in ["stead", "end_chest", "portal"]:
			var p := s.place(m[k])
			check(s.rock.edge_distance(p.x, p.z) < -1.5, who + ": %s stands clear" % k)
		var last := 0.0
		for v: Vector2 in m.stops:
			var o := s.road.get_closest_offset(s.place(v))
			check(o > last + 10.0, who + ": stops come one after another")
			last = o
			var room := 0
			for i in 64:
				var p := s.place(v) + Vector3(i % 8 - 3.5, 0, floorf(i / 8.0) - 3.5) * 2.4
				room += int(s.rock.edge_distance(p.x, p.z) < -1.1)
			check(room >= 24, who + ": a stop has room to fight (%d of 64)" % room)
			for q in m.pieces:
				if q[0] == "frame":
					check(Vector2(q[1], q[2]).distance_to(v) * 5.0 > 7.5, who + ": no beam by a stop")
		check(s.road.get_baked_length() < 100.0 + 55.0 * m.stops.size(), who + ": %d m of road" % int(s.road.get_baked_length()))
		_check_pieces(m, s, who)
		s.free()
	eq(used.size(), _all_sections().size(), "every section turns up")


func _flat(r: String) -> String:
	for ch in ".psdckLA":
		r = r.replace(ch, "o")
	return r


func _check_pieces(m: Dictionary, s: DeepSegment, who: String) -> void:
	var count := {}
	for q in m.pieces:
		var id: String = q[0]
		count[id] = int(count.get(id, 0)) + 1
		check(StringName(id) in DeepKit.PIECES, who + ": known piece " + id)
		var p := s.spot(q[1], q[2])
		check(s.rock.edge_distance(p.x, p.z) < 0.1, who + ": %s at %.1f, %.1f is not in the rock" % [id, q[1], q[2]])
		if id != "frame" and id != "lampstead" and id != "seam_cracked":
			var gap := s.road.get_closest_point(p).distance_to(p)
			check(gap > 1.6, who + ": %s at %.1f, %.1f is off the road (%.1f m)" % [id, q[1], q[2], gap])
	var seams: int = count.get("seam_a", 0) + count.get("seam_b", 0) + count.get("seam_c", 0)
	check(seams >= 4, who + ": %d seams" % seams)
	check(int(count.get("crook_lamp", 0)) >= 3, who + ": %d waylamps" % int(count.get("crook_lamp", 0)))
	eq(m.lit.size(), 1, who + ": one lamp already burning")
	eq(int(count.get("seam_cracked", 0)), m.chests.size(), who + ": a cracked seam for each cache")
