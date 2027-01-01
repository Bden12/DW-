class_name GearSlot
extends VBoxContainer
## One worn slot beside your creature on the Bag pages (step 688): a ring in the piece's rarity colour
## round its picture, its diamonds and the slot's name. It shows, it is never picked.

const RING := 70.0

var _ring: Panel
var _art: GearArt
var _icon: UiIcon
var _marks: HBoxContainer


static func make(slot_name: String) -> GearSlot:
	var s := GearSlot.new()
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_theme_constant_override("separation", 1)
	s._ring = Panel.new()
	s._ring.custom_minimum_size = Vector2(RING, RING)
	s._ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s._ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(s._ring)
	s._marks = HBoxContainer.new()
	s._marks.alignment = BoxContainer.ALIGNMENT_CENTER
	s._marks.custom_minimum_size.y = 12
	s.add_child(s._marks)
	var l := UiStyle.label(s, slot_name, 11, UiStyle.DIM, GearCard.display_font(true, 1), 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return s


## A piece of gear, or (null) an icon of `kind` in `color`: an empty slot, a relic.
func show_slot(g: GearItem, kind: String, color: Color) -> void:
	var col := UiStyle.rarity_color(g.rarity) if g else color
	var st := UiStyle.panel(Color(0.04, 0.07, 0.12, 0.9), Color(col, 0.85), Color(0, 0, 0, 0), int(RING * 0.5), 0)
	st.set_border_width_all(2)
	_ring.add_theme_stylebox_override("panel", st)
	if g and _art == null:
		_art = GearArt.new()
		_art.small = true
		_art.set_anchors_preset(Control.PRESET_FULL_RECT)
		_art.offset_left = 8
		_art.offset_top = 8
		_art.offset_right = -8
		_art.offset_bottom = -8
		_ring.add_child(_art)
	if _art:
		_art.visible = g != null
	if g:
		_art.show_gear(g)
	if _icon:
		_ring.remove_child(_icon)
		_icon.queue_free()
		_icon = null
	if g == null:
		_icon = UiIcon.make(kind, col, 40, 0, false)
		_icon.position = Vector2((RING - 40.0) * 0.5, (RING - 40.0) * 0.5)
		_icon.size = Vector2(40, 40)
		_ring.add_child(_icon)
	for c in _marks.get_children():
		_marks.remove_child(c)
		c.queue_free()
	if g:
		_marks.add_child(GearMarks.make(GearMarks.Kind.PIPS, g.rarity + 1, col))
