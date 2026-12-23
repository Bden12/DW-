class_name DistortionEngine
extends Interactable
## The camp's Distortion Engine (GDD 22, plan row B13): an aether-tech device, not a stall. Walk up
## and use it to distort a dungeon you have cleared (GameMenus.open_distorter). Aether violet-blue,
## never red: the device is friendly; the danger is in the dungeons it bends.

const COLOR := Color(0.55, 0.5, 1.0)

@warning_ignore("shadowed_global_identifier")
var sign: HoloSign
var _ring: MeshInstance3D


func _ready() -> void:
	talk_range = 2.8
	var alloy := EnvMaterials.flat(Color(0.36, 0.4, 0.46))
	var trim := EnvMaterials.flat(Color(0.2, 0.22, 0.26))
	var glow := EnvMaterials.flat(COLOR, COLOR, 2.2)
	# A stepped plinth with a glowing core and a slow ring of aether turning over it.
	_box(Vector3(0, 0.2, 0), Vector3(2.6, 0.4, 2.6), trim)
	_box(Vector3(0, 0.7, 0), Vector3(1.6, 0.6, 1.6), alloy)
	_box(Vector3(0, 1.35, 0), Vector3(0.5, 0.7, 0.5), glow)
	_ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.75
	tor.outer_radius = 0.88
	_ring.mesh = tor
	_ring.material_override = glow
	_ring.position = Vector3(0, 1.7, 0)
	_ring.rotation.x = 0.5
	add_child(_ring)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 1.8, 2.0)
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3(0, 0.9, 0)
	add_child(body)
	sign = HoloSign.make("Distortion Engine", "mode", COLOR.lightened(0.15), 2.8)
	sign.position = Vector3(0, 3.0, 0)
	sign.rotation = Vector3(HoloSign.LEAN, -rotation.y, 0)
	add_child(sign)
	var light := OmniLight3D.new()
	light.light_color = COLOR
	light.light_energy = 0.9
	light.omni_range = 4.0
	light.position = Vector3(0, 1.8, 0)
	add_child(light)
	DistortFx.engine(self)   # step 253 (V9): counter-turning ribbon rings and rising motes


func _box(at: Vector3, size: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	add_child(m)


func _process(delta: float) -> void:
	if _ring:
		_ring.rotation.y += delta * 0.6


func prompt() -> String:
	return sleep_line if asleep() else "distort a dungeon"


func map_icon() -> String:
	return "" if asleep() else "shop"
