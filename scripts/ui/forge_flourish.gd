class_name ForgeFlourish
extends Control
## Step 253 (docs/PLAN-vfx.md V9, audit A8): the Blightwell's corruption and the Forge's reroll result, drawn over the
## menu like EvolutionSequence but short (about 1 s) and see-through, so the result text stays
## readable. The kind is also the shape (colour is never the only signal):
##   reroll: aether-blue ring with six spokes     twist: a violet jagged star
##   ascend: pale gold rays round a rising diamond (step 406)     shatter: violet splinters flying apart
##   rare, epic, legendary, mythic: a shop gamble that paid (step 731): "ascend" in the rarity's colour, more rays the rarer
##   none:   a faint grey ring that collapses inward (the aether settles)
## It never blocks input and frees itself.

const DURATION := 1.0
const LOOKS := {"reroll": Color(0.45, 0.75, 1.0), "twist": Color(0.7, 0.5, 1.0), "none": Color(0.6, 0.64, 0.7),
	"reforge": Color(0.45, 0.75, 1.0), "ascend": Color(1.0, 0.94, 0.78), "shatter": Color(0.62, 0.5, 0.78),
	"rare": Color(0.35, 0.6, 1.0), "epic": Color(0.7, 0.35, 1.0), "legendary": Color(1.0, 0.6, 0.15), "mythic": Color(1.0, 0.2, 0.2)}
## Rays by rarity: six for a Rare, six more a step.
const WINS := {"rare": 6, "epic": 12, "legendary": 18, "mythic": 24}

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
	var col: Color = UiStyle.rarity_color(WINS[kind] / 6) if WINS.has(kind) else LOOKS[kind]   # the player's palette
	var a := alpha_at(t)
	var rad := get_viewport_rect().size.y * 0.3
	match kind:
		"ascend", "rare", "epic", "legendary", "mythic":
			var rays: int = WINS.get(kind, 12)
			for i in rays:
				var ray := Vector2.from_angle(TAU * i / rays)
				draw_line(c + ray * rad * g * 0.6, c + ray * rad * g * (1.2 if i % 3 == 0 else 0.9), Color(col, a), 4.0, true)
			var d := rad * 0.42 * g
			draw_polyline(PackedVector2Array([c + Vector2(0, -d * 1.5), c + Vector2(d, 0), c + Vector2(0, d * 1.5), c + Vector2(-d, 0), c + Vector2(0, -d * 1.5)]), Color(col.lightened(0.3), a), 4.0, true)
		"shatter":
			for i in 9:
				var ang := TAU * i / 9.0 + 0.3 * (i % 3)
				var at := c + Vector2.from_angle(ang) * rad * g * (0.7 + 0.15 * (i % 3))
				var turn := Vector2.from_angle(ang + t * 3.0)
				var side := turn.orthogonal() * 9.0
				draw_colored_polygon(PackedVector2Array([at + turn * 38.0, at + side, at - turn * 20.0 - side]), Color(col, a))
		"reroll", "reforge":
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
