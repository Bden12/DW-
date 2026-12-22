class_name IntroSequence
extends CanvasLayer
## The way in from the title screen (GDD 15): the black the title faded to lifts, the camera
## sweeps down from high over the camp to the play view while a title card names the place, then
## control passes to the player. Any key or button skips it. Only played when the game was
## started from the title (`pending`); bots and tools that load the arena directly never see it.

static var pending := false

const DURATION := 4.2
const START_DIST := 46.0
const START_PITCH := 38.0
const START_YAW := 0.9

var _rig: CameraRig
var _player: PlayerController
var _hud: Hud
var _fade: ColorRect
var _title: Label
var _sub: Label
var _t := 0.0
var _end_dist := 14.0
var _end_pitch := 55.0
var _done := false


static func start(arena: Node, rig: CameraRig, player: PlayerController, hud: Hud, place: String, sub: String) -> void:
	pending = false
	var s := IntroSequence.new()
	s._rig = rig
	s._player = player
	s._hud = hud
	s.layer = 100
	arena.add_child(s)
	s._begin(place, sub)


func _begin(place: String, sub: String) -> void:
	_end_dist = _rig.distance
	_end_pitch = _rig.pitch_degrees
	_player.set_physics_process(false)
	_hud.visible = false
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_title = _card(place, 56, Color(0.85, 0.95, 1.0), -30)
	_sub = _card(sub, 20, Color(0.6, 0.78, 0.95), 40)
	_rig.set_process(false)
	_apply(0.0)


func _card(text: String, size: int, col: Color, y: float) -> Label:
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


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_apply(_t)
	if _t >= DURATION:
		_finish()


## Eases the sweep: distance, pitch and yaw glide from the high establishing view to the play view.
func _apply(t: float) -> void:
	var k := clampf(t / DURATION, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)
	_fade.color.a = 1.0 - smoothstep(0.0, 0.18, k) if k < 0.5 else 0.0
	var card := smoothstep(0.1, 0.3, k) * (1.0 - smoothstep(0.7, 0.92, k))
	_title.modulate.a = card
	_sub.modulate.a = card * smoothstep(0.2, 0.4, k)
	if not is_instance_valid(_rig):
		return
	var dist := lerpf(START_DIST, _end_dist, e)
	var pitch := lerpf(START_PITCH, _end_pitch, e)
	_rig.rotation.y = lerpf(START_YAW, _rig.yaw, e)
	_rig.global_position = _player.global_position
	_rig.camera.position = Vector3(0, sin(deg_to_rad(pitch)) * dist, cos(deg_to_rad(pitch)) * dist)
	_rig.camera.rotation = Vector3(-deg_to_rad(pitch), 0, 0)


func _input(event: InputEvent) -> void:
	if _done:
		return
	if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.pressed \
			and not event.is_echo():
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	if is_instance_valid(_rig):
		_rig.rotation.y = _rig.yaw
		_rig.set_process(true)
		_rig._current_distance = _end_dist
	if is_instance_valid(_player):
		_player.set_physics_process(true)
	if is_instance_valid(_hud):
		_hud.visible = true
	queue_free()
