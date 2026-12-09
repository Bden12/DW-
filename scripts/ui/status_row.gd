class_name StatusRow
extends Control
## The status icons under the vitals (GDD 17 §A): one square per status on the player, its
## rim red for a debuff (danger) or blue for a buff, a dark sweep for the time gone, and a pip
## per stack underneath.

const ICON := 40.0
const GAP := 8.0
const DEBUFF_RIM := Color(0.95, 0.15, 0.1)
const BUFF_RIM := Color(0.35, 0.6, 1.0)

var statuses: StatusEffects


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if statuses == null:
		return
	var x := 0.0
	for k in statuses.kinds():
		var r := Rect2(x, 0, ICON, ICON)
		var rim := BUFF_RIM if StatusEffects.is_buff(k) else DEBUFF_RIM
		draw_rect(r, Color(0.06, 0.06, 0.08, 0.85))
		draw_texture_rect(StatusIcons.texture(k), r.grow(-4.0), false)
		# Time gone: a dark wedge sweeping clockwise from the top.
		var gone := 1.0 - statuses.fraction_left(k)
		if gone > 0.01:
			var c := r.get_center()
			var pts := PackedVector2Array([c])
			var steps := maxi(2, int(gone * 24.0))
			for i in steps + 1:
				var a := -PI / 2.0 + TAU * gone * i / steps
				pts.append(c + Vector2(cos(a), sin(a)) * ICON * 0.72)
			var clipped := _clip(pts, r)
			if clipped.size() >= 3:
				draw_colored_polygon(clipped, Color(0, 0, 0, 0.5))
		draw_rect(r, rim, false, 3.0)
		var n := statuses.stacks(k)
		var cap: int = StatusEffects.cfg(k).get("stacks", 1)
		if cap > 1:
			for i in cap:
				var p := Vector2(x + ICON * 0.5 + (i - (cap - 1) * 0.5) * 10.0, ICON + 7.0)
				draw_circle(p, 3.5, rim if i < n else Color(0.25, 0.25, 0.28))
		x += ICON + GAP
	custom_minimum_size = Vector2(maxf(x - GAP, 0.0), ICON + 12.0)


## Clips the sweep's fan to the icon's square (Sutherland-Hodgman against the four edges).
static func _clip(poly: PackedVector2Array, r: Rect2) -> PackedVector2Array:
	var out := poly
	var edges := [[Vector2(r.position.x, 0), Vector2(1, 0)], [Vector2(r.end.x, 0), Vector2(-1, 0)],
		[Vector2(0, r.position.y), Vector2(0, 1)], [Vector2(0, r.end.y), Vector2(0, -1)]]
	for e in edges:
		var p0: Vector2 = e[0]
		var nrm: Vector2 = e[1]
		var inp := out
		out = PackedVector2Array()
		if inp.is_empty():
			break
		for i in inp.size():
			var a := inp[i]
			var b := inp[(i + 1) % inp.size()]
			var da := (a - p0).dot(nrm)
			var db := (b - p0).dot(nrm)
			if da >= 0.0:
				out.append(a)
			if (da >= 0.0) != (db >= 0.0):
				out.append(a + (b - a) * (da / (da - db)))
	return out
