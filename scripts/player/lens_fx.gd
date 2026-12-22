class_name LensFx
extends Node
## The Sunlens' beam in the world (step 386; GDD 03 "Tools"): real light from the hand along SunLens' own path, bounces and all,
## with a small lamp where it lands and a hum while it is out. It used to be a line on the screen, which vanished whenever any
## part of the path left the camera's view. The path starts at the chest in the rules; here only the first point moves to where
## the model is drawn, so the beam never trails the smoothed body.

const HUM_EVERY := 0.8
const EASE := 9.0

var player: PlayerController
var _beam: LightBeam
var _lamp: OmniLight3D
var _k := 0.0
var _t := 0.0
var _hum := 0.0
var _path := PackedVector3Array()


func _ready() -> void:
	_beam = LightBeam.make(LightBeam.SUN, 0.05, 0.2)
	add_child(_beam)
	_lamp = OmniLight3D.new()
	_lamp.light_color = LightBeam.SUN
	_lamp.omni_range = 4.0
	_lamp.light_energy = 0.0
	_lamp.shadow_enabled = false
	_lamp.top_level = true
	_lamp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp)


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var on := player.is_lens_on() and not player.is_dead()
	_t += delta
	_k = move_toward(_k, 1.0 if on else 0.0, delta * EASE)
	if on:
		var b := player.lens_beam()
		_path = b.points
		_hum -= delta
		if _hum <= 0.0:
			_hum = HUM_EVERY
			var done := SunLens.progress_of(b.hits)
			Sfx.play("lens_hum", player.global_position + Vector3(0, 0.9, 0), -13.0, 1.0 + 0.25 * maxf(done, 0.0), true)
	else:
		_hum = 0.0
	if _k <= 0.0 or _path.size() < 2:
		_beam.clear()
		_lamp.light_energy = 0.0
		return
	var pts := _path.duplicate()
	if on:
		var at := player.visual_position()
		pts[0] = Vector3(at.x, pts[0].y, at.z) + (pts[1] - pts[0]).normalized() * 0.45
	_beam.strength = _k
	_beam.set_path(pts, 0.5 + 0.5 * sin(_t * 9.0))
	_lamp.global_position = pts[pts.size() - 1] + Vector3(0, 0.3, 0)
	_lamp.light_energy = 1.6 * _k
