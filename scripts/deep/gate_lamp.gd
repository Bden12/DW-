class_name GateLamp
extends Interactable
## One of the three iron lamps that hold the Drowned Gate shut (step 441, GDD 20): dead until you bring it a flame (DeepFlame).
## Then it burns for the rest of the trip, a wide safe circle, and gives a flame to whoever asks. The Lode Warden's own posts.

signal caught(lamp: GateLamp)

const ENERGY := 5.5
const HEAD := 4.2

var light: DeepLight
var lit := false
var has_flame := Callable()      # () -> bool: is a flame being carried?
var circle := {}
var _mesh: MeshInstance3D
var _omni: OmniLight3D


func _ready() -> void:
	talk_range = 2.8
	_mesh = LodeHall.piece(&"gate_post")
	add_child(_mesh)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = LodeHall.POST_BODY
	cyl.height = 3.0
	shape.shape = cyl
	shape.position.y = 1.5
	body.add_child(shape)
	add_child(body)
	_omni = OmniLight3D.new()
	_omni.light_color = DeepKit.WICK
	_omni.light_energy = 0.0
	_omni.omni_range = 14.0
	_omni.omni_attenuation = 1.2
	_omni.light_volumetric_fog_energy = 0.6
	_omni.position.y = HEAD
	add_child(_omni)


func carried() -> bool:
	return has_flame.is_valid() and has_flame.call()


func prompt() -> String:
	return "light the gate lamp" if carried() else "a dead lamp: it needs a flame"


func needs_button() -> bool:
	return carried()


func interact(p: PlayerController) -> void:
	if lit or not carried():
		return
	kindle()
	used.emit(p)


func kindle(at_once := false) -> void:
	if lit:
		return
	lit = true
	enabled = false
	_mesh.mesh = DeepKit.mesh(&"gate_post_lit")
	if light != null:
		circle = light.add_lamp(self, Tuning.DEEP_GATE.lamp, 1.0 if at_once else 0.0)
	if at_once or not is_inside_tree():
		_omni.light_energy = ENERGY
	else:
		var head := global_position + Vector3(0, HEAD, 0)
		Sfx.play("lamp_catch", head, 2.0, 0.8)
		RewardFx.burst(get_parent(), head, LodeHall.FLAME, 30, 5.0, 0.9)
		var t := create_tween().set_parallel()
		t.tween_property(_omni, "light_energy", ENERGY, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_method(func(v: float) -> void: circle.power = v, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	caught.emit(self)


func map_icon() -> String:
	return "shrine"
