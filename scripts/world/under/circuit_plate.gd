class_name CircuitPlate
extends Interactable
## One turntable of the Strike Floor's board (step 438): copper crosses it straight, bent, in a tee or as a cross; using it turns it a quarter to the
## right. Lit while current runs in it.

var shape := 0                  # StrikeCircuit.Shape
var turned := 0                 # quarter turns to the right of its first way
var powered := false
var _top: Node3D
var _bars: Array[MeshInstance3D] = []
var _tw: Tween
var _goal := 0.0


func _ready() -> void:
	talk_range = 1.9
	BellKit.part(self, StrikeKit.drum(1.72, 1.66, 0.1, 28), StrikeKit.iron(0.8), Vector3(0, 0.05, 0))
	BellKit.ring(self, 1.62, 0.05, StrikeKit.brass(), Vector3(0, 0.1, 0))
	_top = Node3D.new()
	_goal = -turned * PI * 0.5
	_top.rotation.y = _goal
	add_child(_top)
	BellKit.part(_top, StrikeKit.drum(1.52, 1.5, 0.08, 28), StrikeKit.iron(1.35), Vector3(0, 0.13, 0))
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		StrikeKit.rivets(_top, Vector3(cos(a), 0, sin(a)) * 1.32 + Vector3(0, 0.18, 0), Vector3.ZERO, 1, 0.06)
	for d in StrikeCircuit.arms(shape, 0):
		var out := Vector3(StrikeCircuit.DIRS[d].x, 0, StrikeCircuit.DIRS[d].y)
		var bar := BellKit.box(_top, Vector3(0.46, 0.16, StrikeCircuit.STEP * 0.5 - 0.05), StrikeKit.copper(), out * StrikeCircuit.STEP * 0.25 + Vector3(0, 0.27, 0))
		bar.rotation.y = 0.0 if out.x == 0.0 else PI * 0.5
		_bars.append(bar)
		StrikeKit.insulator(_top, out * 1.28 + Vector3(out.z, 0, -out.x) * 0.42 + Vector3(0, 0.14, 0), 0.4, 2)
	_bars.append(BellKit.part(_top, StrikeKit.drum(0.42, 0.36, 0.2, 14), StrikeKit.copper(), Vector3(0, 0.28, 0)))
	paint(powered)


func prompt() -> String:
	return "turn the plate"


func interact(p: PlayerController) -> void:
	turned = (turned + 1) % 4
	_goal -= PI * 0.5
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if is_inside_tree():
		_tw = _top.create_tween()
		_tw.tween_property(_top, "rotation:y", _goal, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("valve_turn", global_position, -5.0, 1.15)
	used.emit(p)


func paint(on: bool) -> void:
	powered = on
	for b in _bars:
		b.material_override = StrikeKit.live() if on else StrikeKit.copper()
