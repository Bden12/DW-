class_name TipBox
extends CanvasLayer
## A small box that stops the game to explain one thing (step 473, PLAN-first-ten section 7): an icon, a title, two
## sentences at most and one button. It sits over everything, menus too, and gives the game back as it found it.

signal closed

const HOLD := 0.4        # s before a button closes it, so a fight's last blow doesn't
const WIDTH := 620.0

var _t := 0.0
var _was_paused := false
var _foot: HBoxContainer
var _pad := false


static func open(parent: Node, title: String, icon: String, body: String) -> TipBox:
	var b := TipBox.new()
	b._build(title, icon, body)
	parent.add_child(b)
	return b


func _build(title: String, icon: String, body: String) -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.INK, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP   # nothing under it can be clicked
	add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.panel(Color(0.03, 0.045, 0.075, 0.98), Color(UiStyle.GOLD, 0.6), Color(0, 0, 0, 0), 12, 26))
	mid.add_child(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = WIDTH + UiStyle.grown(WIDTH) * 0.5
	v.add_theme_constant_override("separation", UiStyle.px(14))
	p.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	v.add_child(head)
	head.add_child(UiIcon.make(icon, UiStyle.GOLD, 44))
	var name_l := UiStyle.label(head, title, 28, UiStyle.TEXT, UiStyle.font(0.45, 1))
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var text := UiStyle.label(v, body, 21)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = v.custom_minimum_size.x
	var ok := Button.new()
	ok.focus_mode = Control.FOCUS_NONE   # the menu under it keeps its cursor
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.custom_minimum_size = Vector2(UiStyle.px(190), UiStyle.px(46))
	for s in ["normal", "hover", "pressed"]:
		ok.add_theme_stylebox_override(s, UiStyle.panel(Color(UiStyle.AQUA, 0.14 if s == "normal" else 0.28), Color(UiStyle.AQUA, 0.7), Color(0, 0, 0, 0), 6, 8))
	ok.pressed.connect(close)
	v.add_child(ok)
	_foot = HBoxContainer.new()
	_foot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_foot.alignment = BoxContainer.ALIGNMENT_CENTER
	_foot.add_theme_constant_override("separation", 10)
	_foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ok.add_child(_foot)
	_fill()


func _fill() -> void:
	_pad = PlayerInput.using_pad()
	for c in _foot.get_children():
		_foot.remove_child(c)
		c.queue_free()
	var cap := UiStyle.keycap(PlayerInput.prompt_text("ENTER", "A"), _pad, 16)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_foot.add_child(cap)
	var l := UiStyle.label(_foot, "Got it", 20)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _enter_tree() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	Sfx.ui("ui_confirm", -6.0)


func _exit_tree() -> void:
	get_tree().paused = _was_paused


func _process(delta: float) -> void:
	_t += delta
	if _pad != PlayerInput.using_pad():
		_fill()


func close() -> void:
	if _t < HOLD or is_queued_for_deletion():
		return
	Sfx.ui("ui_confirm", -8.0)
	get_parent().remove_child(self)
	queue_free()
	closed.emit()


func _input(event: InputEvent) -> void:
	PlayerInput.note_event(event)
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return   # the button and the cover take these
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and (event.is_action("ui_accept") or event.is_action("ui_cancel")
			or event.is_action(PlayerInput.action(0, "menu"))):
		close()
