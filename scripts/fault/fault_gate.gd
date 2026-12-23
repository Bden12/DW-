class_name FaultGate
extends Interactable
## The camp's Fault gate (GDD 11, step 401): two leaning alloy pylons holding a crack of aether light open. Aether blue:
## a friendly device, the danger is on the other side.

const COLOR := Color(0.42, 0.72, 1.0)

var _crack: Node3D
var _t := 0.0


func _ready() -> void:
	talk_range = 3.0
	var trim := EnvMaterials.flat(Color(0.2, 0.22, 0.26))
	var alloy := EnvMaterials.flat(Color(0.33, 0.35, 0.4))
	var glow := EnvMaterials.flat(COLOR, COLOR, 2.0)
	_box(Vector3(0, 0.12, 0), Vector3(3.4, 0.24, 1.6), trim)
	for s in [-1.0, 1.0]:
		var pylon := _box(Vector3(1.3 * s, 1.25, 0), Vector3(0.42, 2.3, 0.6), alloy)
		pylon.rotation.z = 0.16 * s
		var strip := _box(Vector3(1.06 * s, 1.3, 0.05), Vector3(0.06, 1.7, 0.62), glow)
		strip.rotation.z = 0.16 * s
	_crack = Node3D.new()
	_crack.position.y = 1.35
	add_child(_crack)
	var points := [Vector2(0.0, 1.05), Vector2(0.16, 0.5), Vector2(-0.1, 0.1), Vector2(0.14, -0.4), Vector2(-0.02, -1.0)]
	for i in points.size() - 1:   # a jagged line of light, thickest in the middle
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.1 if i in [0, 3] else 0.2, a.distance_to(b) + 0.06, 0.08)
		m.mesh = box
		m.material_override = glow
		m.position = Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0)
		m.rotation.z = atan2(b.x - a.x, a.y - b.y)
		_crack.add_child(m)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(3.2, 2.4, 1.0)
	shape.shape = s
	body.position.y = 1.2
	body.add_child(shape)
	add_child(body)
	var light := OmniLight3D.new()
	light.light_color = COLOR
	light.light_energy = 1.0
	light.omni_range = 5.0
	light.position = Vector3(0, 1.6, 0.8)
	add_child(light)
	var sign := HoloSign.make(FaultDungeon.NAME, "core", COLOR.lightened(0.15), 2.8)
	sign.position = Vector3(0, 3.0, 0)
	sign.rotation = Vector3(HoloSign.LEAN, -rotation.y, 0)
	add_child(sign)


func _box(at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	add_child(m)
	return m


func _process(delta: float) -> void:
	_t += delta
	_crack.scale = Vector3(1.0 + 0.18 * sin(_t * 2.3), 1.0 + 0.04 * sin(_t * 1.7), 1.0)


func prompt() -> String:
	return sleep_line if asleep() else "open an Aether Fault"


func map_icon() -> String:
	return "shop" if enabled and not asleep() else ""
