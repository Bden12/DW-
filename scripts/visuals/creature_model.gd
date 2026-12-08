class_name CreatureModel
extends Node3D
## A creature's look (docs/art): either a stand-in built from primitive parts (ModelLibrary
## recipes) with procedural animation, or a real model dropped in at res://art/models/<id>.glb
## (or .tscn) that plays named animations. Game code only talks to this class:
##   trigger("attack" | "charge" | "cast" | "hit" | "special" | "die"), flash(on), and it reads
##   the owner's velocity for idle / move.
## Origin = between the feet, -Z = forward, 1 unit = 1 m (the same contract for real models).

const ACTIONS := ["attack", "charge", "cast", "hit", "special", "die"]
## How long each one-shot pose lasts (seconds).
const ACTION_TIME := {"attack": 0.22, "charge": 0.4, "cast": 0.45, "hit": 0.18, "special": 0.6, "die": 0.6}

var id: StringName = &""
## The body whose velocity drives idle / move (usually the owning Combatant).
var mover: Node3D
## Flyers hover and flap instead of stepping.
var flyer := false
## True when a real model (glTF / scene) was loaded instead of the stand-in.
var imported := false
var anim_player: AnimationPlayer

# Pivots the procedural animation moves (all optional; a recipe decides what exists).
var hips: Node3D
var head: Node3D
var tail: Array[Node3D] = []
var legs: Array[Node3D] = []      # alternating left/right
var arms: Array[Node3D] = []
var wings: Array[Node3D] = []
var glows: Array[StandardMaterial3D] = []
var _mats: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []
var _flashing := false

var _t := 0.0
var _action := ""
var _action_t := 0.0
var _speed := 0.0
var _dead := false
var _hips_rest := Vector3.ZERO


func _ready() -> void:
	if hips:
		_hips_rest = hips.position
	for i in range(_base_colors.size(), _mats.size()):
		_base_colors.append(_mats[i].albedo_color)


## Registers a material so hit flashes and tints reach it.
func track(m: StandardMaterial3D) -> void:
	_mats.append(m)
	if m.emission_enabled:
		glows.append(m)


func trigger(action: String) -> void:
	if _dead:
		return
	# A flinch never cuts off a swing or a cast.
	if action == "hit" and _action != "" and _action != "hit":
		return
	if action == "die":
		_dead = true
	_action = action
	_action_t = 0.0
	if imported and anim_player and anim_player.has_animation(action):
		anim_player.play(action)


## Back to the idle pose (e.g. a knocked-out player getting up).
func reset() -> void:
	_dead = false
	_action = ""
	_action_t = 0.0


## The current one-shot pose ("" when idle / moving).
func current_action() -> String:
	return _action


## White hit flash on every part (an overlay on imported models).
func flash(on: bool) -> void:
	if on == _flashing:
		return
	_flashing = on
	if imported:
		for mi in find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_overlay = _flash_overlay() if on else null
		return
	if _base_colors.size() < _mats.size():
		for i in range(_base_colors.size(), _mats.size()):
			_base_colors.append(_mats[i].albedo_color)
	for i in _mats.size():
		_mats[i].albedo_color = Color.WHITE if on else _base_colors[i]


static var _overlay: StandardMaterial3D

static func _flash_overlay() -> StandardMaterial3D:
	if _overlay == null:
		_overlay = StandardMaterial3D.new()
		_overlay.albedo_color = Color(1, 1, 1, 0.7)
		_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _overlay


## Puts a weapon (a Node3D, origin at the grip, -Z along the blade) in the right hand.
func hold(weapon: Node3D) -> void:
	var hand := find_child("hand_r", true, false) as Node3D
	var old := find_child("Weapon", true, false)
	if old:
		old.get_parent().remove_child(old)
		old.free()
	if weapon == null:
		return
	if hand == null:
		weapon.free()
		return
	weapon.name = "Weapon"
	hand.add_child(weapon)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(mover) and "velocity" in mover:
		var v: Vector3 = mover.velocity
		_speed = lerpf(_speed, Vector2(v.x, v.z).length(), clampf(10.0 * delta, 0.0, 1.0))
	if _action != "":
		_action_t += delta
		if _action_t >= ACTION_TIME.get(_action, 0.3) and _action != "die":
			_action = ""
	if imported:
		_drive_imported()
		return
	_animate()


func _drive_imported() -> void:
	if anim_player == null or _action != "":
		return
	var want := "move" if _speed > 0.5 else "idle"
	if anim_player.has_animation(want) and anim_player.current_animation != want:
		anim_player.play(want)


## Procedural stand-in animation: everything is recomputed from rest poses each frame.
func _animate() -> void:
	var moving := clampf(_speed / 5.0, 0.0, 1.0)
	var step := _t * (9.0 + 4.0 * moving)
	var p: float = 0.0 if _action == "" else _action_t / ACTION_TIME.get(_action, 0.3)
	var pose := sin(clampf(p, 0.0, 1.0) * PI)   # 0 → 1 → 0 over the action
	if hips:
		var bob := 0.0
		var lean := 0.0
		var sq := 1.0
		var fwd := 0.0
		if flyer:
			bob = 0.12 * sin(_t * 3.0)
			lean = 0.25 * moving
		else:
			bob = 0.02 * sin(_t * 2.2) + 0.07 * moving * absf(sin(step))
			lean = 0.18 * moving
			sq = 1.0 + 0.025 * sin(_t * 2.2)
		match _action:
			"attack":
				fwd = 0.3 * pose
				lean += 0.3 * pose
				sq += -0.12 * pose
			"charge":
				fwd = 0.45 * pose
				lean += 0.45 * pose
				sq += -0.2 * pose
			"cast":
				lean -= 0.25 * pose
				sq += 0.1 * pose
			"hit":
				fwd = -0.15 * pose
				lean -= 0.35 * pose
			"special":
				lean -= 0.35 * pose
				sq += 0.15 * pose
			"die":
				lean = -clampf(p, 0.0, 1.0) * 1.3
				sq = 1.0 - 0.3 * clampf(p, 0.0, 1.0)
		hips.position = _hips_rest + Vector3(0, bob, -fwd)
		hips.rotation = Vector3(-lean, 0, 0)
		hips.scale = Vector3(1.0 / sqrt(sq), sq, 1.0 / sqrt(sq))
	if head:
		head.rotation.x = 0.06 * sin(_t * 2.2 + 0.6) + (0.4 * pose if _action == "cast" else 0.0) \
			- (0.25 * pose if _action == "attack" else 0.0)
		head.rotation.y = 0.12 * sin(_t * 0.7)
	for i in tail.size():
		tail[i].rotation.y = (0.25 + 0.2 * moving) * sin(_t * (2.5 + 4.0 * moving) - i * 0.7)
	for i in legs.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		legs[i].rotation.x = 0.7 * moving * sin(step + (0.0 if side > 0 else PI)) * (0.0 if flyer else 1.0)
	for i in arms.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		var swing := 0.5 * moving * sin(step + (PI if side > 0 else 0.0))
		if _action in ["attack", "charge"] and side > 0:
			swing = -1.6 * pose
		elif _action == "cast":
			swing = -1.2 * pose
		arms[i].rotation.x = swing
	for i in wings.size():
		var side := 1.0 if i % 2 == 0 else -1.0
		wings[i].rotation.z = side * (0.5 * sin(_t * (9.0 if flyer else 3.0)) + (0.6 * pose if _action != "" else 0.0))
	var pulse := 1.0 + 0.35 * sin(_t * 3.0) + (2.5 * pose if _action in ["cast", "special"] else 0.0)
	for g in glows:
		g.emission_energy_multiplier = pulse
