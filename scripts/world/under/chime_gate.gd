class_name ChimeGate
extends PuzzleGate
## The boss door of a Knellborn's floor (step 427): three locks, one for each chime, in any order. A lamp over it lights for each.

var need := 3
var have := 0
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	label_text = "Three chimes"
	hint = _hint()
	super()
	for i in need:
		var x := (i - (need - 1) * 0.5) * 1.3
		var m := BellKit.part(self, BellKit.bell(), BellKit.own_bronze(), Vector3(x, LevelGeometry.WALL_HEIGHT + 0.35, 0), Vector3.ONE * 0.34)
		_lamps.append(m)
	BellKit.box(self, Vector3(width + 0.8, 0.3, 1.0), BellKit.bronze(), Vector3(0, LevelGeometry.WALL_HEIGHT + 0.15, 0))


func _hint() -> String:
	return "Barred by three locks of sound. Chimes rung: %d of %d." % [have, need]


## One more chime. True when that was the last and the gate opens.
func unlock() -> bool:
	have = mini(have + 1, need)
	hint = _hint()
	if have - 1 < _lamps.size():
		(_lamps[have - 1].material_override as ShaderMaterial).set_shader_parameter(&"glow", 2.4)
	if have >= need and not is_open:
		open()
		return true
	return false
