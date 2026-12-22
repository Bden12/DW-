class_name EvolutionSequence
extends Control
## The evolution moment inside the menu (GDD 21 V1, GDD 16 look): full-screen, drawn in code so
## it needs no assets. `t` runs 0..DURATION; the old name holds, a gold light swells, rings open
## out, a white flash covers the swap, then the new name rises and settles. Emits `finished`.

signal finished

const DURATION := 2.2
const SWAP := 0.95        # the flash peaks here and the name changes

var from_name: String
var to_name: String
var t := 0.0
var _done := false


func _init(p_from: String = "", p_to: String = "") -> void:
	from_name = p_from
	to_name = p_to
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


## Pure timing, so the beats can be tested: the flash is 0 at the ends and 1 at the swap.
static func flash_at(time: float) -> float:
	return clampf(1.0 - absf(time - SWAP) / 0.3, 0.0, 1.0)


## Which name shows: the old one until the swap, then the new one.
static func name_at(time: float, p_from_name: String, p_to_name: String) -> String:
	return p_from_name if time < SWAP else p_to_name


func _process(delta: float) -> void:
	t += delta
	modulate.a = clampf((DURATION - t) / 0.35, 0.0, 1.0)   # fade out so the world shows through
	queue_redraw()
	if t >= DURATION and not _done:
		_done = true
		finished.emit()


func _draw() -> void:
	var size_v := get_viewport_rect().size
	var c := size_v * 0.5
	var gold := UiStyle.GOLD
	# Backdrop: darkens, then a gold light swells behind the name.
	draw_rect(Rect2(Vector2.ZERO, size_v), Color(0.02, 0.03, 0.05, clampf(t / 0.3, 0.0, 0.88)))
	var swell := clampf(t / SWAP, 0.0, 1.0)
	for i in 6:
		var r := lerpf(40.0, 300.0, swell) * (1.0 - i * 0.14)
		draw_circle(c, r, Color(gold, 0.05 + 0.02 * i) * Color(1, 1, 1, swell))
	# Rings opening out from the middle, a second after the swap.
	for k in 2:
		var rt := (t - SWAP - 0.25 * k) / 0.9
		if rt > 0.0 and rt < 1.0:
			draw_arc(c, lerpf(30.0, size_v.x * 0.45, rt), 0.0, TAU, 72, Color(gold, 1.0 - rt), 4.0 - 2.0 * rt, true)
	# The name: old one holds and trembles with the swell, the new one rises and settles.
	var font := UiStyle.heading_font()
	var txt := name_at(t, from_name, to_name).to_upper()
	var rise := 0.0
	var zoom := 1.0 + 0.1 * swell
	if t >= SWAP:
		var k := clampf((t - SWAP) / 0.5, 0.0, 1.0)
		rise = (1.0 - k) * 24.0
		zoom = lerpf(1.35, 1.0, k)
	var fs := int(54.0 * zoom * UiStyle.text_scale())
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var col := Color(1, 1, 1, 1) if t >= SWAP else Color(UiStyle.TEXT)
	draw_string(font, Vector2(c.x - w * 0.5, c.y + 16.0 + rise), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	if t >= SWAP + 0.3:
		var sub := "EVOLVED"
		var sfs := UiStyle.px(22)
		var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x
		draw_string(font, Vector2(c.x - sw * 0.5, c.y + 62.0 + UiStyle.grown(30.0)), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs,
			Color(gold, clampf((t - SWAP - 0.3) / 0.3, 0.0, 1.0)))
	# The flash that hides the swap.
	var f := flash_at(t)
	if f > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size_v), Color(1.0, 0.95, 0.8, f * 0.85))
