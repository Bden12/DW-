class_name DeepChartView
extends Control
## Step 413 (GDD 20): the Deep Chart as one drawn page: the shaft at the top, twelve depths below it (a window that follows you down once
## you are past the Drowned Gate, step 446), lamplight on the
## roads you hold and the dark closing in under them. A MenuScreen page view, as TreeMap is: MenuScreen shows the card for
## `entries[focus]` and runs its action on `chosen`. Entries carry `chart_id`; caves with no entry are only a glimmer.
## Colour is never the only cue: a held cave is filled, an open one carries its price, one further off is a thin ring,
## and the mark inside says what kind it is.

signal focused(i: int)
signal chosen(i: int)

const R := 13.0
const WARM := Color(1.0, 0.80, 0.50)
const TOP := Color(0.085, 0.062, 0.045)
const BOTTOM := Color(0.03, 0.02, 0.06)
const ROCK := Color(0.012, 0.012, 0.02)
const LEGEND := [DeepChart.CACHE, DeepChart.VEIN, DeepChart.DEN, DeepChart.LAMP]
const LEGEND_BELOW := [DeepChart.CACHE, DeepChart.VEIN, DeepChart.DEN, DeepChart.LAMP, DeepChart.HAZARD, DeepChart.COLOSSUS]      # once your chart goes on past the Gate

var entries: Array = []
var focus := 0
var accept_text := "Set off"
var preview := false          ## a look only: nothing here can be chosen
var title_line := ""
var progress: PlayerProgress
var here := 0                 ## the cave you stand in, 0 in camp
var _chart := {}
var _t := 0.0
var _hover := -1
var _from := 0.0              ## rows scrolled past the top, and where that is heading
var _to := 0.0


func _init(p_entries: Array = [], p_focus: int = 0, p: PlayerProgress = null) -> void:
	entries = p_entries
	focus = clampi(p_focus, 0, maxi(entries.size() - 1, 0))
	progress = p
	if p != null:
		_chart = DeepChart.of(p)
		_follow()
		_from = _to
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(640, 0)
	clip_contents = true


func _process(delta: float) -> void:
	_t += delta
	_from = _to if absf(_to - _from) < 0.01 else lerpf(_from, _to, MoveFeel.smooth(12.0, delta))
	queue_redraw()


## The rows that can be scrolled past.
func _spare() -> float:
	return maxf(DeepChart.bottom(progress) - DeepChart.LAST, 0.0) if progress != null else 0.0


## Scrolls just enough that the cave in focus has a row or two either side of it.
func _follow() -> void:
	if focus < 0 or focus >= entries.size():
		return
	@warning_ignore("integer_division")
	var d := float(int(entries[focus].chart_id) / 10)
	_to = clampf(clampf(_to, d - DeepChart.LAST + 2.0, d - 2.0), 0.0, _spare())


# --- Layout -------------------------------------------------------------------------------------------

static func head_h() -> float:
	return 26.0 + UiStyle.grown(26.0)


static func legend_h() -> float:
	return 30.0 * (2.0 if UiStyle.text_scale() > 1.0 else 1.0)


## Where a cave sits in a view of size `s`, `from` rows down. Depth 0, lane 2 is the shaft.
static func spot(id: int, s: Vector2, from := 0.0) -> Vector2:
	@warning_ignore("integer_division")
	var depth := id / 10
	var lane := id % 10
	var step := (s.y - head_h() - legend_h() - 34.0) / DeepChart.LAST
	var wide := minf((s.x - 130.0) / (DeepChart.LANES - 1), 118.0)
	var at := Vector2(s.x * 0.5 + 18.0 + (lane - 2) * wide, head_h() + 8.0 + (depth - from) * step)
	if depth > 0 and depth != DeepChart.LAST:      # a little off the grid, the same way each time: roads, not a table
		at += Vector2(sin(id * 12.9) * 15.0, sin(id * 7.3) * 4.0)
	return at


func points() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for e: Dictionary in entries:
		out.append(_at(e.chart_id))
	return out


func _at(id: int) -> Vector2:
	return spot(id, size, _from)


func _shows(id: int) -> bool:
	var y := _at(id).y
	return y > head_h() - 14.0 and y < size.y - legend_h() - 4.0


# --- Input --------------------------------------------------------------------------------------------

func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		var h := hit(get_local_mouse_position())
		if h != _hover:
			_hover = h
			if h >= 0 and h != focus:
				move_to(h)
		return false
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and _spare() > 0.0:
		_to = clampf(_to + (1.5 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.5), 0.0, _spare())
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := hit(get_local_mouse_position())
		if h < 0:
			return false
		move_to(h)
		chosen.emit(h)
		return true
	for pair in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if event.is_action_pressed(pair[0], true):
			var to := TreeMap.step(points(), focus, pair[1])
			if to >= 0:
				move_to(to)
			return true
	if event.is_action_pressed("ui_accept"):
		chosen.emit(focus)
		return true
	return false


func move_to(i: int) -> void:
	if i < 0 or i >= entries.size():
		return
	focus = i
	_follow()
	focused.emit(i)
	queue_redraw()


func hit(at: Vector2) -> int:
	var pts := points()
	for i in pts.size():
		if at.distance_to(pts[i]) <= R + 8.0 and _shows(entries[i].chart_id):
			return i
	return -1


# --- Drawing ------------------------------------------------------------------------------------------

func _draw() -> void:
	if progress == null:
		return
	var f := UiStyle.font(0.22, 1)
	_draw_rock()
	var states := {}      # of the caves in the window, and those a road leads to from there
	var near: Array[int] = []
	for id: int in _chart:
		if _shows(id):
			near.append(id)
			states[id] = DeepChart.state(progress, id)
			for n: int in _chart[id].links:
				if not states.has(n):
					states[n] = DeepChart.state(progress, n)
	var mouth := _at(2)
	var top := _from < 0.9      # the shaft is still in the window
	# Lamplight pools under everything: the shaft's, then each cave you hold; a great lamp's reaches farther.
	if top:
		_glow(mouth, 84.0, 0.5)
	for id: int in near:
		if states[id] == DeepChart.State.HELD:
			_glow(_at(id), 104.0 if _chart[id].kind == DeepChart.LAMP else 62.0, 0.5)
	for id: int in near:
		if _chart[id].depth == 1:
			_road(mouth, _at(id), 4 if states[id] == DeepChart.State.HELD else (2 if states[id] == DeepChart.State.OPEN else 1))
		for n: int in _chart[id].links:
			if n > id or not _shows(n):
				var a: int = states[id]
				var b: int = states[n]
				var held := DeepChart.State.HELD
				_road(_at(mini(id, n)), _at(maxi(id, n)), 4 if a == held and b == held else (2 if a == held or b == held else (
					1 if mini(a, b) >= DeepChart.State.SEEN else 0)))
	_draw_ends()
	_draw_depths(f)
	if top:
		_draw_mouth(mouth)
	for id: int in near:
		_draw_cave(id, states[id], f)
	if focus >= 0 and focus < entries.size():
		_draw_focus(f)
	if title_line != "":
		draw_multiline_string(f, Vector2(6, 15.0 + UiStyle.grown(10.0)), title_line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 12.0, UiStyle.px(15), 2, UiStyle.DIM)
	_draw_legend(f)


## The mine in section: warm at the top, violet dark below, rock crowding in from both sides.
func _draw_rock() -> void:
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([TOP, TOP, BOTTOM, BOTTOM]))
	for side in 2:
		var wall := PackedVector2Array([Vector2(size.x * side, 0)])
		for i in 27:
			var y := size.y * i / 26.0
			var reach := 14.0 + 9.0 * sin(i * 2.3 + side * 1.7) + 7.0 * sin(i * 5.1 + side * 4.0)
			wall.append(Vector2(absf(size.x * side - maxf(reach, 2.0)), y))
		wall.append(Vector2(size.x * side, size.y))
		draw_colored_polygon(wall, ROCK)


func _glow(at: Vector2, r: float, strength: float) -> void:
	var beat := 1.0 + 0.04 * sin(_t * 1.9 + at.x)
	draw_texture_rect(_pool(), Rect2(at - Vector2.ONE * r * beat, Vector2.ONE * r * beat * 2.0), false, Color(WARM, strength))


static var _pool_tex: GradientTexture2D

## A soft round light, fading to nothing at its rim.
static func _pool() -> GradientTexture2D:
	if _pool_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.5))
		g.add_point(0.7, Color(1, 1, 1, 0.12))
		_pool_tex = GradientTexture2D.new()
		_pool_tex.gradient = g
		_pool_tex.fill = GradientTexture2D.FILL_RADIAL
		_pool_tex.fill_from = Vector2(0.5, 0.5)
		_pool_tex.fill_to = Vector2(1.0, 0.5)
		_pool_tex.width = 128
		_pool_tex.height = 128
	return _pool_tex


## A road between two caves, bowed a little. `way`: 0 only a trace, 1 seen, 2 the next step, 4 held, with a mote walking it.
func _road(a: Vector2, b: Vector2, way: int) -> void:
	var bow := (b - a).orthogonal() * 0.09 * (1.0 if int(a.x + b.y) % 2 == 0 else -1.0)
	var line := PackedVector2Array()
	for i in 13:
		var k := i / 12.0
		line.append(a.lerp(b, k) + bow * sin(k * PI))
	match way:
		4:
			draw_polyline(line, Color(WARM, 0.25), 7.0, true)
			draw_polyline(line, Color(WARM, 0.9), 2.5, true)
			var k := fposmod(_t * 0.22 + a.x * 0.013, 1.0) * 12.0
			draw_circle(line[int(k)].lerp(line[mini(int(k) + 1, 12)], fposmod(k, 1.0)), 3.0, Color(1.0, 0.95, 0.8, sin(k / 12.0 * PI)))
		2:
			for i in range(0, 12, 2):
				draw_line(line[i], line[i + 1], Color(UiStyle.AQUA, 0.75), 2.0, true)
		1:
			for i in range(0, 12, 2):
				draw_line(line[i], line[i + 1], Color(UiStyle.FAINT, 0.5), 1.5, true)
		_:
			draw_polyline(line, Color(UiStyle.FAINT, 0.1), 1.0, true)


## Where the window cuts the chart off, roads fade out under the title and the legend, and a chevron says there is more.
func _draw_ends() -> void:
	for end in 2:
		var more := clampf(_from if end == 0 else _spare() - _from, 0.0, 1.0)
		if more <= 0.0:
			continue
		var edge := head_h() - 16.0 if end == 0 else size.y - legend_h() + 2.0
		var far := 0.0 if end == 0 else size.y
		var soft := edge + (22.0 if end == 0 else -16.0)
		var col := Color(TOP if end == 0 else BOTTOM, more)
		draw_rect(Rect2(0, minf(edge, far), size.x, absf(edge - far)), col)
		draw_polygon(PackedVector2Array([Vector2(0, edge), Vector2(size.x, edge), Vector2(size.x, soft), Vector2(0, soft)]),
			PackedColorArray([col, col, Color(col, 0.0), Color(col, 0.0)]))
		var s := -1.0 if end == 0 else 1.0
		var c := Vector2(size.x * 0.5 + 18.0, edge + 2.0 * sin(_t * 3.0) * s)
		draw_polyline(PackedVector2Array([c + Vector2(-9, -4 * s), c + Vector2(0, 4 * s), c + Vector2(9, -4 * s)]), Color(UiStyle.DIM, more), 2.5, true)


func _draw_depths(f: Font) -> void:
	var fs := UiStyle.px(13)
	var step := (size.y - head_h() - legend_h() - 34.0) / DeepChart.LAST
	for d in range(maxi(ceili(_from), 1), floori(_from) + DeepChart.LAST + 1):
		var y := head_h() + 8.0 + (d - _from) * step
		var lit := d <= progress.deep_best
		draw_line(Vector2(34, y), Vector2(42, y), Color(WARM if lit else UiStyle.FAINT, 0.7), 1.5)
		draw_string(f, Vector2(46, y + fs * 0.36), str(d), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, WARM if lit else UiStyle.FAINT)


func _draw_mouth(at: Vector2) -> void:
	draw_line(at + Vector2(-16, 9), at + Vector2(-10, -11), WARM, 3.0, true)
	draw_line(at + Vector2(16, 9), at + Vector2(10, -11), WARM, 3.0, true)
	draw_line(at + Vector2(-15, -11), at + Vector2(15, -11), WARM, 3.0, true)
	draw_circle(at + Vector2(0, -2), 4.0, Color(1.0, 0.95, 0.8))


func _draw_cave(id: int, st: DeepChart.State, f: Font) -> void:
	var at := _at(id)
	var kind: StringName = _chart[id].kind
	if kind == DeepChart.SHUT and st == DeepChart.State.DARK:      # the one place you can see from anywhere
		draw_circle(at, R + 5.0, UiStyle.INK)
		draw_arc(at, R + 5.0, 0.0, TAU, 40, UiStyle.DIM, 2.0, true)
		mark(self, at, kind, UiStyle.DIM)
		return
	match st:
		DeepChart.State.DARK:
			draw_circle(at, 3.0, Color(UiStyle.FAINT, 0.35))
		DeepChart.State.SEEN:
			draw_circle(at, R - 1.0, Color(UiStyle.INK, 0.95))
			draw_arc(at, R - 1.0, 0.0, TAU, 32, Color(UiStyle.FAINT, 0.8), 1.2, true)
			mark(self, at, kind, UiStyle.FAINT)
		DeepChart.State.OPEN:
			draw_circle(at, R, UiStyle.INK)
			draw_arc(at, R, 0.0, TAU, 32, UiStyle.AQUA, 2.5, true)
			mark(self, at, kind, UiStyle.AQUA)
			_draw_price(at, id, f)
		DeepChart.State.HELD:
			draw_circle(at, R, WARM)
			draw_arc(at, R, 0.0, TAU, 32, Color(1.0, 0.95, 0.85), 2.0, true)
			mark(self, at, kind, UiStyle.INK)
	if id == here:      # you are here: a pointer over the cave
		var y := at.y - R - 5.0 - absf(sin(_t * 3.0)) * 3.0
		draw_colored_polygon(PackedVector2Array([Vector2(at.x, y), Vector2(at.x - 6, y - 9), Vector2(at.x + 6, y - 9)]), UiStyle.TEXT)


func _price_w(id: int, f: Font) -> float:
	var from := here if accept_text == "Go on" else 0
	var why := DeepChart.blocker(progress, id, from)
	return 0.0 if why.begins_with("no road") else 25.0 + (13.0 if why != "" else 0.0) + f.get_string_size(
		str(DeepChart.cost(progress, id, from)), HORIZONTAL_ALIGNMENT_LEFT, -1, mini(UiStyle.px(13), 15)).x


## The glowmoss an open cave asks for, beside it; short of it adds a padlock.
func _draw_price(at: Vector2, id: int, f: Font) -> void:
	var from := here if accept_text == "Go on" else 0
	var why := DeepChart.blocker(progress, id, from)
	if why.begins_with("no road"):
		return
	var text := str(DeepChart.cost(progress, id, from))
	var fs := mini(UiStyle.px(13), 15)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var col := UiStyle.AQUA if why == "" else UiStyle.loss()
	var box := Rect2(at + Vector2(R + 4.0, -9.0), Vector2(w + 21.0 + (13.0 if why != "" else 0.0), 18.0))
	draw_rect(box, Color(UiStyle.INK, 0.92))
	draw_rect(box, Color(col, 0.8), false, 1.0)
	for k in 3:      # a tuft of moss
		draw_circle(box.position + Vector2(7.0 + (k - 1) * 3.4, 10.5 - (2.5 if k == 1 else 0.0)), 2.6, col)
	draw_string(f, box.position + Vector2(15.0, 9.0 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.TEXT)
	if why != "":
		var lx := box.position + Vector2(18.0 + w, 0)
		draw_rect(Rect2(lx + Vector2(0, 8), Vector2(8, 6)), col)
		draw_arc(lx + Vector2(4, 8), 2.6, PI, TAU, 8, col, 1.5, true)


func _draw_focus(f: Font) -> void:
	var e: Dictionary = entries[focus]
	var at := _at(e.chart_id)
	if not _shows(e.chart_id):
		return
	var r := R + 7.0 + sin(_t * 5.0) * 1.5
	draw_arc(at, r, 0.0, TAU, 40, UiStyle.TEXT, 2.5, true)
	var text: String = e.text
	var fs := UiStyle.px(17)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# Beside the cave (past its price), under it or over it: the first side that hides no neighbour.
	var p := Vector2.INF
	for side: Vector2 in [Vector2(R + 16.0 + (_price_w(e.chart_id, f) if e.chart_state == DeepChart.State.OPEN else 0.0), fs * 0.36),
			Vector2(-R - 16.0 - w, fs * 0.36), Vector2(-w * 0.5, R + 12.0 + fs), Vector2(-w * 0.5, -R - 16.0),
			Vector2(R + 4.0, R + 10.0 + fs), Vector2(-R - 4.0 - w, R + 10.0 + fs), Vector2(R + 4.0, -R - 10.0), Vector2(-R - 4.0 - w, -R - 10.0)]:
		var q := at + side
		var box := Rect2(q + Vector2(-6, -fs), Vector2(w + 12, fs * 1.35))
		if not Rect2(4, 4, size.x - 8, size.y - legend_h() - 4).encloses(box):
			continue
		if p == Vector2.INF:
			p = q
		if entries.all(func(o: Dictionary) -> bool: return o.chart_id == e.chart_id or not box.grow(R - 2.0).has_point(_at(o.chart_id))):
			p = q
			break
	if p == Vector2.INF:
		p = Vector2(clampf(at.x - w * 0.5, 8.0, size.x - w - 8.0), at.y - R - 16.0)
	draw_rect(Rect2(p + Vector2(-6, -fs), Vector2(w + 12, roundf(fs * 1.35))), Color(UiStyle.INK, 0.9))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.TEXT)


func _draw_legend(f: Font) -> void:
	var fs := UiStyle.px(14)
	var wide := func(k: StringName) -> float: return 44.0 + f.get_string_size(DeepChart.title(k), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var legend: Array = LEGEND_BELOW if progress != null and DeepChart.bottom(progress) > DeepChart.LAST else LEGEND
	var total: float = legend.reduce(func(sum: float, k: StringName) -> float: return sum + wide.call(k), 0.0)
	@warning_ignore("integer_division")
	var half := legend.size() / 2
	var rows := [legend] if total <= size.x - 20.0 else [legend.slice(0, half), legend.slice(half)]
	for r in rows.size():
		var row: float = rows[r].reduce(func(sum: float, k: StringName) -> float: return sum + wide.call(k), 0.0)
		var x := size.x * 0.5 - row * 0.5
		var y := size.y - 14.0 - (rows.size() - 1 - r) * 28.0
		for k: StringName in rows[r]:
			mark(self, Vector2(x + 12.0, y), k, UiStyle.DIM)
			draw_string(f, Vector2(x + 26.0, y + fs * 0.36), DeepChart.title(k), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.DIM)
			x += wide.call(k)


## What a cave holds, as a small mark: a chest, a crystal, a pair of eyes under horns, a lamp, a shut gate, a road broken by teeth, a jaw under a light.
static func mark(ci: CanvasItem, at: Vector2, kind: StringName, col: Color) -> void:
	match kind:
		DeepChart.CACHE:
			ci.draw_rect(Rect2(at + Vector2(-6.5, -1.5), Vector2(13, 6.5)), col)
			ci.draw_arc(at + Vector2(0, -2.5), 6.0, PI, TAU, 12, col, 2.0, true)
		DeepChart.VEIN:
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-1.5, -8), at + Vector2(3, -1), at + Vector2(-1.5, 7), at + Vector2(-6, -1)]), col)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(5, -3.5), at + Vector2(7.8, 1.5), at + Vector2(5, 6.5), at + Vector2(2.4, 1.5)]), col)
		DeepChart.DEN:
			ci.draw_polyline(PackedVector2Array([at + Vector2(-7.5, -7), at + Vector2(-4, -2), at + Vector2(4, -2), at + Vector2(7.5, -7)]), col, 2.2, true)
			ci.draw_circle(at + Vector2(-3.4, 3), 2.3, col)
			ci.draw_circle(at + Vector2(3.4, 3), 2.3, col)
		DeepChart.LAMP:
			ci.draw_rect(Rect2(at + Vector2(-4.5, -4.5), Vector2(9, 10)), col, false, 1.8)
			ci.draw_line(at + Vector2(-6.5, -6), at + Vector2(6.5, -6), col, 2.0, true)
			ci.draw_line(at + Vector2(-6.5, 7), at + Vector2(6.5, 7), col, 2.0, true)
			ci.draw_circle(at + Vector2(0, 1), 2.4, col)
		DeepChart.HAZARD:
			for y in [-5.0, 1.0, 7.0]:
				ci.draw_polyline(PackedVector2Array([at + Vector2(-8, y), at + Vector2(-4, y - 4), at + Vector2(0, y), at + Vector2(4, y - 4), at + Vector2(8, y)]), col, 2.0, true)
		DeepChart.COLOSSUS:      # a jaw full of teeth, and a light held over it
			ci.draw_arc(at + Vector2(0, -1), 8.0, 0.25, PI - 0.25, 16, col, 2.4, true)
			for x in [-4.6, 0.0, 4.6]:
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(x - 2, 5.5 - absf(x) * 0.35), at + Vector2(x + 2, 5.5 - absf(x) * 0.35), at + Vector2(x, 0)]), col)
			ci.draw_arc(at + Vector2(-3, -1), 5.0, PI * 1.05, PI * 1.75, 10, col, 1.6, true)
			ci.draw_circle(at + Vector2(2.4, -5.4), 2.3, col)
		DeepChart.SHUT:
			ci.draw_arc(at + Vector2(0, -1), 8.0, PI, TAU, 16, col, 2.2, true)
			for x in [-8.0, 0.0, 8.0]:
				ci.draw_line(at + Vector2(x, -9.0 if x == 0.0 else -1.0), at + Vector2(x, 9), col, 2.2, true)
			ci.draw_line(at + Vector2(-9, 9), at + Vector2(9, 9), col, 2.2, true)
		_:
			ci.draw_circle(at, 2.6, col)
