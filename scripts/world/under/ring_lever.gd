class_name RingLever
extends Interactable
## A lever of the Three Rings (step 445): pulled, it turns two rings by a notch. The two bands on its post wear their rings' metals.

var number := 0
var tones: Array = []          # the two rings' materials
var label_text := ""
var _arm: Node3D


func _ready() -> void:
	talk_range = 2.1
	_arm = StrikeKit.lever(self, Vector3.ZERO)
	for i in tones.size():
		BellKit.part(self, StrikeKit.drum(0.3, 0.3, 0.2, 16), tones[i], Vector3(0.75, 0.5 + 0.36 * i, 0))
	BellKit.rod(self, Vector3(0.75, 0, 0), Vector3(0.75, 1.15, 0), 0.09, NadirKit.stone())
	BarrowKit.sign_text(self, label_text, Color(0.85, 0.9, 1.0), 2.1, 44)


func prompt() -> String:
	return "pull the lever"


func interact(p: PlayerController) -> void:
	if is_inside_tree():
		var tw := _arm.create_tween()
		tw.tween_property(_arm, "rotation:z", -0.7, 0.14)
		tw.tween_property(_arm, "rotation:z", 0.0, 0.4)
	used.emit(p)


func map_icon() -> String:
	return "lever"
