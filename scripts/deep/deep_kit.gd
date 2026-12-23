class_name DeepKit
extends RefCounted
## The Lantern Deep's mine kit (step 402, GDD 20): pieces built in Blender from a script
## (tools/blender/build_deep_kit.py -> art/deep/<id>.glb), their material slots swapped by name for the game's.
## Tarred timber, iron, cold brass and wet rock; the only light is a lamp's wick, deepglass and glowmoss.

const DIR := "res://art/deep/"
const PIECES: Array[StringName] = [&"frame", &"half_frame", &"cart", &"cart_wreck", &"crook_lamp", &"crook_lamp_lit",
	&"seam_a", &"seam_b", &"seam_c", &"seam_cracked", &"column", &"stalagmites", &"rubble", &"boulder", &"stores",
	&"tools", &"hoist", &"glowmoss", &"planks", &"lampstead", &"rail", &"ribs",
	&"lamp_bench", &"glowseed", &"blast_cap",
	&"gate_post", &"gate_post_lit", &"great_lamp", &"iron_scrap", &"gate_bars",      # step 435: LodeHall
	&"quartz_arch", &"quartz_half", &"quartz_column", &"quartz_cluster", &"quartz_chips", &"geode", &"quartz_log", &"quartz_fang",      # step 422: DeepBiome.SWAP
	&"rib_arch", &"rib_half", &"spine_column", &"tusks", &"bone_rubble", &"vertebra", &"ammonite", &"skull",
	&"door_leaf_l", &"door_leaf_r", &"door_jamb", &"door_lock", &"great_lamp_out",      # step 441: DrownedGate
	&"pipe_arch", &"pipe_half", &"pipe_column", &"pipe_steps", &"pipe_rubble", &"pipe_drum", &"pipe_log", &"pipe_organ", &"pipe_fist", &"pipe_vent"]      # step 446
const ROCK_SHADER := "res://scripts/visuals/shaders/deep_rock.gdshader"
const MOSS_SHADER := "res://scripts/visuals/shaders/glowmoss.gdshader"
const GLASS_SHADER := "res://scripts/visuals/shaders/deepglass.gdshader"
const QUARTZ_SHADER := "res://scripts/visuals/shaders/quartz.gdshader"
const TIMBER := Color(0.25, 0.185, 0.125)
const TAR := Color(0.055, 0.05, 0.045)
const BRASS := Color(0.66, 0.45, 0.2)
const WICK := Color(1.0, 0.62, 0.24)
const GLASS := Color(0.22, 1.0, 0.72)
const MOSS := Color(0.62, 0.86, 0.34)

## The biome whose stone loose rock is cut from: DeepSegment sets it before it builds, and puts it back when it goes.
static var biome := DeepBiome.WORKINGS
static var _meshes := {}
static var _mats := {}


static func has(id: StringName) -> bool:
	return ResourceLoader.exists(DIR + String(id) + ".glb")


## The piece's mesh with the game's materials on its surfaces (cached).
static func mesh(id: StringName) -> ArrayMesh:
	var key := [id, biome]
	if _meshes.has(key):
		return _meshes[key]
	if not has(id):
		push_warning("deep kit piece missing: %s" % id)
		return null
	var scene := (load(DIR + String(id) + ".glb") as PackedScene).instantiate()
	var found: ArrayMesh = null
	for n in scene.find_children("*", "MeshInstance3D", true, false) + [scene]:
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			found = (n as MeshInstance3D).mesh.duplicate() as ArrayMesh
			break
	scene.free()
	if found == null:
		return null
	for i in found.get_surface_count():
		var slot := found.surface_get_name(i)
		var orig := found.surface_get_material(i)
		if orig != null and orig.resource_name != "":
			slot = orig.resource_name
		found.surface_set_material(i, material(slot))
	_meshes[key] = found
	return found


static func material(slot: String) -> Material:
	var key := [slot, biome]
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match slot:
		"timber":
			m = _worn(TIMBER, TAR, 0.75, 0.78)
		"endgrain":
			m = _worn(Color(0.47, 0.35, 0.22), TAR, 0.35, 0.9)
		"iron":
			m = _worn(Color(0.15, 0.15, 0.16), LabKit.RUST, 0.7, 0.5, 0.45)
		"shell":      # the Drowned Gate's beetle: beaten copper the sea has turned
			m = _worn(Color(0.15, 0.22, 0.19), Color(0.40, 0.25, 0.12), 0.46, 0.34, 0.65)
		"scrap":      # what the lode wears and throws: scoured by its pull, so it shows on a dark back
			m = _worn(Color(0.52, 0.5, 0.47), Color(0.5, 0.2, 0.07), 0.5, 0.42, 0.5)
		"brass":
			m = _worn(BRASS, Color(0.16, 0.24, 0.19), 0.45, 0.36, 0.7)   # verdigris in its flakes
		"rock":
			m = rock(0.0)
		"glass":
			m = EnvMaterials.shader_material(GLASS_SHADER, {"glow_color": GLASS})
		"moss":
			m = EnvMaterials.shader_material(MOSS_SHADER, {"moss_color": MOSS})
		"canvas":
			m = _worn(Color(0.42, 0.36, 0.27), TAR, 0.4, 0.95)
		"rope":
			m = EnvMaterials.flat(Color(0.42, 0.33, 0.2), Color.BLACK, 0.0, 1.0)
		"quartz":
			m = EnvMaterials.shader_material(QUARTZ_SHADER, {})
		"bone":
			m = _worn(Color(0.66, 0.59, 0.45), Color(0.2, 0.17, 0.12), 0.4, 0.7)
		"wick":
			m = EnvMaterials.flat(WICK.darkened(0.4), WICK, 3.2, 0.5)
		"globe":
			m = EnvMaterials.shader_material("res://scripts/visuals/shaders/lode_lamp.gdshader", {"power": 1.25})
		"pane":
			var g := StandardMaterial3D.new()
			g.albedo_color = Color(0.5, 0.42, 0.28, 0.35)
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.roughness = 0.2
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = g
		_:
			m = EnvMaterials.flat(Color(0.012, 0.014, 0.018), Color.BLACK, 0.0, 0.3)
	_mats[key] = m
	return m


## The mine's stone: `seams` is how much deepglass threads its faces (0 on loose rock).
static func rock(seams: float) -> ShaderMaterial:
	var look := {"seam_share": seams}
	look.merge(DeepBiome.ROCK[biome])
	return EnvMaterials.shader_material(ROCK_SHADER, look)


static func _worn(color: Color, under: Color, wear: float, rough: float, metal: float = 0.0) -> ShaderMaterial:
	return EnvMaterials.shader_material(LabKit.PROP_SHADER, {"base_color": color, "rust_color": under, "rust": wear,
		"rough": rough, "metal": metal})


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
