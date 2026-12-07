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


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 45.0
	add_child(camera)
	_place_camera()
	if target:
		global_position = target.global_position


func _place_camera() -> void:
	var p := deg_to_rad(pitch_degrees)
	camera.position = Vector3(0, sin(p) * distance, cos(p) * distance)
	camera.rotation = Vector3(-p, 0, 0)


func _process(delta: float) -> void:
	if PlayerInput.pressed(player_id, "cam_left"):
		yaw += PI / 4.0
	if PlayerInput.pressed(player_id, "cam_right"):
		yaw -= PI / 4.0
	rotation.y = lerp_angle(rotation.y, yaw, clampf(10.0 * delta, 0.0, 1.0))
	if is_instance_valid(target):
		global_position = global_position.lerp(target.global_position, clampf(follow_speed * delta, 0.0, 1.0))


## Converts a 2D stick/WASD vector into a world direction relative to the camera's yaw.
func to_world(input: Vector2) -> Vector3:
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, rotation.y)
