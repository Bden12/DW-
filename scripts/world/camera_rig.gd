class_name CameraRig
extends Node3D
## High three-quarter follow camera (GDD 09): ~55° pitch, ~14 m back, fixed yaw with 45° snaps.

@export var pitch_degrees: float = 55.0
@export var distance: float = 14.0
@export var follow_speed: float = Tuning.CAMERA_FOLLOW
@export var player_id: int = 0

var target: Node3D
var yaw: float = 0.0
var camera: Camera3D
## Room framing (GDD 09): while set, the camera pulls back and leans toward the room's center
## so the whole ambush room fits on screen.
var frame_center: Vector3
var frame_distance: float = 0.0
var frame_pitch: float = 0.0      # degrees while framed (0: the usual pitch): lower, to see something tall (step 441)
## Something tall ahead (step 673, CitadelGate): how far the view draws back (m) and sinks (degrees) by `vista_k` 0..1. A framed room wins.
var vista := Vector2.ZERO
var vista_k := 0.0
var _pitch: float = 55.0
var _framing: bool = false
var _current_distance: float = 14.0
## Camera shake (docs/art/README.md §7): hits add "trauma" (0..1); the shake is trauma squared,
## so small knocks barely move it and big ones really do, and it drains away over ~0.6 s. It runs
## on real time, so it keeps going through hitstop.
var trauma: float = 0.0
var _dip := 0.0     # landing dip (m), eases back
var _aim_lead := Vector3.ZERO   # eased lean toward the aim (gun aim mode)
var _hook_lead := Vector3.ZERO  # eased lean toward the Starhook's target
var _ride_lead := Vector3.ZERO  # eased lean along a ride (step 623)
var _look := Vector3.ZERO   # eased look-ahead offset
const SHAKE_OFFSET := 0.35     # metres at full trauma
const SHAKE_ROLL := 0.035      # radians at full trauma
const STICK_TURN := 2.4        # radians per second with the right stick fully over
const AIM_FOLLOW := 5.0          # how quickly the camera swings behind a stick aim (per second)
const AIM_LEAD := 3.5             # metres the view leans toward a stick aim
const FOLLOW_TURN := 2.2         # how quickly auto-behind swings the view round (per second)
const FOLLOW_MIN_SPEED := 1.5    # m/s: slower than this is standing still, the view stays put
const TRAUMA_DECAY := 1.7      # per second
## The player's Screen shake option (GameSettings): 1 full, 0.5 reduced, 0 off.
static var shake_scale: float = 1.0
## The player's Camera distance option (GameSettings): 11, 14 or 17 m. Room and boss framing
## (`frame_room`) pull back from this, never closer than it.
static var base_distance: float = 14.0
## Reward push-in (GDD 21 V1): a brief dolly toward the player on a level-up or evolution.
const PUSH_METRES := 1.7
const PUSH_FLOOR := 0.85     # never closer than this share of the wanted distance
const PUSH_IN := 0.22
const PUSH_HOLD := 0.35
const PUSH_OUT := 0.7
var _push_age := -1.0


func frame_room(center: Vector3, room_size: Vector2, factor: float = Tuning.CAMERA_ROOM_FRAME, pitch := 0.0) -> void:
	_framing = true
	frame_pitch = pitch
	frame_center = center
	frame_distance = maxf(distance, maxf(room_size.x, room_size.y) * factor)


## A brief push-in. It is relative to the wanted distance (the Camera distance option, or the room
## framing's pulled-back one), so Near, Normal and Far all push by a little and never past
## PUSH_FLOOR of it; while a room or boss is framed the framing wins and nothing moves. With
## Screen shake off there is no camera motion either.
func push_in() -> void:
	if shake_scale > 0.0:
		_push_age = 0.0


## 0..1 envelope of the push: ease in, hold, ease out.
static func push_envelope(age: float) -> float:
	if age < 0.0:
		return 0.0
	if age < PUSH_IN:
		return smoothstep(0.0, 1.0, age / PUSH_IN)
	if age < PUSH_IN + PUSH_HOLD:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (age - PUSH_IN - PUSH_HOLD) / PUSH_OUT)


## The distance to aim for with a push of `envelope` (0..1) on top of `want`.
static func pushed_distance(want: float, envelope: float, framing: bool) -> float:
	if framing:
		return want
	return maxf(want - PUSH_METRES * envelope, want * PUSH_FLOOR)


## The yaw that puts the view behind `facing`, as the turn from `current` that is shortest
## (so the camera never spins the long way, and `yaw` stays continuous).
static func behind_yaw(current: float, facing: float) -> float:
	return current + angle_difference(current, facing)


## Swings the view behind the target's facing (the Recenter tap); the eased turn takes ~0.25 s.
## Skipped while a stick aim steers the camera: the aim already has it.
func recenter() -> void:
	if not is_instance_valid(target):
		return
	if target.has_method("aim_drives_camera") and target.aim_drives_camera():
		return
	yaw = behind_yaw(yaw, target.rotation.y)


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


## The Camera distance option changed while this camera is up.
func use_base_distance() -> void:
	distance = base_distance


func clear_frame() -> void:
	_framing = false


func _ready() -> void:
	add_to_group("camera_rig")
	GameSettings.ensure_loaded()
	GameSettings.apply_key("camera")
	# Moved every rendered frame in _process, so it must not be physics-interpolated (that smears it);
	# it follows the target's interpolated position instead (see _target_position).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	distance = base_distance
	_pitch = pitch_degrees
	camera = Camera3D.new()
	camera.fov = 45.0
	_current_distance = distance
	add_child(camera)
	_place_camera()
	if target:
		global_position = _target_position()


## Where the target is drawn this frame (its physics-interpolated position), so the camera and the
## model move together instead of the camera chasing the stepped physics position.
func _target_position() -> Vector3:
	if target.has_method("visual_position"):   # Combatant: where its DrawnFrame is drawn
		return target.visual_position()
	if target.is_inside_tree() and target.has_method("get_global_transform_interpolated"):   # Godot 4.4+
		return target.get_global_transform_interpolated().origin
	return target.global_position


## A short dip of the view on a hard landing; the Screen shake option scales it (off = none).
func dip(amount: float) -> void:
	_dip = maxf(_dip, amount * shake_scale)


func _place_camera() -> void:
	var p := deg_to_rad(_pitch)
	camera.position = Vector3(0, sin(p) * _current_distance - _dip, cos(p) * _current_distance)
	camera.rotation = Vector3(-p, 0, 0)


func _process(delta: float) -> void:
	var aiming: bool = is_instance_valid(target) and target.has_method("aim_drives_camera") and target.aim_drives_camera()
	if aiming:
		# Gun aim mode: the right stick turns the aim only; the camera keeps its heading.
		pass
	else:
		if PlayerInput.pressed(player_id, "cam_left"):
			yaw += PI / 4.0
		if PlayerInput.pressed(player_id, "cam_right"):
			yaw -= PI / 4.0
		var look := PlayerInput.look_axis(player_id)
		yaw -= look * STICK_TURN * delta / maxf(Engine.time_scale, 0.01)
		if PlayerInput.pressed(player_id, "camera_recenter"):
			recenter()
		elif look == 0.0 and not _framing and is_instance_valid(target) and "velocity" in target \
				and (GameSettings.get_value("cam_follow") or PlayerInput.recenter_held(player_id)):
			# Auto-behind: trail the way you run. The right stick (above) always wins.
			var v: Vector3 = target.velocity
			v.y = 0.0
			if v.length() > FOLLOW_MIN_SPEED:
				yaw = lerp_angle(yaw, atan2(-v.x, -v.z), MoveFeel.smooth(FOLLOW_TURN, delta))
	rotation.y = lerp_angle(rotation.y, yaw, MoveFeel.smooth(AIM_FOLLOW if aiming else 10.0, delta))
	var want_dist := frame_distance if _framing else lerpf(distance, maxf(distance, vista.x), vista_k)
	if _push_age >= 0.0:
		_push_age += delta / maxf(Engine.time_scale, 0.01)
		if _push_age > PUSH_IN + PUSH_HOLD + PUSH_OUT:
			_push_age = -1.0
	want_dist = pushed_distance(want_dist, push_envelope(_push_age), _framing)
	if not _framing:
		want_dist += _hook_lead.length() / Tuning.HOOK_LOOK_MAX * Tuning.HOOK_LOOK_BACK
		want_dist += _ride_lead.length() / Tuning.RIDE_LOOK * Tuning.RIDE_LOOK_BACK
	_current_distance = lerpf(_current_distance, want_dist, MoveFeel.smooth(3.0, delta))
	_pitch = lerpf(_pitch, frame_pitch if _framing and frame_pitch > 0.0 else lerpf(pitch_degrees, vista.y, 0.0 if _framing else vista_k), MoveFeel.smooth(2.2, delta))
	_dip *= exp(-Tuning.LAND_DIP_RECOVER * delta)
	_place_camera()
	_apply_shake(delta / maxf(Engine.time_scale, 0.01))
	if is_instance_valid(target):
		var focus := _target_position()
		# A small eased look-ahead: the view leans toward where you are heading.
		var want_look := Vector3.ZERO
		if not _framing and "velocity" in target:
			var v: Vector3 = target.velocity
			v.y = 0.0
			want_look = v.limit_length(Tuning.CAMERA_LOOKAHEAD_SPEED) / Tuning.CAMERA_LOOKAHEAD_SPEED * Tuning.CAMERA_LOOKAHEAD
		_look = _look.lerp(want_look, MoveFeel.smooth(Tuning.CAMERA_LOOKAHEAD_EASE, delta))
		# Gun aim mode with a stick: the view leans toward where the shot goes, so the reticle is in view.
		var lead := Vector3.ZERO
		if aiming:
			lead = Vector3(-sin(target.aim_yaw), 0.0, -cos(target.aim_yaw)) * AIM_LEAD   # leans toward the shot; yaw stays put
		_aim_lead = _aim_lead.lerp(lead, MoveFeel.smooth(AIM_FOLLOW, delta))
		# The Starhook in hand (step 386): lean toward the star a press would take, so you see where you are about to fly.
		var reach := Vector3.ZERO
		if not _framing and not aiming and target.has_method("hook_look"):
			reach = target.hook_look()
		_hook_lead = _hook_lead.lerp(reach, MoveFeel.smooth(Tuning.HOOK_LOOK_EASE, delta))
		# On the leaf the view runs well ahead of you and draws back: at that pace you must see what is coming.
		var ahead := Vector3.ZERO
		if not _framing and target.has_method("ride_look"):
			ahead = target.ride_look()
		_ride_lead = _ride_lead.lerp(ahead, MoveFeel.smooth(Tuning.HOOK_LOOK_EASE, delta))
		focus += _look + _aim_lead + _hook_lead + _ride_lead
		if _framing:
			focus = focus.lerp(frame_center, 0.5)
		global_position = global_position.lerp(focus, MoveFeel.smooth(follow_speed, delta))


## Converts a 2D stick/WASD vector into a world direction relative to the camera's yaw.
func to_world(input: Vector2) -> Vector3:
	return Vector3(input.x, 0, input.y).rotated(Vector3.UP, rotation.y)


func _apply_shake(real_delta: float) -> void:
	trauma = maxf(trauma - TRAUMA_DECAY * real_delta, 0.0)
	if trauma <= 0.0:
		return
	var k := trauma * trauma * shake_scale
	var t := Sim.ms() / 1000.0
	# Smooth pseudo-noise: a few unrelated sines per axis.
	var nx := sin(t * 47.0) * 0.6 + sin(t * 83.0 + 1.3) * 0.4
	var ny := sin(t * 53.0 + 2.1) * 0.6 + sin(t * 91.0 + 0.4) * 0.4
	var nr := sin(t * 41.0 + 0.7) * 0.6 + sin(t * 77.0 + 2.9) * 0.4
	camera.position += camera.basis * Vector3(nx, ny, 0) * SHAKE_OFFSET * k
	camera.rotation.z = nr * SHAKE_ROLL * k
