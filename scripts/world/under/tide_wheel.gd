class_name TideWheel
extends Interactable
## A sluice wheel on an isle of the Tide Locks (step 427): turning it turns the tide.

var _wheel: Node3D
var spun := 0


func _ready() -> void:
	talk_range = 1.9
	BellKit.box(self, Vector3(0.5, 0.9, 0.5), BellKit.wood(), Vector3(0, 0.45, 0))
	_wheel = Node3D.new()
	_wheel.position = Vector3(0, 1.1, 0)
	_wheel.rotation.x = 0.35
	add_child(_wheel)
	var br := BellKit.bronze(0.0, 1.25)
	BellKit.ring(_wheel, 0.62, 0.06, br, Vector3.ZERO)
	for i in 3:
		var a := TAU * i / 6.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.78
		BellKit.rod(_wheel, -d, d, 0.04, br)


func prompt() -> String:
	return "turn the tide"


func interact(p: PlayerController) -> void:
	spun += 1
	_wheel.create_tween().tween_property(_wheel, "rotation:y", _wheel.rotation.y + PI, 0.7).set_trans(Tween.TRANS_BACK)
	used.emit(p)


func map_icon() -> String:
	return "lever"
