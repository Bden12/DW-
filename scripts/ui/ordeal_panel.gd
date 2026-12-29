class_name OrdealPanel
extends VBoxContainer
## An Ordeal's goal on the HUD (step 571), at the top centre where the siege's stands: the time left, the goals won (a pip each), what
## to do now and the chain, with words beside every colour. It reads whichever Ordeal is running (Ordeal.hud_state) and hides otherwise.

const WIDE := 700.0

var ordeal: Ordeal
var _title: Label
var _pips: Pips
var _line: Label
var _chain: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -WIDE * 0.5
	offset_right = WIDE * 0.5
	offset_top = 18.0
	grow_vertical = Control.GROW_DIRECTION_END
	add_theme_constant_override("separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title = _text(18, UiStyle.TEXT, 0.45, 5)
	_pips = Pips.new()
	_pips.custom_minimum_size = Vector2(0, 26)
	_pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pips)
	_line = _text(15, UiStyle.AQUA, 0.4, 2)
	_chain = _text(30, Color(1.0, 0.88, 0.55), 0.7, 3)
	visible = false


func _text(size: int, color: Color, weight: float, spacing: int) -> Label:
	var l := UiStyle.label(self, "", size, color, UiStyle.font(weight, spacing), 7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func update() -> void:
	visible = is_instance_valid(ordeal) and ordeal.running() and not ordeal.is_won()   # won: the banner says it, and the view is clear
	if not visible:
		return
	var s := ordeal.hud_state()
	_title.text = "%s%s   ·   %s" % [s.title, "  (HARD)" if ordeal.is_hard() else "", clock(s.left)]
	_title.add_theme_color_override("font_color", UiStyle.danger() if float(s.left) < 20.0 else UiStyle.TEXT)
	_pips.show_goals(int(s.goals[0]), int(s.goals[1]), s.get("pip", "bell"))
	_line.text = s.line
	_chain.text = "%s  %d / %d" % ([s.get("count", "CHAIN")] + s.chain) if int(s.chain[0]) > 0 else " "
	_chain.modulate.a = 0.45 + 0.55 * float(s.get("hold", 1.0))


static func clock(secs: float) -> String:
	var n := ceili(secs)
	return "%d:%02d" % [n / 60, n % 60]


## Goals as little bells (or the Ordeal's own shape, step 572): filled when won, an outline while they wait, the next one brighter.
class Pips:
	extends Control
	var done := -1
	var of := 0

	var kind := "bell"

	func show_goals(d: int, n: int, p_kind := "bell") -> void:
		if d != done or n != of or p_kind != kind:
			done = d
			of = n
			kind = p_kind
			queue_redraw()

	func _shape(c: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		match kind:
			"shell":   # a husk's nut
				for q in [Vector2(0, -11), Vector2(7, -4), Vector2(8, 3), Vector2(0, 11), Vector2(-8, 3), Vector2(-7, -4)]:
					out.append(c + q)
			"core":
				for i in 6:
					out.append(c + Vector2.from_angle(TAU * i / 6.0) * 10.0)
			"star":
				for i in 10:
					out.append(c + Vector2.from_angle(TAU * i / 10.0 - PI * 0.5) * (11.0 if i % 2 == 0 else 5.0))
			_:
				for q in [Vector2(-4, -9), Vector2(4, -9), Vector2(7, 3), Vector2(11, 8), Vector2(-11, 8), Vector2(-7, 3)]:
					out.append(c + q)
		return out

	func _draw() -> void:
		for i in of:
			var c := Vector2(size.x * 0.5 + (i - (of - 1) * 0.5) * 34.0, size.y * 0.5)
			var pts := _shape(c)
			if i < done:
				draw_colored_polygon(pts, Color(1.0, 0.86, 0.5))
				if kind == "bell":
					draw_circle(c + Vector2(0, 11), 2.5, Color(1.0, 0.86, 0.5))
			else:
				draw_colored_polygon(pts, Color(0.02, 0.05, 0.08, 0.55))
			pts.append(pts[0])
			draw_polyline(pts, Color(1, 1, 1, 0.95 if i == done else 0.45), 1.8, true)
