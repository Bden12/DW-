class_name FaultMap
## Draws an Aether Fault (GDD 11, step 401): everything a run rolls, from one seed, so the same seed, tier and dungeons
## always give the same Fault (the weekly run needs that). A chain of rooms runs north from the entrance; each passage
## leaves a room by another column than it came in, so the way winds. The Warden's hall ends it, behind a gate.

const ROOM_LETTERS := "ABCDFHJKMN"   # never E (the entrance), G (the gate) or W
const WARDEN := "W"
const GATE := "G"
const HAZARD := "x"
const COLS := 23
## Cells of passage: before the first room, between rooms (the middle one holds the hazard), before the hall.
const ENTRY := 3
const PASSAGE := 3
const WAVES := 2
const WAVES_MAX := 3


## {"rows": Array[String], "origin": int, "rooms": [{"ch", "source", "waves"}] in the order you meet them,
##  "look": the dungeon whose stone it wears, "warden": a FaultWardens row, "twist": the boss twist it has}
## The passage before each room but the first holds one HAZARD cell, that room's dungeon's.
## `wardens`: who may end it (empty = every one those dungeons bring, FaultWardens.pool).
static func make(seed_value: int, sources: Array[StringName], n: int = Tuning.FAULT_ROOMS, wardens: Array[StringName] = []) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# The Warden, its twist and the look have a stream of their own: who it is changes no room.
	var pick := RandomNumberGenerator.new()
	pick.seed = hash([seed_value, "warden"])
	var from := wardens if not wardens.is_empty() else FaultWardens.pool(sources)
	var warden: StringName = from[pick.randi_range(0, from.size() - 1)]
	var hall: Vector2i = FaultWardens.row(warden).hall
	var door: int = FaultWardens.row(warden).door
	@warning_ignore("integer_division")
	var col := COLS / 2
	var origin := col
	var rows: Array[String] = []   # south to north while it is drawn
	_line(rows, col, "E")
	_line(rows, col, ".", ENTRY - 1)
	var rooms: Array = []
	var bag: Array[StringName] = []
	var last := ""
	for i in n:
		if bag.is_empty():   # every dungeon takes a turn before one comes again
			bag = sources.duplicate()
			_shuffle(bag, rng)
		var source: StringName = bag.pop_back()
		if i > 0:
			_line(rows, col, ".")
			_line(rows, col, HAZARD)
			_line(rows, col, ".")
		var w := rng.randi_range(5, 6)
		var d := rng.randi_range(4, 5)
		var left := _left_for(col, w, rng)
		for _r in d:
			_block(rows, left, w, ROOM_LETTERS[i])
		var fights := _fights(source, rng, last)
		last = fights.last
		rooms.append({"ch": ROOM_LETTERS[i], "source": source, "waves": fights.waves})
		var ways: Array[int] = []
		for c in range(left, left + w):
			if c != col:
				ways.append(c)
		if i == n - 1:   # the hall must fit round its door: by a column that allows it, if the room has one
			var fit := ways.filter(func(c): return c > door and c < COLS - hall.x + door)
			if not fit.is_empty():
				ways.assign(fit)
		col = ways[rng.randi_range(0, ways.size() - 1)]
	_line(rows, col, ".")
	var at := clampi(col, door + 1, COLS - hall.x + door - 1)
	if at != col:   # a wide hall and a room by the wall: the passage steps sideways
		_block(rows, mini(at, col), absi(at - col) + 1, ".")
		col = at
	_line(rows, col, GATE)
	_line(rows, col, ".")
	for _r in hall.y:
		_block(rows, col - door, hall.x, WARDEN)
	rows.append("#".repeat(COLS))
	rows.reverse()
	rows.append("#".repeat(COLS))
	var twists: Array = FaultWardens.row(warden).twists
	return {"rows": rows, "origin": origin, "rooms": rooms, "look": sources[pick.randi_range(0, sources.size() - 1)],
		"warden": warden, "twist": twists[pick.randi_range(0, twists.size() - 1)]}


static func room_chars() -> String:
	return ROOM_LETTERS + WARDEN


## Recipes one after another until the room has WAVES waves, never the one the last room ended on.
static func _fights(source: StringName, rng: RandomNumberGenerator, last: String) -> Dictionary:
	var waves: Array = []
	while waves.size() < WAVES:
		var pool: Array = FaultRooms.DATA[source].recipes.filter(func(id): return id != last)
		last = pool[rng.randi_range(0, pool.size() - 1)]
		waves.append_array(Encounter.waves(last, rng, OverloadLadder.BASE_MODE, FaultRooms.affinity(source), &"fault"))
	return {"waves": waves.slice(0, WAVES_MAX), "last": last}


## A room's west column: any that keeps `col` inside it, clear of its corners where the map allows.
static func _left_for(col: int, w: int, rng: RandomNumberGenerator) -> int:
	return clampi(col - rng.randi_range(1, w - 2), 1, COLS - 1 - w)


static func _shuffle(list: Array, rng: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var was = list[i]
		list[i] = list[j]
		list[j] = was


static func _line(rows: Array[String], col: int, ch: String, times: int = 1) -> void:
	for _i in times:
		_block(rows, col, 1, ch)


static func _block(rows: Array[String], left: int, w: int, ch: String) -> void:
	rows.append("#".repeat(left) + ch.repeat(w) + "#".repeat(COLS - left - w))
