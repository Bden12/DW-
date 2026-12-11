class_name CameraRig
extends Node3D
## High three-quarter follow camera (GDD 09): ~55° pitch, ~14 m back, fixed yaw with 45° snaps.

@export var pitch_degrees: float = 55.0
@export var distance: float = 14.0
@export var follow_speed: float = 6.0
@export var player_id: int = 0

var target: Node3D
var yaw: float = 0.0
var camera: Camera3D
## Room framing (GDD 09): while set, the camera pulls back and leans toward the room's center
## so the whole ambush room fits on screen.
var frame_center: Vector3
var frame_distance: float = 0.0
var _framing: bool = false
var _current_distance: float = 14.0
## Camera shake (docs/art/README.md §7): hits add "trauma" (0..1); the shake is trauma squared,
## so small knocks barely move it and big ones really do, and it drains away over ~0.6 s. It runs
## on real time, so it keeps going through hitstop.
var trauma: float = 0.0
const SHAKE_OFFSET := 0.35     # metres at full trauma
const SHAKE_ROLL := 0.035      # radians at full trauma
const STICK_TURN := 2.4        # radians per second with the right stick fully over
const TRAUMA_DECAY := 1.7      # per second
## The player's Screen shake option (GameSettings): 1 full, 0.5 reduced, 0 off.
static var shake_scale: float = 1.0
## The player's Camera distance option (GameSettings): 11, 14 or 17 m. Room and boss framing
## (`frame_room`) pull back from this, never closer than it.
static var base_distance: float = 14.0


func frame_room(center: Vector3, room_size: Vector2) -> void:
	_framing = true
	frame_center = center
	frame_distance = maxf(distance, maxf(room_size.x, room_size.y) * 1.05)


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func clear_frame() -> void:
	_framing = false


func _ready() -> void:
	add_to_group("camera_rig")
	GameSettings.ensure_loaded()
	GameSettings.apply_key("camera")
	distance = base_distance
	camera = Camera3D.new()
	camera.fov = 45.0
	_current_distance = distance
	add_child(camera)
	_place_camera()
	if target:
		global_position = target.global_position


func _place_camera() -> void:
	var p := deg_to_rad(pitch_degrees)
	camera.position = Vector3(0, sin(p) * _current_distance, cos(p) * _current_distance)
	camera.rotation = Vector3(-p, 0, 0)


func _process(delta: float) -> void:
	if PlayerInput.pressed(player_id, "cam_left"):
		yaw += PI / 4.0
	if PlayerInput.pressed(player_id, "cam_right"):
		yaw -= PI / 4.0
	yaw -= PlayerInput.look_axis(player_id) * STICK_TURN * delta / maxf(Engine.time_scale, 0.01)
	rotation.y = lerp_angle(rotation.y, yaw, clampf(10.0 * delta, 0.0, 1.0))
	var want_dist := frame_distance if _framing else distance
	_current_distance = lerpf(_current_distance, want_dist, clampf(3.0 * delta, 0.0, 1.0))
	_place_camera()
	_apply_shake(delta / maxf(Engine.time_scale, 0.01))
	if is_instance_valid(target):
		var focus := target.global_position
		if _framing:
			focus = focus.lerp(frame_center, 0.5)
		global_position = global_position.lerp(focus, clampf(follow_speed * delta, 0.0, 1.0))


## Converts a 2D stick/WASD vector into a world direction relative to the camera's yaw.
func to_world(input: Vector2) -> Vector3:
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, rotation.y)


func _apply_shake(real_delta: float) -> void:
	trauma = maxf(trauma - TRAUMA_DECAY * real_delta, 0.0)
	if trauma <= 0.0:
		return
	var k := trauma * trauma * shake_scale
	var t := Time.get_ticks_msec() / 1000.0
	# Smooth pseudo-noise: a few unrelated sines per axis.
	var nx := sin(t * 47.0) * 0.6 + sin(t * 83.0 + 1.3) * 0.4
	var ny := sin(t * 53.0 + 2.1) * 0.6 + sin(t * 91.0 + 0.4) * 0.4
	var nr := sin(t * 41.0 + 0.7) * 0.6 + sin(t * 77.0 + 2.9) * 0.4
	camera.position += camera.basis * Vector3(nx, ny, 0) * SHAKE_OFFSET * k
	camera.rotation.z = nr * SHAKE_ROLL * k
