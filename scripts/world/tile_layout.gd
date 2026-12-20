class_name TileLayout
extends RefCounted
## A dungeon floor plan written as text (GDD 09): one character per CELL × CELL square.
##   '#'  solid rock (anything outside the map is solid too)
##   a room letter (listed in `room_chars`): the cells of one rectangular room
##   anything else: walkable corridor; the dungeon gives meaning to marker characters
## Row 0 is the far north (-Z); the column `origin_col` sits on x = 0 and the last row's
## center sits on z = `bottom_z`. From this it works out floors, merged wall runs, corner
## pillars, each room's rectangle and doorways, and grid paths (for the bot, and tests).

const CELL := 5.0
const SOLID := "#"
## Step 264 (GDD 09 Hidden-room events): a sealed room's cells. Each 4-connected cluster is one room
## that meets the rest of the floor through exactly one cell edge, its mouth (see `sealed_rooms`).
const SEALED := "?"

var rows: PackedStringArray
var width := 0
var height := 0
var origin_col := 0
var bottom_z := 0.0
## Characters that are rooms (each must form one filled rectangle).
var room_chars := ""
## Cells whose south edge stays open (the entrance onto the camp).
var open_south := "E"


func _init(p_rows: Array = [], p_origin_col: int = 0, p_bottom_z: float = 0.0, p_room_chars: String = "") -> void:
	rows = PackedStringArray(p_rows)
	height = rows.size()
	for r in rows:
		width = maxi(width, r.length())
	origin_col = p_origin_col
	bottom_z = p_bottom_z
	room_chars = p_room_chars


## Turns every cell holding one of `chars` into rock (e.g. Hard-only rooms on Normal).
func fill(chars: String) -> void:
	for r in height:
		var row := rows[r]
		for ch in chars:
			row = row.replace(ch, SOLID)
		rows[r] = row


## Turns every `from` cell into `to` (e.g. markers that only exist on some modes).
func swap(from: String, to: String) -> void:
	for r in height:
		rows[r] = rows[r].replace(from, to)


func at(c: int, r: int) -> String:
	if r < 0 or r >= height or c < 0 or c >= rows[r].length():
		return SOLID
	return rows[r][c]


func is_floor(c: int, r: int) -> bool:
	return at(c, r) != SOLID


func is_room(c: int, r: int) -> bool:
	var ch := at(c, r)
	return ch != SOLID and room_chars.contains(ch)


func center(c: int, r: int) -> Vector3:
	return Vector3((c - origin_col) * CELL, 0.0, bottom_z + (r - (height - 1)) * CELL)


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL + origin_col + 0.5), floori((p.z - bottom_z) / CELL + (height - 1) + 0.5))


func center_v(cell: Vector2i) -> Vector3:
	return center(cell.x, cell.y)


## Every cell holding `ch`, in reading order.
func find(ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r in height:
		for c in rows[r].length():
			if rows[r][c] == ch:
				out.append(Vector2i(c, r))
	return out


## The room's cells as a rectangle (empty if the letter isn't on the map).
func room_rect(ch: String) -> Rect2i:
	var cells := find(ch)
	if cells.is_empty():
		return Rect2i()
	var rect := Rect2i(cells[0], Vector2i.ONE)
	for v in cells:
		rect = rect.expand(v).expand(v + Vector2i.ONE)
	return rect


## True when every room letter fills its bounding rectangle exactly.
func rooms_are_rectangles() -> bool:
	for ch in room_chars:
		var rect := room_rect(ch)
		if rect.size == Vector2i.ZERO:
			continue
		if find(ch).size() != rect.size.x * rect.size.y:
			return false
	return true


func room_center(ch: String) -> Vector3:
	var rect := room_rect(ch)
	var a := center(rect.position.x, rect.position.y)
	var b := center(rect.end.x - 1, rect.end.y - 1)
	return (a + b) * 0.5


## Width (x) and depth (z) in meters.
func room_size(ch: String) -> Vector2:
	var rect := room_rect(ch)
	return Vector2(rect.size.x, rect.size.y) * CELL


## Doorways in AmbushRoom's format: {"n": [x offsets], "s": [...], "e": [z offsets], "w": [...]}.
## A doorway is a room edge cell with walkable floor outside the room.
func room_doors(ch: String) -> Dictionary:
	var rect := room_rect(ch)
	var mid := room_center(ch)
	var out := {}
	for v in find(ch):
		var p := center(v.x, v.y)
		if v.y == rect.position.y and is_floor(v.x, v.y - 1):
			out.get_or_add("n", []).append(p.x - mid.x)
		if v.y == rect.end.y - 1 and is_floor(v.x, v.y + 1):
			out.get_or_add("s", []).append(p.x - mid.x)
		if v.x == rect.end.x - 1 and is_floor(v.x + 1, v.y):
			out.get_or_add("e", []).append(p.z - mid.z)
		if v.x == rect.position.x and is_floor(v.x - 1, v.y):
			out.get_or_add("w", []).append(p.z - mid.z)
	return out


## The sealed rooms in reading order of their mouths: {"cells": Array[Vector2i], "mouth": the room
## cell at the opening, "front": the floor cell outside it, "dir": mouth -> front}.
func sealed_rooms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for start in find(SEALED):
		if seen.has(start):
			continue
		var cells: Array[Vector2i] = []
		var todo: Array[Vector2i] = [start]
		seen[start] = true
		var mouth := Vector2i(-1, -1)
		var dir := Vector2i.ZERO
		while not todo.is_empty():
			var v: Vector2i = todo.pop_back()
			cells.append(v)
			for d in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				var n: Vector2i = v + d
				var ch := at(n.x, n.y)
				if ch == SEALED:
					if not seen.has(n):
						seen[n] = true
						todo.append(n)
				elif ch != SOLID and mouth.x < 0:
					mouth = v
					dir = d
		cells.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
		out.append({"cells": cells, "mouth": mouth, "front": mouth + dir, "dir": dir})
	out.sort_custom(func(a, b): return a.mouth.y < b.mouth.y or (a.mouth.y == b.mouth.y and a.mouth.x < b.mouth.x))
	return out


## Horizontal runs of floor, one box each: [center, size (x, z)]. Rooms and corridors are
## kept apart (rooms=true: only room cells, false: only corridor cells). Cells holding one of
## `split` (e.g. secret passages) always get runs of their own.
func floor_runs(rooms: bool, split: String = "", skip: String = "") -> Array:
	var out: Array = []
	for r in height:
		var c := 0
		while c < width:
			if is_floor(c, r) and is_room(c, r) == rooms and not (skip != "" and skip.contains(at(c, r))):
				var c0 := c
				var own := split != "" and split.contains(at(c, r))
				while c + 1 < width and is_floor(c + 1, r) and is_room(c + 1, r) == rooms \
						and not (skip != "" and skip.contains(at(c + 1, r))) \
						and (split == "" or split.contains(at(c + 1, r)) == own):
					c += 1
				var a := center(c0, r)
				var b := center(c, r)
				out.append([(a + b) * 0.5, Vector2(c - c0 + 1, 1) * CELL])
			c += 1
	return out


## Wall boxes along every floor/rock edge, merged into straight runs: [center, size].
## Walls sit in the rock cell, so corridors keep their full width.
func wall_runs(wall_height: float, thick: float) -> Array:
	var out: Array = []
	# North and south edges run along x.
	for dir in [-1, 1]:
		for r in height:
			var c := 0
			while c < width:
				if _edge(c, r, 0, dir):
					var c0 := c
					while c + 1 < width and _edge(c + 1, r, 0, dir):
						c += 1
					var a := center(c0, r)
					var b := center(c, r)
					var z: float = a.z + dir * (CELL * 0.5 + thick * 0.5)
					out.append([Vector3((a.x + b.x) * 0.5, wall_height * 0.5, z),
						Vector3((c - c0 + 1) * CELL, wall_height, thick)])
				c += 1
	# East and west edges run along z.
	for dir in [-1, 1]:
		for c in width:
			var r := 0
			while r < height:
				if _edge(c, r, dir, 0):
					var r0 := r
					while r + 1 < height and _edge(c, r + 1, dir, 0):
						r += 1
					var a := center(c, r0)
					var b := center(c, r)
					var x: float = a.x + dir * (CELL * 0.5 + thick * 0.5)
					out.append([Vector3(x, wall_height * 0.5, (a.z + b.z) * 0.5),
						Vector3(thick, wall_height, (r - r0 + 1) * CELL)])
				r += 1
	return out


func _edge(c: int, r: int, dc: int, dr: int) -> bool:
	if not is_floor(c, r) or is_floor(c + dc, r + dr):
		return false
	return not (dr == 1 and open_south.contains(at(c, r)))


## Fills the little square where two walls meet at an outside corner: [center, size].
func pillars(wall_height: float, thick: float) -> Array:
	var out: Array = []
	for r in height:
		for c in width:
			if not is_floor(c, r):
				continue
			for d in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				if not is_floor(c + d.x, r) and not is_floor(c, r + d.y) and not is_floor(c + d.x, r + d.y):
					if d.y == 1 and open_south.contains(at(c, r)):
						continue
					var p := center(c, r) + Vector3(d.x, 0, d.y) * (CELL * 0.5 + thick * 0.5)
					out.append([Vector3(p.x, wall_height * 0.5, p.z), Vector3(thick, wall_height, thick)])
	return out


## Shortest walk over floor cells (4-way). `blocked(cell) -> bool` closes extra cells (shut
## gates). Returns the cells after `from` up to and including `to`; [] if there's no way.
func path(from: Vector2i, to: Vector2i, blocked: Callable = Callable()) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if from == to:
		return out
	var prev := {from: from}
	var queue: Array[Vector2i] = [from]
	var i := 0
	while i < queue.size():
		var v := queue[i]
		i += 1
		if v == to:
			break
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = v + d
			if prev.has(n) or not is_floor(n.x, n.y):
				continue
			if blocked.is_valid() and n != to and blocked.call(n):
				continue
			prev[n] = v
			queue.append(n)
	if not prev.has(to):
		return out
	var v := to
	while v != from:
		out.push_front(v)
		v = prev[v]
	return out


## The nearest floor cell to a point (for positions nudged into a wall).
func nearest_floor(p: Vector3) -> Vector2i:
	var v := cell_of(p)
	if is_floor(v.x, v.y):
		return v
	var best := v
	var best_d := INF
	for dr in range(-2, 3):
		for dc in range(-2, 3):
			var n := v + Vector2i(dc, dr)
			if is_floor(n.x, n.y):
				var dist := center_v(n).distance_to(Vector3(p.x, 0, p.z))
				if dist < best_d:
					best_d = dist
					best = n
	return best


## World-space bounds of the whole map (x, z, width, depth).
func bounds() -> Rect2:
	var a := center(0, 0) - Vector3(CELL, 0, CELL) * 0.5
	return Rect2(a.x, a.z, width * CELL, height * CELL)
