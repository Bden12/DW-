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


func frame_room(center: Vector3, room_size: Vector2) -> void:
	_framing = true
	frame_center = center
	frame_distance = maxf(distance, maxf(room_size.x, room_size.y) * 1.05)


func clear_frame() -> void:
	_framing = false


func _ready() -> void:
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
	rotation.y = lerp_angle(rotation.y, yaw, clampf(10.0 * delta, 0.0, 1.0))
	var want_dist := frame_distance if _framing else distance
	_current_distance = lerpf(_current_distance, want_dist, clampf(3.0 * delta, 0.0, 1.0))
	_place_camera()
	if is_instance_valid(target):
		var focus := target.global_position
		if _framing:
			focus = focus.lerp(frame_center, 0.5)
		global_position = global_position.lerp(focus, clampf(follow_speed * delta, 0.0, 1.0))


## Converts a 2D stick/WASD vector into a world direction relative to the camera's yaw.
func to_world(input: Vector2) -> Vector3:
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, rotation.y)
