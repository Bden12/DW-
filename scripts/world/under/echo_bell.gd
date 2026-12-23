class_name EchoBell
extends Interactable
## A small silver bell on a ledge of the Unseen Bridge (step 445): rung, its echo runs out over the void and shows what is there.

var leg := 0
var _swing: Node3D
var _t := 99.0


func _ready() -> void:
	talk_range = 2.0
	BellKit.part(self, StrikeKit.drum(0.5, 0.38, 0.3, 16), NadirKit.stone(1.3), Vector3(0, 0.15, 0))
	BellKit.rod(self, Vector3(0, 0.2, 0), Vector3(0, 2.1, 0), 0.06, NadirKit.silver())
	BellKit.rod(self, Vector3(0, 2.1, 0), Vector3(0, 2.3, 0.7), 0.05, NadirKit.silver())
	_swing = Node3D.new()
	_swing.position = Vector3(0, 2.26, 0.7)
	add_child(_swing)
	BellKit.part(_swing, BellKit.bell(), NadirKit.silver(1.25), Vector3(0, -0.62, 0), Vector3.ONE * 0.36)
	NadirKit.pin(self, Vector3(0, 2.2, 0), 0.1)
	NadirKit.glow(self, Vector3(0, 2.0, 0.6), NadirKit.STARLIGHT, 0.8, 6.0)


func prompt() -> String:
	return "ring the bell"


func interact(p: PlayerController) -> void:
	_t = 0.0
	used.emit(p)


func _process(delta: float) -> void:
	_t += delta
	_swing.rotation.x = sin(_t * 9.0) * 0.7 * exp(-_t * 1.4)


func map_icon() -> String:
	return "lever"
