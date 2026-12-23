class_name BeltBrake
extends Interactable
## The brake of one Proving Belt (step 438): pulled, the belt runs on to the next station and holds there; pulled again, it lets go.

var hall: ProvingBelts
var index := 0
var _arm: Node3D
var _lamp: MeshInstance3D


func _ready() -> void:
	talk_range = 2.0
	_arm = StrikeKit.lever(self, Vector3.ZERO)
	_lamp = BellKit.part(self, BarrowKit.ball(), StrikeKit.iron(), Vector3(0.34, 0.42, 0.2), Vector3.ONE * 0.22)
	StrikeKit.sign_text(self, ["I", "II", "III"][index], 2.0)


func prompt() -> String:
	return "let the belt run" if hall.held(index) else "brake the belt"


func interact(p: PlayerController) -> void:
	hall.brake(index)
	used.emit(p)


func _process(delta: float) -> void:
	var on := hall.braking[index]
	_arm.rotation.z = lerpf(_arm.rotation.z, 0.7 if on else -0.5, MoveFeel.smooth(12.0, delta))
	_lamp.material_override = StrikeKit.live() if hall.held(index) else StrikeKit.iron()
