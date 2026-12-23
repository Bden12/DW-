class_name DeepChart
extends RefCounted
## The Deep Chart (step 413, GDD 20 Step B), as rules only: a grid of caves joined by roads, drawn once per player from a
## seed. You hold a cave by winning its lampstead; from the ones you hold you can try those next to them. Each trip
## feeds the beetle glowmoss: more for a deeper cave, and one for every held cave it walks through to get there from the
## nearest great lamp (or the shaft). DeepChartView draws it. Numbers: Tuning.DEEP_MOSS, DEEP_DEPTH.
##
## A cave's id is depth * 10 + lane. The chart: {id: {"id", "depth", "lane", "kind", "links": Array[int]}}.

const LANES := 5
const LAST := 12                 # the Drowned Gate's depth: one cave, shut until it is built
const FIRST := 12                # depth 1, middle lane: the hand-made cave every player meets first
const GATE := LAST * 10 + 2
const LAMP_ROWS := [3, 6, 9]     # each has exactly one great lamp

const ROAD := &"road"
const CACHE := &"cache"
const VEIN := &"vein"
const DEN := &"den"
const LAMP := &"lamp"
const SHUT := &"gate"
const KINDS: Array[StringName] = [ROAD, CACHE, VEIN, DEN, LAMP]

enum State { DARK, SEEN, OPEN, HELD }

static var _drawn := {}          # seed -> chart: it never changes, and the page asks for it often


## Same seed, same chart. Neighbouring rows are joined like a zip, so roads never cross, every cave can be reached from
## the top and none is a dead end.
static func make(seed_value: int) -> Dictionary:
	if _drawn.has(seed_value):
		return _drawn[seed_value]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := {}
	var above: Array[int] = []
	for depth in range(1, LAST + 1):
		var lanes: Array = [1, 2, 3] if depth == 1 else ([2] if depth == LAST else _lanes(rng))
		var row: Array[int] = []
		for lane: int in lanes:
			var id := depth * 10 + lane
			row.append(id)
			out[id] = {"id": id, "depth": depth, "lane": lane, "kind": _kind(depth, rng), "links": [] as Array[int]}
		if depth in LAMP_ROWS:
			out[row[rng.randi_range(0, row.size() - 1)]].kind = LAMP
		_zip(out, above, row, rng)
		if depth > 1:
			for i in row.size() - 1:
				if rng.randf() < 0.3:
					_join(out, row[i], row[i + 1])
		above = row
	out[FIRST].kind = ROAD
	out[GATE].kind = SHUT
	_drawn[seed_value] = out
	return out


static func _lanes(rng: RandomNumberGenerator) -> Array:
	var out := range(LANES)
	for i in (1 if rng.randf() < 0.45 else 2):
		out.remove_at(rng.randi_range(0, out.size() - 1))
	return out


static func _kind(depth: int, rng: RandomNumberGenerator) -> StringName:
	var r := rng.randf()
	if r < 0.2:
		return CACHE
	if r < 0.4:
		return VEIN
	return DEN if depth >= 3 and r < 0.56 else ROAD


static func _zip(chart: Dictionary, a: Array[int], b: Array[int], rng: RandomNumberGenerator) -> void:
	if a.is_empty():
		return
	var i := 0
	var j := 0
	_join(chart, a[0], b[0])
	while i < a.size() - 1 or j < b.size() - 1:
		var steps: Array = []      # [lanes apart, i, j]
		for s: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			if i + s.x < a.size() and j + s.y < b.size():
				steps.append([absi(a[i + s.x] % 10 - b[j + s.y] % 10) + rng.randf() * 0.9, i + s.x, j + s.y])
		steps.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		i = steps[0][1]
		j = steps[0][2]
		_join(chart, a[i], b[j])


static func _join(chart: Dictionary, a: int, b: int) -> void:
	if not b in chart[a].links:
		chart[a].links.append(b)
		chart[b].links.append(a)


# --- Yours ------------------------------------------------------------------------------------------

## Your chart; drawn the first time it is asked for. A save from before the chart holds the first cave if it was won.
static func of(p: PlayerProgress) -> Dictionary:
	if p.deep_seed == 0:
		p.deep_seed = randi_range(1, 0x7ffffffe)
	if p.deep_best > 0 and p.deep_held.is_empty():
		p.deep_held.append(FIRST)
	return make(p.deep_seed)


static func is_held(p: PlayerProgress, id: int) -> bool:
	return id in p.deep_held


## Open: next to one you hold (the shaft counts as next to all of depth 1, once you hold the first). Seen: one further.
static func state(p: PlayerProgress, id: int) -> State:
	var chart := of(p)
	if is_held(p, id):
		return State.HELD
	if p.deep_held.is_empty():
		return State.OPEN if id == FIRST else (State.SEEN if id in chart[FIRST].links or chart[id].depth == 1 else State.DARK)
	if _is_next(p, chart, id):
		return State.OPEN
	return State.SEEN if chart[id].links.any(func(n: int) -> bool: return _is_next(p, chart, n)) else State.DARK


static func _is_next(p: PlayerProgress, chart: Dictionary, id: int) -> bool:
	return chart[id].depth == 1 or chart[id].links.any(func(n: int) -> bool: return is_held(p, n))


## The held caves the beetle passes through on its way to `id` from the nearest great lamp or the shaft.
static func walk(p: PlayerProgress, id: int) -> int:
	var chart := of(p)
	if not chart.has(id) or chart[id].depth == 1:
		return 0
	var far := {}      # held cave -> how many it has walked through once it leaves that one
	var ring: Array = p.deep_held.filter(func(n: int) -> bool: return n != id and chart[n].kind == LAMP)
	for n in ring:
		far[n] = 0
	var steps := 0
	while true:
		if ring.any(func(n: int) -> bool: return id in chart[n].links):
			return steps
		steps += 1
		var on: Array = []
		for n: int in p.deep_held:
			if n != id and not far.has(n) and ((steps == 1 and chart[n].depth == 1)
					or chart[n].links.any(func(k: int) -> bool: return far.get(k, steps) < steps)):
				on.append(n)
		if on.is_empty():
			break
		for n in on:
			far[n] = steps
		ring = on
	return int(chart[id].depth)      # nothing leads there (it can't happen by playing): the whole way down


## Glowmoss for a trip to `id`. `from`: pressing on from the cave you have just held, with no walk first.
static func cost(p: PlayerProgress, id: int, from := 0) -> int:
	if p.deep_held.is_empty() and id == FIRST:
		return 0      # the beetle has been fed for your first trip
	@warning_ignore("integer_division")
	return Tuning.DEEP_MOSS.base + (id / 10 - 1) / 2 + (0 if from != 0 else walk(p, id) * int(Tuning.DEEP_MOSS.walk))


## Why you can't set off for `id` ("" when you can).
static func blocker(p: PlayerProgress, id: int, from := 0) -> String:
	var chart := of(p)
	if not chart.has(id) or state(p, id) < State.OPEN:
		return "no road there yet"
	if from != 0 and not id in chart[from].links:
		return "no road from here"
	var short := cost(p, id, from) - p.deep_moss
	return "" if short <= 0 else "needs %d more glowmoss" % short


## Feeds the beetle for the trip. False, and nothing spent, if you can't go.
static func pay(p: PlayerProgress, id: int, from := 0) -> bool:
	if blocker(p, id, from) != "":
		return false
	p.deep_moss -= cost(p, id, from)
	return true


## The lampstead of `id` is won. True the first time.
static func hold(p: PlayerProgress, id: int) -> bool:
	var chart := of(p)
	if not chart.has(id):
		return false
	p.deep_best = maxi(p.deep_best, chart[id].depth)
	if is_held(p, id):
		return false
	p.deep_held.append(id)
	return true


## Puts glowmoss in the pack, as much as fits. Returns how much did.
static func gather(p: PlayerProgress, n: int) -> int:
	var fits := clampi(DeepShop.moss_cap(p) - p.deep_moss, 0, n)
	p.deep_moss += fits
	return fits


# --- What a cave is like -----------------------------------------------------------------------------

## The seed of a cave: the same cave every time you go back.
static func cave_seed(p: PlayerProgress, id: int) -> int:
	return absi(hash([p.deep_seed, id])) | 1


## The Overload level (GDD 10) a depth's enemies fight at: none at first, one more every other depth.
static func overload(depth: int) -> int:
	return maxi(0, floori((depth - 1) * Tuning.DEEP_DEPTH.overload))


## Deepglass from one find of `n`, deeper paying more; a rich vein's seams more again.
static func glass(n: int, depth: int, rich := false) -> int:
	return roundi(n * (1.0 + Tuning.DEEP_DEPTH.glass * (depth - 1)) * (Tuning.DEEP_DEPTH.vein if rich else 1.0))


static func title(kind: StringName) -> String:
	return {ROAD: "Old road", CACHE: "Cache", VEIN: "Rich vein", DEN: "Something big", LAMP: "Great lamp", SHUT: "The Drowned Gate"}[kind]


static func about(kind: StringName) -> String:
	return {
		ROAD: "A working the sea has not quite finished with.",
		CACHE: "Somebody meant to come back. A second chest waits at the lampstead.",
		VEIN: "The rock is full of it: every seam pays half as much again.",
		DEN: "Something big sleeps by the lampstead. A Super Elite leads the last stand, and it pays extra deepglass.",
		LAMP: "One of the old great lamps. Light it and the Glimmerwick can start from here: roads past it cost less glowmoss.",
		SHUT: "Doors taller than the shaft, and three dead lamps that hold them shut. Bring them a flame. Whatever is behind the doors has eaten every other light down here.",
	}[kind]
