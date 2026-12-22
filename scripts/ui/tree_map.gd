class_name TreeMap
extends Control
## Step 255 (plan row T4, GDD 16 "The passive tree page"): one passive tree drawn as a radial map on one
## pad screen: the start in the middle, keystones on the rim, every link drawn. A MenuScreen page view
## (`"view"` on a page): MenuScreen shows the card for `entries[focus]` and runs its action on `chosen`.
##
## Entries are ordinary menu entries plus `map_pos` (the node's `pos`, -1..1) and `map_kind`/`map_state`;
## entries with `map_kind == "button"` sit in a row under the map (Respec, List view). Colour is never the
## only cue: the shape says the kind (circle small, diamond notable, octagon keystone, like the 1/2/3 pips),
## a filled node is owned, a + is "buy now", a padlock is shut, a ⇄ is the other half of an either/or pair.

signal focused(i: int)
signal chosen(i: int)

const OWNED := "owned"
const BUY := "buy"        ## can buy now
const POOR := "poor"      ## next to the tree, short of shards
const LOCKED := "locked"
const SWAP := "swap"      ## an either/or partner of a node you own (select: swap for gold)
const START := "start"
const PREVIEW := "preview"   ## step 350: a form you aren't yet (Evolution Shrine): read only, no buy marks
const BUTTON := "button"

const RADIUS := {&"start": 12.0, &"small": 8.0, &"notable": 11.0, &"key": 15.0}
const STRIP_H := 48.0
const LEGEND_H := 26.0
const BUTTON_SIZE := Vector2(210, 40)   ## at Normal text; button_size() follows the option
const CONE := 0.42      ## cos of the widest angle a direction move accepts (about 65°)

var entries: Array = []
var focus := 0
## Step 350: a read-only look at another form's tree; the legend explains the shapes instead of buy states.
var preview := false
var title_line := ""   ## drawn at the top left: shards to spend, spent, the keystone gate
var _points: Array[Vector2] = []
var _scale_r := 1.0
var _hover := -1
var _t := 0.0


func _init(p_entries: Array = [], p_focus: int = 0) -> void:
	entries = p_entries
	focus = clampi(p_focus, 0, maxi(entries.size() - 1, 0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(640, 0)
	resized.connect(func():
		_layout()
		queue_redraw())


func _ready() -> void:
	_layout()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


# --- Layout (pure enough to test) -------------------------------------------------------------

## Where every entry sits in this control, in pixels.
func points() -> Array[Vector2]:
	if _points.size() != entries.size():
		_layout()
	return _points


func _layout() -> void:
	_points = layout(entries, size if size.x > 0.0 else custom_minimum_size + Vector2(0, 640))
	_scale_r = map_radius(size if size.x > 0.0 else custom_minimum_size + Vector2(0, 640))


## The map circle's radius in pixels for a view of size `s`.
static func map_radius(s: Vector2) -> float:
	var side := minf(s.x, s.y - STRIP_H - legend_h() - 20.0)
	return side * 0.5 - 24.0


static func map_centre(s: Vector2) -> Vector2:
	var side := minf(s.x, s.y - STRIP_H - legend_h() - 20.0)
	return Vector2(s.x * 0.5, 20.0 + side * 0.5)


## Pixel positions: nodes scaled so the tree's farthest node touches the rim; buttons in a row below.
static func layout(list: Array, s: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var far := 0.0001
	for e in list:
		if e.get("map_kind", BUTTON) != BUTTON:
			far = maxf(far, (e.map_pos as Vector2).length())
	var r := map_radius(s)
	var c := map_centre(s)
	var buttons: Array = []
	for i in list.size():
		if list[i].get("map_kind", BUTTON) == BUTTON:
			buttons.append(i)
	out.resize(list.size())
	for i in list.size():
		var e: Dictionary = list[i]
		if e.get("map_kind", BUTTON) != BUTTON:
			out[i] = c + (e.map_pos as Vector2) / far * r
	var y := s.y - legend_h() - STRIP_H * 0.5
	var bw := button_size().x
	var w := buttons.size() * bw + maxf(0.0, buttons.size() - 1.0) * 16.0
	for k in buttons.size():
		out[buttons[k]] = Vector2(s.x * 0.5 - w * 0.5 + bw * 0.5 + k * (bw + 16.0), y)
	return out


static func node_radius(e: Dictionary) -> float:
	return RADIUS.get(e.get("map_kind", &"small"), 9.0)


## The entry a move in `dir` lands on from `from`: the nearest one inside a cone around `dir`,
## favouring the straight line. -1 when nothing lies that way.
static func step(pts: Array, from: int, dir: Vector2) -> int:
	var best := -1
	var best_score := INF
	var p: Vector2 = pts[from]
	for i in pts.size():
		if i == from:
			continue
		var v: Vector2 = pts[i] - p
		var d := v.length()
		if d < 0.001:
			continue
		var cosv := v.dot(dir) / d
		if cosv < CONE:
			continue
		var score := d * (1.0 + 2.5 * (1.0 - cosv))
		if score < best_score:
			best_score = score
			best = i
	return best


# --- Input ---------------------------------------------------------------------------------------

## Called by MenuScreen before its own keys. True when the map used the event.
func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		var h := hit(get_local_mouse_position())
		if h != _hover:
			_hover = h
			if h >= 0 and h != focus:
				move_to(h)
		return false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := hit(get_local_mouse_position())
		if h >= 0:
			move_to(h)
			chosen.emit(h)
			return true
		return false
	for pair in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if event.is_action_pressed(pair[0], true):
			var to := step(points(), focus, pair[1])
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
	focused.emit(i)
	queue_redraw()


## The entry under a point (pixels), or -1.
func hit(at: Vector2) -> int:
	var pts := points()
	for i in entries.size():
		var e: Dictionary = entries[i]
		if e.get("map_kind", BUTTON) == BUTTON:
			if Rect2(pts[i] - button_size() * 0.5, button_size()).has_point(at):
				return i
		elif at.distance_to(pts[i]) <= node_radius(e) + 8.0:
			return i
	return -1


# --- Drawing -------------------------------------------------------------------------------------

func _state_color(state: String) -> Color:
	match state:
		OWNED, BUY, START: return UiStyle.AQUA
		POOR: return UiStyle.loss()
		SWAP: return UiStyle.GOLD
		PREVIEW: return UiStyle.TEXT
	return UiStyle.FAINT


static func button_size() -> Vector2:
	return BUTTON_SIZE * Vector2(UiStyle.text_scale(), 1.0) + Vector2(0, UiStyle.grown(20.0))


## Step 387: the legend wraps to a second row with bigger text, and the title line to a second line.
static func legend_h() -> float:
	return LEGEND_H + (LEGEND_H if UiStyle.text_scale() > 1.0 else 0.0)


static func price_size() -> int:
	return mini(UiStyle.px(13), 15)   # tags any bigger than at Large run into their neighbours


func _draw() -> void:
	var pts := points()
	var f := UiStyle.font(0.22, 1)
	var c := map_centre(size)
	# Faint rings: the start's ring, the middle and the rim (keystones live there).
	for k in [0.36, 0.68, 1.0]:
		draw_arc(c, _scale_r * k, 0.0, TAU, 96, Color(UiStyle.DEEP, 0.35), 1.0, true)
	if title_line != "":
		draw_multiline_string(f, Vector2(4, 16.0 + UiStyle.grown(12.0)), title_line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 8.0, UiStyle.px(15), 2, UiStyle.DIM)
	# Links under the nodes: bright between owned nodes, half-lit from an owned node, faint elsewhere.
	var index := {}
	for i in entries.size():
		if entries[i].has("map_id"):
			index[entries[i].map_id] = i
	for i in entries.size():
		var e: Dictionary = entries[i]
		for l in e.get("map_links", []):
			if not index.has(l):
				continue
			var j: int = index[l]
			var a_on: bool = e.get("map_state", "") in [OWNED, START]
			var b_on: bool = entries[j].get("map_state", "") in [OWNED, START]
			var col := Color(UiStyle.AQUA, 0.9) if a_on and b_on else (Color(UiStyle.AQUA, 0.45) if a_on or b_on else Color(UiStyle.FAINT, 0.35))
			draw_line(pts[i], pts[j], col, 4.0 if a_on and b_on else 2.0, true)
	for i in entries.size():
		var e: Dictionary = entries[i]
		if e.get("map_kind", BUTTON) == BUTTON:
			_draw_button(pts[i], e, i == focus, f)
		else:
			draw_node(self, pts[i], e.map_kind, e.get("map_state", LOCKED), _state_color(e.get("map_state", LOCKED)))
			_draw_cost(pts[i], e, f)
	# Focus: a pulsing ring and the node's name above it.
	if focus >= 0 and focus < entries.size():
		var e: Dictionary = entries[focus]
		if e.get("map_kind", BUTTON) != BUTTON:
			var r := node_radius(e) + 6.0 + sin(_t * 5.0) * 1.5
			draw_arc(pts[focus], r, 0.0, TAU, 40, UiStyle.TEXT, 2.5, true)
			var name_s: String = e.get("map_name", "")
			var fs := UiStyle.px(17)
			var w := f.get_string_size(name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var at := pts[focus] + Vector2(-w * 0.5, -node_radius(e) - 14.0)
			at.x = clampf(at.x, 4.0, size.x - w - 4.0)
			draw_rect(Rect2(at + Vector2(-6, -fs), Vector2(w + 12, roundf(fs * 1.35))), Color(UiStyle.INK, 0.85))
			draw_string(f, at, name_s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.TEXT)
	_draw_legend(f)


## M1: the price under every node you could buy or swap: a coin and the number; short of funds adds a padlock.
func _draw_cost(at: Vector2, e: Dictionary, f: Font) -> void:
	var cost: String = e.get("map_cost", "")
	var state: String = e.get("map_state", LOCKED)
	if cost == "" or state not in [BUY, POOR, SWAP]:
		return
	var col := _state_color(state)
	var fs := price_size()
	var high := 17.0 + (fs - 13)
	var w := f.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var lock := state == POOR
	var total := 12.0 + w + (14.0 if lock else 0.0) + 8.0
	var top := at + Vector2(-total * 0.5, node_radius(e) + 3.0)
	draw_rect(Rect2(top, Vector2(total, high)), Color(UiStyle.INK, 0.9))
	draw_rect(Rect2(top, Vector2(total, high)), Color(col, 0.8), false, 1.0)
	var cc := top + Vector2(10.0, high * 0.5)
	draw_circle(cc, 4.0, col if state != SWAP else UiStyle.GOLD)   # the coin
	draw_string(f, top + Vector2(17.0, high - 4.0), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.TEXT)
	if lock:   # a padlock after the number: shut until you have enough
		var lx := top.x + 19.0 + w
		draw_rect(Rect2(lx, top.y + 8.0, 8.0, 6.0), col)
		draw_arc(Vector2(lx + 4.0, top.y + 8.0), 2.6, PI, TAU, 8, col, 1.5, true)


func _draw_button(at: Vector2, e: Dictionary, lit: bool, f: Font) -> void:
	var r := Rect2(at - button_size() * 0.5, button_size())
	var dis: bool = e.get("disabled", false)
	draw_rect(r, Color(UiStyle.AQUA, 0.13) if lit else Color(UiStyle.INK, 0.6))
	draw_rect(r, Color(UiStyle.AQUA, 0.9 if lit else 0.3), false, 2.0 if lit else 1.0)
	var txt: String = e.text
	var tag: String = e.get("tag", "")
	if tag != "":
		txt += "  ·  " + tag
	var fs := UiStyle.px(16)
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, Vector2(at.x - w * 0.5, at.y + 6.0 + UiStyle.grown(6.0)), txt, HORIZONTAL_ALIGNMENT_LEFT, button_size().x - 10.0, fs,
		UiStyle.FAINT if dis else UiStyle.TEXT)


func _draw_legend(f: Font) -> void:
	var y := size.y - LEGEND_H * 0.5
	var items := [[OWNED, "Owned"], [BUY, "Can buy"], [POOR, "Short of shards"], [LOCKED, "Shut"], [SWAP, "Either/or: swap"]]
	if preview:   # step 350: nothing to buy here, so the legend names the shapes
		items = [[&"small", "Small: a stat share"], [&"notable", "Notable: a rule"], [&"key", "Keystone: a rule with a drawback"]]
	var fs := UiStyle.px(14)
	var total := 0.0
	for it in items:
		total += _legend_width(f, it, fs)
	# Step 387: bigger text can outgrow the view: the legend then takes a second row above the first.
	var rows := [items]
	if total > size.x:
		var half := ceili(items.size() * 0.5)
		rows = [items.slice(0, half), items.slice(half)]
	for r in rows.size():
		var wide := 0.0
		for it in rows[r]:
			wide += _legend_width(f, it, fs)
		var x := size.x * 0.5 - wide * 0.5
		var ry := y - (rows.size() - 1 - r) * (fs + 5.0)
		for it in rows[r]:
			var pad := _legend_pad(it)
			if preview:
				draw_node(self, Vector2(x + 9.0 + pad, ry), it[0], PREVIEW, _state_color(PREVIEW))
			else:
				draw_node(self, Vector2(x + 9.0, ry), &"small", it[0], _state_color(it[0]))
			draw_string(f, Vector2(x + 24.0 + 2.0 * pad, ry + fs * 0.36), it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.DIM)
			x += _legend_width(f, it, fs)


## Step 350: the preview's keystone mark is wider than a small one.
func _legend_pad(it: Array) -> float:
	return maxf(0.0, float(RADIUS.get(it[0], 8.0)) - 8.0) if preview else 0.0


func _legend_width(f: Font, it: Array, fs: int) -> float:
	return 26.0 + 2.0 * _legend_pad(it) + f.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 18.0


## One node: the shape says the kind, the fill and the mark say the state (never colour alone).
static func draw_node(ci: CanvasItem, at: Vector2, kind: StringName, state: String, col: Color) -> void:
	var r: float = RADIUS.get(kind, 9.0)
	var sides := 32
	var turn := 0.0
	match kind:
		&"notable":
			sides = 4
		&"key":
			sides = 8
			turn = PI / 8.0
	var poly := PackedVector2Array()
	for k in sides:
		poly.append(at + Vector2.from_angle(turn + TAU * k / sides) * r)
	var filled := state == OWNED or state == START
	ci.draw_colored_polygon(poly, col if filled else Color(UiStyle.INK, 0.95))
	var ring := poly.duplicate()
	ring.append(poly[0])
	ci.draw_polyline(ring, UiStyle.TEXT if filled else col, 2.5 if state in [BUY, POOR, SWAP] else 1.5, true)
	if kind == &"start":
		ci.draw_arc(at, r + 4.0, 0.0, TAU, 32, col, 1.5, true)
	var m := maxf(3.5, r * 0.45)
	match state:
		BUY, POOR:   # a plus: "you can take this"
			ci.draw_line(at + Vector2(-m, 0), at + Vector2(m, 0), col, 2.0, true)
			ci.draw_line(at + Vector2(0, -m), at + Vector2(0, m), col, 2.0, true)
		LOCKED:      # a small padlock
			var b := Rect2(at + Vector2(-m * 0.8, -m * 0.15), Vector2(m * 1.6, m * 1.15))
			ci.draw_rect(b, col)
			ci.draw_arc(at + Vector2(0, -m * 0.15), m * 0.55, PI, TAU, 10, col, 1.5, true)
		SWAP:        # two arrows: trade places
			ci.draw_line(at + Vector2(-m, -m * 0.35), at + Vector2(m, -m * 0.35), col, 1.5, true)
			ci.draw_line(at + Vector2(m, -m * 0.35), at + Vector2(m * 0.45, -m * 0.8), col, 1.5, true)
			ci.draw_line(at + Vector2(m, m * 0.35), at + Vector2(-m, m * 0.35), col, 1.5, true)
			ci.draw_line(at + Vector2(-m, m * 0.35), at + Vector2(-m * 0.45, m * 0.8), col, 1.5, true)
