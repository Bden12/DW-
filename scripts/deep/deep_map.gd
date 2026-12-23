class_name DeepMap
extends RefCounted
## Draws one trip down the Lantern Deep (step 408, GDD 20 Step B) from a seed: which DeepSections, which way round, and
## what stands where. Same seed and depth, same trip (the ranked Deep needs that). DeepSegment builds what this says.
## Your first trip is `first()`, the hand-made one whose look the owner approved.
##
## A map: {"rows", "origin", "way": Array[Vector2], "stops": Array[Vector2], "stead", "door", "arrive": Vector2, "line": the
##  row you cross to start the clock, "marrow": Vector2, "pools", "pieces" (as DeepSections, for the whole map), "lit": Array[Vector2] (waylamps
##  already burning), "chests": Array[Vector2] (caches), "lurks": [[column, row, half-width m, fight index]],
##  "hall": Vector2 (its middle; only the Lode Warden's, step 435: it takes the lampstead's place),
##  "lair": Vector2 (its middle; only a colossus cave's, step 474: the lampstead stands inside, by the way in),
##  "bands": Array[Vector2], "bad_from": Vector2 (a hazard cave's bad ground, step 460: where hazards cross the road, and where it starts),
##  "end_chest", "portal": Vector2, "sections": Array[String], "seed": int, "depth": int (not on the first)}. All in map units (see DeepSections).

const POCKETS := "dk"           # dark ground off the road: richer seams
const LAMP_GAP := 2.9           # cells of road between waylamps
const SHY := 2.6                # metres a wall piece keeps from the beetle's road
const BEAM_CLEAR := 8.0         # metres a frame keeps from a stop


static func first() -> Dictionary:
	return {
		"rows": [
			"#####################",
			"#######LLLLL#########",
			"#######LLLLL###kkk###",
			"##dd###LLLLL###kkk###",
			"##dddssLLLLL####c####",
			"##dd###LLLLL####s####",
			"########LLL####ss####",
			"#########..####s##dd#",
			"#########..sssssssdd#",
			"###ppp###..########d#",
			"##pppp#p...##########",
			"##ppppppp..##########",
			"###pppp...####dd#####",
			"#######...####dd#####",
			"######..ssssssd######",
			"######..#############",
			"######AA#############",
			"######AA#############",
			"#####################",
		],
		"origin": 9, "seed": 402, "sections": ["first"],
		"way": [Vector2(6.75, 16.6), Vector2(7.0, 15.7), Vector2(7.3, 14.4), Vector2(8.4, 13.1), Vector2(9.2, 11.7),
			Vector2(9.9, 10.4), Vector2(10.0, 8.7), Vector2(9.8, 6.9), Vector2(9.5, 5.2), Vector2(9.5, 3.7)],
		"stops": [Vector2(7.6, 14.1), Vector2(9.0, 12.0)], "stead": Vector2(9.5, 3.7),
		"door": Vector2(7.0, 17.85), "arrive": Vector2(7.35, 17.05), "line": 16.2, "marrow": Vector2(7.6, 16.5),
		"chests": [Vector2(16.5, 2.6)], "end_chest": Vector2(8.4, 4.6), "portal": Vector2(10.7, 4.7),
		"lurks": [[3.4, 4.5, 6.0, 0], [18.6, 7.8, 6.0, 1]], "lit": [Vector2(7.55, 11.35)],
		"pools": [[4.1, 11.1, 5.6], [6.1, 12.1, 3.4], [5.0, 9.9, 2.6], [7.5, 10.9, 3.1], [7.9, 11.9, 1.9], [9.6, 13.7, 1.5],
			[12.9, 14.6, 1.8], [10.7, 8.1, 1.6], [14.9, 8.4, 1.7], [3.6, 3.9, 2.0], [7.8, 2.0, 2.0], [16.8, 2.9, 1.5], [6.5, 17.2, 1.1]],
		"pieces": [
			["lampstead", 9.5, 3.7, 0, 1.0],
			["frame", 7.0, 15.9, 0, 1.75], ["frame", 10.0, 9.05, 0, 1.75], ["half_frame", 8.12, 6.1, 90, 1.5], ["half_frame", 10.88, 6.1, -90, 1.5],
			["frame", 8.2, 14.5, 90, 1.0], ["frame", 11.2, 8.5, 90, 1.0], ["frame", 6.9, 4.5, 90, 1.0],
			["hoist", 4.4, 10.7, 24, 1.25], ["cart_wreck", 9.35, 13.6, 200, 1.0], ["cart", 10.65, 10.6, 8, 1.0],
			["cart", 8.6, 6.55, -30, 1.0], ["stores", 6.06, 16.8, 90, 1.0], ["lamp_bench", 7.94, 16.5, -90, 1.0],
			["stores", 11.9, 5.5, -90, 1.0], ["tools", 8.3, 1.06, 0, 1.0],
			["crook_lamp", 7.75, 15.2, 205, 1.0], ["crook_lamp", 9.22, 9.6, 0, 1.0], ["crook_lamp", 9.8, 13.1, 150, 1.0],
			["crook_lamp", 7.55, 11.35, 160, 1.0], ["crook_lamp", 15.4, 8.2, 200, 1.0], ["crook_lamp", 5.6, 4.35, 150, 1.0],
			["planks", 7.0, 11.75, 82, 1.2], ["planks", 6.0, 11.5, 66, 1.2],
			["column", 5.5, 11.1, 20, 1.15], ["column", 7.7, 2.3, 0, 1.0], ["column", 11.4, 2.3, 40, 1.0],
			["seam_a", 3.6, 9.06, 0, 1.2], ["seam_b", 3.0, 3.06, 0, 1.2], ["seam_a", 2.06, 4.4, 90, 1.3], ["seam_b", 10.3, 1.06, 0, 1.15],
			["seam_c", 2.7, 5.4, 30, 1.2], ["seam_b", 19.94, 7.9, -90, 1.2], ["seam_c", 18.5, 7.5, 0, 1.0], ["seam_a", 6.06, 14.6, 90, 0.9],
			["seam_a", 15.0, 12.06, 0, 1.0], ["seam_a", 10.94, 11.3, -90, 1.0], ["seam_c", 11.5, 4.5, 0, 0.9],
			["seam_cracked", 16.5, 4.2, 0, 1.0], ["ribs", 16.5, 3.0, 70, 1.1], ["ribs", 3.6, 12.0, 120, 1.5],
			["glowmoss", 6.4, 14.2, 0, 1.2], ["glowmoss", 10.7, 12.4, 60, 1.1], ["glowmoss", 7.3, 10.3, 10, 1.3], ["glowmoss", 11.6, 1.5, 0, 1.2],
			["glowmoss", 7.4, 5.6, 90, 1.0], ["glowmoss", 12.4, 14.25, 40, 1.0], ["glowmoss", 5.7, 9.4, 0, 1.4],
		],
	}


## The Drowned Gate (step 441, GDD 20): depth 12, hand-made. South to north: a stop on the way up; the court, where the doors shut the
## road; a stop behind them; the Lode Warden's hall (step 435), a doorway in its south wall. The three lamps that hold the doors: one in
## the court, one past the geysers to the west, one under the falling rock to the east. Three caches behind cracked seams.
## Its own keys: "gate": {"at": the doors' middle, "stop": which stop halts before them, "lamps": Array[Vector2]}, "hazards": [[what,
## column, row, turn (deg), offset (s)]], and each lurk's fifth entry names the gate lamp whose lighting wakes it (none: you do).
static func gate() -> Dictionary:
	return {
		"rows": [
			"#########################",
			"########LLLLLLL##########",
			"########LLLLLLL##########",
			"########LLLLLLL##########",
			"########LLLLLLL##########",
			"########LLLLLLL##########",
			"########LLLLLLL##########",
			"###########.#############",
			"##########...#####dddd###",
			"##########...#####dddd###",
			"##########...##kk#dddd###",
			"###kkk####GG###kk#dss####",
			"###kkk##ppppppp#c#ss#####",
			"####c###pppppppssss######",
			"####ssssppppppp##########",
			"###ss###ppppppp##########",
			"###ss#kk##...############",
			"##ddd##c##..#############",
			"##ddd##ss...#############",
			"##ddd####..##############",
			"##########AA#############",
			"##########AA#############",
			"#########################",
		],
		"origin": 11, "seed": 435, "sections": ["gate"], "depth": 12,
		"way": [Vector2(10.75, 20.6), Vector2(10.55, 19.5), Vector2(10.4, 18.5), Vector2(10.9, 17.3), Vector2(11.4, 16.3), Vector2(11.1, 14.8), Vector2(11.0, 13.3),
			Vector2(11.0, 11.6), Vector2(11.2, 10.3), Vector2(11.5, 9.1), Vector2(11.5, 7.7), Vector2(11.3, 6.9), Vector2(9.6, 6.4)],
		"stops": [Vector2(10.4, 18.4), Vector2(11.0, 13.3), Vector2(11.5, 9.1)], "stead": Vector2(9.4, 6.35), "hall": Vector2(11.5, 4.0),
		"gate": {"at": Vector2(11.0, 11.8), "stop": 1, "lamps": [Vector2(14.2, 12.75), Vector2(3.4, 18.7), Vector2(20.3, 8.8)]},
		"door": Vector2(11.0, 21.85), "arrive": Vector2(11.35, 21.05), "line": 20.2, "marrow": Vector2(11.6, 20.5),
		"chests": [Vector2(4.5, 11.75), Vector2(16.0, 10.75), Vector2(6.8, 16.45)], "end_chest": Vector2(10.4, 3.4), "portal": Vector2(12.6, 3.4),
		"lurks": [[4.0, 17.4, 5.0, 1], [20.0, 9.4, 11.0, 4, 2]], "lit": [Vector2(11.75, 17.45)],
		"hazards": [["geyser", 6.75, 14.55, 0, 0.0], ["geyser", 5.05, 14.4, 0, 1.1], ["geyser", 3.85, 15.75, 0, 2.2], ["geyser", 3.4, 17.05, 0, 0.6],
			["rocks", 16.9, 13.5, 0, 0.0], ["rocks", 18.75, 12.75, 90, 1.6], ["rocks", 18.9, 11.3, 0, 3.0], ["spores", 19.2, 10.3, 0, 0.0]],
		"pools": [],
		"pieces": [["frame", 11.0, 20.1, 0, 1.75], ["stores", 10.06, 20.9, 90, 1.0], ["lamp_bench", 11.94, 20.5, -90, 1.0],
			["crook_lamp", 11.75, 17.45, 200, 1.0], ["crook_lamp", 7.35, 14.2, 160, 1.0], ["crook_lamp", 3.2, 16.4, 90, 1.0],
			["crook_lamp", 15.4, 13.15, 160, 1.0], ["crook_lamp", 19.75, 11.8, -90, 1.0], ["crook_lamp", 12.75, 8.3, -120, 1.0],
			["hoist", 9.0, 15.3, 24, 1.0], ["column", 13.6, 15.2, 20, 1.0], ["column", 8.9, 12.9, 0, 1.0], ["cart_wreck", 12.5, 15.3, 30, 1.0],
			["ribs", 10.3, 9.4, 60, 1.0], ["ribs", 20.9, 10.6, -30, 1.1], ["cart", 9.4, 18.3, 70, 1.0], ["tools", 13.2, 12.06, 0, 1.0],
			["seam_cracked", 4.5, 13.2, 0, 1.0], ["seam_cracked", 16.5, 12.2, 0, 1.0], ["seam_cracked", 7.5, 17.2, 0, 1.0],
			["seam_b", 2.06, 18.2, 90, 1.2], ["seam_a", 4.94, 18.6, -90, 1.1], ["seam_b", 19.4, 8.06, 0, 1.2], ["seam_c", 21.94, 9.6, -90, 1.0],
			["seam_a", 8.06, 14.0, 90, 1.0], ["seam_a", 10.06, 8.7, 90, 1.0],
			["glowmoss", 4.7, 19.4, 0, 1.2], ["glowmoss", 21.5, 10.4, 40, 1.2], ["glowmoss", 14.5, 14.7, 0, 1.1], ["glowmoss", 5.6, 12.4, 10, 1.0]],
	}


## How many ambushes the beetle halts for before the lampstead.
static func stops_at(depth: int) -> int:
	return clampi(2 + int((depth - 1) / 4.0), 2, 4)


static func make(seed_value: int, depth: int = 1, kind := &"") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var plan := _plan(rng, stops_at(depth))
	if kind == DeepChart.HAZARD:      # after the arrival and the first stop
		plan.insert(2, DeepSections.GAUNTLETS[rng.randi_range(0, DeepSections.GAUNTLETS.size() - 1)])
	elif kind == DeepChart.COLOSSUS:
		plan[-1] = DeepSections.LAIR
	var m := stitch(plan, rng, seed_value)
	m.depth = depth      # its biome and hazards
	return m


## Which sections, south to north: stops alternate gallery and cavern, one side working lies between two of them, or just
## before the lampstead; with more stops there are more. No section comes twice while its kind has others.
static func _plan(rng: RandomNumberGenerator, stops: int) -> Array:
	var bags := {}
	var out: Array = [_draw(bags, "a", DeepSections.ARRIVALS, rng)]
	var at := rng.randi_range(1, stops)      # the working comes after this stop
	for i in stops:
		out.append(_draw(bags, "c", DeepSections.CAVERNS, rng) if i % 2 else _draw(bags, "g", DeepSections.GALLERIES, rng))
		if i + 1 == at or (stops > 2 and i + 1 == (at + 1) % stops + 1):
			out.append(_draw(bags, "w", DeepSections.WORKINGS, rng))
	out.append(_draw(bags, "s", DeepSections.STEADS, rng))
	return out


static func _draw(bags: Dictionary, key: String, from: Array, rng: RandomNumberGenerator) -> Dictionary:
	if (bags.get(key, []) as Array).is_empty():
		bags[key] = from.duplicate()
	var bag: Array = bags[key]
	return bag.pop_at(rng.randi_range(0, bag.size() - 1))


## A section turned left to right.
static func mirrored(s: Dictionary) -> Dictionary:
	var w: float = (s.rows[0] as String).length()
	var out := s.duplicate(true)
	out.rows = (s.rows as Array).map(func(r: String) -> String: return r.reverse())
	out.way = (s.way as Array).map(func(v: Vector2) -> Vector2: return Vector2(w - v.x, v.y))
	for k in ["stop", "stead", "door", "arrive", "marrow", "chest", "portal", "lair"]:
		if s.has(k):
			out[k] = Vector2(w - s[k].x, s[k].y)
	if s.has("bands"):
		out.bands = (s.bands as Array).map(func(v: Vector2) -> Vector2: return Vector2(w - v.x, v.y))
	out.pools = (s.pools as Array).map(func(q: Array) -> Array: return [w - q[0], q[1], q[2]])
	out.pieces = (s.pieces as Array).map(func(p: Array) -> Array: return [p[0], w - p[1], p[2], -p[3], p[4]])
	return out


## A section as the sea left it this time: corners fallen in, alcoves worn out of the walls, so no two trips see it the
## same and no cavern is a box. Never by the road, a stop, a hand-placed piece or a cache, nor in the rows that join.
static func weathered(s: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := s.duplicate()
	if s.has("bands") or s.has("lair"):      # bad ground keeps its walls: an alcove there would be a way round; so does a room with a fight to hold
		return out
	var rows: Array = (s.rows as Array).duplicate()
	out.rows = rows
	var keep: Array = [s.get("stop"), s.get("stead"), s.get("chest"), s.get("portal"), s.get("arrive"), s.get("marrow"), s.get("door")].filter(
		func(v: Variant) -> bool: return v != null)
	var road: Array = [Vector2(port(rows[rows.size() - 1]), rows.size())] if port(rows[rows.size() - 1]) > 0.0 else []
	road += s.way
	road.append(s.stead if s.has("stead") else Vector2(port(rows[0]), 0.0))
	var cells: Array = []
	for r in range(1, rows.size() - 1):
		for c in range(1, (rows[0] as String).length() - 1):
			cells.append(Vector2i(c, r))
	_shuffle(cells, rng)
	for v: Vector2i in cells:
		var mid := Vector2(v) + Vector2.ONE * 0.5
		var hung := (s.pieces as Array).any(func(p: Array) -> bool: return Vector2(p[1], p[2]).distance_to(mid) < 1.1)
		if hung or keep.any(func(k: Vector2) -> bool: return k.distance_to(mid) < 1.6):
			continue
		var round: Array = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].map(func(d: Vector2i) -> String: return _ch(rows, v + d))
		var ch := _ch(rows, v)
		if ch == "#":
			# An alcove: beside open ground, never against a passage, a pocket or a cache (they would stop being hidden).
			var open := round.filter(func(q: String) -> bool: return q in [".", "p", "L"])
			if not open.is_empty() and round.all(func(q: String) -> bool: return q in ["#", ".", "p", "L"]) and rng.randf() < 0.3:
				_set_ch(rows, v, open[0])
		elif ch in [".", "p", "L"] and _road_gap(road, mid) > 6.5 and rng.randf() < 0.55:
			# A corner fallen in: rock on two sides that meet, floor on the others and between them, so nothing is cut off.
			for k in 4:
				var a: Vector2i = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][k]
				var b := Vector2i(-a.y, a.x)
				if _ch(rows, v + a) == "#" and _ch(rows, v + b) == "#" and _ch(rows, v - a) != "#" and _ch(rows, v - b) != "#" \
						and _ch(rows, v - a - b) != "#":
					_set_ch(rows, v, "#")
					break
	return out


static func _set_ch(rows: Array, v: Vector2i, ch: String) -> void:
	var r: String = rows[v.y]
	rows[v.y] = r.substr(0, v.x) + ch + r.substr(v.x + 1)


## The middle of a section's way out (row 0) or in (its last row), in its own units; -1 if it has none.
static func port(row: String) -> float:
	var i := row.find(".")
	return -1.0 if i < 0 else i + 1.0


## Joins the sections and dresses the whole. Public so a tool or test can stitch a list of its own.
static func stitch(plan: Array, rng: RandomNumberGenerator, seed_value: int = 0) -> Dictionary:
	var parts: Array = []      # [section, its west edge], south to north
	var col := 0.0
	for i in plan.size():
		var s := weathered(mirrored(plan[i]) if rng.randf() < 0.5 else plan[i], rng)
		var left := 0
		if i > 0:
			left = int(col - port(s.rows[s.rows.size() - 1]))
		parts.append([s, left])
		col = left + port(s.rows[0])
	var west := 9999
	var east := -9999
	var tall := 0
	for p in parts:
		west = mini(west, p[1])
		east = maxi(east, p[1] + (p[0].rows[0] as String).length())
		tall += p[0].rows.size()
	var m := {"rows": [], "seed": seed_value, "sections": [], "way": [], "stops": [], "pools": [], "pieces": [], "lit": [],
		"chests": [], "lurks": []}
	var south := tall          # the row just south of the section in hand
	for i in parts.size():
		var s: Dictionary = parts[i][0]
		var off := Vector2(parts[i][1] - west, south - s.rows.size())
		south = int(off.y)
		var rows: Array = []
		for r: String in s.rows:
			rows.append("#".repeat(int(off.x)) + r + "#".repeat(east - west - int(off.x) - r.length()))
		m.rows = rows + m.rows
		m.sections.append(s.id)
		if i > 0:       # the seam between two sections: the middle of the opening they share
			m.way.append(Vector2(port(s.rows[s.rows.size() - 1]), s.rows.size()) + off)
		for v: Vector2 in s.way:
			m.way.append(v + off)
		if s.has("stop"):
			m.stops.append(s.stop + off)
		for k in ["door", "arrive", "marrow", "stead", "portal", "lair"]:
			if s.has(k):
				m[k] = s[k] + off
		if s.has("bands"):
			m.bands = (s.bands as Array).map(func(v: Vector2) -> Vector2: return v + off)
			m.bad_from = Vector2(port(s.rows[s.rows.size() - 1]), s.rows.size()) + off
		if s.has("chest"):
			m.end_chest = s.chest + off
		if s.has("line"):
			m.line = s.line + off.y
		for q in s.pools:
			m.pools.append([q[0] + off.x, q[1] + off.y, q[2]])
		for p in s.pieces:
			m.pieces.append([p[0], p[1] + off.x, p[2] + off.y, p[3], p[4]])
	m.way.append(m.stead)
	m.pieces.append(["lampstead", m.stead.x, m.stead.y, 0, 1.0])
	m.origin = int(m.arrive.x)
	_dress(m, rng)
	return m


# --- The rules that place what the seed decides ---------------------------------------------------------

static func _dress(m: Dictionary, rng: RandomNumberGenerator) -> void:
	var rows: Array = m.rows
	var walls := _walls(rows)
	if m.has("lair"):      # nothing is hung on the walls of the fight
		walls = walls.filter(func(w: Array) -> bool: return _ch(rows, w[0]) != "L")
	_shuffle(walls, rng)
	var taken: Array[Vector2] = []
	if m.has("marrow"):
		taken.append(m.marrow)
	for p in m.pieces:
		taken.append(Vector2(p[1], p[2]))
	# Bad ground: a frame says where it starts, and nothing you would stop for stands on a band.
	if m.has("bands"):
		var into: Vector2 = m.bad_from - Vector2(0, 0.5)
		m.pieces.append(["frame", into.x, into.y, 0, 1.75])
		taken.append(into)
		for b: Vector2 in m.bands:
			for x in [-0.94, 0.0, 0.94]:
				taken.append(b + Vector2(x, 0.0))
	# Frames over the joins, where no fight hides behind the beam.
	for r in range(1, rows.size()):
		var way := _road_at(m.way, r)
		var beam := Vector2(way, r)
		if way < 0.0 or not (m.way as Array).any(func(v: Vector2) -> bool: return v.is_equal_approx(beam)):
			continue
		var fights: Array = m.stops + [m.stead]
		if fights.all(func(v: Vector2) -> bool: return v.distance_to(beam) * TileLayout.CELL > BEAM_CLEAR) and _free(beam, taken, 1.6) and rng.randf() < 0.8:
			m.pieces.append(["frame", beam.x, beam.y, 0, 1.75])
			taken.append(beam)
	# The cache: its cracked seam, and the chest at the back.
	for c in _find(rows, "c"):
		m.pieces.append(["seam_cracked", c.x + 0.5, c.y + 0.2, 0, 1.0])
		var inside := _cluster(rows, c + Vector2i.UP, "k")
		var top: int = inside.map(func(v: Vector2i) -> int: return v.y).min()
		m.chests.append(Vector2(c.x + 0.5, top + 0.6))
		taken.append(Vector2(c.x + 0.5, top + 0.6))
		taken.append(Vector2(c.x + 0.5, c.y + 0.2))
	# The dark pockets: rich seams, sometimes something asleep beside them.
	var seen := {}
	for d in _find(rows, "d"):
		if seen.has(d):
			continue
		var cells := _cluster(rows, d, "d")
		for v in cells:
			seen[v] = true
		_wall_pieces(m, walls.filter(func(w: Array) -> bool: return w[0] in cells), taken, clampi(cells.size() - 1, 2, 3), "seam", rng)
		var mid := Vector2.ZERO
		for v in cells:
			mid += Vector2(v) + Vector2.ONE * 0.5
		mid /= cells.size()
		if rng.randf() < 0.85:
			m.lurks.append([mid.x, mid.y, 6.0, rng.randi_range(0, 99)])
	for c in _find(rows, "k").slice(0, 1):
		var cells := _cluster(rows, c, "k")
		_wall_pieces(m, walls.filter(func(w: Array) -> bool: return w[0] in cells), taken, 1, "seam", rng)
	# A waylamp at the mouth of each side passage, then along the road.
	for w in walls:
		if _ch(rows, w[0]) == "s" and _touches(rows, w[0], ".") and _free(_foot(w), taken, 0.5):
			_lamp(m, w, taken)
			taken.append(Vector2(w[0]) + Vector2.ONE * 0.5)      # one a mouth
	var road := walls.filter(func(w: Array) -> bool: return _ch(rows, w[0]) in [".", "p"] and _road_gap(m.way, _foot(w)) > SHY)
	for w in road:
		var at := _foot(w)
		if _road_gap(m.way, at) < 9.0 and _free(at, taken, 0.45) and _lamps(m).all(func(v: Vector2) -> bool: return v.distance_to(at) > LAMP_GAP):
			_lamp(m, w, taken)
	var lamps := _lamps(m).filter(func(v: Vector2) -> bool: return _road_gap(m.way, v) < 9.0)
	if not lamps.is_empty():      # someone was here not long ago
		m.lit.append(lamps[rng.randi_range(0, lamps.size() - 1)])
	@warning_ignore("integer_division")
	_wall_pieces(m, road, taken, 2 + rows.size() / 12, "seam", rng)
	_wall_pieces(m, walls.filter(func(w: Array) -> bool: return _ch(rows, w[0]) == "L"), taken, 1, "seam", rng)
	_wall_pieces(m, walls.filter(func(w: Array) -> bool: return _ch(rows, w[0]) == "L"), taken, 1, "stores", rng)
	_wall_pieces(m, walls.filter(func(w: Array) -> bool: return _ch(rows, w[0]) == "L"), taken, 1, "tools", rng)
	_wall_pieces(m, road, taken, 1, "tools", rng)
	@warning_ignore("integer_division")
	_wall_pieces(m, walls.filter(func(w: Array) -> bool: return _road_gap(m.way, _foot(w)) > SHY), taken, 4 + rows.size() / 8, "glowmoss", rng)
	for v: Vector2 in m.stops + ([] if m.has("lair") else [m.stead]):
		_ring(m, v, taken, rng)
	# Puddles, so the lamplight has something to lie in.
	var floors := _find(rows, ".") + _find(rows, "s")
	for i in 6:
		var v: Vector2i = floors[rng.randi_range(0, floors.size() - 1)]
		m.pools.append([v.x + rng.randf_range(0.25, 0.75), v.y + rng.randf_range(0.25, 0.75), rng.randf_range(1.1, 1.9)])


## What the beetle's lamp falls on when it halts: water, moss and stone at the edge of the circle, clear of the fight.
static func _ring(m: Dictionary, mid: Vector2, taken: Array[Vector2], rng: RandomNumberGenerator) -> void:
	var want := ["pool", "stalagmites", "glowmoss", "boulder", "planks", "stalagmites", "glowmoss"]
	var turn := rng.randf() * TAU
	for i in 16:
		if want.is_empty():
			return
		var at := mid + Vector2.from_angle(turn + i * 2.4) * rng.randf_range(1.15, 1.65)
		var cell := Vector2i(at.floor())
		var tight := [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)].any(func(o: Vector2) -> bool:
			return _ch(m.rows, Vector2i((at + o * 0.22).floor())) == "#")      # against the wall: it would sink into the rock
		if tight or _ch(m.rows, cell) == "#" or _road_gap(m.way, at) < 3.4 or not _free(at, taken, 0.75):
			continue
		var id: String = want.pop_front()
		if id == "pool":
			m.pools.append([at.x, at.y, rng.randf_range(1.6, 2.4)])
		else:
			m.pieces.append([id, at.x, at.y, rng.randf() * 360.0, rng.randf_range(0.75, 1.1)])
		taken.append(at)


## Every place against a north, east or west wall: [cell, wall direction]. South walls stay bare: they face away from you.
static func _walls(rows: Array) -> Array:
	var out: Array = []
	for r in rows.size():
		for c in (rows[r] as String).length():
			var v := Vector2i(c, r)
			if _ch(rows, v) == "#" or _ch(rows, v) == "c":
				continue
			for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.LEFT]:
				if _ch(rows, v + d) == "#":
					out.append([v, d])
	return out


## Where a wall piece stands, in map units: at the rock's foot, 0.3 m in.
static func _foot(w: Array) -> Vector2:
	return Vector2(w[0]) + Vector2.ONE * 0.5 + Vector2(w[1]) * 0.44


static func _turn(w: Array) -> float:
	return {Vector2i.UP: 0.0, Vector2i.LEFT: 90.0, Vector2i.RIGHT: -90.0}[w[1]]


## Up to `n` pieces of `kind` on these walls, none crowding what is there.
static func _wall_pieces(m: Dictionary, walls: Array, taken: Array[Vector2], n: int, kind: String, rng: RandomNumberGenerator) -> void:
	for w in walls:
		if n <= 0:
			return
		var at := _foot(w)
		if not _free(at, taken, 0.62):
			continue
		var id: String = ["seam_a", "seam_b", "seam_a", "seam_c"][rng.randi_range(0, 3)] if kind == "seam" else kind
		m.pieces.append([id, at.x, at.y, _turn(w), rng.randf_range(0.95, 1.25)])
		taken.append(at)
		n -= 1


static func _lamp(m: Dictionary, w: Array, taken: Array[Vector2]) -> void:
	var at := _foot(w) - Vector2(w[1]) * 0.1      # its post stands clear of the rock, its arm over the floor
	m.pieces.append(["crook_lamp", at.x, at.y, _turn(w) - 90.0, 1.0])
	taken.append(at)


static func _lamps(m: Dictionary) -> Array:
	return (m.pieces as Array).filter(func(p: Array) -> bool: return p[0] == "crook_lamp").map(func(p: Array) -> Vector2: return Vector2(p[1], p[2]))


static func _free(at: Vector2, taken: Array[Vector2], gap: float) -> bool:
	return taken.all(func(v: Vector2) -> bool: return v.distance_to(at) > gap)


## Metres from a map spot to the road's straight line between its bends.
static func _road_gap(way: Array, at: Vector2) -> float:
	var best := INF
	for i in way.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(at, way[i], way[i + 1]).distance_to(at))
	return best * TileLayout.CELL


## The road's column where it passes row line `r`, or -1.
static func _road_at(way: Array, r: float) -> float:
	for v: Vector2 in way:
		if is_equal_approx(v.y, r):
			return v.x
	return -1.0


static func _ch(rows: Array, v: Vector2i) -> String:
	return "#" if v.y < 0 or v.y >= rows.size() or v.x < 0 or v.x >= (rows[v.y] as String).length() else (rows[v.y] as String)[v.x]


static func _touches(rows: Array, v: Vector2i, ch: String) -> bool:
	return [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].any(func(d: Vector2i) -> bool: return _ch(rows, v + d) == ch)


static func _find(rows: Array, ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in rows.size():
		for c in (rows[r] as String).length():
			if rows[r][c] == ch:
				out.append(Vector2i(c, r))
	return out


## The cells of one letter joined to `from`.
static func _cluster(rows: Array, from: Vector2i, ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = [from]
	var i := 0
	while i < out.size():
		for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
			var v: Vector2i = out[i] + d
			if _ch(rows, v) == ch and not v in out:
				out.append(v)
		i += 1
	return out


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var was = list[i]
		list[i] = list[j]
		list[j] = was
