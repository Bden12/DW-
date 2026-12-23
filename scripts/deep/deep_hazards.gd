class_name DeepHazards
extends RefCounted
## Which hazards a cave of the Lantern Deep has and where (step 422, GDD 20 Biomes): each biome its pair. Drawn from the
## cave's own seed, so a cave keeps its hazards. The rules:
## - the beetle's road, and the ground beside it, is always safe: a hazard is what straying costs, never a toll. The one exception is a
##   hazard cave's bad ground (step 460, `_gauntlet`), which says so on the chart and at its own way in;
## - none where you arrive, at Marrow, by a lamp, a seam, a chest, the way up or the lampstead;
## - your first trip (the hand-made cave) has none, nor the way to the Lode Warden's hall.

const GEYSER := &"geyser"
const MIRE := &"mire"
const SHOCK := &"shock"
const CRYSTAL := &"crystal"
const SPORES := &"spores"
const ROCKS := &"rocks"

const PIPES := &"pipes"
const BREATH := &"breath"

const PAIR := {DeepBiome.BASALT: [PIPES, BREATH], DeepBiome.WORKINGS: [GEYSER, MIRE], DeepBiome.CRYSTAL: [SHOCK, CRYSTAL], DeepBiome.FOSSIL: [SPORES, ROCKS]}
## How far from its middle each reaches, sideways and along its run (m).
const REACH := {GEYSER: Vector2(1.8, 1.8), MIRE: Vector2(2.9, 2.2), SHOCK: Vector2(1.3, 3.9), CRYSTAL: Vector2(2.2, 2.2),
	SPORES: Vector2(2.5, 2.5), ROCKS: Vector2(1.6, 4.1),
	PIPES: Vector2(1.7, 4.1), BREATH: Vector2(1.6, 4.2)}
const STRAY := 17                 # from this depth a cave also has one hazard that belongs to another biome (step 446)
const LEAST := 3
const PANELS := 3                 # a shock run: this many plates, live one after another
const PANEL := 2.6
const ROAD := 3.0                 # metres either side of the road's middle that stay clear: room to walk beside the beetle
const KEEP := {"arrive": 11.0, "stead": 10.0, "stop": 3.0, "piece": 1.3, "chest": 2.6}      # and of these
const APART := 1.4
const TRIES := 240
const BEAT := 1.3                 # seconds one band of bad ground runs behind the last
const STILL := [MIRE, SPORES]     # those with no rhythm to read: they lie to one side, then the other, and you weave
const FAR := 9.0                  # none further than this from the road: the lamp shows them as it goes by


## How many a cave has: more with its length, and with each depth into the biome.
static func count(map: Dictionary) -> int:
	return Tuning.DEEP_HAZARDS.base + (map.stops as Array).size() + ((int(map.depth) - 1) % 4) * int(Tuning.DEEP_HAZARDS.deeper)


## [{"what", "at": Vector3, "along": radians, "offset": seconds}], for a segment whose rules are prepared.
static func place(seg: DeepSegment) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h: Array in seg.map.get("hazards", []):      # a hand-made map says where
		out.append({"what": StringName(h[0]), "at": seg.spot(h[1], h[2]), "along": deg_to_rad(h[3]), "offset": h[4]})
	if not seg.map.has("depth") or seg.map.has("hall"):      # the Warden brings its own
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seg.map.seed, "hazards"])
	var pair: Array = PAIR[seg.biome]
	var turn := rng.randi() % 2
	_gauntlet(seg, pair, turn, rng, out)      # first, so nothing else lies where it goes
	if int(seg.map.depth) >= STRAY:      # first, so there is room for it; one kind after another till one fits
		var others: Array = []
		for b: StringName in PAIR:
			if b != seg.biome:
				others.append_array(PAIR[b].filter(func(w: StringName) -> bool: return w != MIRE or not DeepBiome.is_dry(seg.biome)))
		while not others.is_empty():
			if _lay(seg, others.pop_at(rng.randi() % others.size()), rng, out):
				break
	for i in count(seg.map):
		_lay(seg, pair[(i + turn) % 2], rng, out)
	for i in 4:      # a cramped cave gets another go at both, so none goes without
		if out.size() < LEAST:
			_lay(seg, pair[i % 2], rng, out)
	return out


## Bad ground: the biome's own pair by turns, a band of it right across the road at each of the map's `bands`. What has a rhythm fills the passage
## and you cross in its quiet; what lies still leaves one side open.
static func _gauntlet(seg: DeepSegment, pair: Array, turn: int, rng: RandomNumberGenerator, out: Array[Dictionary]) -> void:
	var bands: Array = seg.map.get("bands", [])
	if bands.is_empty():      # and no dice rolled: every other cave keeps the hazards it had
		return
	var start := rng.randf() * 3.0
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	var lead := turn      # the one you have to time gets the odd band
	for k in 2:
		if pair[1 - k] in STILL:
			lead = k
	for i in bands.size():
		var what: StringName = pair[(i + lead) % 2]
		var at := seg.place(bands[i])
		var beat := start + i * BEAT
		var spots: Array = [[0.0, PI / 2.0, 0.0]]      # [metres east, along, seconds behind]
		if what in STILL:
			spots = [[1.8 * side, 0.0, 0.0]]
			side = -side
		elif what == GEYSER:
			spots = [[-3.1, 0.0, 0.0], [0.0, 0.0, 0.0], [3.1, 0.0, 0.0]]
		elif what == CRYSTAL:
			spots = [[-2.2, 0.0, 0.0], [2.2, 0.0, 0.0]]
		elif what == BREATH:
			spots = [[0.0, PI / 2.0 * side, 0.0]]
			side = -side
		for s: Array in spots:
			out.append({"what": what, "at": at + Vector3(s[0], 0, 0), "along": s[1], "offset": beat + s[2], "band": i})


## Finds one `what` a place and adds it to `out`. False if there is none.
static func _lay(seg: DeepSegment, what: StringName, rng: RandomNumberGenerator, out: Array[Dictionary]) -> bool:
	for t in TRIES:
		var on := rng.randf() * seg.road.get_baked_length()
		var way := seg.road.sample_baked(minf(on + 1.0, seg.road.get_baked_length())) - seg.road.sample_baked(maxf(on - 1.0, 0.0))
		var at := seg.road.sample_baked(on) + Vector3(way.z, 0, -way.x).normalized() * rng.randf_range(ROAD + 1.3, FAR) * (1.0 if rng.randf() < 0.5 else -1.0)
		at.y = 0.0
		var along := (PI / 2.0) * (rng.randi() % 2)      # plates and pools lie square to the map
		if what in [ROCKS, PIPES]:
			along = rng.randf() * PI
		elif what == BREATH:      # it blows away from the road: what it costs you is the light
			var off := at - seg.road.sample_baked(on)
			along = snappedf(atan2(off.x, off.z), PI / 2.0)
		if _fits(seg, what, at, along, out):
			out.append({"what": what, "at": at, "along": along, "offset": rng.randf() * 3.0})
			return true
	return false


## The spots a hazard covers, to its edge: its middle, and points round it.
static func rim(what: StringName, at: Vector3, along: float) -> Array[Vector3]:
	var r: Vector2 = REACH[what]
	var out: Array[Vector3] = [at]
	for u: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for v: float in [-1.0, 1.0]:
			out.append(at + Vector3(v * r.x, 0, u * r.y).rotated(Vector3.UP, along))
	return out


## How far `p` is from the sides of a hazard that reaches `r` from `at` (0 inside).
static func _off(p: Vector3, at: Vector3, along: float, r: Vector2) -> float:
	var q := (p - at).rotated(Vector3.UP, -along)
	return Vector2(maxf(absf(q.x) - r.x, 0.0), maxf(absf(q.z) - r.y, 0.0)).length()


static func _fits(seg: DeepSegment, what: StringName, at: Vector3, along: float, others: Array[Dictionary]) -> bool:
	if seg.rock.edge_distance(at.x, at.z) > -1.5:
		return false
	var r: Vector2 = REACH[what]
	var wide := maxf(r.x, r.y)
	var lane := what in [PIPES, BREATH]      # long and thin: measured from its sides, or a narrow cave would have none (step 446)
	var clear := func(p: Vector3, gap: float) -> bool: return _off(p, at, along, r) > gap if lane else at.distance_to(p) > wide + gap
	if not clear.call(seg.place(seg.map.arrive), KEEP.arrive) or not clear.call(seg.place(seg.map.stead), KEEP.stead):
		return false
	if seg.map.has("lair"):      # what lies there wakes its own (GulperLair)
		var in_hall := (at - seg.place(seg.map.lair)).abs()
		if in_hall.x < DeepDungeon.HALL.x * 0.5 + wide and in_hall.z < DeepDungeon.HALL.y * 0.5 + wide:
			return false
	for s: Vector2 in seg.map.stops:
		if not clear.call(seg.place(s), KEEP.stop):
			return false
	for q: Array in seg.map.pieces:
		if q[0] != "lampstead" and not clear.call(seg.spot(q[1], q[2]), KEEP.piece):
			return false
	for c: Vector2 in (seg.map.chests as Array) + [seg.map.end_chest, seg.map.portal, seg.map.marrow]:
		if not clear.call(seg.place(c), KEEP.chest):
			return false
	for o in others:
		if lane:
			if rim(o.what, o.at, o.along).any(func(p: Vector3) -> bool: return _off(p, at, along, r) < APART) \
					or rim(what, at, along).any(func(p: Vector3) -> bool: return _off(p, o.at, o.along, REACH[o.what]) < APART):
				return false
			continue
		if at.distance_to(o.at) < wide + maxf(REACH[o.what].x, REACH[o.what].y) + APART:
			return false
	for p in rim(what, at, along):
		if seg.rock.edge_distance(p.x, p.z) > -0.35 or seg.road.get_closest_point(p).distance_to(p) < ROAD:
			return false
	return true


## The nodes for one of `place`'s entries, not yet in the tree.
static func build(h: Dictionary, mode: Enums.Mode = Enums.Mode.NORMAL, overload: int = 0) -> Array[Node3D]:
	var out: Array[Node3D] = []
	match h.what:
		GEYSER:
			out.append(FloorHazard.make(FloorHazard.Kind.GEYSER, h.at, Vector2.ZERO, h.offset, mode, overload))
		MIRE:
			var r: Vector2 = REACH[MIRE] * 2.0
			var pool := FloorHazard.make(FloorHazard.Kind.MIRE, h.at, r if is_zero_approx(h.along) else Vector2(r.y, r.x), 0.0, mode, overload)
			pool.oval = true
			out.append(pool)
		SHOCK:
			for i in PANELS:
				var off := Vector3(0, 0, (i - (PANELS - 1) * 0.5) * PANEL).rotated(Vector3.UP, h.along)
				var f := FloorHazard.make(FloorHazard.Kind.SHOCK, h.at + off, Vector2.ONE * PANEL, h.offset + (PANELS - i) * 0.7, mode, overload)
				f.quartz = true
				out.append(f)
		SPORES:
			out.append(FloorHazard.make(FloorHazard.Kind.POISON, h.at, Vector2.ONE * 2.2, 0.0, mode, overload))
		CRYSTAL:
			out.append(DeepFall.make(DeepFall.Kind.CRYSTAL, h.at, 0.0, h.offset, mode, overload))
		ROCKS:
			out.append(DeepFall.make(DeepFall.Kind.ROCK, h.at, h.along, h.offset, mode, overload))
		PIPES:
			out.append(DeepFall.make(DeepFall.Kind.PIPES, h.at, h.along, h.offset, mode, overload))
		BREATH:
			out.append(DeepBreath.lane(h.at, h.along, h.offset, mode, overload))
	for n in out:
		if n is FloorHazard:
			(n as FloorHazard).tag = &"deep"      # nothing spreads or borrows these (they would land on the road)
	return out
