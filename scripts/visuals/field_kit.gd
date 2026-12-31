class_name FieldKit
extends RefCounted
## Saltmere's environment kit (GDD 21 §3 E1, E2): cliff faces, boulders in three sizes and the
## Drowned Spire's gate front, built in Blender from a script (tools/blender/build_field_props.py
## -> art/field/<id>.glb). The glb's material slots are names only; each is swapped here for the
## field's own material from the area's theme, so the rock keeps the cliff shader (grass on the
## gentle ground, strata on the steep) and the gate's stone the Spire's dark stone with aether veins:
##   rock  cliff shader   stone  the old kingdom's stone   kelp  dark green fronds (two-sided)
##   glow  aether blue    dark   the doorway's recess
## Pieces drawn many times go through FieldArea's `_add` (one MultiMesh per piece and material).

const DIR := "res://art/field/"
const IDS: Array[StringName] = [&"boulder_s", &"boulder_m", &"boulder_l", &"cliff_a", &"cliff_b",
	&"cliff_c", &"spire_gate", &"waystone"]
const BOULDERS: Array[StringName] = [&"boulder_s", &"boulder_m", &"boulder_l"]
const CLIFFS: Array[StringName] = [&"cliff_a", &"cliff_b", &"cliff_c"]
## Step 629: broken crags with ledges and baked light, for a theme that names them (`cliffs`): Saltmere.
const CRAGS: Array[StringName] = [&"crag_a", &"crag_b", &"crag_c", &"crag_d"]
const RIMS: Array[StringName] = [&"rim_a", &"rim_b"]     # a chasm's broken edge
## Height and width of a cliff face piece at scale 1 (x -5..5, y 0..9; z = 0 is its back plane).
const CLIFF_W := 10.0
const CLIFF_H := 9.0
const GLOW := Color(0.45, 0.8, 1.0)
## Vegetation (tools/blender/build_vegetation.py): trees with a bark and a leaf surface, grass tufts.
## Not in IDS (those are the Saltmere kit's solid pieces); FieldArea places them through `part`.
const TREES: Array[StringName] = [&"tree_a", &"tree_b", &"tree_c"]
const TUFTS: Array[StringName] = [&"tuft_a", &"tuft_b", &"tuft_c"]
## Step 628, Saltmere's moor: low patches of grass (`grass`), and heather and gorse (green in `grass`, flowers in `cap`).
const SWARDS: Array[StringName] = [&"sward_a", &"sward_b"]
const MOOR: Array[StringName] = [&"heather", &"gorse"]
## Step 634, Saltmere's trees, bent by the sea wind towards +x: `bark`, a dark core (`leaf`, it casts the shadow) and `leaves`.
const WIND_TREES: Array[StringName] = [&"wind_tree_a", &"wind_tree_b", &"wind_tree_c"]
## Step 640, Gloamfen: bent trees hung with moss (same slots; the moss hangs from `leaves`), moss cushions and sedge.
const FEN_TREES: Array[StringName] = [&"fen_tree_a", &"fen_tree_b", &"fen_tree_c"]
## Step 656, the Skyreach: trees of star-glass leaves (`bark`, `leaf`, `leaves`; SkyKit's colours).
const STAR_TREES: Array[StringName] = [&"star_leaf_a", &"star_leaf_b"]
const FEN_MOOR: Array[StringName] = [&"moss", &"sedge"]
const TALL: Array[StringName] = [&"fern", &"drygrass", &"reed"]
## Gloamfen's swamp kit (step 142): dead cypress-like trees with hanging moss (a theme's `trees`
## replaces TREES), glowcaps (stem in `grass`, light in `cap`), lily pads, cattails (vegetation), and
## the stilt huts, half-sunk logs and stumps (solid pieces: wood, bark, thatch, moss slots).
const SWAMP_TREES: Array[StringName] = [&"swamp_tree_a", &"swamp_tree_b"]
## Glowcaps: sickly yellow-green light whose lit pixel stays under the glow threshold (1.4), so they
## read bright but never bloom; bloom stays on aether.
const GLOWCAP := Color(0.75, 0.95, 0.35)
const GLOWCAP_ENERGY := 0.55

static var _sources := {}
static var _meshes := {}
static var _mats := {}


static func has(id: StringName) -> bool:
	return ResourceLoader.exists(DIR + String(id) + ".glb")


## The piece's mesh with the game's materials on its surfaces (cached per id and theme).
static func mesh(id: StringName, theme: Dictionary) -> ArrayMesh:
	var key := "%s%s%s" % [id, theme.get("rock", ""), theme.get("relief", "")]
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


## One surface of a piece as a mesh of its own (a tree's bark or leaves), so each part can be
## drawn in its own MultiMesh with its own tint. Null if the piece or slot is missing.
static func part(id: StringName, slot: String) -> ArrayMesh:
	var key := "%s/%s" % [id, slot]
	if _meshes.has(key):
		return _meshes[key]
	var src := _source(id)
	var out: ArrayMesh = null
	if src != null:
		for i in src.get_surface_count():
			var mat := src.surface_get_material(i)
			var name := src.surface_get_name(i)
			if mat != null and mat.resource_name != "":
				name = mat.resource_name
			if name == slot:
				out = ArrayMesh.new()
				out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, src.surface_get_arrays(i))
				break
	_meshes[key] = out
	return out


## The game material for a slot name (cached per theme).
static func material(slot: String, theme: Dictionary) -> Material:
	var key := "%s%s%s%s" % [slot, theme.get("rock", ""), theme.get("ruin", ""), theme.get("relief", "")]
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match slot:
		"rock":
			m = EnvMaterials.cliff(theme.rock, theme.strata, theme.cliff_grass, theme.get("cliff_style", 0),
				theme.get("relief", Rect2()))
		"stone":
			m = EnvMaterials.stone_wall(theme.ruin, theme.cliff_grass, theme.vein, 20.0, 0.1)
		"monolith":
			m = EnvMaterials.shader_material(EnvMaterials.MONOLITH, {"stone_color": theme.get("ruin", Color(0.3, 0.33, 0.38)).darkened(0.1),
				"moss_color": theme.cliff_grass, "vein_color": theme.vein})
		"kelp":
			var km := StandardMaterial3D.new()
			km.albedo_color = Color(0.12, 0.3, 0.15)
			km.roughness = 0.85
			km.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = km
		"glow":
			m = EnvMaterials.flat(GLOW, GLOW, 2.4)
		"wood":
			m = EnvMaterials.flat(theme.get("wood", Color(0.4, 0.3, 0.2)))
		"bark":
			m = EnvMaterials.bark(theme.get("bark", Color(0.25, 0.2, 0.15)))
		"thatch":
			m = EnvMaterials.flat((theme.get("reeds", Color(0.4, 0.4, 0.25)) as Color).darkened(0.3))
		"moss":
			m = EnvMaterials.flat(theme.get("cliff_grass", Color(0.2, 0.3, 0.15)))
		"cap":
			m = EnvMaterials.flat(GLOWCAP.darkened(0.55), GLOWCAP, GLOWCAP_ENERGY)
		"dark":
			m = EnvMaterials.flat(Color(0.03, 0.04, 0.05), Color.BLACK, 0.0, 0.8, 0.0)
		_:
			m = EnvMaterials.flat(theme.get("ruin", Color(0.4, 0.4, 0.4)))
	_mats[key] = m
	return m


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
		push_warning("field kit piece missing: " + path)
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
