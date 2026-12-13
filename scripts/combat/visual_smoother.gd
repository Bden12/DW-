class_name VisualSmoother
extends Node
## Smooths a Combatant's drawn model between 60 Hz physics steps (step 66). Godot 4.3 interpolates
## only 2D physics, so on a 144 Hz screen the body would move in 60 Hz steps. This keeps the last
## two physics poses and draws the model between them by Engine.get_physics_interpolation_fraction().
## It switches itself off on Godot 4.4+, which interpolates 3D natively.

var body: Combatant
var _prev := Vector3.ZERO
var _cur := Vector3.ZERO
var _prev_yaw := 0.0
var _cur_yaw := 0.0
var _applied_pos := Vector3.ZERO   # the offset currently added to body_mesh
var _applied_yaw := 0.0
var _mesh_ref: MeshInstance3D
var active := MoveFeel.needs_hand_smoothing()


func _init() -> void:
	process_physics_priority = 1000   # after the body has moved this step
	name = "VisualSmoother"


func _ready() -> void:
	body = get_parent() as Combatant
	set_process(active)
	set_physics_process(active)
	snap()


## Teleports (respawn, travel, arriving in a scene): no sliding from the old spot.
func snap() -> void:
	if body == null:
		return
	_prev = body.global_position
	_cur = _prev
	_prev_yaw = body.rotation.y
	_cur_yaw = _prev_yaw
	_set_offset(Vector3.ZERO, 0.0)


func _physics_process(_delta: float) -> void:
	if body == null:
		return
	_prev = _cur
	_prev_yaw = _cur_yaw
	_cur = body.global_position
	_cur_yaw = body.rotation.y
	if _prev.distance_to(_cur) > Tuning.VISUAL_SNAP_DIST:
		_prev = _cur
		_prev_yaw = _cur_yaw


func _process(_delta: float) -> void:
	if body == null or body.body_mesh == null:
		return
	var f := Engine.get_physics_interpolation_fraction()
	var pos := _prev.lerp(_cur, f)
	var yaw := lerp_angle(_prev_yaw, _cur_yaw, f)
	# Offset of the drawn pose from the physics pose, in the body's own frame.
	var off_world := pos - _cur
	var off_local := body.global_transform.basis.inverse() * off_world
	_set_offset(off_local, wrapf(yaw - _cur_yaw, -PI, PI))


## Where the body is drawn this frame (the camera follows this).
func visual_position() -> Vector3:
	if not active or body == null:
		return body.global_position if body else Vector3.ZERO
	return _prev.lerp(_cur, Engine.get_physics_interpolation_fraction())


func _set_offset(pos: Vector3, yaw: float) -> void:
	if body == null or body.body_mesh == null:
		return
	if body.body_mesh != _mesh_ref:   # the body was rebuilt: the old offset went with the old mesh
		_mesh_ref = body.body_mesh
		_applied_pos = Vector3.ZERO
		_applied_yaw = 0.0
	body.body_mesh.position += pos - _applied_pos
	body.body_mesh.rotation.y += yaw - _applied_yaw
	_applied_pos = pos
	_applied_yaw = yaw
