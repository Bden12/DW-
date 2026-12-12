class_name Npc
extends Interactable
## Someone to talk to out in the world (step 15): a stand-in body, a name over its head and a few
## lines it cycles through. Side quests hang off these later (GDD 09).

signal spoke(npc: Npc, text: String)

var display_name := ""
var color := Color(0.75, 0.65, 0.45)
var lines: Array[String] = []
var model_id: StringName = &""
var person: CreatureModel
var _next := 0


func _ready() -> void:
	if ModelLibrary.has_recipe(model_id):
		_add_person()
	else:
		_add_stand_in()
	Interactable.label(self, display_name, Color(0.6, 0.85, 1.0), 2.5)


## The modelled person (art/creatures/<model_id>.glb on the shared human rig), idling in place.
func _add_person() -> void:
	person = ModelLibrary.build(model_id, color, Enums.Element.WATER)
	person.name = "Person"
	add_child(person)
	set_process(true)


## Faces whoever is near, so a conversation looks like one.
func _process(delta: float) -> void:
	if person == null:
		return
	var best := 5.0
	var to := Vector3.ZERO
	for p in get_tree().get_nodes_in_group("players"):
		var d: Vector3 = (p as Node3D).global_position - global_position
		d.y = 0.0
		if d.length() < best:
			best = d.length()
			to = d
	if best < 5.0:
		var want := atan2(-to.x, -to.z)
		person.rotation.y = lerp_angle(person.rotation.y, want - rotation.y, clampf(delta * 4.0, 0.0, 1.0))


## Stand-in body for a kind with no model.
func _add_stand_in() -> void:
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
