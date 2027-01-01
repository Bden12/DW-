class_name OptionsView
extends Control
## Options as tabs and wide rows with the focused row's help beside them (step 691, the owner's pick in
## docs/art/ui-overhaul/3-pause-options.jpg), shown by the pause menu and the title screen alike. The host
## builds the rows of the open tab and acts on the signals; this only draws them and takes the input.
## A row is {"text", "desc", "tag": the value shown, "level": 0..1 (a volume, drawn as ten blocks),
## "on_step": Callable(dir), "action": Callable, "bind": bool, "danger": bool}.

signal focused(i: int)
signal chosen(i: int)        ## Select on a row
signal changed               ## a value was stepped: build the rows again
signal tabbed(tab: int)      ## another tab was picked: give the view its rows
signal back_pressed          ## the clickable Back (`back` in the layout)

const TAB_CONTROLS := 3

## Where things sit on the 1600 x 900 canvas.
const PAUSE := {"tabs": Vector2(36, 128), "rows": Rect2(36, 180, 1058, 632), "row_h": 62.0, "gap": 8.0,
	"help": Rect2(1120, 180, 424, 632), "help_fits": false, "veil": 0.9}
const TITLE := {"heading": Vector2(46, 30), "tabs": Vector2(46, 132), "rows": Rect2(46, 204, 860, 576), "row_h": 56.0, "gap": 8.0,
	"help": Rect2(936, 204, 440, 572), "help_fits": true, "veil": 0.0, "back": Vector2(46, 826)}

var focus := 0
var tab := 0
var strip: TabStrip
var accept_text := "Select"   ## MenuScreen's hint word
var _layout: Dictionary
var _entries: Array = []
var _rows: Array[Panel] = []
var _box: Control
var _more: Label
var _note: Label
var _help: PanelContainer
var _help_scroll: ScrollContainer
var _help_head: Label
var _help_body: Label
var _back: PanelContainer
var _scroll_px := 0.0
var _scroller := MenuScroll.new()
var _held := 0            ## the up / down this view was given and that is still down
var _stick := Vector2i.ZERO


## The options of one tab (OptionRows' "tab"), or all of them for -1.
static func tab_options(on: int) -> Array:
	return OptionRows.options().filter(func(e): return on < 0 or e.tab == on)


## An OptionRows choice or volume as a row here: stepping it applies and saves at once.
static func option_row(e: Dictionary) -> Dictionary:
	var volume: bool = e.kind == "volume"
	var change := func(dir: int):
		if volume:
			GameSettings.step_volume(e.key, dir)
		else:
			e.step.call(dir)
		GameSettings.save_to()
	var out := {"text": e.text, "desc": e.desc, "tag_color": UiStyle.AQUA, "on_step": change,
		"action": func(): change.call(1)}
	if volume:
		out["level"] = float(GameSettings.get_value(e.key))
		out["key"] = e.key
		out["tag"] = "%d%%" % roundi(out.level * 100.0)
	else:
		out["tag"] = e.get.call()
	return out


## The Controls tab's rows.
static func control_rows(open_binds: Callable) -> Array:
	return OptionRows.controls(open_binds).map(func(e):
		if e.get("kind", "") != "choice":
			return e
		var step: Callable = e.step
		return {"text": e.text, "desc": e.desc, "tag": e.get.call(), "tag_color": UiStyle.AQUA,
			"on_step": step, "action": func(): step.call(1)})


## One binding page's rows.
static func bind_rows(kind: String, extra: bool, capture: Callable, begin: Callable) -> Array:
	return OptionRows.binds(kind, extra, capture, begin).map(func(e):
		return {"text": e.text, "desc": e.desc, "tag": e.get.call(), "action": e.action, "bind": true})


func _init(layout: Dictionary, entries: Array, at: int = 0, on_tab: int = 0) -> void:
	_layout = layout
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = UiStyle.DESIGN_SIZE
	_build()
	strip.set_tabs(OptionRows.TABS, on_tab)
	tab = on_tab
	set_entries(entries, at)


func _ready() -> void:
	_place()
	get_viewport().size_changed.connect(_place)


func _place() -> void:
	position = UiStyle.canvas_offset(get_viewport().get_visible_rect().size)


func _build() -> void:
	if _layout.veil > 0.0:
		var veil := ColorRect.new()
		veil.color = Color(0.02, 0.035, 0.06, _layout.veil)
		veil.position = Vector2(-2000, -2000)
		veil.size = Vector2(5600, 4900)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(veil)
	else:   # over the title view: dark behind the rows, the view left open on the right
		var t := GradientTexture2D.new()
		t.width = 256
		t.height = 4
		var g := Gradient.new()
		g.set_color(0, Color(0.02, 0.035, 0.06, 0.93))
		g.set_color(1, Color(0.02, 0.035, 0.06, 0.2))
		g.add_point(0.4, Color(0.02, 0.035, 0.06, 0.9))
		g.add_point(0.72, Color(0.02, 0.035, 0.06, 0.25))
		t.gradient = g
		var shade := TextureRect.new()
		shade.texture = t
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.position = Vector2(0, -500)
		shade.size = Vector2(1600, 1900)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	if _layout.has("heading"):
		var h := UiStyle.label(self, "EVOSHARD", 56, Color(0.75, 0.94, 1.0), GearCard.display_font(true, 8), 6)
		h.position = _layout.heading
		h.remove_meta("text_sizes")   # the logo keeps its size (GDD 16 Text size)
		h.add_theme_font_size_override("font_size", 56)
	strip = TabStrip.new()
	strip.position = _layout.tabs
	add_child(strip)
	strip.picked.connect(func(i: int):
		tab = i
		Sfx.ui("ui_confirm", -8.0)
		tabbed.emit(i))
	var area: Rect2 = _layout.rows
	_note = UiStyle.label(self, "", 13, UiStyle.DIM, GearCard.display_font(true, 2))
	_note.position = Vector2(area.position.x, area.position.y - 24)
	_more = UiStyle.label(self, "", 14, UiStyle.AQUA, GearCard.display_font(true, 2))
	_more.position = Vector2(area.end.x - 300, area.position.y - 30)
	_more.size = Vector2(300, 24)
	_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_box = Control.new()
	_box.position = area.position - Vector2(4, 4)
	_box.size = area.size + Vector2(8, 8)
	_box.clip_contents = true
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	var room: Rect2 = _layout.help
	_help = PanelContainer.new()
	var st := UiStyle.panel(Color(0.035, 0.065, 0.115, 0.88), Color(UiStyle.AQUA, 0.3), Color(0, 0, 0, 0), 8, 22)
	st.shadow_size = 0
	_help.add_theme_stylebox_override("panel", st)
	_help.position = room.position
	_help.size = room.size
	_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_help)
	_help_scroll = ScrollContainer.new()
	_help_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_help_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help.add_child(_help_scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_scroll.add_child(v)
	_help_head = UiStyle.label(v, "", 15, UiStyle.AQUA, GearCard.display_font(true, 3))
	_help_body = UiStyle.label(v, "", 18, UiStyle.TEXT, UiStyle.font(0.1, 1))
	for l in [_help_head, _help_body]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = room.size.x - 56.0
	if _layout.has("back"):
		_back = PanelContainer.new()
		var bs := UiStyle.panel(Color(0.035, 0.065, 0.115, 0.88), Color(UiStyle.AQUA, 0.35), Color(0, 0, 0, 0), 20, 0)
		bs.content_margin_left = 18
		bs.content_margin_right = 18
		bs.content_margin_top = 4
		bs.content_margin_bottom = 4
		_back.add_theme_stylebox_override("panel", bs)
		_back.position = _layout.back
		_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_back)
		UiStyle.label(_back, "‹  BACK", 15, UiStyle.TEXT, GearCard.display_font(true, 2))


func _row_h() -> float:
	return _layout.row_h + UiStyle.grown(30.0)


func _pitch() -> float:
	return _row_h() + _layout.gap


## Rows that fit the window at once.
func page_size() -> int:
	return maxi(1, int((_layout.rows.size.y + _layout.gap) / _pitch()))


func count() -> int:
	return _entries.size()


func texts() -> Array:
	return _entries.map(func(e): return e.text)


func set_entries(entries: Array, at: int) -> void:
	_entries = entries
	for r in _rows:
		_box.remove_child(r)
		r.queue_free()
	_rows.clear()
	for i in entries.size():
		_rows.append(_make_row(entries[i]))
	focus = clampi(at, 0, maxi(entries.size() - 1, 0))
	_apply_focus()


## A line over the rows (which binding page this is).
func set_note(text: String) -> void:
	_note.text = text


## Shows tab `i` as open without the signal (the host switched by itself).
func show_tab(i: int) -> void:
	tab = i
	strip.select(i)


func _make_row(e: Dictionary) -> Panel:
	var p := Panel.new()
	p.size = Vector2(_layout.rows.size.x, _row_h())
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(p)
	var h := HBoxContainer.new()
	h.position = Vector2(18, 0)
	h.size = p.size - Vector2(36, 0)
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var danger: bool = e.get("danger", false)
	var name_l := UiStyle.label(h, e.text, 21, UiStyle.danger() if danger else UiStyle.TEXT, GearCard.display_font(true, 0))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_l.clip_text = true
	name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var value := ""
	if e.has("level"):
		var blocks := HBoxContainer.new()
		blocks.add_theme_constant_override("separation", 5)
		blocks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		blocks.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(blocks)
		for b in 10:
			var c := ColorRect.new()
			var on := b < roundi(float(e.level) * 10.0)
			c.custom_minimum_size = Vector2(9, 18 if on else 10)   # height says it too, not only the colour
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			c.color = UiStyle.AQUA if on else Color(UiStyle.AQUA, 0.22)
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			blocks.add_child(c)
		p.set_meta("blocks", blocks)
		value = e.tag
	elif e.has("on_step"):
		value = "‹  %s  ›" % e.tag
	elif e.get("bind", false):
		value = e.tag
	else:
		value = "resets all" if danger else "›"
	var v := UiStyle.label(h, value, 18, UiStyle.danger() if danger else UiStyle.DIM, GearCard.display_font(true, 1))
	v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if e.has("level"):
		v.custom_minimum_size.x = 56.0 + UiStyle.grown(56.0)
	p.set_meta("value", v)
	return p


static func _row_style(on: bool, danger: bool) -> StyleBoxFlat:
	var accent: Color = UiStyle.danger() if danger else UiStyle.AQUA
	var st := UiStyle.panel(Color(0.1, 0.19, 0.31, 0.97) if on else Color(0.055, 0.1, 0.18, 0.92),
		accent if on else Color(0, 0, 0, 0), Color(0, 0, 0, 0), 8, 0)
	st.set_border_width_all(2)   # the frame says which row is picked, not the fill alone
	st.shadow_size = 0
	return st


## Lights the focused row, keeps it in view and shows its help. `margin` (keys and pad) also keeps the next row
## in sight; the mouse and a rebuild leave the list still unless the row is out of the window, or rows would
## slide from under the cursor.
func _apply_focus(margin := false) -> void:
	var area: Rect2 = _layout.rows
	var pitch := _pitch()
	# The window holds whole rows; one stays visible past the focused one while there is one.
	var fit := page_size()
	var first := int(round(_scroll_px / pitch))
	var lead := 1 if margin else 0
	if focus < first + (lead if first > 0 else 0):
		first = focus - lead
	elif focus > first + fit - 1 - lead:
		first = focus - fit + 1 + lead
	first = clampi(first, 0, maxi(_rows.size() - fit, 0))
	_scroll_px = first * pitch
	for i in _rows.size():
		var on := i == focus
		_rows[i].position = Vector2(4, 4 + i * pitch - _scroll_px)
		_rows[i].add_theme_stylebox_override("panel", _row_style(on, _entries[i].get("danger", false)))
		if not _entries[i].get("danger", false):
			(_rows[i].get_meta("value") as Label).add_theme_color_override("font_color", UiStyle.TEXT if on else UiStyle.DIM)
	_box.size.y = fit * pitch - _layout.gap + 8.0 if _rows.size() > fit else area.size.y + 8.0
	var parts: Array = []
	if first > 0:
		parts.append("▲ %d" % first)
	if _rows.size() - first > fit:
		parts.append("▼ %d MORE" % (_rows.size() - first - fit))
	_more.text = "   ".join(parts)
	var e: Dictionary = _entries[focus] if focus < _entries.size() else {}
	_help_head.text = String(e.get("text", "")).to_upper()
	_help_head.add_theme_color_override("font_color", UiStyle.danger() if e.get("danger", false) else UiStyle.AQUA)
	_help_body.text = e.get("desc", "")
	_help_scroll.scroll_vertical = 0
	_fit_help()


## Over the title view the help is only as tall as its words, standing on the last row's line.
func _fit_help() -> void:
	var room: Rect2 = _layout.help
	if not _layout.help_fits:
		_help.size = room.size
		return
	# Measured from the font: the labels have no size of their own until they are laid out.
	var need := 44.0 + 8.0
	for l: Label in [_help_head, _help_body]:
		var font := l.get_theme_font("font")
		var size_px := l.get_theme_font_size("font_size")
		var lines := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, room.size.x - 56.0, size_px).y / font.get_height(size_px)
		need += roundf(lines) * (font.get_height(size_px) + l.get_theme_constant("line_spacing"))
	var h := minf(need, room.size.y)
	_help.position.y = room.end.y - h
	_help.size = Vector2(room.size.x, h)


func move_to(i: int, sound := false, margin := true) -> void:
	if _entries.is_empty():
		return
	var to := clampi(i, 0, _entries.size() - 1)
	if to == focus:
		return
	focus = to
	_apply_focus(margin)
	if sound and _scroller.tick_ok(Time.get_ticks_msec()):
		Sfx.ui("ui_move", -10.0)
	focused.emit(focus)


func _move(dir: int) -> void:
	move_to(posmod(focus + dir, maxi(_entries.size(), 1)), true)


func _step(dir: int) -> void:
	if focus >= _entries.size() or not _entries[focus].has("on_step"):
		return
	_entries[focus].on_step.call(dir)
	Sfx.ui("ui_move", -6.0)
	changed.emit()


func _row_at(at: Vector2) -> int:
	if not _box.get_global_rect().has_point(at):
		return -1
	for i in _rows.size():
		if _rows[i].get_global_rect().has_point(at):
			return i
	return -1


## Every input the host gets goes here first; true when it was used. Back is the host's.
func handle_input(event: InputEvent) -> bool:
	if event is InputEventMouse:
		return _mouse(event)
	var d := TabStrip.step_of(event)
	if d != 0:
		strip.step(d)
		return true
	if event is InputEventJoypadMotion:
		return _stick_moved(event)
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_PAGEUP:
				move_to(focus - page_size(), true)
				return true
			KEY_PAGEDOWN:
				move_to(focus + page_size(), true)
				return true
			KEY_HOME:
				move_to(0, true)
				return true
			KEY_END:
				move_to(_entries.size() - 1, true)
				return true
			KEY_Q, KEY_E:
				_help_scroll.scroll_vertical += -120 if event.keycode == KEY_Q else 120
				return true
	for way in [["ui_up", -1], ["ui_down", 1]]:
		if event.is_action_pressed(way[0], true):
			if not event.is_echo():   # our own repeat (_process) stands in for the engine's
				_held = way[1]
				_move(way[1])
			return true
	if event.is_action_pressed("ui_left", true):
		_step(-1)
		return true
	if event.is_action_pressed("ui_right", true):
		_step(1)
		return true
	if event.is_action_pressed("ui_accept"):
		if focus < _entries.size():
			chosen.emit(focus)
		return true
	return false


## The left stick: one push, one row or one step.
func _stick_moved(event: InputEventJoypadMotion) -> bool:
	if event.axis != JOY_AXIS_LEFT_X and event.axis != JOY_AXIS_LEFT_Y:
		return false
	var v := 0 if absf(event.axis_value) < 0.5 else (1 if event.axis_value > 0.0 else -1)
	if event.axis == JOY_AXIS_LEFT_Y:
		if v != _stick.y:
			_stick.y = v
			_held = v
			if v != 0:
				_move(v)
	elif v != _stick.x:
		_stick.x = v
		if v != 0:
			_step(v)
	return true


func _mouse(event: InputEventMouse) -> bool:
	var at := event.position
	if event is InputEventMouseMotion:
		var h := _row_at(at)
		if h >= 0:
			move_to(h, true, false)
		return false
	var press := event as InputEventMouseButton
	if press == null or not press.pressed:
		return false
	if press.button_index == MOUSE_BUTTON_WHEEL_UP or press.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		var way := -1 if press.button_index == MOUSE_BUTTON_WHEEL_UP else 1
		if _help.get_global_rect().has_point(at):
			_help_scroll.scroll_vertical += way * MenuScroll.WHEEL_PX
		else:
			_wheel(way, at)
		return true
	if press.button_index != MOUSE_BUTTON_LEFT and press.button_index != MOUSE_BUTTON_RIGHT:
		return false
	var left := press.button_index == MOUSE_BUTTON_LEFT
	var pill := strip.at(at)
	if pill >= 0:
		if left:
			strip.pick(pill)
		return true
	if left and _back != null and _back.get_global_rect().has_point(at):
		back_pressed.emit()
		return true
	var i := _row_at(at)
	if i < 0:
		return false
	move_to(i, false, false)
	var e: Dictionary = _entries[i]
	if not e.has("on_step"):
		if left:
			chosen.emit(i)
		return true
	if e.has("level") and left:
		# A click on the bar sets it; left of the bar turns it down a step.
		var bar := (_rows[i].get_meta("blocks") as Control).get_global_rect()
		if at.x >= bar.position.x and at.x <= bar.end.x:
			var want := clampi(ceili((at.x - bar.position.x) / bar.size.x * 10.0), 0, 10)
			var steps := want - roundi(float(e.level) * 10.0)
			for n in absi(steps):
				e.on_step.call(signi(steps))
			Sfx.ui("ui_move", -6.0)
			changed.emit()
			return true
		_step(-1 if at.x < bar.position.x else 1)
		return true
	_step(1 if left else -1)
	return true


## One wheel notch: a longer list slides a row and the row now under the cursor is picked; a list that all
## shows moves the pick instead.
func _wheel(way: int, at: Vector2) -> void:
	var fit := page_size()
	if _rows.size() <= fit:
		move_to(focus + way, true)
		return
	var pitch := _pitch()
	var first := clampi(int(round(_scroll_px / pitch)) + way, 0, _rows.size() - fit)
	if first == int(round(_scroll_px / pitch)):
		return
	_scroll_px = first * pitch
	var under := int(floor((at.y - _box.global_position.y - 4.0) / pitch)) if _box.get_global_rect().has_point(at) else focus - first
	focus = first + clampi(under, 0, fit - 1)
	_apply_focus()
	if _scroller.tick_ok(Time.get_ticks_msec()):
		Sfx.ui("ui_move", -10.0)
	focused.emit(focus)


func _process(delta: float) -> void:
	var dir := 0
	if _held != 0 and Input.is_action_pressed("ui_up" if _held < 0 else "ui_down"):
		dir = _held
	else:
		_held = 0
	var n := _scroller.update(delta, dir)
	if n != 0:
		move_to(focus + n, true)
	var ry := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(ry) > 0.35:
		_help_scroll.scroll_vertical += int(ry * 900.0 * delta)


## MenuScreen's footer hints for this view.
func move_hints(pad: bool) -> Array:
	var step: Array = []
	if focus < _entries.size() and _entries[focus].has("on_step"):
		step = [["◀ ▶" if pad else "← →", "Change"]]
	return [["D-PAD" if pad else "↑ ↓", "Move"]] + step + [[PlayerInput.pad_text("LB RB") if pad else "TAB", "Tab"]]
