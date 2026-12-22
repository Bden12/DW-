class_name SkyKit
extends RefCounted
## The Skyreach Isles' look kit (step 299, plan row R4-05): natural celestial wild, built in Blender from a
## script (tools/blender/build_sky_kit.py -> art/sky/<id>.glb). The glb's material slots are names only; each
## is swapped here for a game material in the plan's palette (docs/PLAN-region4.md): sunlit white stone, cool
## grey-white strata, gold seams and crystal, pale high turf, pale bark, star-glass, a cloud sea and aurora.
## Light comes only from aether: the gold seams, the crystals' faint inner glow, the aurora, and the blue-white
## star-anchor glyph (blue = safe). Material colours are plain sRGB, as in LabKit; per-instance foliage tints
## (MultiMesh colours) must go through `srgb_to_linear`. No red (danger) and no tech look. The approved lighting is untouched.

const DIR := "res://art/sky/"
const TERRAIN: Array[StringName] = [&"isle_rock", &"isle_spire", &"isle_cliff", &"vein_crystal"]
const TREES: Array[StringName] = [&"star_tree_a", &"star_tree_b", &"star_sapling"]
const OTHER: Array[StringName] = [&"star_anchor", &"cloud_bank", &"aurora_curtain"]

const STONE := Color(0.8, 0.79, 0.74)
const STONE_SHADE := Color(0.52, 0.55, 0.62)
const VEIN := Color(1.0, 0.74, 0.28)
const CRYSTAL := Color(1.0, 0.9, 0.6)
const TURF := Color(0.5, 0.63, 0.38)
const TRUNK := Color(0.7, 0.64, 0.54)
const GLASS := Color(0.93, 0.88, 0.7)
const GLYPH := Color(0.62, 0.86, 1.0)

const CLOUD_SHADER := "res://scripts/visuals/shaders/sky_cloud.gdshader"
const AURORA_SHADER := "res://scripts/visuals/shaders/sky_aurora.gdshader"
## The deep starry sky under the isles (step 349): what shows between them, far below the cloud banks.
const VOID_SHADER := "res://scripts/visuals/shaders/sky_void.gdshader"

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


static func material(slot: String) -> Material:
	if _mats.has(slot):
		return _mats[slot]
	var m: Material
	match slot:
		"stone":
			m = EnvMaterials.flat(STONE, Color.BLACK, 0.0, 0.85)
		"stone_shade":
			m = EnvMaterials.flat(STONE_SHADE, Color.BLACK, 0.0, 0.9)
		"vein":
			m = EnvMaterials.flat(VEIN.darkened(0.3), VEIN, 0.9, 0.35)
		"crystal":
			var c := StandardMaterial3D.new()
			c.albedo_color = Color(CRYSTAL.r, CRYSTAL.g, CRYSTAL.b, 0.8)
			c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			c.roughness = 0.12
			c.emission_enabled = true
			c.emission = VEIN
			c.emission_energy_multiplier = 0.45
			m = c
		"turf":
			m = EnvMaterials.flat(TURF, Color.BLACK, 0.0, 1.0)
		"trunk":
			m = EnvMaterials.flat(TRUNK, Color.BLACK, 0.0, 0.9)
		"glass":
			var g := StandardMaterial3D.new()
			g.albedo_color = Color(GLASS.r, GLASS.g, GLASS.b, 0.7)
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			g.roughness = 0.18
			g.metallic_specular = 0.8
			g.cull_mode = BaseMaterial3D.CULL_DISABLED
			g.emission_enabled = true
			g.emission = GLASS
			g.emission_energy_multiplier = 0.12
			m = g
		"glyph":
			m = EnvMaterials.flat(GLYPH.darkened(0.4), GLYPH, 1.6, 0.3)
		"cloud":
			m = EnvMaterials.shader_material(CLOUD_SHADER, {})
		"aurora":
			m = EnvMaterials.shader_material(AURORA_SHADER, {})
		"void":
			m = EnvMaterials.shader_material(VOID_SHADER, {})
		_:
			m = EnvMaterials.flat(STONE)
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
		push_warning("sky kit piece missing: %s" % id)
		return null
	var scene := (load(DIR + String(id) + ".glb") as PackedScene).instantiate()
	var found: ArrayMesh = null
	for n in scene.find_children("*", "MeshInstance3D", true, false) + [scene]:
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			found = (n as MeshInstance3D).mesh.duplicate() as ArrayMesh
			break
	scene.free()
	return found
