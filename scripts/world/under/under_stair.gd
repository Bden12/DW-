class_name UnderStair
extends Interactable
## The stair to a dungeon's second floor (step 427): opens in the boss's hall when it falls on Hard or up. The scene asks before you go down
## (TestArena._ask_go_under). A round well with steps winding down into it, and a far bell under it that rings now and then.

var floor_name := "the floor below"
var _t := 2.0


func _ready() -> void:
	talk_range = 3.2
	var hole := CylinderMesh.new()
	hole.top_radius = 1.9
	hole.bottom_radius = 1.9
	hole.height = 0.02
	hole.radial_segments = 36
	BellKit.part(self, hole, EnvMaterials.flat(Color(0.004, 0.006, 0.01), Color.BLACK, 0.0, 1.0), Vector3(0, 0.03, 0))
	# The steps: flat wedges round the rim, each darker than the last, so they read as going down from the high camera.
	for i in 9:
		var a := -0.35 + i * 0.52
		var k := 1.0 - i / 9.5
		BellKit.box(self, Vector3(1.05, 0.05, 0.62), EnvMaterials.flat(Color(0.42, 0.46, 0.5) * k * k),
			Vector3(cos(a) * 1.3, 0.05 - i * 0.001, sin(a) * 1.3), Vector3(0, -a, 0))
	BellKit.ring(self, 2.05, 0.16, BellKit.bronze(0.0, 1.2), Vector3(0, 0.06, 0))
	for i in 11:
		var a := TAU * i / 11.0
		BellKit.box(self, Vector3(0.5, 0.3 + 0.12 * (i % 3), 0.7), EnvMaterials.flat(Color(0.28, 0.31, 0.34)), Vector3(cos(a) * 2.45, 0.12, sin(a) * 2.45),
			Vector3(0.08 * (i % 2), -a + 0.2 * (i % 3), 0.05))
	var glow := OmniLight3D.new()
	glow.light_color = BellKit.AETHER
	glow.light_energy = 1.4
	glow.omni_range = 6.5
	glow.position.y = 0.8
	add_child(glow)
	Interactable.label(self, floor_name.trim_prefix("the ").capitalize(), Color(0.7, 0.9, 1.0), 2.8, 44)


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 7.0
		Sfx.play("bell_toll", global_position, -12.0, 0.8)


func prompt() -> String:
	return "go down to %s" % floor_name


func map_icon() -> String:
	return "door"
