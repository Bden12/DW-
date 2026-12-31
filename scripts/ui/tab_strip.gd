class_name TabStrip
extends HBoxContainer
## A row of tab pills (GDD 16; UI overhaul, step 691): the open one is filled, the others only outlined, so it
## reads without colour. Knows nothing about its host: give it names, listen to `picked`, and pass input to
## `step_of` (LB / RB, or Tab and Shift+Tab). Text follows the Text size option.

signal picked(index: int)

var current := 0
var _pills: Array[PanelContainer] = []


func _init() -> void:
	add_theme_constant_override("separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func count() -> int:
	return _pills.size()


func names() -> Array:
	return _pills.map(func(p): return (p.get_child(0) as Label).text)


## Makes the pills anew with `at` open (no signal).
func set_tabs(tab_names: Array, at: int = 0) -> void:
	for p in _pills:
		remove_child(p)
		p.queue_free()
	_pills.clear()
	for i in tab_names.size():
		var pill := PanelContainer.new()
		pill.mouse_filter = Control.MOUSE_FILTER_STOP
		pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_child(pill)
		UiStyle.label(pill, String(tab_names[i]).to_upper(), 15, UiStyle.TEXT, GearCard.display_font(true, 2))
		pill.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				pick(i))
		_pills.append(pill)
	select(at)


## Shows `i` as open, without the signal.
func select(i: int) -> void:
	current = clampi(i, 0, maxi(_pills.size() - 1, 0))
	for n in _pills.size():
		var on := n == current
		var st := UiStyle.panel(UiStyle.AQUA if on else Color(0.03, 0.05, 0.085, 0.75), Color(UiStyle.AQUA, 1.0 if on else 0.35),
			Color(0, 0, 0, 0), 20, 0)
		st.shadow_size = 0
		st.content_margin_left = 18
		st.content_margin_right = 18
		st.content_margin_top = 4
		st.content_margin_bottom = 4
		_pills[n].add_theme_stylebox_override("panel", st)
		(_pills[n].get_child(0) as Label).add_theme_color_override("font_color", UiStyle.INK if on else UiStyle.TEXT)


## The tab under a canvas position, or -1 (for a host that takes the mouse itself).
func at(pos: Vector2) -> int:
	for i in _pills.size():
		if _pills[i].get_global_rect().has_point(pos):
			return i
	return -1


## The player chose tab `i`.
func pick(i: int) -> void:
	if i == current or i < 0 or i >= _pills.size():
		return
	select(i)
	picked.emit(current)


## The next tab (or the one before), round the ends.
func step(dir: int) -> void:
	if _pills.size() > 1 and dir != 0:
		pick(posmod(current + dir, _pills.size()))


## -1 or +1 when `event` asks for the tab before or after, else 0. Not Q / E or PgUp / PgDn: menus read and page with those.
static func step_of(event: InputEvent) -> int:
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			return -1
		if event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			return 1
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
		return -1 if event.shift_pressed else 1
	return 0
