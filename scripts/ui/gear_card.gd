class_name GearCard
extends VBoxContainer
## The showcase item card (GDD 16 "The gear card", step 686; the owner's pick A of docs/art/ui-overhaul):
## the piece's picture under its rarity's light, rarity and grade marks in the corners, its name, one big
## number, then its blocks (two columns when the card is wide), the comparison and the masteries.
## MenuScreen shows it for any entry that carries "gear". It says everything the plain card said.

const FONT_BOLD := preload("res://assets/ui/fonts/Rajdhani-Bold.ttf")
const FONT_SEMI := preload("res://assets/ui/fonts/Rajdhani-SemiBold.ttf")
const GRADE_LETTERS := "αβγδεζΩ"
const WIDE_FROM := 640.0   ## two columns from this width up
const ART_HEIGHT := 180.0
## Blocks that are powers: they carry a bar in the rarity's colour and lead the right column.
const POWERS := ["Ascended", "Pure-cut", "Aetherforged", "Unique", "Perk", "Deep perk", "Grants spell", "Prime effects"]

static var _fonts := {}

var art: GearArt   ## made with the first piece, so a menu that shows none holds no stray node
var _top: Control
var _body: VBoxContainer


static func display_font(bold := true, spacing := 0) -> FontVariation:
	var key := "%s/%d" % [bold, spacing]
	if not _fonts.has(key):
		var f := FontVariation.new()
		f.base_font = FONT_BOLD if bold else FONT_SEMI
		f.fallbacks = [ThemeDB.fallback_font]   # the Greek grade letters
		f.spacing_glyph = spacing
		_fonts[key] = f
	return _fonts[key]


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)


## `e` is the menu entry (GameMenus.gear_entry), `extra` the rich text that goes above the blocks
## (a price to pay, a LOCKED reason, what the page adds), `width` the room the card has.
func show_entry(e: Dictionary, extra: String, width: float) -> void:
	var g: GearItem = e.gear
	var col := UiStyle.rarity_color(g.rarity)
	var wide := width >= WIDE_FROM
	_build_top(e, g, col)
	if _body:
		remove_child(_body)
		_body.queue_free()
	_body = VBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", 8)
	add_child(_body)

	var name_l := _text(_body, e.get("title", String(e.text).strip_edges()), 29, col, display_font())
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sub := String(e.get("subtitle", ""))
	if sub != "":
		var s := _text(_body, sub.to_upper(), 14, UiStyle.DIM, display_font(false, 2))
		s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if extra != "":   # a LOCKED reason or a price comes before the numbers
		_rich(_body, extra, 17)
	_headline(e, g)

	var sections: Array = e.get("sections", [])
	var left: Container = _column()
	var right: Container = _column()
	for sec in sections:
		if sec.get("last", false) or sec.title == "":
			continue
		_block(right if wide and sec.title in POWERS else left, sec, col)
	for sec in sections:   # the roll and the sell price close the facts
		if sec.title == "" and not sec.get("last", false) and sec != sections[0]:
			for line in sec.lines:
				var r := _text(left, str(line), 14, UiStyle.FAINT, UiStyle.font(0.1, 1))
				r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if right.get_child_count() > 0:
		var cols := HBoxContainer.new()
		cols.add_theme_constant_override("separation", 26)
		cols.add_child(left)
		cols.add_child(right)
		_body.add_child(cols)
	else:
		right.free()
		_body.add_child(left)
	_comparison(e)
	for sec in sections:
		if sec.get("last", false):
			_masteries(sec, wide)


func _column() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 12)
	return v


## The picture, with rarity top left and grade top right.
func _build_top(e: Dictionary, g: GearItem, col: Color) -> void:
	if _top == null:
		_top = Control.new()
		_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top.custom_minimum_size = Vector2(0, ART_HEIGHT)
		add_child(_top)
		art = GearArt.new()
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		_top.add_child(art)
	for c in _top.get_children():
		if c != art:
			_top.remove_child(c)
			c.queue_free()
	art.show_gear(g)
	var rare := VBoxContainer.new()
	rare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(rare)
	if e.get("unrolled", false):   # step 731: a gamble on the shelf has no rarity yet
		_text(rare, "RARITY ?", 16, UiStyle.GOLD, display_font(true, 3))
	else:
		rare.add_child(GearMarks.make(GearMarks.Kind.PIPS, g.rarity + 1, col))
		_text(rare, UiStyle.RARITY_NAMES[g.rarity].to_upper(), 16, col, display_font(true, 3))
	if e.get("equipped", false):
		_text(rare, "EQUIPPED", 14, UiStyle.AQUA, display_font(true, 2))
	var grade_i := int(g.weapon.grade if g.is_weapon() else g.armor.grade)
	var grade := VBoxContainer.new()
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grade.alignment = BoxContainer.ALIGNMENT_BEGIN
	_top.add_child(grade)
	grade.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grade.offset_right = -14.0   # clear of the card's scroll bar
	grade.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var letter := _text(grade, GRADE_LETTERS[grade_i], 34, UiStyle.TEXT, display_font())
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var notches := GearMarks.make(GearMarks.Kind.NOTCHES, grade_i + 1, col)
	notches.size_flags_horizontal = Control.SIZE_SHRINK_END
	grade.add_child(notches)
	var gname := _text(grade, Enums.GRADE_NAMES[grade_i].to_upper(), 14, UiStyle.TEXT, display_font(true, 3))
	gname.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


## The one number that matters (GearItem.headline: ATK, or what an armor family is for), its change, and the rest of the first block.
func _headline(e: Dictionary, g: GearItem) -> void:
	var head := g.headline()
	var stat: String = head.key
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(row)
	var number := VBoxContainer.new()
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.add_theme_constant_override("separation", -8)
	row.add_child(number)
	_text(number, head.text, 58, UiStyle.TEXT, display_font())
	_text(number, stat, 16, UiStyle.AQUA, display_font(true, 3))
	var d: float = e.get("compare", {}).get(stat, 0.0)
	if roundi(d) != 0:
		_text(number, "%s %+d%s" % ["▲" if d > 0 else "▼", roundi(d), "%" if GearItem.SHARES.has(stat) else ""], 24, UiStyle.gain() if d > 0 else UiStyle.loss(), display_font())
	var sections: Array = e.get("sections", [])
	if sections.is_empty():
		return
	var lines: Array[String] = []
	for line in sections[0].lines:
		lines.append(String(line).trim_prefix("ATK %d · " % roundi(g.shown_atk())))
	var feel := _text(row, "\n".join(lines), 15, UiStyle.DIM, UiStyle.font(0.1, 1))
	feel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_body.add_child(UiStyle.fade_line(200.0, Color(UiStyle.AQUA, 0.35)))


func _block(into: Container, sec: Dictionary, col: Color) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	var power: bool = sec.title in POWERS
	if power:
		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(col, 0.09)
		st.border_color = col
		st.border_width_left = 3
		st.content_margin_left = 10
		st.content_margin_right = 8
		st.content_margin_top = 6
		st.content_margin_bottom = 6
		frame.add_theme_stylebox_override("panel", st)
		frame.add_child(box)
		into.add_child(frame)
	else:
		into.add_child(box)
	_heading(box, sec.title)
	for line in sec.lines:
		var l := _text(box, str(line), 16, UiStyle.TEXT, UiStyle.font(0.1, 1))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _heading(into: Container, title: String) -> void:
	var h := _text(into, title.to_upper(), 15, UiStyle.AQUA, display_font(true, 3))
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## What changes against what you wear, one line each: green ▲ better, coral ▼ worse.
func _comparison(e: Dictionary) -> void:
	var lines: Array = e.get("compare_lines", [])
	var cmp: Dictionary = e.get("compare", {})
	if lines.is_empty() and cmp.is_empty():
		return
	var box := _column()
	box.add_theme_constant_override("separation", 3)
	_body.add_child(box)
	_heading(box, e.get("compare_label", "Compared with what you wear"))
	if not lines.is_empty():
		for r in lines:
			var l := _text(box, r.text, 16, UiStyle.gain() if r.good else UiStyle.loss(), UiStyle.font(0.2, 1))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var parts: Array[String] = []
	for st in MenuScreen.STATS:
		if cmp.has(st) and roundi(cmp[st]) != 0:
			parts.append("%s %s" % [st, UiStyle.delta_bb(cmp[st])])
	_rich(box, "  ".join(parts) if not parts.is_empty() else "[color=#%s]no change to your stats[/color]" % UiStyle.hex(UiStyle.FAINT), 16)


## A mastery says its state in words and by a filled or hollow diamond, and dims until it is active.
func _masteries(sec: Dictionary, wide: bool) -> void:
	if sec.lines.is_empty() or not sec.lines[0] is Dictionary:   # plain closing words (the worn weapon's tech)
		_block(_body, sec, UiStyle.AQUA)
		return
	_heading(_body, sec.title)
	var grid := GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 8)
	_body.add_child(grid)
	for m in sec.lines:
		var box := _column()
		box.add_theme_constant_override("separation", 0)
		grid.add_child(box)
		var head := _text(box, "%s %s  ·  %s" % ["◆" if m.on else "◇", m.name, m.state], 16, UiStyle.TEXT if m.on else UiStyle.DIM, display_font())
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var text := _text(box, m.text, 15, UiStyle.TEXT if m.on else UiStyle.FAINT, UiStyle.font(0.1, 1))
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _text(into: Node, text: String, size: int, color: Color, font: Font) -> Label:
	return UiStyle.label(into, text, size, color, font)


func _rich(into: Node, bb: String, size: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.rich_size(r, size)
	r.add_theme_font_override("normal_font", UiStyle.font(0.1, 1))
	r.add_theme_color_override("default_color", Color(0.88, 0.91, 0.95))
	r.text = bb
	into.add_child(r)
	return r
