class_name GearMarks
extends Control
## The two marks of a piece of gear (step 686), each readable without colour: rarity is that many
## diamonds, grade is that many of seven slanted notches filled.

enum Kind { PIPS, NOTCHES }

var mark := Kind.PIPS
var count := 1
var color := Color.WHITE


static func make(p_kind: Kind, p_count: int, p_color: Color) -> GearMarks:
	var m := GearMarks.new()
	m.mark = p_kind
	m.count = p_count
	m.color = p_color
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.custom_minimum_size = Vector2(count_width(p_kind, p_count), 14)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return m


static func count_width(p_kind: Kind, p_count: int) -> float:
	return p_count * 14.0 if p_kind == Kind.PIPS else 7 * 8.0 + 4.0


func _draw() -> void:
	var h := size.y
	if mark == Kind.PIPS:
		for i in count:
			var c := Vector2(6 + i * 14.0, h * 0.5)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)]), color)
		return
	for i in 7:
		var x := i * 8.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 4, 1), Vector2(x + 9, 1), Vector2(x + 5, h - 1), Vector2(x, h - 1)]),
			color if i < count else Color(1, 1, 1, 0.16))
