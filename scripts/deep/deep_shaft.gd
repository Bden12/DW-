class_name DeepShaft
extends Interactable
## The shaft that opens in the Spire Leviathan's hall when it falls (step 404, GDD 20): the floor has given way over an
## old mine, its hoist still standing. The scene asks before you go down (TestArena.ask_descend).


func _ready() -> void:
	talk_range = 3.4
	var hole := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.7
	disc.bottom_radius = 1.7
	disc.height = 0.02
	hole.mesh = disc
	hole.material_override = EnvMaterials.flat(Color(0.004, 0.005, 0.008), Color.BLACK, 0.0, 1.0)
	hole.position.y = 0.03
	add_child(hole)
	for i in 7:
		var a := TAU * i / 7.0
		_piece(&"rubble" if i % 2 else &"boulder", Vector3(cos(a), 0, sin(a)) * 1.95, a * 2.3, 0.55 + 0.1 * (i % 3))
	_piece(&"hoist", Vector3.ZERO, 0.4, 0.8)
	var glow := OmniLight3D.new()
	glow.light_color = DeepKit.WICK
	glow.light_energy = 1.2
	glow.omni_range = 6.0
	glow.position.y = 0.7
	add_child(glow)
	Interactable.label(self, "The Lantern Deep", Color(1.0, 0.8, 0.5), 4.4, 44)


func _piece(id: StringName, at: Vector3, yaw: float, k: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = DeepKit.mesh(id)
	m.position = at
	m.rotation.y = yaw
	m.scale = Vector3.ONE * k
	add_child(m)


func prompt() -> String:
	return "climb down the shaft"


func map_icon() -> String:
	return "door"
