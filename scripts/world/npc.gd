class_name Npc
extends Interactable
## Someone to talk to out in the world (step 15): a stand-in body, a name over its head and a few
## lines it cycles through. Side quests hang off these later (GDD 09).

signal spoke(npc: Npc, text: String)

var display_name := ""
var color := Color(0.75, 0.65, 0.45)
var lines: Array[String] = []
var _next := 0


func _ready() -> void:
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.38
	cap.height = 1.5
	body.mesh = cap
	body.material_override = EnvMaterials.flat(color)
	body.position.y = 0.75
	add_child(body)
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.3
	s.height = 0.6
	head.mesh = s
	head.material_override = EnvMaterials.flat(color.lightened(0.25))
	head.position.y = 1.75
	add_child(head)
	# A walking staff with a blue aether tip: friendly.
	LevelGeometry.box(self, Vector3(0.5, 0.9, 0.1), Vector3(0.08, 1.8, 0.08), Color(0.4, 0.3, 0.2))
	var tip := MeshInstance3D.new()
	var ts := SphereMesh.new()
	ts.radius = 0.12
	ts.height = 0.24
	tip.mesh = ts
	tip.material_override = EnvMaterials.flat(Color(0.5, 0.85, 1.0), Color(0.3, 0.7, 1.0), 1.5)
	tip.position = Vector3(0.5, 1.9, 0.1)
	add_child(tip)
	Interactable.label(self, display_name, Color(0.6, 0.85, 1.0), 2.5)


func prompt() -> String:
	return "talk to %s" % display_name


func interact(p: PlayerController) -> void:
	if lines.is_empty():
		return
	var text := lines[_next % lines.size()]
	_next += 1
	spoke.emit(self, text)
	used.emit(p)


func map_icon() -> String:
	return "npc"
