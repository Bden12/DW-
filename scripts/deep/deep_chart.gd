class_name DeepChart
extends RefCounted
## The Deep Chart (step 413, GDD 20 Step B), as rules only: a grid of caves joined by roads, drawn once per player from a
## seed. You hold a cave by winning its lampstead; from the ones you hold you can try those next to them. Each trip
## feeds the beetle glowmoss: more for a deeper cave, and one for every held cave it walks through to get there from the
## nearest great lamp (or the shaft). DeepChartView draws it. Numbers: Tuning.DEEP_MOSS, DEEP_DEPTH.
##
## Below the Drowned Gate it has no end (step 446): past the first twelve rows each is drawn by its own dice from the same seed, a few
## further than you have been. Rows once drawn never change.
##
## A cave's id is depth * 10 + lane. The chart: {id: {"id", "depth", "lane", "kind", "links": Array[int]}}.

const LANES := 5
const LAST := 12                 # the Drowned Gate's depth: one cave. The endless Deep starts under it
const FLOOR := 999               # nobody gets here; it keeps a broken save from drawing for ever
const AHEAD := 3                 # rows drawn past the deepest you hold: open, seen, and a glimmer
const FIRST := 12                # depth 1, middle lane: the hand-made cave every player meets first
const GATE := LAST * 10 + 2
const COLOSSUS_EVERY := 10
const LAMP_ROWS := [3, 6, 9]     # each has exactly one great lamp

const ROAD := &"road"
const CACHE := &"cache"
const VEIN := &"vein"
const DEN := &"den"
const LAMP := &"lamp"
const SHUT := &"gate"
const HAZARD := &"hazard"        # only below the Gate (step 460)
const COLOSSUS := &"colossus"    # one cave of every tenth row below the Gate (step 474)
const KINDS: Array[StringName] = [ROAD, CACHE, VEIN, DEN, LAMP]      # those of the first twelve depths

enum State { DARK, SEEN, OPEN, HELD }

static var _rows := {}           # seed -> how many rows of it are drawn
static var _drawn := {}          # seed -> chart: it never changes, and the page asks for it often


## Same seed, same chart. Neighbouring rows are joined like a zip, so roads never cross, every cave can be reached from
## the top and none is a dead end.
static func make(seed_value: int, to := LAST) -> Dictionary:
	if not _drawn.has(seed_value):
		_drawn[seed_value] = _first_rows(seed_value)
		_rows[seed_value] = LAST
	var out: Dictionary = _drawn[seed_value]
	while _rows[seed_value] < mini(to, FLOOR):
		_rows[seed_value] += 1
		_add_row(out, _rows[seed_value], seed_value)
	return out


## One row of the endless Deep, joined to the one above it.
static func _add_row(chart: Dictionary, depth: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "row", depth])
	var above: Array[int] = []
	for lane in LANES:
		if chart.has((depth - 1) * 10 + lane):
			above.append((depth - 1) * 10 + lane)
	var row: Array[int] = []
	for lane: int in _lanes(rng):
		var id := depth * 10 + lane
		row.append(id)
		chart[id] = {"id": id, "depth": depth, "lane": lane, "kind": _kind(depth, rng), "links": [] as Array[int]}
	if depth % 3 == 0:
		chart[row[rng.randi_range(0, row.size() - 1)]].kind = LAMP
	_zip(chart, above, row, rng)
	for i in row.size() - 1:
		if rng.randf() < 0.3:
			_join(chart, row[i], row[i + 1])
	if is_colossus_row(depth):
		var lair := _lair_of(chart, row, seed_value)
		chart[lair]["was"] = chart[lair].kind      # what this cave held before step 474 (tests)
		chart[lair].kind = COLOSSUS


static func is_colossus_row(depth: int) -> bool:
	return depth > LAST and depth % COLOSSUS_EVERY == 0


## Which cave of a tenth row the colossus has: an old road if there is one, else bad ground, else any but the great lamp. Its own dice, so no road
## and no other cave of any chart moves.
static func _lair_of(chart: Dictionary, row: Array[int], seed_value: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "colossus", row[0]])
	for kinds: Array in [[ROAD], [HAZARD], [CACHE, VEIN, DEN]]:
		var fits := row.filter(func(id: int) -> bool: return chart[id].kind in kinds)
		if not fits.is_empty():
			return fits[rng.randi_range(0, fits.size() - 1)]
	return row[0]      # never: a row has at least three caves and one lamp at most


static func _first_rows(seed_value: int) -> Dictionary:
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
	if depth >= 3 and r < 0.56:
		return DEN
	return HAZARD if depth > LAST and r < 0.7 else ROAD      # the same one roll, so the roads below stay as they were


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
	return make(p.deep_seed, bottom(p))


## The deepest row on your chart: the Gate's, until what waits behind it is beaten.
static func bottom(p: PlayerProgress) -> int:
	return mini(p.deep_best + AHEAD, FLOOR) if GATE in p.deep_held else LAST


## Whether a chart from this seed has a cave `id` (saves).
static func knows(seed_value: int, id: int) -> bool:
	@warning_ignore("integer_division")
	var depth := id / 10
	return depth >= 1 and depth <= FLOOR and make(seed_value, depth).has(id)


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
	return Tuning.DEEP_MOSS.base + mini((id / 10 - 1) / 2, int(Tuning.DEEP_MOSS.most)) + (0 if from != 0 else walk(p, id) * int(Tuning.DEEP_MOSS.walk))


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


## The ranked Deep (step 446): the deepest lampstead held below the Gate, when, and with whom and what. True if it is a new one.
static func record(p: PlayerProgress, id: int, form: String, weapon: String) -> bool:
	@warning_ignore("integer_division")
	var depth := id / 10
	if depth <= LAST or depth <= int(p.deep_record.get("depth", 0)):
		return false
	p.deep_record = {"depth": depth, "day": Time.get_date_string_from_system(), "form": form, "weapon": weapon, "level": p.level}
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


## The enemy levels of a depth as `mode` meets them (Difficulty.enemy_level's band). The floor rises a level a depth on every mode.
static func band(depth: int, mode: Enums.Mode) -> Vector2i:
	var low := Tuning.DEEP_LEVELS.x + depth - 1
	return Vector2i(low, maxi(low, Tuning.DEEP_LEVELS.y) if mode == Enums.Mode.NORMAL else low + Tuning.DEEP_BAND - 1)


## Deepglass from one find of `n`, deeper paying more; a rich vein's seams more again.
static func glass(n: int, depth: int, rich := false) -> int:
	return roundi(n * (1.0 + Tuning.DEEP_DEPTH.glass * (depth - 1)) * (Tuning.DEEP_DEPTH.vein if rich else 1.0))


static func title(kind: StringName) -> String:
	return {ROAD: "Old road", CACHE: "Cache", VEIN: "Rich vein", DEN: "Something big", LAMP: "Great lamp", HAZARD: "Bad ground", COLOSSUS: "The Wickgulper", SHUT: "The Drowned Gate"}[kind]


static func about(kind: StringName) -> String:
	return {
		ROAD: "A working the sea has not quite finished with.",
		CACHE: "Somebody meant to come back. A second chest waits at the lampstead.",
		VEIN: "The rock is full of it: every seam pays half as much again.",
		DEN: "Something big sleeps by the lampstead. A Super Elite leads the last stand, and it pays extra deepglass.",
		LAMP: "One of the old great lamps. Light it and the Glimmerwick can start from here: roads past it cost less glowmoss.",
		HAZARD: "One stretch of the beetle's own road runs over bad ground, and it will not go round. Cross it in the lamp's light. It pays extra deepglass, and a second chest waits at the lampstead.",
		COLOSSUS: "Something down here eats light, and it has grown as big as a cart on it. It lies where the lampstead should be, with a lamp of its own over its mouth. It pays extra deepglass, a second chest waits past it, and on Nightmare it drops a Fault Key.",
		SHUT: "Doors taller than the shaft, and three dead lamps that hold them shut. Bring them a flame. Whatever is behind the doors has eaten every other light down here.",
	}[kind]
