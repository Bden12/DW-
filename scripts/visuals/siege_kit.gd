class_name SiegeKit
extends RefCounted
## The sieges' kit (GDD 19, step 413): the plinth and the wards, built in Blender from a script
## (tools/blender/build_siege_kit.py -> art/siege/<id>.glb). A file holds several named parts, asked for as
## "<id>/<part>" (a ward's t1, t2 and forks, each with a "<state>_head" that turns). The glb's material slots
## are names only; each is swapped here for a game material. Wards are pale stone, silver and crystal lit in
## their own blue-white tint (friendly); red stays with the Rotbloom.
## Step 414: the Rotbloom (maw, heart, sacs, cache husk, sap). Its `tint` picks a palette: ROT, or VENOM for region 2's Blight.
## Step 415: the Lockdown Siege (region 3), in LabKit's worn enamel, steel and ochre, lit amber (AMBER).
## Everything that asks for a part keeps its old primitive look for when the kit is missing (`has` is false).

const DIR := "res://art/siege/"
const PIECES: Array[StringName] = [&"plinth", &"ward_frost", &"ward_spark", &"ward_ember", &"ward_thorn", &"ward_beacon",
	&"ward_sentinel", &"crust", &"rot_maw", &"rot_heart", &"rot_cache", &"sap_pod",
	&"door_core", &"drop_pod", &"lane_fence", &"fence_switch", &"lab_hatch", &"lab_cache"]
const FIRE_SHADER := "res://scripts/visuals/shaders/ward_fire.gdshader"
const ROT_SHADER := "res://scripts/visuals/shaders/rot_skin.gdshader"
const LANE_SHADER := "res://scripts/visuals/shaders/root_lane.gdshader"
const RUNE := Color(0.3, 0.65, 1.0)
const ROT := Color(0.55, 0.8, 0.25)
const VENOM := Color(0.72, 0.4, 0.85)
const AMBER := Color(1.0, 0.66, 0.2)   # the lab's armed machines (LaneFence.BEAM)
const SAP := Color(0.62, 0.92, 0.3)
const THROAT := Color(1.0, 0.36, 0.1)
const CLEAR := Color(0.55, 0.85, 1.0)   # a clean lane's crystal
const STONE := Color(0.5, 0.52, 0.56)
const STONE_DARK := Color(0.27, 0.29, 0.33)
const LICHEN := Color(0.25, 0.29, 0.2)

## False brings the primitives back (tests of the fallback, before / after renders).
static var use_art := true
const TINTED := ["crystal", "glow", "fire", "charge", "leaf", "rot", "petal", "vein", "sac", "throat", "core"]
static var _veil: StandardMaterial3D
static var _files := {}    # id -> {part name: ArrayMesh}
static var _meshes := {}
static var _mats := {}


static func has(key: String) -> bool:
	return use_art and ResourceLoader.exists(DIR + key.get_slice("/", 0) + ".glb") and _parts(key.get_slice("/", 0)).has(key.get_slice("/", 1))


## A part's mesh with the game's materials on its surfaces (cached per part and tint).
static func mesh(key: String, tint: Color = RUNE) -> ArrayMesh:
	var id := "%s%s" % [key, tint]
	if _meshes.has(id):
		return _meshes[id]
	if not has(key):
		return null
	var m := (_parts(key.get_slice("/", 0))[key.get_slice("/", 1)] as ArrayMesh).duplicate() as ArrayMesh
	for i in m.get_surface_count():
		var slot := m.surface_get_name(i)
		var orig := m.surface_get_material(i)
		if orig != null and orig.resource_name != "":
			slot = orig.resource_name
		m.surface_set_material(i, material(slot, tint))
	_meshes[id] = m
	return m


## One part as a node under `parent` (null when the kit is missing: the caller builds its primitives).
static func place(parent: Node3D, key: String, tint: Color = RUNE, shadow := true) -> MeshInstance3D:
	var m := mesh(key, tint)
	if m == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = key.get_slice("/", 1)
	mi.mesh = m
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## The game material for a slot name (cached; the lit slots also by tint).
static func material(slot: String, tint: Color = RUNE) -> Material:
	var key := slot + ("%s" % tint if slot in TINTED else "")
	if _mats.has(key):
		return _mats[key]
	var m: Material
	var venom := tint == VENOM
	match slot:
		"stone":
			m = _worn(STONE, LICHEN, 0.45, 0.9)
		"stone_dark":
			m = _worn(STONE_DARK, LICHEN, 0.3, 0.9)
		"rune":
			m = EnvMaterials.flat(RUNE * 0.7, RUNE, 1.5)
		"silver":
			m = _worn(Color(0.6, 0.66, 0.74), Color(0.3, 0.36, 0.4), 0.3, 0.35, 0.3)
		"brass":
			m = _worn(Color(0.68, 0.5, 0.25), Color(0.2, 0.32, 0.28), 0.35, 0.36, 0.3)
		"crystal":
			m = EnvMaterials.shader_material(DeepKit.GLASS_SHADER, {"glow_color": tint, "glass_color": tint * 0.62, "energy": 1.35})
		"glow":
			m = EnvMaterials.flat(tint * 0.45, _deep(tint), 1.15)
		"fire":
			m = EnvMaterials.shader_material(FIRE_SHADER, {"tint": tint})
		"charge":
			m = EnvMaterials.shader_material(FIRE_SHADER, {"tint": tint, "lick": 0.0})
		"bark":
			m = _worn(Color(0.46, 0.48, 0.38), Color(0.2, 0.24, 0.17), 0.7, 0.85)
		"leaf":
			m = EnvMaterials.flat(Color(0.24, 0.48, 0.36), tint * 0.5, 0.35)
		"cloth":
			var c := StandardMaterial3D.new()
			c.albedo_color = Color(0.12, 0.3, 0.62)
			c.roughness = 0.95
			c.cull_mode = BaseMaterial3D.CULL_DISABLED
			m = c
		"mail":
			m = _worn(Color(0.2, 0.29, 0.42), Color(0.12, 0.16, 0.22), 0.35, 0.45, 0.25)
		"rot":
			m = rot(Color(0.13, 0.1, 0.15), Color(0.32, 0.27, 0.3)) if venom else rot(Color(0.11, 0.17, 0.055), Color(0.34, 0.38, 0.17))
		"petal":   # the inside of the flesh
			m = rot(Color(0.34, 0.14, 0.3), Color(0.55, 0.36, 0.5), 1.4) if venom else rot(Color(0.36, 0.15, 0.13), Color(0.58, 0.42, 0.3), 1.4)
		"vein":
			m = rot(Color(0.2, 0.32, 0.12), Color(0.36, 0.5, 0.2), 2.0) if venom else rot(Color(0.2, 0.07, 0.2), Color(0.36, 0.16, 0.32), 2.0)
		"sac":
			m = (rot(Color(0.3, 0.17, 0.4), Color(0.45, 0.62, 0.28), 1.3, Color(0.55, 0.85, 0.35), 0.32) if venom
				else rot(Color(0.32, 0.42, 0.1), Color(0.62, 0.66, 0.22), 1.3, Color(0.55, 0.8, 0.2), 0.32))
		"tooth":
			m = _worn(Color(0.62, 0.55, 0.42), Color(0.25, 0.2, 0.12), 0.4, 0.6)
		"core":
			m = EnvMaterials.shader_material(FIRE_SHADER, {"tint": AMBER, "lick": 0.0, "whiten": 0.1} if tint == AMBER
				else {"tint": THROAT, "lick": 0.25, "whiten": 0.05})
		"amber":
			m = EnvMaterials.flat(AMBER * 0.5, AMBER, 1.2)
		"sap":
			m = EnvMaterials.shader_material(DeepKit.GLASS_SHADER, {"glow_color": SAP, "glass_color": SAP * 0.6, "energy": 1.3})
		"root":
			m = rot(Color(0.13, 0.095, 0.06), Color(0.24, 0.18, 0.11), 1.6)
		"throat":   # the Rotbloom's ember: danger, so red-orange
			m = EnvMaterials.shader_material(FIRE_SHADER, {"tint": THROAT, "lick": 0.0, "whiten": 0.0, "energy": 0.7})
		"dark":
			m = EnvMaterials.flat(Color(0.03, 0.035, 0.05))
		_:
			m = LabKit.material(slot)
	_mats[key] = m
	return m


## A ward's tint with its colour kept: near-white tints bleach when they glow.
static func _deep(tint: Color) -> Color:
	return Color.from_hsv(tint.h, minf(tint.s * 1.6 + 0.12, 1.0), 1.0)


## The Rotbloom's hide in two tones (`grain`: how fine its mottling is).
static func rot(skin: Color, pale: Color, grain := 1.0, glow := Color.BLACK, energy := 0.0) -> ShaderMaterial:
	return EnvMaterials.shader_material(ROT_SHADER, {"skin": skin, "pale": pale, "scale": grain, "glow": glow, "glow_energy": energy})


## A blow's flash on a kit model (its shaders have no albedo to swap to white): a veil of white over the whole mesh.
static func flash(mi: MeshInstance3D, on: bool) -> void:
	if on == (mi.material_overlay != null):
		return
	if _veil == null:
		_veil = StandardMaterial3D.new()
		_veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_veil.albedo_color = Color(1, 1, 1, 0.55)
	mi.material_overlay = _veil if on else null


static func _worn(color: Color, under: Color, wear: float, rough: float, metal: float = 0.0) -> ShaderMaterial:
	return EnvMaterials.shader_material(LabKit.PROP_SHADER, {"base_color": color, "rust_color": under, "rust": wear,
		"rough": rough, "metal": metal})


## Triangles in a part (for budgets and tests).
static func triangles(key: String) -> int:
	var m := mesh(key)
	if m == null:
		return 0
	var n := 0
	for i in m.get_surface_count():
		var arr := m.surface_get_arrays(i)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		@warning_ignore("integer_division")
		n += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return n


## The names of a file's parts.
static func parts(id: StringName) -> Array:
	return _parts(String(id)).keys()


static func _parts(id: String) -> Dictionary:
	if _files.has(id):
		return _files[id]
	var out := {}
	var scene := (load(DIR + id + ".glb") as PackedScene).instantiate()
	for n in scene.find_children("*", "MeshInstance3D", true, false) + [scene]:
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
			out[String(n.name)] = (n as MeshInstance3D).mesh
	scene.free()
	_files[id] = out
	return out
