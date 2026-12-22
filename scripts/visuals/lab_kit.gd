class_name LabKit
extends RefCounted
## The Aetherworks' kit (step 274): a research station left to rot, built in Blender from a script
## (tools/blender/build_lab_kit.py -> art/lab/<id>.glb). Inside pieces dress the Crucible (LabDressing),
## outside ones the Grounds (AetherworksField). The glb's material slots are names only; each is swapped
## here for a game material in the plan's palette (docs/PLAN-region3.md): verdigris enamel, steel, rust,
## worn ochre, and light only from the failing white-cyan lamps and the violet-white aether in the tanks.
## No red (danger) and no camp blue (safe).

const DIR := "res://art/lab/"
const INSIDE: Array[StringName] = [&"bench", &"bench_tipped", &"tank", &"tank_broken", &"server", &"server_fallen",
	&"console", &"gurney", &"lockers", &"drums", &"debris", &"pipes", &"cables", &"vent", &"window", &"lamp", &"post",
	&"vines", &"litter", &"floor_cable"]
const OUTSIDE: Array[StringName] = [&"face_windows", &"face_vents", &"face_shutter", &"container", &"barrier", &"chunk",
	&"silo", &"dish", &"mast", &"rooftop", &"dome"]
## Building faces, the size of FieldKit's cliff faces.
const FACES: Array[StringName] = [&"face_windows", &"face_vents", &"face_shutter"]

const PAINT := Color(0.46, 0.53, 0.49)
const STEEL := Color(0.19, 0.22, 0.215)
const CONCRETE := Color(0.39, 0.405, 0.38)
const RUST := Color(0.33, 0.195, 0.115)
const STRIPE := Color(0.52, 0.41, 0.17)
const VINE := Color(0.15, 0.25, 0.11)
const LAMP := Color(0.62, 0.9, 0.84)
const FLUID := Color(0.72, 0.62, 0.95)

const PROP_SHADER := "res://scripts/visuals/shaders/lab_prop.gdshader"
const LAMP_SHADER := "res://scripts/visuals/shaders/lab_lamp.gdshader"

static var _meshes := {}
static var _mats := {}


static func has(id: StringName) -> bool:
	return ResourceLoader.exists(DIR + String(id) + ".glb")


## The piece's mesh with the game's materials on its surfaces (cached).
static func mesh(id: StringName) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var src := _source(id)
	if src == null:
		return null
	for i in src.get_surface_count():
		var slot := src.surface_get_name(i)
		var orig := src.surface_get_material(i)
		if orig != null and orig.resource_name != "":
			slot = orig.resource_name
		src.surface_set_material(i, material(slot))
	_meshes[id] = src
	return src


## Worn paint, metal or concrete: `color` under grime, flaking and rust, in world space (so plain boxes wear too).
static func worn(color: Color, rust: float = 0.5, rough: float = 0.6, metal: float = 0.0) -> ShaderMaterial:
	return EnvMaterials.shader_material(PROP_SHADER, {"base_color": color, "rust_color": RUST, "rust": rust,
		"rough": rough, "metal": metal})


static func material(slot: String) -> Material:
	if _mats.has(slot):
		return _mats[slot]
	var m: Material
	match slot:
		"paint":
			m = worn(PAINT, 0.5)
		"steel":
			m = worn(STEEL, 0.45, 0.55, 0.3)
		"concrete":
			m = worn(CONCRETE, 0.15, 0.92)
		"rust":
			m = worn(RUST, 0.8, 0.9)
		"stripe":
			m = worn(STRIPE, 0.6, 0.75)
		"cable":
			m = EnvMaterials.flat(Color(0.05, 0.055, 0.055), Color.BLACK, 0.0, 0.7)
		"paper":
			m = EnvMaterials.flat(Color(0.46, 0.46, 0.4), Color.BLACK, 0.0, 1.0)
		"dark":
			m = EnvMaterials.flat(Color(0.022, 0.028, 0.03), Color.BLACK, 0.0, 0.5)
		"vine":
			var v := StandardMaterial3D.new()
			v.albedo_color = VINE
			v.roughness = 0.95
			v.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = v
		"pane":
			var g := StandardMaterial3D.new()
			g.albedo_color = Color(0.55, 0.74, 0.7, 0.24)
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.roughness = 0.25
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = g
		"fluid":
			m = EnvMaterials.flat(FLUID.darkened(0.55), FLUID, 0.55, 0.3)
		"lamp":
			m = EnvMaterials.shader_material(LAMP_SHADER, {"lamp_color": LAMP, "energy": 1.9, "dead_share": 0.4})
		"screen":
			m = EnvMaterials.shader_material(LAMP_SHADER, {"lamp_color": LAMP.darkened(0.25), "energy": 0.7, "dead_share": 0.45})
		_:
			m = worn(PAINT)
	_mats[slot] = m
	return m


## Triangles in a piece (for budgets and tests).
static func triangles(id: StringName) -> int:
	var m := mesh(id)
	if m == null:
		return 0
	var n := 0
	for i in m.get_surface_count():
		var arr := m.surface_get_arrays(i)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		@warning_ignore("integer_division")
		n += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


static func _source(id: StringName) -> ArrayMesh:
	if not has(id):
		push_warning("lab kit piece missing: %s" % id)
		return null
	var scene := (load(DIR + String(id) + ".glb") as PackedScene).instantiate()
	var found: ArrayMesh = null
	for n in scene.find_children("*", "MeshInstance3D", true, false) + [scene]:
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			found = (n as MeshInstance3D).mesh.duplicate() as ArrayMesh
			break
	scene.free()
	return found
