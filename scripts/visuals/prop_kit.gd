class_name PropKit
extends RefCounted
## The camp's prop kit (GDD 21 §2 C1): hard-surface pieces built in Blender from a script
## (tools/blender/build_props.py -> art/props/<id>.glb). The glb's material slots are names only;
## each is swapped here for the game's own material, so the alloy keeps the world-space panel
## shader of the camp (art README 6, Camp) and a stall's colour comes from data:
##   alloy / alloy_dark  tech_panel plating     trim   dark caps and posts
##   glow                aether blue light      accent the stall's colour, lit
##   cloth               the awning (the stall's colour, dulled)
##   crystal             clear aether crystal   dark   recesses and vents
##   plate, wood, canvas, brass, stone, leather        the stalls' own, warm against the deck (step 310)
##   lamp                the stall's colour, softly lit (wide surfaces)   water   a lit pool
## Pieces drawn many times (kerbs, plates, crates, conduits) go through `multi`, one MultiMesh
## per piece, so they cost a draw call per material however many there are.

const DIR := "res://art/props/"
const IDS: Array[StringName] = [&"deck_plate", &"deck_kerb", &"deck_vent", &"crate_small",
	&"crate_long", &"canister", &"conduit", &"conduit_box", &"holo_frame", &"holo_rail", &"stall_disk_shop",
	&"stall_chip_shop", &"stall_armory", &"stall_arms_dealer", &"stall_forge", &"stall_evolution",
	&"stall_modes", &"stall_shardkeeper", &"stall_curio", &"disk_holo", &"shrine_crystal", &"mode_halo",
	&"vault_wheel", &"curio_orb", &"portal_ring", &"chest_body", &"chest_lid"]
const GLOW := Color(0.3, 0.75, 1.0)
const ALLOY := Color(0.56, 0.6, 0.66)
const ALLOY_DARK := Color(0.36, 0.4, 0.46)
const TRIM := Color(0.2, 0.22, 0.26)

static var _meshes := {}
static var _mats := {}


static func has(id: StringName) -> bool:
	return ResourceLoader.exists(DIR + String(id) + ".glb")


## The piece's mesh with the game's materials on its surfaces (cached per id and accent).
static func mesh(id: StringName, accent: Color = GLOW) -> ArrayMesh:
	var key := "%s%s" % [id, accent]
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
		m.surface_set_material(i, material(slot, accent))
	_meshes[key] = m
	return m


## One piece, placed under parent. Shadows on unless asked (small trim pieces skip them).
static func place(parent: Node3D, id: StringName, xf: Transform3D, accent: Color = GLOW, shadow := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = String(id)
	mi.mesh = mesh(id, accent)
	mi.transform = xf
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Many copies of one piece as a single MultiMesh (transforms in parent space).
static func multi(parent: Node3D, id: StringName, xfs: Array, accent: Color = GLOW, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh(id, accent)
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "%s_x%d" % [id, xfs.size()]
	mmi.multimesh = mm
	if not shadow:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


## The game material for a slot name (cached).
static func material(slot: String, accent: Color = GLOW) -> Material:
	var key := slot + ("%s" % accent if slot in ["accent", "cloth", "lamp"] else "")
	if _mats.has(key):
		return _mats[key]
	var m: Material
	match slot:
		"alloy":
			m = EnvMaterials.tech_panel(ALLOY, ALLOY_DARK, GLOW, 1.0, 0.0, 0.0, 0.45)
		"alloy_dark":
			m = EnvMaterials.tech_panel(Color(0.42, 0.46, 0.52), Color(0.3, 0.33, 0.38), GLOW, 1.0, 0.0, 0.0, 0.5)
		"trim":
			m = EnvMaterials.flat(TRIM, Color.BLACK, 0.0, 0.4, 0.2)
		"glow":
			m = EnvMaterials.flat(GLOW, GLOW, 2.6)
		"accent":
			m = EnvMaterials.flat(accent, accent, 1.8)
		"cloth":
			# Canvas in the stall's colour, dulled and darkened so the glow stays on the edge.
			var c := accent.lerp(Color(0.45, 0.47, 0.5), 0.3).darkened(0.12)
			m = EnvMaterials.flat(c, Color.BLACK, 0.0, 0.95, 0.0)
		"crystal":
			var cm := StandardMaterial3D.new()
			cm.albedo_color = Color(0.6, 0.88, 1.0, 0.75)
			cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cm.emission_enabled = true
			cm.emission = GLOW
			cm.emission_energy_multiplier = 1.6
			cm.roughness = 0.1
			cm.metallic_specular = 0.9
			m = cm
		"meteor":
			# Scorched meteoric iron: near-black with a warm cast, a little metal in it.
			m = EnvMaterials.flat(Color(0.12, 0.115, 0.14), Color.BLACK, 0.0, 0.7, 0.5)
		"lamp":
			# The stall's colour on anything wider than a strip: lit, but never washed out to white.
			m = EnvMaterials.flat(accent.darkened(0.25), accent, 0.55)
		"water":
			m = EnvMaterials.flat(Color(0.08, 0.3, 0.5), GLOW, 0.45, 0.08)
		"plate":
			# Clean painted metal: the stalls' bodies, without the deck's world-space seams.
			m = EnvMaterials.flat(Color(0.5, 0.53, 0.57), Color.BLACK, 0.0, 0.38, 0.25)
		"wood":
			m = EnvMaterials.flat(Color(0.4, 0.27, 0.17), Color.BLACK, 0.0, 0.7, 0.0)
		"canvas":
			m = EnvMaterials.flat(Color(0.8, 0.77, 0.69), Color.BLACK, 0.0, 0.95, 0.0)
		"brass":
			m = EnvMaterials.flat(Color(0.6, 0.47, 0.28), Color.BLACK, 0.0, 0.35, 0.45)
		"stone":
			m = EnvMaterials.flat(Color(0.42, 0.44, 0.48), Color.BLACK, 0.0, 0.8, 0.0)
		"leather":
			m = EnvMaterials.flat(Color(0.3, 0.19, 0.13), Color.BLACK, 0.0, 0.75, 0.0)
		"dark":
			m = EnvMaterials.flat(Color(0.05, 0.06, 0.08), Color.BLACK, 0.0, 0.8, 0.0)
		_:
			m = EnvMaterials.flat(ALLOY)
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
	var path := DIR + String(id) + ".glb"
	if not ResourceLoader.exists(path):
		push_warning("prop missing: " + path)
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
	return found
