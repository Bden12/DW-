class_name SpireKit
extends RefCounted
## The Drowned Spire's wall kit (GDD 21 §3 E3): a wall section with trim, a broken variant, a pillar,
## an arch, rubble, chains and kelp, built in Blender from a script (tools/blender/build_spire_kit.py
## -> art/spire/<id>.glb). The glb's material slots are names only; each is swapped here for the
## dungeon's own material from its theme dictionary (DrownedSpire.DRESSING):
##   wall  the wall shader   trim  the trim stone   kelp  the theme's weed (two-sided)
##   iron  dark metal        glow  the theme's aether vein
## Pieces are repeated through DungeonDressing's batches (one MultiMesh per piece), never with collision.

const DIR := "res://art/spire/"
const IDS: Array[StringName] = [&"wall_trim", &"wall_broken", &"pillar", &"arch", &"rubble", &"chain", &"kelp"]
## Wall pieces are 4.9 m long; scaled to fit between the pilasters of a 5 m cell.
const WALL_FIT := 0.85

static var _sources := {}
static var _meshes := {}


static func has(id: StringName) -> bool:
	return ResourceLoader.exists(DIR + String(id) + ".glb")


## The piece's mesh with the dungeon's materials on its surfaces (cached per id and theme).
static func mesh(id: StringName, theme: Dictionary) -> ArrayMesh:
	var key := "%s%s%s" % [id, theme.wall, theme.vein]
	if _meshes.has(key):
		return _meshes[key]
	var src := _source(id)
	if src == null:
		return null
	var m := src.duplicate() as ArrayMesh
	for i in m.get_surface_count():
		var slot := m.surface_get_name(i)
		var orig := src.surface_get_material(i)
		if orig != null and orig.resource_name != "":
			slot = orig.resource_name
		m.surface_set_material(i, material(slot, theme))
	_meshes[key] = m
	return m


static func material(slot: String, theme: Dictionary) -> Material:
	match slot:
		"wall":
			return EnvMaterials.stone_wall(theme.wall, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT)
		"trim":
			return EnvMaterials.stone_wall(theme.trim, theme.moss, theme.vein, LevelGeometry.WALL_HEIGHT + 0.6, 0.0)
		"kelp":
			var km := StandardMaterial3D.new()
			km.albedo_color = (theme.weed as Color).darkened(0.1)
			km.roughness = 0.85
			km.cull_mode = BaseMaterial3D.CULL_DISABLED
			return km
		"iron":
			return EnvMaterials.flat(Color(0.12, 0.12, 0.13), Color.BLACK, 0.0, 0.55, 0.6)
		"glow":
			return EnvMaterials.flat((theme.vein as Color).darkened(0.3), theme.vein, 2.0, 0.4)
	return EnvMaterials.flat(theme.wall)


## Triangles in a piece (for budgets and tests).
static func triangles(id: StringName) -> int:
	var src := _source(id)
	if src == null:
		return 0
	var n := 0
	for i in src.get_surface_count():
		var arr := src.surface_get_arrays(i)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		@warning_ignore("integer_division")
		n += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


static func _source(id: StringName) -> ArrayMesh:
	if _sources.has(id):
		return _sources[id]
	var path := DIR + String(id) + ".glb"
	if not ResourceLoader.exists(path):
		push_warning("spire kit piece missing: " + path)
		return null
	var scene := (load(path) as PackedScene).instantiate()
	var found: ArrayMesh = null
	var stack: Array[Node] = [scene]
	while not stack.is_empty() and found == null:
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			found = (n as MeshInstance3D).mesh
		stack.append_array(n.get_children())
	scene.free()
	_sources[id] = found
	return found
