class_name TreeMap
extends Control
## Step 255 (plan row T4, GDD 16 "The passive tree page"): one passive or element tree drawn as a map on one pad screen, every node and
## link at once. A MenuScreen page view (`"view"` on a page): MenuScreen shows the card for `entries[focus]` and runs its action on `chosen`.
## Step 701: the tree is inlaid in an engraved plate of its own (TreeLook, `tree_plate.gdshader`); a column on the left holds the figures
## (`facts`), the legend and the buttons. Everything but the focus is drawn once and again only when something changed.
##
## Entries are ordinary menu entries plus `map_pos` (the node's `pos`), `map_kind`/`map_state`, `map_glyph` (a UiIcon kind) and perhaps
## `map_hub` (an either/or pair), `map_tier`, `map_grow` (bigger medals); entries with `map_kind == "button"` sit in the column.
## Colour is never the only cue: the shape says the kind (circle small, diamond notable, octagon keystone), and only what you own is
## filled and wears the tree's colour; a solid + is "buy now", a hollow + is short of the price, an empty socket (or a padlock) is shut,
## a ⇄ is the other half of an either/or pair.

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

const RADIUS := {&"start": 16.0, &"small": 12.0, &"notable": 21.0, &"key": 29.0}
const CONE := 0.42      ## cos of the widest angle a direction move accepts (about 65°)
const FILL_SECS := 0.33     ## a node just bought: its link fills ..
const TAKE_SECS := 0.14     ## .. and then the node takes its colour
const LIGHT_SECS := 0.6     ## how long its part of the plate takes to follow
const NEAR_WHITE := Color(0.97, 0.97, 0.95)   ## the focus, and nothing else
const INK := Color(0.045, 0.04, 0.045)

var entries: Array = []
var focus := 0
var tree_id: StringName = &""   ## whose plate this is (TreeLook); "" draws none (the ascendancy has its own picture)
## Step 350: a read-only look at another form's tree; the legend explains the shapes instead of buy states.
var preview := false
var reads_only := false   ## opened from the pause menu: the same map, nothing to buy here
## What the left column says, asked again after every rebuild: {"count", "have": [[icon, number, word], ..], "next": [[kind, price], ..],
## "gate": [words], "note"}. See GameMenus.tree_facts.
var facts: Callable
var _points: Array[Vector2] = []
var _hover := -1
var _t := 0.0
var _plate: ShaderMaterial
var _cut: Control        ## links, medals and the column: drawn when something changes
var _marks: Control      ## the icons on the medals and in the column
var _ways: Array = []   ## {"a": i, "b": i, "line": points}, a the end nearer the start
var _fact := {}
var _fill := {}          ## a node just bought: {"i": entry, "t": seconds}
var _lit := Vector3.ZERO


func _init(p_entries: Array = [], p_focus: int = 0, p_tree: StringName = &"") -> void:
	entries = p_entries
	tree_id = p_tree
	focus = clampi(p_focus, 0, maxi(entries.size() - 1, 0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(VIEW.x, 0)
	resized.connect(func():
		_layout()
		_refit()
		queue_redraw())


func _ready() -> void:
	_layout()
	if tree_id == &"":
		return
	var back := ColorRect.new()
	_plate = ShaderMaterial.new()
	_plate.shader = preload("res://scripts/visuals/shaders/tree_plate.gdshader")
	back.material = _plate
	_cut = Control.new()
	_marks = Control.new()
	for c: Control in [back, _cut, _marks]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.show_behind_parent = true
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(c)
	_cut.draw.connect(_draw_cut)
	var look := TreeLook.of(tree_id)
	_plate.set_shader_parameter(&"plate", look.plate)
	_plate.set_shader_parameter(&"ground", look.ground)
	_plate.set_shader_parameter(&"tint", look.own)
	_lit = _light()
	_refit()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _plate == null:
		return
	if not _fill.is_empty():
		_fill.t += delta
		if _fill.t >= FILL_SECS + TAKE_SECS:
			_fill = {}
			_place_marks()
		_cut.queue_redraw()
	var to := _light()
	if _fill.is_empty() and not _lit.is_equal_approx(to):
		_lit = _lit.move_toward(to, delta / LIGHT_SECS)
		_plate.set_shader_parameter(&"lit", _lit)


## The page was rebuilt (MenuScreen.refresh): the same nodes, perhaps one more of them yours.
func set_entries(list: Array, at: int) -> void:
	var was := entries
	entries = list
	focus = clampi(at, 0, maxi(list.size() - 1, 0))
	_fill = {}
	if was.size() == list.size():
		for i in list.size():
			if list[i].get("map_state", "") == OWNED and was[i].get("map_state", "") in [BUY, POOR]:
				_fill = {"i": i, "t": 0.0}
	_layout()
	_refit()


# --- Layout (pure enough to test) -------------------------------------------------------------

const VIEW := Vector2(924, 636)   ## the room a tree page gives it at 1600 x 900
const EDGE := 20.0                ## from the plate's frame to the nearest medal

## Where every entry sits in this control, in pixels.
func points() -> Array[Vector2]:
	if _points.size() != entries.size():
		_layout()
	return _points


func _layout() -> void:
	_points = layout(entries, size if size.x > 0.0 else VIEW)


static func rail_width() -> float:
	return 226.0 + UiStyle.grown(190.0)


static func button_size() -> Vector2:
	return Vector2(rail_width() - 36.0, 38.0 + UiStyle.grown(16.0))


## How the tree's own units land on the plate: {"origin": the start in pixels, "unit": pixels to one unit}. Fitted to the medals, not to a
## circle round the start, so a tree fills its room whatever its shape; a name fits over the top medal and a price under the lowest.
static func frame(list: Array, s: Vector2) -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var r_most := 0.0
	for e in list:
		if e.get("map_kind", BUTTON) != BUTTON:
			lo = lo.min(e.map_pos)
			hi = hi.max(e.map_pos)
			r_most = maxf(r_most, node_radius(e))
	if lo.x == INF:
		return {"origin": s * 0.5, "unit": 1.0}
	var room := Rect2(rail_width() + EDGE, EDGE + 22.0, 0, 0)
	room.size = s - room.position - Vector2(EDGE, EDGE + 18.0)
	var free := room.size - Vector2.ONE * r_most * 2.0
	var span := (hi - lo).max(Vector2(0.001, 0.001))
	var unit := minf(free.x / span.x, free.y / span.y)
	return {"origin": room.get_center() - (lo + hi) * 0.5 * unit, "unit": unit}


static func layout(list: Array, s: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.resize(list.size())
	var f := frame(list, s)
	var buttons: Array = []
	for i in list.size():
		if list[i].get("map_kind", BUTTON) == BUTTON:
			buttons.append(i)
		else:
			out[i] = f.origin + (list[i].map_pos as Vector2) * f.unit
	var b := button_size()
	for k in buttons.size():
		out[buttons[k]] = Vector2(rail_width() * 0.5, s.y - 22.0 - b.y * 0.5 - (buttons.size() - 1 - k) * (b.y + 8.0))
	return out


static func node_radius(e: Dictionary) -> float:
	return float(RADIUS.get(e.get("map_kind", &"small"), 12.0)) * float(e.get("map_grow", 1.0))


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


## The footer's word for the select button, by what it would do here.
var accept_text: String:
	get:
		return _accept()


func _accept() -> String:
	var st: String = entries[focus].get("map_state", "") if focus < entries.size() else ""
	return {OWNED: "Give up", SWAP: "Swap", "": "Select"}.get(st, "Buy")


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


# --- The plate ---------------------------------------------------------------------------------

## Everything that depends on the room or on the entries.
func _refit() -> void:
	if _plate == null or size.x < 1.0:
		return
	_fact = facts.call() if facts.is_valid() else {}
	var f := frame(entries, size)
	_plate.set_shader_parameter(&"room", size)
	_plate.set_shader_parameter(&"origin", f.origin)
	_plate.set_shader_parameter(&"unit", f.unit)
	_plate.set_shader_parameter(&"rail", rail_width())
	_plate.set_shader_parameter(&"lamp", PackedVector2Array(_lamps()))
	_plate.set_shader_parameter(&"lit", _lit)
	_plate.set_shader_parameter(&"spread", 2.2 if not _tiered() else 7.0)
	_ways = []
	var index := {}
	for i in entries.size():
		if entries[i].has("map_id"):
			index[entries[i].map_id] = i
	var style: String = TreeLook.of(tree_id).link
	for i in entries.size():
		for l in entries[i].get("map_links", []):
			if not index.has(l):
				continue
			var j: int = index[l]
			var out_first: bool = (entries[i].map_pos as Vector2).length() > (entries[j].map_pos as Vector2).length()
			var a := j if out_first else i
			var b := i if out_first else j
			_ways.append({"a": a, "b": b, "line": link_path(style, _seat(a), _seat(b), f.origin, _ways.size())})
	_place_marks()
	_cut.queue_redraw()


## Where a node's links end: the node itself, or for an either/or pair the middle of its collar, so the pair hangs on one link and not on six.
func _seat(i: int) -> Vector2:
	var h: StringName = entries[i].get("map_hub", &"")
	if h != &"":
		for j in entries.size():
			if j != i and entries[j].get("map_hub", &"") == h:
				return (_points[i] + _points[j]) * 0.5
	return _points[i]


func _tiered() -> bool:
	return entries.any(func(e): return e.has("map_tier"))


## Where each branch's light falls: a form's keystones, an element's tiers.
func _lamps() -> Array:
	if _tiered():
		return [Vector2(0, -0.30), Vector2(0, -0.78), Vector2(0, -1.2)]
	var out := entries.filter(func(e): return e.get("map_kind", BUTTON) == PassiveTree.KEY).map(func(e): return e.map_pos)
	out.resize(3)
	return out.map(func(v): return v if v != null else Vector2.ZERO)


## The share of each branch that is yours.
func _light() -> Vector3:
	if preview:
		return Vector3.ONE * 0.3
	var lamps := _lamps()
	var have := [0.0, 0.0, 0.0]
	var of_all := [0.0, 0.0, 0.0]
	for e in entries:
		if e.get("map_kind", BUTTON) in [BUTTON, PassiveTree.START]:
			continue
		var at := 0
		if e.has("map_tier"):
			at = clampi(int(e.map_tier) - 1, 0, 2)
		else:
			for k in 3:
				if (e.map_pos as Vector2).distance_to(lamps[k]) < (e.map_pos as Vector2).distance_to(lamps[at]):
					at = k
		of_all[at] += 1.0
		have[at] += 1.0 if e.get("map_state", "") == OWNED else 0.0
	return Vector3(have[0] / maxf(of_all[0], 1.0), have[1] / maxf(of_all[1], 1.0), have[2] / maxf(of_all[2], 1.0))


## A link's way from `a` (nearer the start) to `b`, each material cut in its own manner.
static func link_path(style: String, a: Vector2, b: Vector2, origin: Vector2, k: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (b - a).normalized().orthogonal()
	match style:
		"crack":
			return AscendancyLook.path(a, b, 0.0, 6.0, k)
		"bolt":
			return PackedVector2Array([a, a.lerp(b, 0.40) + side * 9.0, a.lerp(b, 0.54) - side * 9.0, b])
		"square":
			var mid := (a.y + b.y) * 0.5
			return PackedVector2Array([a, b]) if absf(a.x - b.x) < 2.0 else PackedVector2Array([a, Vector2(a.x, mid), Vector2(b.x, mid), b])
	var n := 18
	var from := a - origin
	var to := b - origin
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		match style:
			"wave":
				p += side * sin(t * TAU) * 7.0
			"seam":
				p += side * (sin(i * 2.3 + k * 1.9) * 2.2 if i > 0 and i < n else 0.0)
			"thread":
				pass
			_:   # round the start: along its rings, never straight across them
				if from.length() > 1.0:
					var u := clampf(t * 1.6 - 0.3, 0.0, 1.0) if style == "arc" else t
					p = origin + Vector2.from_angle(lerp_angle(from.angle(), to.angle(), u)) * lerpf(from.length(), to.length(), t)
		out.append(p)
	return out


## How wide a link is along its way (1 = its full width).
static func link_width(style: String, t: float) -> float:
	match style:
		"claw":
			return 0.35 + 0.85 * sin(PI * clampf(t, 0.0, 1.0))
		"brush":
			return lerpf(1.35, 0.45, t)
		"thread":
			return 0.7
	return 1.0


## Draws the part of a line from `from` to `to` (shares of its points), `wide` pixels across.
static func draw_link(ci: CanvasItem, style: String, line: PackedVector2Array, wide: float, col: Color, from := 0.0, to := 1.0, shift := Vector2.ZERO) -> void:
	var n := line.size() - 1
	if style in ["claw", "brush"]:
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			if t1 <= from or t0 >= to:
				continue
			var a := line[i].lerp(line[i + 1], clampf((from - t0) * n, 0.0, 1.0))
			var b := line[i].lerp(line[i + 1], clampf((to - t0) * n, 0.0, 1.0))
			var on := (b - a).normalized() * 0.6   # the pieces overlap a little, so no seam shows
			ci.draw_line(a + shift - on, b + shift + on, col, wide * link_width(style, (t0 + t1) * 0.5), true)
		return
	var part := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		if t < from:
			if float(i + 1) / n > from:
				part.append(line[i].lerp(line[i + 1], (from - t) * n) + shift)
			continue
		if t > to:
			if i > 0 and float(i - 1) / n < to:
				part.append(line[i - 1].lerp(line[i], to * n - (i - 1)) + shift)
			break
		part.append(line[i] + shift)
	if part.size() < 2:
		return
	if style == "thread":   # broken, as a thread of glass
		for i in range(0, part.size() - 1, 3):
			ci.draw_polyline(part.slice(i, mini(i + 3, part.size())), col, wide * 0.7, true)
		return
	ci.draw_polyline(part, col, wide, true)


# --- Medals ------------------------------------------------------------------------------------

const SUN := Vector2(-0.55, -0.83)   ## the plate's one light, from the upper left

static func shape(kind: StringName, at: Vector2, r: float) -> PackedVector2Array:
	var sides := 36
	var turn := 0.0
	match kind:
		&"notable":
			sides = 4
		&"key":
			sides = 8
			turn = PI / 8.0
	var out := PackedVector2Array()
	for k in sides:
		out.append(at + Vector2.from_angle(turn + TAU * k / sides) * r)
	return out


static func _ring(ci: CanvasItem, poly: PackedVector2Array, col: Color, w: float) -> void:
	var ring := poly.duplicate()
	ring.append(poly[0])
	ring.append(poly[1])   # past the start, so its corner is joined like the others
	ci.draw_polyline(ring, col, w, true)


## One node, seated in the plate: the shape says the kind, the fill and the mark the state (never colour alone). `taken` 0..1: how far a
## node just bought has come to its colour. Notables and keystones carry their mark as a badge: their middle is for the icon.
static func draw_node(ci: CanvasItem, at: Vector2, kind: StringName, state: String, r: float, own: Color, taken := 1.0) -> void:
	var bone := TreeLook.BONE
	_ring(ci, shape(kind, at + Vector2(0.8, 1.4), r + 3.5), Color(bone, 0.16), 1.5)
	ci.draw_colored_polygon(shape(kind, at, r + 3.5), Color(0.012, 0.013, 0.018))
	var poly := shape(kind, at, r)
	if state in [OWNED, START]:
		ci.draw_colored_polygon(poly, TreeLook.FACE.lerp(own.darkened(0.16), taken))
		for k in poly.size():   # one lit edge, one in shade: an inlay, not a lamp
			var p := poly[k]
			var q := poly[(k + 1) % poly.size()]
			var up := ((p + q) * 0.5 - at).normalized().dot(SUN)
			ci.draw_line(p, q, own.darkened(0.16).lerp(own.lightened(0.55) if up > 0.0 else own.darkened(0.62), absf(up)), 2.4, true)
		return
	var big := kind in [&"notable", &"key"]
	var tone: float = {BUY: 1.0, POOR: 0.62, SWAP: 0.62, PREVIEW: 0.8}.get(state, 0.54 if kind == &"key" else 0.34)   # a shut keystone is still the goal
	var line := bone.darkened(1.0 - tone)
	ci.draw_colored_polygon(poly, TreeLook.FACE.lightened(0.035) if state != LOCKED else TreeLook.FACE)
	_ring(ci, poly, line, 2.6 if state == BUY else (1.8 if state in [POOR, SWAP] else 1.4))
	if big:
		if state != PREVIEW:
			draw_badge(ci, _badge_at(at, r, kind), state)
	elif state == BUY:
		ci.draw_circle(at, r * 0.58, bone, true, -1.0, true)
		_plus(ci, at, r * 0.36, INK, 2.2)
	elif state == POOR:
		_plus(ci, at, r * 0.42, line, 1.8)
	elif state == SWAP:
		_swap(ci, at, r * 0.5, line)


static func _badge_at(at: Vector2, r: float, kind: StringName) -> Vector2:
	return at + Vector2(r, -r) * (0.62 if kind == &"notable" else 0.76)


static func _plus(ci: CanvasItem, at: Vector2, m: float, col: Color, w: float) -> void:
	ci.draw_line(at - Vector2(m, 0), at + Vector2(m, 0), col, w, true)
	ci.draw_line(at - Vector2(0, m), at + Vector2(0, m), col, w, true)


static func _swap(ci: CanvasItem, at: Vector2, m: float, col: Color) -> void:   # two arrows: trade places
	for s in [1.0, -1.0]:
		var o := Vector2(0, -m * 0.42 * s)
		ci.draw_line(at + o - Vector2(m * s, 0), at + o + Vector2(m * s, 0), col, 1.5, true)
		ci.draw_line(at + o + Vector2(m * s, 0), at + o + Vector2(m * 0.42 * s, -m * 0.5 * s), col, 1.5, true)


## Solid +: buy it. Hollow +: short of its price. Padlock: shut. Arrows: trade it for the one you own.
static func draw_badge(ci: CanvasItem, at: Vector2, state: String) -> void:
	var bone := TreeLook.BONE
	var on := state == BUY
	ci.draw_circle(at, 10.0, INK, true, -1.0, true)
	ci.draw_circle(at, 8.0, bone if on else TreeLook.FACE, true, -1.0, true)
	if not on:
		ci.draw_arc(at, 8.0, 0, TAU, 24, bone.darkened(0.62 if state == LOCKED else 0.3), 1.4, true)
	match state:
		BUY:
			_plus(ci, at, 4.5, INK, 2.4)
		POOR:
			_plus(ci, at, 4.0, bone.darkened(0.2), 1.6)
		SWAP:
			_swap(ci, at, 4.4, bone.darkened(0.1))
		_:
			var c := bone.darkened(0.45)
			ci.draw_rect(Rect2(at + Vector2(-3.4, -0.6), Vector2(6.8, 4.8)), c)
			ci.draw_arc(at + Vector2(0, -0.6), 2.3, PI, TAU, 10, c, 1.4, true)


# --- Drawing ---------------------------------------------------------------------------------

func _is_on(i: int) -> bool:
	return entries[i].get("map_state", "") in [OWNED, START]


## How far a node just bought has come: its link's fill, then its own.
func _filled() -> float:
	return clampf(_fill.t / FILL_SECS, 0.0, 1.0) if not _fill.is_empty() else 1.0


func _taken(i: int) -> float:
	return clampf((_fill.t - FILL_SECS) / TAKE_SECS, 0.0, 1.0) if not _fill.is_empty() and _fill.i == i else 1.0


func _draw_cut() -> void:
	if _points.size() != entries.size():
		return
	var look := TreeLook.of(tree_id)
	var own: Color = look.own
	if _tiered():
		_draw_tiers()
	_draw_collars()
	for l in _ways:   # the grooves first, so no lit core is cut by another link's edge
		draw_link(_cut, look.link, l.line, 8.5, Color(TreeLook.BONE.darkened(0.72)), 0.0, 1.0, Vector2(0.7, 1.2))
	for l in _ways:
		draw_link(_cut, look.link, l.line, 7.5, Color(0.014, 0.015, 0.020))
	for l in _ways:   # then the ones not yours, and yours last: a pair's links lie on each other
		var on := int(_is_on(l.a)) + int(_is_on(l.b))
		if preview:
			draw_link(_cut, look.link, l.line, 2.2, TreeLook.BONE.darkened(0.5))
		elif on < 2:
			draw_link(_cut, look.link, l.line, 1.4 + 0.8 * on, TreeLook.BONE.darkened(0.72 - 0.24 * on))
	for l in _ways:
		if preview or not (_is_on(l.a) and _is_on(l.b)):
			continue
		var k := _filled()
		if k >= 1.0 or not (_fill.i in [l.a, l.b]):
			draw_link(_cut, look.link, l.line, 4.4, own)
		elif _fill.i == l.b:
			draw_link(_cut, look.link, l.line, 4.4, own, 0.0, k)
		else:
			draw_link(_cut, look.link, l.line, 4.4, own, 1.0 - k, 1.0)
	for i in entries.size():   # from the middle of its collar to the one of a pair you own
		if entries[i].get("map_hub", &"") != &"" and entries[i].get("map_state", "") == OWNED and _taken(i) >= 1.0:
			_cut.draw_line(_seat(i), _points[i], own, 4.4, true)
	for i in entries.size():
		var e: Dictionary = entries[i]
		if e.get("map_kind", BUTTON) == BUTTON:
			continue
		draw_node(_cut, _points[i], e.map_kind, e.get("map_state", LOCKED), node_radius(e), own, _taken(i))
		if e.map_kind == PassiveTree.START:
			TreeLook.draw_mark(_cut, tree_id, _points[i], node_radius(e) * 0.56, INK)
	_draw_branches()
	_draw_rail()


## Each branch's name, carved between its two roads just past the pair they leave from.
func _draw_branches() -> void:
	var f := UiStyle.font(0.35, 1)
	var fs := mini(UiStyle.px(14), 16)
	var origin: Vector2 = frame(entries, size).origin
	var done := {}
	for i in entries.size():
		var words: String = entries[i].get("map_branch", "")
		if words == "" or done.has(words):
			continue
		done[words] = true
		var at := origin + (_seat(i) - origin) * 2.75
		var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		_carve(_cut, f, at + Vector2(-w * 0.5, fs * 0.36), words, fs, TreeLook.BONE.darkened(0.12))


## An either/or pair shares one collar: one of the two, as a shape.
func _draw_collars() -> void:
	var pairs := {}
	for i in entries.size():
		var h: StringName = entries[i].get("map_hub", &"")
		if h != &"":
			pairs[h] = pairs.get(h, []) + [i]
	for h in pairs:
		if pairs[h].size() != 2:
			continue
		var a := _points[pairs[h][0]]
		var b := _points[pairs[h][1]]
		var turn := (b - a).angle()
		var r := node_radius(entries[pairs[h][0]]) + 8.0
		var band := PackedVector2Array()
		for k in 17:
			band.append(b + Vector2.from_angle(turn - PI * 0.5 + PI * k / 16.0) * r)
		for k in 17:
			band.append(a + Vector2.from_angle(turn + PI * 0.5 + PI * k / 16.0) * r)
		_cut.draw_colored_polygon(band, Color(0.01, 0.01, 0.015, 0.62))
		var low := PackedVector2Array()
		for p in band:
			low.append(p + Vector2(0.7, 1.2))
		_ring(_cut, low, Color(TreeLook.BONE, 0.22), 2.0)
		_ring(_cut, band, Color(0.012, 0.013, 0.018), 2.2)


## The lines between an element tree's tiers, and where a second tree stops.
func _draw_tiers() -> void:
	var f := frame(entries, size)
	var font := UiStyle.font(0.3, 2)
	var x0 := rail_width() + 22.0
	var x1 := size.x - 22.0
	var fs := UiStyle.px(13)
	var second: bool = _fact.get("second", false)
	var ys := [-0.395, -0.91]
	for k in 2:
		var y: float = f.origin.y + ys[k] * f.unit
		var bold: bool = k == 0 and second
		_cut.draw_line(Vector2(x0, y + 1.5), Vector2(x1, y + 1.5), Color(TreeLook.BONE, 0.14), 1.0)
		_cut.draw_line(Vector2(x0, y), Vector2(x1, y), TreeLook.BONE.darkened(0.3) if bold else Color(0.0, 0.0, 0.0, 0.75), 2.5 if bold else 1.5)
		if k == 0:   # in the corner under the road, clear of every link
			var note := 13   # as small with bigger text: the links leave no more room
			var words := ["Your second tree" if second else "A second tree", "stops here"]
			for n in 2:
				_carve(_cut, UiStyle.font(0.2, 1), Vector2(x0, y + fs + 10.0 + (n + 1) * (note + 5.0)), words[n], note, TreeLook.BONE.darkened(0.1 if second else 0.3))
	for k in 3:
		var y: float = f.origin.y + ys[k] * f.unit + fs + 8.0 if k < 2 else 0.0
		if k == 2:
			y = f.origin.y + ys[1] * f.unit - 8.0
		_carve(_cut, font, Vector2(x0, y), "TIER %d" % [1, 2, 3][k], fs, TreeLook.BONE.darkened(0.35))


static func _carve(ci: CanvasItem, f: Font, at: Vector2, s: String, fs: int, col: Color) -> void:
	ci.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.01, 0.01, 0.015, 0.8))
	ci.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


# --- The column of figures ------------------------------------------------------------------------

func _draw_rail() -> void:
	var x := 20.0
	var w := rail_width() - 40.0
	var big := UiStyle.font(0.45, 1)
	var f := UiStyle.font(0.22, 1)
	var small := UiStyle.font(0.3, 2)
	var own := TreeLook.own(tree_id)
	var y := 24.0
	# Whose tree this is, and how much of it is yours.
	TreeLook.draw_mark(_cut, tree_id, Vector2(x + 26.0, y + 26.0), 22.0, own)
	var tx := x + 64.0
	_cut.draw_string(big, Vector2(tx, y + 24.0), _fact.get("count", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.px(21), UiStyle.TEXT)
	_cut.draw_string(small, Vector2(tx, y + 44.0 + UiStyle.grown(6.0)), _fact.get("count_word", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.px(12), UiStyle.DIM)
	y += 64.0 + UiStyle.grown(10.0)
	for line in [_fact.get("note", "")] if _fact.get("note", "") != "" else []:
		var fs := UiStyle.px(15)
		_cut.draw_multiline_string(f, Vector2(x, y + fs), line, HORIZONTAL_ALIGNMENT_LEFT, w, fs, 4, TreeLook.BONE)
		y += f.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, w, fs, 4).y + 12.0
	# What you have to spend.
	for h in _fact.get("have", []):
		y = _rule(x, y, w)
		_cut.draw_string(big, Vector2(x + 32.0, y + UiStyle.px(26)), h[1], HORIZONTAL_ALIGNMENT_LEFT, w - 32.0, UiStyle.px(26), UiStyle.TEXT)
		y += UiStyle.px(26) + 6.0
		_cut.draw_string(small, Vector2(x + 32.0, y + UiStyle.px(12)), h[2], HORIZONTAL_ALIGNMENT_LEFT, w - 32.0, UiStyle.px(12), UiStyle.DIM)
		y += UiStyle.px(12) + 10.0
	# What the next node of each kind costs; the marks are the map's own shapes.
	var next: Array = _fact.get("next", [])
	if not next.is_empty():
		y = _rule(x, y, w)
		y = _heading(small, x, y, "NEXT PRICE")
		for n in next:
			var fs := UiStyle.px(16)
			_ring(_cut, shape(n[0], Vector2(x + 12.0, y + 11.0), 7.0 if n[0] == PassiveTree.SMALL else 9.0), TreeLook.BONE, 1.6)
			_cut.draw_string(f, Vector2(x + 32.0, y + 11.0 + fs * 0.36), n[1], HORIZONTAL_ALIGNMENT_LEFT, w - 32.0, fs, UiStyle.TEXT)
			y += 23.0 + UiStyle.grown(12.0)
		y += 6.0
	elif _fact.get("complete", false):
		y = _rule(x, y, w)
		_cut.draw_string(f, Vector2(x, y + UiStyle.px(15)), "Nothing left to buy", HORIZONTAL_ALIGNMENT_LEFT, w, UiStyle.px(15), own)
		y += UiStyle.px(15) + 14.0
	var gate: Array = _fact.get("gate", [])
	var fits := UiStyle.px(12) + 21.0
	for g in gate:
		fits += f.get_multiline_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, w, UiStyle.px(15), 2).y + 4.0
	if not gate.is_empty() and y + fits <= legend_top():   # no room with bigger text: a keystone's own card says it too
		y = _rule(x, y, w)
		y = _heading(small, x, y, "A KEYSTONE NEEDS")
		for g in gate:
			var fs := UiStyle.px(15)
			_cut.draw_multiline_string(f, Vector2(x, y + fs), g, HORIZONTAL_ALIGNMENT_LEFT, w, fs, 2, UiStyle.TEXT)
			y += f.get_multiline_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, w, fs, 2).y + 4.0
	_draw_legend(f, x, w)
	for i in entries.size():
		if entries[i].get("map_kind", BUTTON) == BUTTON:
			_draw_button(_points[i], entries[i], f)


func _rule(x: float, y: float, w: float) -> float:
	_cut.draw_line(Vector2(x, y), Vector2(x + w, y), Color(0, 0, 0, 0.7), 1.5)
	_cut.draw_line(Vector2(x, y + 1.5), Vector2(x + w, y + 1.5), Color(TreeLook.BONE, 0.13), 1.0)
	return y + 12.0


func _heading(f: Font, x: float, y: float, s: String) -> float:
	var fs := UiStyle.px(12)
	_cut.draw_string(f, Vector2(x, y + fs), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.DIM)
	return y + fs + 9.0


func legend() -> Array:
	if preview:   # step 350: nothing to buy here, so the legend names the shapes
		return [[&"small", "Small: a stat share"], [&"notable", "Notable: a rule"], [&"key", "Keystone: a rule, with a drawback"]]
	var out := [[OWNED, "Owned"], [BUY, "Can buy"], [POOR, "Short of the price"], [LOCKED, "Shut"]]
	if entries.any(func(e): return e.get("map_hub", &"") != &""):
		out.append([SWAP, "Either/or: swap"])
	return out


func _legend_gap() -> float:
	return 2.6 * UiStyle.px(14) + 8.0 if preview else 25.0 + UiStyle.grown(9.0)   # a preview's lines may take two rows


## The legend stands on the buttons (or on the floor of the column), and is measured upward from there.
func legend_top() -> float:
	var floor_y := size.y - 22.0
	for i in entries.size():
		if entries[i].get("map_kind", BUTTON) == BUTTON:
			floor_y = minf(floor_y, _points[i].y - button_size().y * 0.5 - 14.0)
	return floor_y - legend().size() * _legend_gap()


func _draw_legend(f: Font, x: float, w: float) -> void:
	var fs := UiStyle.px(14)
	var gap := _legend_gap()
	var items := legend()
	var y := legend_top()
	for it in items:
		var at := Vector2(x + 12.0, y + gap * 0.5)
		if preview:
			_ring(_cut, shape(it[0], at, 7.0 if it[0] == PassiveTree.SMALL else 10.0), TreeLook.BONE, 1.6)
			var one := f.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w - 34.0
			_cut.draw_multiline_string(f, Vector2(x + 34.0, at.y + fs * (0.36 if one else -0.25)), it[1], HORIZONTAL_ALIGNMENT_LEFT, w - 34.0, fs, 2, UiStyle.DIM)
		else:
			draw_node(_cut, at, &"small", it[0], 8.5, TreeLook.own(tree_id))
			_cut.draw_string(f, Vector2(x + 34.0, at.y + fs * 0.36), it[1], HORIZONTAL_ALIGNMENT_LEFT, w - 34.0, fs, UiStyle.DIM)
		y += gap


func _draw_button(at: Vector2, e: Dictionary, f: Font) -> void:
	var r := Rect2(at - button_size() * 0.5, button_size())
	_cut.draw_rect(r, Color(0.02, 0.022, 0.03, 0.9))
	_cut.draw_rect(r, Color(TreeLook.BONE, 0.34), false, 1.0)
	var txt: String = e.text
	if e.get("tag", "") != "":
		txt += "  ·  " + e.tag
	var fs := UiStyle.px(15)
	var wide := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_cut.draw_string(f, Vector2(at.x - minf(wide, r.size.x - 10.0) * 0.5, at.y + fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10.0, fs,
		UiStyle.FAINT if e.get("disabled", false) else UiStyle.TEXT)


# --- Icons ---------------------------------------------------------------------------------------

func _place_marks() -> void:
	for c in _marks.get_children():
		_marks.remove_child(c)
		c.queue_free()
	for i in entries.size():
		var e: Dictionary = entries[i]
		if not e.get("map_kind", BUTTON) in [PassiveTree.NOTABLE, PassiveTree.KEY] or e.get("map_glyph", "") == "":
			continue
		var s := node_radius(e) * (1.0 if e.map_kind == PassiveTree.NOTABLE else 1.12)
		var tone: float = {BUY: 1.0, POOR: 0.78, SWAP: 0.72, PREVIEW: 0.9}.get(e.get("map_state", LOCKED), 0.70 if e.map_kind == PassiveTree.KEY else 0.46)
		var col := INK if e.get("map_state", "") == OWNED and _taken(i) >= 1.0 else TreeLook.BONE.darkened(1.0 - tone)
		_icon(e.map_glyph, col, _points[i], s)
	var y := 24.0 + 64.0 + UiStyle.grown(10.0) + 12.0
	for h in _fact.get("have", []):
		if _fact.get("note", "") == "":
			_icon(h[0], TreeLook.BONE, Vector2(32.0, y + UiStyle.px(26) * 0.66), 24.0)
		y += UiStyle.px(26) + 6.0 + UiStyle.px(12) + 10.0 + 12.0


func _icon(kind: String, col: Color, at: Vector2, s: float) -> void:
	var g := UiIcon.make(kind, col, s, 0, false)
	g.position = at - Vector2.ONE * s * 0.5
	_marks.add_child(g)


# --- The focus, drawn over the rest every frame -----------------------------------------------------

func _draw() -> void:
	if focus < 0 or focus >= entries.size() or _points.size() != entries.size():
		return
	var e: Dictionary = entries[focus]
	var at := _points[focus]
	if e.get("map_kind", BUTTON) == BUTTON:
		draw_rect(Rect2(at - button_size() * 0.5, button_size()).grow(2.0), NEAR_WHITE, false, 2.5)
		return
	var r := node_radius(e)
	var far := r + 8.0 + sin(_t * 5.0) * 1.2
	_ring(self, shape(e.map_kind, at, far * (1.1 if e.map_kind == PassiveTree.NOTABLE else 1.0)), INK, 6.0)
	_ring(self, shape(e.map_kind, at, far * (1.1 if e.map_kind == PassiveTree.NOTABLE else 1.0)), NEAR_WHITE, 3.0)
	if e.map_kind in [PassiveTree.NOTABLE, PassiveTree.KEY] and not e.get("map_state", LOCKED) in [OWNED, PREVIEW]:
		draw_badge(self, _badge_at(at, r, e.map_kind), e.get("map_state", LOCKED))   # over the ring, not under it
	_draw_label(at, r, e)


## The name of the node in focus and, when it is for sale, its price: one label, set where it hides the fewest nodes. The price is red,
## and says "not enough", when you are short of it: the only red on the plate.
func _draw_label(at: Vector2, r: float, e: Dictionary) -> void:
	var f := UiStyle.font(0.3, 1)
	var fs := UiStyle.px(18)
	var words: String = e.get("map_name", "")
	var state: String = e.get("map_state", LOCKED)
	var cost: String = e.get("map_cost", "") if state in [BUY, POOR, SWAP] else ""
	var short: bool = state == POOR or not e.get("buy", {}).get("ok", true)
	var w := f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var small := UiStyle.px(16)
	if short and cost != "":   # a word, not a padlock: that means "shut" everywhere else on the plate
		cost += "  ·  not enough"
	var wide := w + 20.0
	if cost != "":
		wide = maxf(wide, f.get_string_size(cost, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + 20.0)
	var high := roundf(fs * 1.45) + (roundf(small * 1.35) if cost != "" else 0.0)
	var box := label_box(at, r, Vector2(wide, high))
	draw_rect(box, Color(0.016, 0.018, 0.025, 0.96))
	draw_rect(box, Color(TreeLook.BONE, 0.45), false, 1.0)
	var x := box.position.x + 10.0
	draw_string(f, Vector2(x, box.position.y + fs * 1.1), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, NEAR_WHITE)
	if cost == "":
		return
	var y := box.end.y - small * 0.5
	var col := UiStyle.loss() if short else TreeLook.BONE
	draw_string(f, Vector2(x, y), cost, HORIZONTAL_ALIGNMENT_LEFT, -1, small, col)


## Above, below, right or left of a node: the first place that covers the fewest others.
func label_box(at: Vector2, r: float, s: Vector2) -> Rect2:
	var best := Rect2()
	var fewest := INF
	var room := Rect2(rail_width() + 4.0, 12.0, size.x - rail_width() - 16.0, size.y - 24.0)
	for spot: Vector2 in [Vector2(-s.x * 0.5, -r - 20.0 - s.y), Vector2(-s.x * 0.5, r + 20.0), Vector2(r + 20.0, -s.y * 0.5), Vector2(-r - 20.0 - s.x, -s.y * 0.5),
			Vector2(r * 0.7 + 12.0, -r - 12.0 - s.y), Vector2(-r * 0.7 - 12.0 - s.x, -r - 12.0 - s.y), Vector2(r * 0.7 + 12.0, r + 12.0), Vector2(-r * 0.7 - 12.0 - s.x, r + 12.0),
			Vector2(-s.x + 6.0, r + 5.0), Vector2(-6.0, r + 5.0)]:   # tight under a keystone at the rim, between its two neighbours
		var box := Rect2(at + spot, s)
		box.position.x = clampf(box.position.x, room.position.x, maxf(room.end.x - s.x, room.position.x))
		var bad := 0.0 if room.encloses(box) else 20.0
		for i in entries.size():
			if entries[i].get("map_kind", BUTTON) != BUTTON:
				var near := _points[i].clamp(box.position, box.end)
				bad += 1.0 if near.distance_to(_points[i]) < node_radius(entries[i]) + 2.0 else 0.0
		if bad < fewest:
			fewest = bad
			best = box
	return best
