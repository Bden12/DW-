class_name TrophyPlinth
extends Interactable
## The trophy by the foot of the camp stairs (steps 309, 470): the holo likeness of a boss you have beaten, slowly turning.
## Use it to choose which (Trophies). The camp builds the stone; this is the likeness and what you use.

const TALL := 2.1    # what a likeness is fitted to, in metres
const WIDE := 2.6
const LEVIATHAN := 0.8   # the Leviathan's own size, as it has stood since step 309

var turn := Node3D.new()
var boss := &""


func _init() -> void:
	talk_range = 2.4
	turn.name = "Trophy"
	turn.position.y = 0.75
	turn.visible = false
	add_child(turn)


func _ready() -> void:
	turn.create_tween().set_loops().tween_property(turn, "rotation:y", TAU, 24.0).from(0.0)


func refresh(p: PlayerProgress) -> void:
	enabled = Trophies.count(p) > 0
	turn.visible = enabled
	if enabled and Trophies.shown(p) != boss:
		_stand(Trophies.shown(p))


func _stand(id: StringName) -> void:
	boss = id
	for c in turn.get_children():
		turn.remove_child(c)
		c.queue_free()
	var likeness := ModelLibrary.build(id, Color(0.3, 0.6, 0.7), Enums.Element.WATER)
	var holo := EnvMaterials.shader_material("res://scripts/visuals/shaders/holo_body.gdshader", {})
	for m: MeshInstance3D in likeness.find_children("*", "MeshInstance3D", true, false):
		m.material_override = holo
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	likeness.process_mode = Node.PROCESS_MODE_DISABLED   # a still likeness, not a creature
	turn.scale = Vector3.ONE * LEVIATHAN
	if id != Trophies.FIRST:
		var box := BestiaryView.bounds_of(likeness)
		turn.scale = Vector3.ONE * minf(TALL / maxf(box.size.y, 0.1), WIDE / maxf(maxf(box.size.x, box.size.z), 0.1))
		likeness.position.y -= box.position.y
	turn.add_child(likeness)


func prompt() -> String:
	return "choose a trophy"
