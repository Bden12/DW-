class_name ScreenTransition
extends CanvasLayer
## The cover for moves between areas (portal to a field, home to camp): an aether-blue iris
## closes on the player, the area is built while it is shut, and it opens again no sooner than
## MIN_COVER seconds after it closed, so a fast build never reads as a glitch (art README, GDD 15).
## Real play only: headless runs (tests, bots) and render tools skip it and act at once.

const CLOSE := 0.45
const OPEN := 0.55
const MIN_COVER := 1.2
const TIPS := [
	"Blue light is safe. Red means danger.",
	"Guard just before a blow lands to turn it aside.",
	"Check the bag (I) after a hard fight: a better weapon may have dropped.",
	"Secret walls show a faint seam. Strike them.",
	"A boss's own attack opens it up. Wait for it.",
]
const IRIS := """
shader_type canvas_item;
uniform float radius = 1.2;          // 0 = closed, 1.2 = open (in screen-height units)
uniform vec2 centre = vec2(0.5, 0.5);
uniform vec4 edge : source_color = vec4(0.35, 0.7, 1.0, 1.0);
uniform vec4 base : source_color = vec4(0.015, 0.03, 0.06, 1.0);
uniform float aspect = 1.78;
void fragment() {
	vec2 d = (UV - centre) * vec2(aspect, 1.0);
	float r = length(d);
	float a = smoothstep(radius, radius + 0.03, r);
	float rim = smoothstep(radius - 0.05, radius, r) * (1.0 - a);
	float open = smoothstep(0.0, 0.05, radius);   // shut: plain dark, no glow left on the caption
	rim *= open;
	COLOR = vec4(mix(base.rgb, edge.rgb, rim * 0.8), max(max(a, rim * 0.9), 1.0 - open));
}
"""

static var _busy := false
## Step 545: you have no control until this is false again (a Challenge Run's clock leaves the time out).
static var covering := false

var _rect: ColorRect
var _mat: ShaderMaterial
var _place: Label
var _tip: Label


## Covers, runs `action` while shut, then uncovers. `place` and `sub` caption the wait. Headless
## runs call `action` straight away.
static func run(arena: Node, player: Node3D, place: String, action: Callable) -> void:
	if DisplayServer.get_name() == "headless" or _busy or not is_instance_valid(arena):
		action.call()
		return
	_busy = true
	var t := ScreenTransition.new()
	t.layer = 90
	arena.add_child(t)
	t._go(player, place, action)


func _go(player: Node3D, place: String, action: Callable) -> void:
	covering = true
	_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = IRIS
	_mat.shader = sh
	_mat.set_shader_parameter("radius", 1.2)
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP   # nothing gets through while it is shut
	add_child(_rect)
	_place = _caption(place.to_upper(), 44, Color(0.85, 0.95, 1.0), -24)
	_tip = _caption(TIPS[randi() % TIPS.size()], 18, Color(0.6, 0.78, 0.95), 36)
	var vp := get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("aspect", vp.x / maxf(vp.y, 1.0))
	if is_instance_valid(player):
		player.set_physics_process(false)
		var cam := get_viewport().get_camera_3d()
		if cam and not cam.is_position_behind(player.global_position):
			var p := cam.unproject_position(player.global_position)
			_mat.set_shader_parameter("centre", Vector2(p.x / vp.x, p.y / vp.y))
	var shut := create_tween()
	shut.tween_method(func(v: float): _mat.set_shader_parameter("radius", v), 1.2, 0.0, CLOSE) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await shut.finished
	var started := Time.get_ticks_msec()
	create_tween().tween_property(_place, "modulate:a", 1.0, 0.25)
	create_tween().tween_property(_tip, "modulate:a", 1.0, 0.4)
	await get_tree().process_frame   # let the iris paint shut before the build stalls a frame
	action.call()
	await get_tree().process_frame
	var held := (Time.get_ticks_msec() - started) / 1000.0
	if held < MIN_COVER:
		await get_tree().create_timer(MIN_COVER - held).timeout
	covering = false
	if is_instance_valid(player):
		player.set_physics_process(true)
		var cam2 := get_viewport().get_camera_3d()
		if cam2 and not cam2.is_position_behind(player.global_position):
			var p2 := cam2.unproject_position(player.global_position)
			_mat.set_shader_parameter("centre", Vector2(p2.x / vp.x, p2.y / vp.y))
	var fade := create_tween()
	fade.tween_property(_place, "modulate:a", 0.0, 0.2)
	fade.parallel().tween_property(_tip, "modulate:a", 0.0, 0.2)
	fade.tween_method(func(v: float): _mat.set_shader_parameter("radius", v), 0.0, 1.2, OPEN) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await fade.finished
	_busy = false
	queue_free()


func _caption(text: String, size: int, col: Color, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UiStyle.px(size))
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 8)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.position.y += y
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	add_child(l)
	return l
