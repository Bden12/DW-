class_name CampShaft
extends Interactable
## The camp's way down into the Lantern Deep (GDD 20; step 413): the mine's own headframe and hoist over a boarded
## pit, on the terrace with the other gates. Shut until you have been down the Drowned Spire's shaft once
## (PlayerProgress.deep_open); the lit lamp and the open pit show that it works.

const COLOR := Color(1.0, 0.72, 0.36)   # the lamp's warm light: the one thing up here that isn't aether

var progress: PlayerProgress
var sign: HoloSign
var _lamp: Node3D
var _dark_lamp: Node3D
var _boards: Node3D
var _light: OmniLight3D


func _ready() -> void:
	talk_range = 3.4
	var trim := EnvMaterials.flat(Color(0.2, 0.22, 0.26))
	_box(Vector3(0, 0.1, 0), Vector3(4.6, 0.2, 3.6), trim)
	_box(Vector3(0, 0.21, 0.1), Vector3(2.6, 0.02, 2.2), EnvMaterials.flat(Color(0.015, 0.02, 0.025)))   # the pit's mouth
	for s in [[Vector3(0, 0.26, 1.28), Vector3(3.0, 0.14, 0.2)], [Vector3(0, 0.26, -1.08), Vector3(3.0, 0.14, 0.2)],
			[Vector3(1.4, 0.26, 0.1), Vector3(0.2, 0.14, 2.2)], [Vector3(-1.4, 0.26, 0.1), Vector3(0.2, 0.14, 2.2)]]:
		_box(s[0], s[1], trim)
	_piece(&"frame", Transform3D(Basis.from_scale(Vector3(0.8, 0.95, 0.8)), Vector3(0, 0.2, -0.9)))
	_piece(&"stores", Transform3D(Basis(Vector3.UP, 0.4), Vector3(-2.7, 0, 0.6)))
	_lamp = _piece(&"crook_lamp_lit", Transform3D(Basis(Vector3.UP, 0.5), Vector3(1.75, 0.2, 0.9)))
	_dark_lamp = _piece(&"crook_lamp", Transform3D(Basis(Vector3.UP, 0.5), Vector3(1.75, 0.2, 0.9)))
	_boards = Node3D.new()
	add_child(_boards)
	for i in 4:
		_box(Vector3(0, 0.36, -0.75 + i * 0.56), Vector3(2.9, 0.07, 0.42), EnvMaterials.flat(DeepKit.TIMBER.lightened(0.12)), _boards)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.4, 2.4, 2.9)
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3(0, 1.2, 0)
	add_child(body)
	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.light_energy = 1.3
	_light.omni_range = 5.0
	_light.position = Vector3(1.4, 2.4, 1.2)
	add_child(_light)
	sign = HoloSign.make(DeepDungeon.NAME, "shard", COLOR.lightened(0.15), 2.8)
	sign.position = Vector3(0, 4.3, -0.4)
	sign.rotation = Vector3(HoloSign.LEAN, -rotation.y, 0)
	add_child(sign)
	refresh()


func _box(at: Vector3, size: Vector3, mat: Material, to: Node3D = self) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = at
	to.add_child(m)


func _piece(id: StringName, xf: Transform3D) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = String(id)
	m.mesh = DeepKit.mesh(id)
	m.transform = xf
	add_child(m)
	return m


func is_open() -> bool:
	return progress != null and progress.deep_open


## Re-reads whether the way down is known (the camp calls it whenever it is entered).
func refresh() -> void:
	if _lamp == null:
		return
	_lamp.visible = is_open()
	_light.visible = is_open()
	_dark_lamp.visible = not is_open()
	_boards.visible = not is_open()


func needs_button() -> bool:
	return is_open()


func prompt() -> String:
	return "go down into the Lantern Deep" if is_open() else "Boarded up. The way down starts under the Drowned Spire"


func interact(p: PlayerController) -> void:
	if is_open():
		used.emit(p)


func map_icon() -> String:
	return "door" if is_open() else ""
