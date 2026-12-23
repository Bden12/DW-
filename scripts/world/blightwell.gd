class_name Blightwell
extends Interactable
## The camp's Blightwell (GDD 06, step 398): where gear is corrupted. A device like the Distortion Engine, not a
## stall, so nobody keeps it: an eight-sided well of soured aether, held in by four leaning clamps, with a jagged
## shard of it hanging over the pool. It stands on the Services street, across from the Forge (GameMenus.open_corruption).
## Violet, the colour of a corruption's twist (ForgeFlourish), never red: the well itself can't hurt you.

const COLOR := Color(0.66, 0.34, 0.95)
const PALE := Color(0.97, 0.88, 1.0)

var sign: HoloSign
var _shard: Node3D
var _light: OmniLight3D
var _t := 0.0


func _ready() -> void:
	talk_range = 2.9
	var alloy := EnvMaterials.flat(Color(0.36, 0.4, 0.46))
	var trim := EnvMaterials.flat(Color(0.2, 0.22, 0.26))
	var glow := EnvMaterials.flat(COLOR, COLOR, 1.5)
	var pool := EnvMaterials.flat(COLOR.darkened(0.72), COLOR, 0.12)   # dark and deep, so the shard reads over it
	_drum(0.12, 1.75, 1.85, 0.24, trim)
	_drum(0.58, 1.15, 1.35, 0.7, alloy)
	_drum(0.97, 1.3, 1.22, 0.1, trim)
	_drum(1.0, 0.98, 0.98, 0.1, pool)   # the pool, just proud of the rim
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / 4.0 + PI / 4
		add_child(arm)
		_box(arm, Vector3(0, 0.75, 1.42), Vector3(0.34, 1.5, 0.3), trim, 0.0)
		_box(arm, Vector3(0, 1.8, 1.18), Vector3(0.24, 0.95, 0.22), alloy, -0.5)
		_box(arm, Vector3(0, 2.2, 0.93), Vector3(0.16, 0.16, 0.2), glow, -0.5)
	_shard = Node3D.new()
	_shard.name = "Shard"
	add_child(_shard)
	# Jagged on purpose: a long splinter and three short ones, none of them straight.
	for s in [[Vector3.ZERO, 0.26, 1.15, Vector3(0.12, 0, 0.1)], [Vector3(0.2, -0.16, 0.05), 0.15, 0.62, Vector3(0.2, 0, -0.6)],
			[Vector3(-0.17, 0.08, 0.1), 0.13, 0.55, Vector3(0.45, 0, 0.55)], [Vector3(0.0, -0.1, -0.2), 0.12, 0.5, Vector3(-0.65, 0, 0.1)]]:
		_splinter(s[0], s[1], s[2], s[3], glow)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.6
	shape.height = 2.2
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3(0, 1.1, 0)
	add_child(body)
	sign = HoloSign.make("Blightwell", "corrupt", COLOR.lightened(0.15), 2.8)
	sign.position = Vector3(0, 3.6, -0.4)
	sign.rotation = Vector3(HoloSign.LEAN, -rotation.y, 0)
	add_child(sign)
	_light = OmniLight3D.new()
	_light.light_color = COLOR
	_light.omni_range = 4.0
	_light.position = Vector3(0, 1.7, 0)
	add_child(_light)
	DistortFx.well(self, PALE, COLOR)
	_process(0.0)


func _drum(y: float, top: float, bottom: float, height: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 8
	c.rings = 1
	_mesh(self, c, Vector3(0, y, 0), mat)


func _box(parent: Node3D, at: Vector3, size: Vector3, mat: Material, lean: float) -> void:
	var b := BoxMesh.new()
	b.size = size
	_mesh(parent, b, at, mat).rotation.x = lean


## A thin crystal: two cones base to base, the lower one longer.
func _splinter(at: Vector3, radius: float, length: float, tilt: Vector3, mat: Material) -> void:
	var pivot := Node3D.new()
	pivot.position = at
	pivot.rotation = tilt
	_shard.add_child(pivot)
	for up in [true, false]:
		var h := length * (0.4 if up else 0.6)
		var c := CylinderMesh.new()
		c.top_radius = 0.0 if up else radius
		c.bottom_radius = radius if up else 0.0
		c.height = h
		c.radial_segments = 5
		c.rings = 1
		_mesh(pivot, c, Vector3(0, h * (0.5 if up else -0.5), 0), mat)


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	parent.add_child(m)
	return m


## The shard turns and bobs unevenly, and the light breathes with it: held, not at rest.
func _process(delta: float) -> void:
	_t += delta
	if _shard:
		_shard.rotation.y = _t * 0.5 + 0.35 * sin(_t * 1.3)
		_shard.position.y = 2.0 + 0.07 * sin(_t * 1.7) + 0.03 * sin(_t * 4.1)
	if _light:
		_light.light_energy = 0.6 + 0.15 * sin(_t * 1.7)


func prompt() -> String:
	return sleep_line if asleep() else "corrupt an item"


func map_icon() -> String:
	return "" if asleep() else "shop"
