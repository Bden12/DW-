class_name Marrow
extends Npc
## Marrow the lampwright (step 409, GDD 20): he keeps a bench at the foot of the shaft, by the Glimmerwick, where every
## trip begins. His lamp never goes out, so there is always light to run back to. The scene opens his shop on `used`.

const NAME := "Marrow"
const LIGHT := 5.0            # his safe circle
const TALK: Array[String] = [
	"Beetle's older than the mine. Walks its road, minds its business. Best manners down here.",
	"The Hush isn't dark. Dark's just no lamp. The Hush is what noticed.",
	"Cracked seam, you say? Lob a cap at it. Mind your ears, not your legs: my caps know their friends.",
	"Seeds want damp. Throw one ahead of you, then walk to it. Never the other way about.",
	"Kingdom above drowned in a night. We heard it, down here. Thought it was rain.",
	"Glass off the seams, that's what I trade in. Gold's no use to a wick.",
]

var light: DeepLight
var omni: OmniLight3D


func _init() -> void:
	display_name = NAME
	model_id = &"marrow"
	color = DeepKit.BRASS
	lines = TALK.duplicate()
	talk_range = 2.8


func _ready() -> void:
	super._ready()
	var body := StaticBody3D.new()
	body.set_meta(Projectile.SHOTS_PASS, true)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.45
	cyl.height = 1.9
	shape.shape = cyl
	shape.position.y = 0.95
	body.add_child(shape)
	add_child(body)
	omni = OmniLight3D.new()
	omni.light_color = DeepKit.WICK
	omni.light_energy = 2.2
	omni.omni_range = 7.5
	omni.omni_attenuation = 1.3
	omni.position = Vector3(0, 2.3, -0.9)
	add_child(omni)
	if light != null:
		light.add_lamp(self, LIGHT)


func prompt() -> String:
	return "trade with %s" % display_name


func interact(p: PlayerController) -> void:
	if person:
		person.trigger("talk", 2.4)
	Sfx.play("marrow_hum", global_position, -3.0)
	used.emit(p)


func map_icon() -> String:
	return "shop"


## His next line about the Deep.
func say() -> String:
	var text := lines[_next % lines.size()]
	_next += 1
	return text
