class_name MenuList
extends Container
## MenuScreen's rows (step 688): one column, as before, or two on the Bag pages. The rows stay direct
## children in order (child i is entry i); a header takes a whole line and starts a new one.

const GAP_X := 8.0

var columns := 1:
	set(v):
		columns = maxi(1, v)
		update_minimum_size()
		queue_sort()


static func is_header(c: Node) -> bool:
	return c.has_meta("header")


## A row that takes a whole line, like a header, but is picked like any row (the Forge's upgrade).
static func is_wide(c: Node) -> bool:
	return c.has_meta("header") or c.has_meta("span")


## The rows as they sit on screen: each line is the child indices on it, left to right.
func lines() -> Array:
	var out: Array = []
	var line: Array = []
	for i in get_child_count():
		var c := get_child(i) as Control
		if c == null or not c.visible:
			continue
		if is_wide(c):
			if not line.is_empty():
				out.append(line)
				line = []
			out.append([i])
			continue
		line.append(i)
		if line.size() >= columns:
			out.append(line)
			line = []
	if not line.is_empty():
		out.append(line)
	return out


## The row `dy` lines below child `from` (above when negative), headers not counted, in the same column
## or the nearest one; clamped at the ends.
func step(from: int, dy: int) -> int:
	var rows := lines().filter(func(l): return not is_header(get_child(l[0])))
	for y in rows.size():
		var x: int = rows[y].find(from)
		if x >= 0:
			var to: Array = rows[clampi(y + dy, 0, rows.size() - 1)]
			return to[mini(x, to.size() - 1)]
	return from


## Four-way focus: up and down by line, left and right along it; an edge stays put.
func wire() -> void:
	for l in lines():
		for x in l.size():
			var c := get_child(l[x]) as Control
			if is_header(c):
				continue
			var to := {SIDE_TOP: step(l[x], -1), SIDE_BOTTOM: step(l[x], 1),
				SIDE_LEFT: l[maxi(x - 1, 0)], SIDE_RIGHT: l[mini(x + 1, l.size() - 1)]}
			for side in to:
				c.set_focus_neighbor(side, c.get_path_to(get_child(to[side])))


func _gap() -> float:
	return float(get_theme_constant("separation"))


func _line_height(l: Array) -> float:
	var h := 0.0
	for i in l:
		h = maxf(h, (get_child(i) as Control).get_combined_minimum_size().y)
	return h


func _get_minimum_size() -> Vector2:
	var size_out := Vector2.ZERO
	var all := lines()
	for l in all:
		var w := 0.0
		for i in l:
			w = maxf(w, (get_child(i) as Control).get_combined_minimum_size().x)
		if not is_wide(get_child(l[0])):
			w = w * columns + GAP_X * (columns - 1)
		size_out.x = maxf(size_out.x, w)
		size_out.y += _line_height(l)
	size_out.y += _gap() * maxf(all.size() - 1, 0)
	return size_out


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var cell := (size.x - GAP_X * (columns - 1)) / columns
	var y := 0.0
	for l in lines():
		var h := _line_height(l)
		for x in l.size():
			var c := get_child(l[x]) as Control
			var rect := Rect2(x * (cell + GAP_X), y, cell, h)
			if is_wide(c):
				rect = Rect2(0, y, size.x, h)
			fit_child_in_rect(c, rect)
		y += h + _gap()
