class_name HandChime
extends Interactable
## A hand-bell at the end of a puzzle (step 427): ringing it opens one of the boss door's three locks.

signal rung(chime: HandChime)

var chime_name := "chime"
var is_rung := false
var _swing: Node3D
var _mat: ShaderMaterial
var _light: OmniLight3D
var _t := 99.0


func _ready() -> void:
	talk_range = 2.4
	var st := EnvMaterials.flat(Color(0.2, 0.23, 0.25))
	BellKit.box(self, Vector3(1.5, 0.35, 1.5), st, Vector3(0, 0.17, 0))
	BellKit.box(self, Vector3(1.0, 0.5, 1.0), st, Vector3(0, 0.55, 0))
	for s in [-1.0, 1.0]:
		BellKit.rod(self, Vector3(s * 0.55, 0.8, 0), Vector3(s * 0.42, 2.35, 0), 0.06, BellKit.bronze())
	BellKit.rod(self, Vector3(-0.5, 2.35, 0), Vector3(0.5, 2.35, 0), 0.07, BellKit.bronze())
	_swing = Node3D.new()
	_swing.position.y = 2.3
	add_child(_swing)
	_mat = BellKit.own_bronze()
	BellKit.part(_swing, BellKit.bell(), _mat, Vector3(0, -0.85, 0), Vector3.ONE * 0.5)
	_light = OmniLight3D.new()
	_light.light_color = BellKit.AETHER
	_light.light_energy = 0.7
	_light.omni_range = 7.0
	_light.position.y = 1.9
	add_child(_light)
	Interactable.label(self, "Chime", Color(0.8, 0.93, 1.0), 3.0, 40)


func prompt() -> String:
	return "" if is_rung else "ring the chime"


func interact(p: PlayerController) -> void:
	if is_rung:
		return
	is_rung = true
	enabled = false
	_t = 0.0
	if is_inside_tree():
		Sfx.play("bell_toll", global_position + Vector3(0, 1.8, 0), 0.0, 1.35)
		WaveRing.pulse(get_parent(), global_position, 0.6, 12.0, 1.3, BellKit.AETHER, 0.3)
	rung.emit(self)
	used.emit(p)


func _process(delta: float) -> void:
	_t += delta
	_swing.rotation.x = sin(_t * 7.0) * 0.6 * exp(-_t * 0.9)
	_mat.set_shader_parameter(&"glow", 1.6 if is_rung else 0.35 + 0.25 * sin(Time.get_ticks_msec() * 0.002))
	_light.light_energy = 1.8 if is_rung else 0.7


func map_icon() -> String:
	return "" if is_rung else "lever"
