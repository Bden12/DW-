class_name RootStump
extends Interactable
## A stump of the Rootways (step 434): a root crosses it straight or bent; using it turns it a quarter to the right. Not while sap is in it.

var shape := 0
var turned := 0            # quarter turns to the right of its first way (Rootways.ends)
var gall := false
var full := false
var _top: Node3D
var _arms: Array[MeshInstance3D] = []
var _clot: Node3D
var _tw: Tween
var _goal := 0.0


func _ready() -> void:
	talk_range = 1.9
	var foot := CylinderMesh.new()
	foot.top_radius = 1.0
	foot.bottom_radius = 1.2
	foot.height = 0.24
	foot.radial_segments = 14
	BellKit.part(self, foot, BarrowKit.root(), Vector3(0, 0.12, 0))
	_top = Node3D.new()
	_goal = -turned * PI * 0.5
	_top.rotation.y = _goal
	add_child(_top)
	var cut := CylinderMesh.new()
	cut.top_radius = 0.82
	cut.bottom_radius = 0.86
	cut.height = 0.16
	cut.radial_segments = 14
	BellKit.part(_top, cut, EnvMaterials.flat(Color(0.5, 0.4, 0.26)), Vector3(0, 0.3, 0))
	for r in [0.3, 0.55]:
		BellKit.ring(_top, r, 0.025, EnvMaterials.flat(Color(0.33, 0.24, 0.15)), Vector3(0, 0.38, 0))
	var ends := [Vector3(0, 0, -1), Vector3(0, 0, 1)] if shape == 0 else [Vector3(0, 0, -1), Vector3(1, 0, 0)]
	for d in ends:
		_arms.append(BellKit.rod(_top, Vector3(0, 0.42, 0), d * 1.0 + Vector3(0, 0.36, 0), 0.21, BarrowKit.root()))
		_arms.append(BellKit.rod(_top, d * 1.0 + Vector3(0, 0.36, 0), d * Rootways.STEP * 0.5 + Vector3(0, 0.16, 0), 0.19, BarrowKit.root()))
	_arms.append(BellKit.part(_top, BarrowKit.ball(), BarrowKit.root(), Vector3(0, 0.42, 0), Vector3.ONE * 0.46))
	if gall:
		_clot = Node3D.new()
		add_child(_clot)
		for q in [[Vector3(0, 0.62, 0), 0.85], [Vector3(0.36, 0.5, 0.2), 0.5], [Vector3(-0.3, 0.55, 0.28), 0.55], [Vector3(0.05, 0.5, -0.4), 0.5]]:
			BellKit.part(_clot, BarrowKit.ball(), EnvMaterials.flat(Color(0.34, 0.16, 0.3), Color(0.5, 0.15, 0.45), 0.35, 0.4), q[0], Vector3.ONE * q[1])
		BarrowKit.sign_text(self, "Gall", Color(0.95, 0.7, 0.95), 1.7, 40)


func prompt() -> String:
	return "" if full else "turn the stump"


func interact(p: PlayerController) -> void:
	if full:
		return
	turned = (turned + 1) % 4
	_goal -= PI * 0.5
	if _tw != null and _tw.is_valid():
		_tw.kill()
	if is_inside_tree():
		_tw = _top.create_tween()
		_tw.tween_property(_top, "rotation:y", _goal, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play("plate_step", global_position, -2.0, 0.8)
	used.emit(p)


## Sap runs in it (bright), or not. A gall it washes comes clean.
func fill(on: bool) -> void:
	full = on
	var m: Material = EnvMaterials.flat(BarrowKit.SAP, BarrowKit.SAP, 1.4) if on else BarrowKit.root()
	for a in _arms:
		a.material_override = m
	if _clot:
		_clot.visible = not on
