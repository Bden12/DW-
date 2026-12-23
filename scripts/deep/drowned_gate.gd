class_name DrownedGate
extends Node3D
## The Drowned Gate (step 441, GDD 20): two leaves taller than the shaft, shut across the beetle's road. Shut, they are one picture
## in brass, the Glimmerwick with its wings folded, and the round lock is the lamp in its belly. Three lamps hold it: each far
## GateLamp you light burns here too, one to a jamb and the last in the lock. With all three (`open`) the lock turns and the wings lift.
## Its middle is the origin; you come from +z.

signal opened

const HINGE := 4.62            # metres from the middle to a leaf's hinge, and a leaf's width
const JAMB := 5.65
const LOCK_AT := Vector3(0, 3.4, 0.3)
const SWING := 76.0            # degrees a leaf opens
const LAMP_AT := [Vector3(-JAMB, 7.55, 0), Vector3(JAMB, 7.55, 0), Vector3(0, 3.4, 1.12)]
const TURN := 1.7              # seconds: the lock's turn, and the wings'
const WINGS := 3.6

var deep_light: DeepLight      # the doors' own lamps hold the Hush off them, further with each
var circle := {}
var lit := 0
var is_open := false
var moving := false
var leaves: Array[Node3D] = []
var lock: Node3D
var lamps: Array[MeshInstance3D] = []
var omnis: Array[OmniLight3D] = []
var _shape: CollisionShape3D


func _ready() -> void:
	for s: float in [-1.0, 1.0]:
		var leaf := LodeHall.piece(&"door_leaf_l" if s < 0.0 else &"door_leaf_r")
		leaf.position.x = HINGE * s
		add_child(leaf)
		leaves.append(leaf)
		var jamb := LodeHall.piece(&"door_jamb")
		jamb.position.x = JAMB * s
		add_child(jamb)
	lock = LodeHall.piece(&"door_lock")
	lock.position = LOCK_AT
	add_child(lock)
	for i in LAMP_AT.size():
		var lamp := LodeHall.piece(&"great_lamp_out")
		lamp.position = LAMP_AT[i]
		add_child(lamp)
		lamps.append(lamp)
		var o := OmniLight3D.new()
		o.light_color = DeepKit.WICK
		o.light_energy = 0.0
		o.omni_range = 11.0
		o.omni_attenuation = 1.2
		o.light_volumetric_fog_energy = 0.7
		o.position = LAMP_AT[i] + Vector3(0, 0.2, 1.1)
		add_child(o)
		omnis.append(o)
	var body := StaticBody3D.new()
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0 * HINGE + 1.0, 6.0, 1.0)
	_shape.shape = box
	_shape.position.y = 3.0
	body.add_child(_shape)
	add_child(body)


## One of the three far lamps burns: so does the next one here.
func light(at_once := false) -> void:
	if lit >= lamps.size():
		return
	var i := lit
	lit += 1
	_push_dark(float(lit) / lamps.size(), at_once or not is_inside_tree())
	lamps[i].mesh = DeepKit.mesh(&"great_lamp")
	if at_once or not is_inside_tree():
		omnis[i].light_energy = 3.0
		return
	var at := to_global(LAMP_AT[i])
	Sfx.play("lamp_catch", at, 3.0, 0.7 + 0.08 * i)
	RewardFx.burst(get_parent(), at, LodeHall.FLAME, 26, 4.0, 0.9)
	create_tween().tween_property(omnis[i], "light_energy", 3.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _push_dark(power: float, at_once: bool) -> void:
	if deep_light == null:
		return
	if circle.is_empty():
		circle = deep_light.add_lamp(self, Tuning.DEEP_GATE.doors, 0.0)
	if at_once:
		circle.power = power
	else:
		create_tween().tween_method(func(v: float) -> void: circle.power = v, circle.power, power, 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The lock turns, and the wings lift. `at_once`: as if it had been open all along.
func open(at_once := false) -> void:
	if is_open or moving:
		return
	moving = true
	if at_once or not is_inside_tree():
		_swing(1.0)
		_done()
		return
	Sfx.play("gate_lock", to_global(LOCK_AT), 4.0)
	var t := create_tween()
	t.tween_method(_turn, 0.0, 1.0, TURN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(func() -> void:
		Sfx.play("gate_open", global_position + Vector3(0, 3, 0), 5.0)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		for s: float in [-1.0, 0.0, 1.0]:      # the sea's own dust shaken off it
			ImpactFx.burst(get_parent(), to_global(Vector3(3.0 * s, 0.3, 0.7)), Vector3(0, 1, 0.6), LodeWarden.DUST, 10))
	t.tween_method(_swing, 0.0, 1.0, WINGS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(_done)


## The lock and its lamp go round three quarters of a turn, then stay with the left wing.
func _turn(k: float) -> void:
	lock.rotation.z = -k * PI * 1.5


func _swing(k: float) -> void:
	_turn(1.0)
	for i in leaves.size():
		leaves[i].rotation.y = deg_to_rad(SWING) * k * (1.0 if i == 0 else -1.0)
	var ride := leaves[0].transform
	var from := Transform3D(Basis.IDENTITY, leaves[0].position).affine_inverse()
	lock.transform = ride * from * Transform3D(Basis(Vector3.BACK, -PI * 1.5), LOCK_AT)
	lamps[2].position = ride * from * LAMP_AT[2]
	omnis[2].position = lamps[2].position


func _done() -> void:
	moving = false
	is_open = true
	_shape.set_deferred("disabled", true)
	if is_inside_tree():
		Sfx.play("post_fall", global_position + Vector3(0, 1, 0), -2.0, 0.7)
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
	opened.emit()
