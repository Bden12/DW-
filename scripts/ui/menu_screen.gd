class_name MenuScreen
extends CanvasLayer
## A stacked list menu for the bag, shops and the Shardkeeper. Keyboard, mouse and gamepad
## all work through Godot's ui_* actions (arrows/D-pad, Enter/A, Esc/B). The game pauses
## while it's open. Each page is built by a Callable that returns entries:
##   {"text": String, "desc": String, "action": Callable (optional), "disabled": bool}

signal closed

var footer: Callable          # -> String, shown under the list (gold, shards, ...)
var _stack: Array = []        # [{"title", "subtitle", "build", "focus"}]
var _panel: PanelContainer
var _title: Label
var _subtitle: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _detail: Label
var _status: Label
var _footer: Label
var _status_time := 0.0
var _compact := false


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.custom_minimum_size = Vector2(980, 700)
	_panel.position = Vector2(-490, -350)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.14, 0.96)
	style.border_color = Color(0.3, 0.75, 0.85)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(18)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	_title = _label(v, 30, Color(0.6, 0.95, 1.0))
	_subtitle = _label(v, 17, Color(0.75, 0.78, 0.85))
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(520, 0)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_detail = _label(h, 18, Color(0.9, 0.9, 0.9))
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_status = _label(v, 19, Color(1.0, 0.85, 0.4))
	_footer = _label(v, 18, Color(0.7, 0.9, 0.7))
	var hint := _label(v, 15, Color(0.6, 0.6, 0.65))
	hint.text = "Arrows / D-pad move · Enter / A select · Esc / B back · I / Start close"
	hide()


func _label(parent: Node, size: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l


func is_open() -> bool:
	return visible


## Opens the menu on a first page.
func open(title: String, build: Callable, subtitle: String = "") -> void:
	_stack.clear()
	show()
	get_tree().paused = true
	push(title, build, subtitle)


func push(title: String, build: Callable, subtitle: String = "") -> void:
	if not _stack.is_empty():
		_stack[-1].focus = _focused_index()
	_stack.append({"title": title, "subtitle": subtitle, "build": build, "focus": 0})
	refresh()


func back() -> void:
	_stack.pop_back()
	if _stack.is_empty():
		close()
	else:
		refresh()


func close() -> void:
	if _compact:
		_set_compact(false)
	_stack.clear()
	hide()
	get_tree().paused = false
	closed.emit()


## A small yes / no question (e.g. "Enter the Drowned Spire?"). The cursor starts on "yes";
## "no", Esc / B or the menu button just close it.
func ask(title: String, subtitle: String, yes_text: String, no_text: String, on_yes: Callable) -> void:
	_set_compact(true)
	open(title, func(): return [
		{"text": yes_text, "desc": "", "action": func():
			close()
			on_yes.call()},
		{"text": no_text, "desc": "", "action": func(): close()},
	], subtitle)


## The yes / no question is a small box; every other page uses the full panel.
func _set_compact(on: bool) -> void:
	_compact = on
	_panel.custom_minimum_size = Vector2(620, 0) if on else Vector2(980, 700)
	_panel.size = _panel.custom_minimum_size
	_panel.position = Vector2(-310, -130) if on else Vector2(-490, -350)
	_detail.visible = not on
	_scroll.custom_minimum_size = Vector2(560, 96) if on else Vector2(520, 0)


func is_asking() -> bool:
	return visible and _compact


## Shows a short feedback line (e.g. "Not enough gold").
func flash(text: String) -> void:
	_status.text = text
	_status_time = 3.0


## Rebuilds the top page, keeping the cursor where it was.
func refresh() -> void:
	if _stack.is_empty():
		return
	var page: Dictionary = _stack[-1]
	var keep := _focused_index()
	if keep < 0:
		keep = page.focus
	_title.text = page.title
	_subtitle.text = page.subtitle
	_subtitle.visible = page.subtitle != ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var entries: Array = page.build.call()
	for e in entries:
		var b := Button.new()
		b.text = e.text
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 19)
		b.focus_mode = Control.FOCUS_ALL
		var desc: String = e.get("desc", "")
		if e.get("disabled", false):
			b.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
			b.add_theme_color_override("font_focus_color", Color(0.7, 0.7, 0.75))
		b.focus_entered.connect(func(): _detail.text = desc)
		b.mouse_entered.connect(func(): b.grab_focus())
		var action: Callable = e.get("action", Callable())
		if action.is_valid():
			b.pressed.connect(func(): _run(action))
		_list.add_child(b)
	_footer.text = footer.call() if footer.is_valid() else ""
	if _list.get_child_count() > 0:
		var i := clampi(keep, 0, _list.get_child_count() - 1)
		var target: Button = _list.get_child(i)
		_focus_later.call_deferred(target)
		_detail.text = entries[i].get("desc", "")
	else:
		_detail.text = ""


func _focus_later(b: Button) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and visible:
		b.grab_focus()


func _run(action: Callable) -> void:
	var depth := _stack.size()
	action.call()
	# Actions that didn't open or close a page just refresh this one.
	if visible and _stack.size() == depth:
		refresh()


func _focused_index() -> int:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f and f.get_parent() == _list:
		return f.get_index()
	return -1


func _process(delta: float) -> void:
	if _status_time > 0.0:
		_status_time -= delta
		if _status_time <= 0.0:
			_status.text = ""


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(PlayerInput.action(0, "menu")):
		close()
		get_viewport().set_input_as_handled()
