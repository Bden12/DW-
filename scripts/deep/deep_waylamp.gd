class_name DeepWaylamp
extends Interactable
## An old miners' lamp you can light (step 404, GDD 20): a small safe circle that stays for the rest of the trip, so you
## can go on past the beetle's light and have somewhere to run back to.

const ENERGY := 2.4

var light: DeepLight
var radius := 4.5
var omni: OmniLight3D
var lit := false
var circle := {}
var _mesh: MeshInstance3D


func _ready() -> void:
	talk_range = 2.4
	_mesh = MeshInstance3D.new()
	_mesh.mesh = DeepKit.mesh(&"crook_lamp")
	add_child(_mesh)


func prompt() -> String:
	return "light the waylamp"


func interact(p: PlayerController) -> void:
	if lit:
		return
	kindle()
	used.emit(p)


## Lights it; `at_once` for one that was burning before you came.
func kindle(at_once := false) -> void:
	lit = true
	enabled = false
	_mesh.mesh = DeepKit.mesh(&"crook_lamp_lit")
	circle = light.add_lamp(self, radius, 1.0 if at_once else 0.0)
	if at_once:
		omni.light_energy = ENERGY
		return
	Sfx.play("lamp_catch", global_position)
	var t := create_tween().set_parallel()
	t.tween_property(omni, "light_energy", ENERGY, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v: float) -> void: circle.power = v, 0.0, 1.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
