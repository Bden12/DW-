class_name LessonCard
extends VBoxContainer
## The opening's words, low in the middle of the screen: what Pell says, and under it one lesson at a time with the
## player's own buttons as keycaps. Text marks a button as [attack] (a PlayerInput action).

var _speech: PanelContainer
var _speech_label: Label
var _speech_t := 0.0
var _card: PanelContainer
var _row: HBoxContainer
var _tick: Label
var _text := ""
var _pad := false
var _done_t := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", UiStyle.px(10))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_bottom = -205.0 - UiStyle.grown(205.0)   # above the prompt and the disk bar
	offset_top = offset_bottom
	_speech = _panel(Color(UiStyle.INK, 0.78), Color(UiStyle.GOLD, 0.35))
	_speech_label = Label.new()
	_speech_label.add_theme_font_size_override("font_size", UiStyle.px(21))
	_speech_label.add_theme_color_override("font_color", UiStyle.TEXT)
	_speech_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speech.add_child(_speech_label)
	_card = _panel(Color(UiStyle.INK, 0.86), Color(UiStyle.AQUA, 0.55))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", UiStyle.px(8))
	_card.add_child(_row)


func _panel(bg: Color, edge: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiStyle.panel(bg, edge, Color(0, 0, 0, 0), 20, 11))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.visible = false
	add_child(p)
	return p


func say(who: String, text: String, seconds: float = -1.0) -> void:
	_speech_label.text = "%s:  %s" % [who, text]
	_speech.visible = true
	_speech_t = seconds if seconds > 0.0 else clampf(2.2 + text.length() * 0.055, 3.5, 8.0)


## Puts a lesson up ("" takes it down).
func teach(text: String) -> void:
	_text = text
	_done_t = -1.0
	_card.visible = text != ""
	if text != "":
		_fill()


## The lesson on the card is done: a tick and a chime, and it goes.
func tick() -> void:
	if not _card.visible or _done_t >= 0.0:
		return
	_done_t = 1.1
	_tick.visible = true
	Sfx.ui("ui_confirm", -2.0)


func teaching() -> bool:
	return _card.visible and _done_t < 0.0


func _fill() -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_pad = PlayerInput.using_pad()
	for part in split(_text):
		if part[1]:
			var names := caps(part[0], _pad)
			for i in names.size():
				if i > 0 and part[0] != "move":
					UiStyle.label(_row, "or", 16, UiStyle.DIM)
				_row.add_child(UiStyle.keycap(names[i], _pad, 18))
		else:
			UiStyle.label(_row, part[0], 20)
	_tick = UiStyle.label(_row, "✓", 24, UiStyle.gain())
	_tick.visible = false


## [[text, is a button]] of a lesson's words.
static func split(text: String) -> Array:
	var out := []
	for bit in text.split("["):
		var end := bit.find("]")
		if end < 0:
			if bit.strip_edges() != "":
				out.append([bit.strip_edges(), false])
			continue
		out.append([bit.substr(0, end), true])
		if bit.substr(end + 1).strip_edges() != "":
			out.append([bit.substr(end + 1).strip_edges(), false])
	return out


## The names of everything bound to an action on what the player holds (attack: a key and the mouse).
static func caps(act: String, pad: bool) -> Array:
	if act == "move":
		return ["Left stick"] if pad else [caps("up", false)[0], caps("left", false)[0], caps("down", false)[0], caps("right", false)[0]]
	var kind := "pad" if pad else "key"
	var list: Array = PlayerInput.bindings.get(act, {}).get(kind, [])
	var out := []
	for spec in list.slice(0, 2):
		out.append(PlayerInput.spec_name(spec, -1))
	return out if not out.is_empty() else [PlayerInput.short_name(act, kind)]


func _process(delta: float) -> void:
	if _speech.visible:
		_speech_t -= delta
		_speech.modulate.a = clampf(_speech_t / 0.4, 0.0, 1.0)
		_speech.visible = _speech_t > 0.0
	if _done_t >= 0.0:
		_done_t -= delta
		_card.modulate.a = clampf(_done_t / 0.3, 0.0, 1.0)
		if _done_t < 0.0:
			_card.visible = false
	elif _card.visible:
		_card.modulate.a = 1.0
		if _pad != PlayerInput.using_pad():
			_fill()   # they picked up the other device
