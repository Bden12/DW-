class_name ForgeFlourish
extends Control
## Step 253 (docs/PLAN-vfx.md V9, audit A8): the Blightwell's corruption and the Forge's reroll result, drawn over the
## menu like EvolutionSequence but short (about 1 s) and see-through, so the result text stays
## readable. The kind is also the shape (colour is never the only signal):
##   reroll: aether-blue ring with six spokes     twist: a violet jagged star
##   none:   a faint grey ring that collapses inward (the aether settles)
## It never blocks input and frees itself.

const DURATION := 1.0
const LOOKS := {"reroll": Color(0.45, 0.75, 1.0), "twist": Color(0.7, 0.5, 1.0), "none": Color(0.6, 0.64, 0.7)}

var kind := "reroll"
var t := 0.0


func _init(p_kind: String = "reroll") -> void:
	kind = p_kind if LOOKS.has(p_kind) else "none"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


## 0..1 progress of the burst, pure so it can be tested: fast out, then slow.
static func grow_at(time: float) -> float:
	return 1.0 - pow(1.0 - clampf(time / DURATION, 0.0, 1.0), 3.0)


static func alpha_at(time: float) -> float:
	var k := clampf(time / DURATION, 0.0, 1.0)
	return clampf(k / 0.1, 0.0, 1.0) * clampf((1.0 - k) / 0.55, 0.0, 1.0)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	if t >= DURATION:
		queue_free()


func _draw() -> void:
	var c := get_viewport_rect().size * 0.5
	var g := grow_at(t)
	var col: Color = LOOKS[kind]
	var a := alpha_at(t)
	var rad := get_viewport_rect().size.y * 0.3
	match kind:
		"reroll":
			draw_arc(c, lerpf(20.0, rad, g), 0.0, TAU, 72, Color(col, a), 5.0 * (1.0 - g) + 2.0, true)
			for i in 6:
				var ang := TAU * i / 6.0 + t * 0.8
				draw_line(c + Vector2.from_angle(ang) * rad * g * 0.55, c + Vector2.from_angle(ang) * rad * g * 0.95, Color(col.lightened(0.4), a), 3.0, true)
		"twist":
			var pts := PackedVector2Array()
			for i in 17:
				var ang := TAU * i / 16.0 + t * 1.2
				pts.append(c + Vector2.from_angle(ang) * rad * g * (1.0 if i % 2 == 0 else 0.45))
			draw_polyline(pts, Color(col, a), 3.5, true)
			draw_arc(c, rad * g * 0.5, 0.0, TAU, 48, Color(col.lightened(0.4), a * 0.6), 2.0, true)
		_:
			draw_arc(c, lerpf(rad, 30.0, g), 0.0, TAU, 72, Color(col, a * 0.6), 2.0, true)
