class_name ModelLibrary
extends RefCounted
## Stand-in creature models built from primitive parts (docs/art). Every recipe is in meters
## with the origin between the feet and -Z forward, sized to the creature's collision body,
## so a real model made to the same contract can replace it without code changes:
##   res://art/models/<id>.glb  (or .tscn)  wins over the recipe when it exists.
## Colour comes from the creature's main colour plus its element palette (docs/art/README.md):
## every creature shows a glowing aether core in its element's glow colour.

const MODEL_DIR := "res://art/models/"
## Blender-built meshes for the recipes' rigs (tools/blender/build_creatures.py, art README §5).
const ART_DIR := "res://art/creatures/"

## Per element: [accent, glow]. Accent is the secondary material (rock, shell, bone...).
const ELEMENT_PALETTE := {
	Enums.Element.NEUTRAL: [Color(0.82, 0.76, 0.55), Color(0.7, 1.0, 0.5)],
	Enums.Element.FIRE:    [Color(0.22, 0.16, 0.14), Color(1.0, 0.55, 0.12)],
	Enums.Element.WATER:   [Color(0.78, 0.86, 0.82), Color(0.3, 0.9, 1.0)],
	Enums.Element.THUNDER: [Color(0.3, 0.32, 0.42), Color(1.0, 0.92, 0.3)],
	Enums.Element.DARK:    [Color(0.12, 0.1, 0.16), Color(0.75, 0.35, 1.0)],
	Enums.Element.GROUND:  [Color(0.42, 0.45, 0.35), Color(1.0, 0.7, 0.25)],
}

## Every creature with a stand-in recipe.
const IDS: Array[StringName] = [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil", &"gristlehop", &"mirebulb",
	&"rustcarapace", &"stormwing", &"hexlantern", &"sluiceguard", &"spire_leviathan", &"warcaller",
	&"siltmaw", &"reedlash", &"brinecrab_sentinel", &"gullrake", &"tidepot", &"warden", &"mender",
	&"sporewing", &"hollowstump", &"bogmarshal", &"gloomtoad", &"brood_frog", &"leechling", &"rootstalker", &"voltoad", &"splicerling", &"cablestalker", &"cloudmaw", &"starshell_sentinel", &"skyrake", &"aurorawing", &"zenith_marshal", &"starmote", &"thornwarden", &"gloam_matriarch", &"sentry", &"bulwark", &"overseer", &"guard_drone", &"repair_drone", &"patient_nine", &"specimen_zero", &"comet_toad", &"voidstalker", &"prism_sentry", &"custodian", &"dawn_lion", &"tidemoth", &"astrarch", &"starstag", &"lunarch", &"solarch", &"zenith_sovereign", &"glimmerwick", &"tolmarrow", &"bellwether", &"lode_warden", &"wickgulper", &"klaxon", &"vesper"]

## People (NPCs, step 301): skinned bodies on a skeleton with their own animator (PersonModel), from
## tools/blender/build_people.py.
const NPC_IDS: Array[StringName] = [&"scout", &"scout_wren", &"scout_imre", &"traveler", &"keeper_disk", &"keeper_chip",
	&"keeper_armory", &"keeper_arms", &"keeper_forge", &"keeper_shrine", &"keeper_modes", &"keeper_shard", &"keeper_curio", &"marrow", &"pell"]

static var _unit := {}

var model: CreatureModel
var main: StandardMaterial3D
var belly: StandardMaterial3D
var dark: StandardMaterial3D
var accent: StandardMaterial3D
var glow: StandardMaterial3D
var eye: StandardMaterial3D
## Step 24 (model pass): eye parts, horn/claw bone, worked metal.
var sclera: StandardMaterial3D
var pupil: StandardMaterial3D
var glint: StandardMaterial3D
var claw: StandardMaterial3D
var metal: StandardMaterial3D

## Use the Blender meshes in ART_DIR when present (off: the primitive stand-ins).
static var use_art := true
## Look switches (art README §3): ink draws a dark outline around the body; toon gives every
## material banded (cel) light.
static var ink := false
static var toon := false


## "Spire Leviathan" → &"spire_leviathan"
static func id_for(display_name: String) -> StringName:
	return StringName(display_name.strip_edges().to_lower().replace(" ", "_"))


static func has_recipe(id: StringName) -> bool:
	return IDS.has(id) or NPC_IDS.has(id)


static func override_path(id: StringName) -> String:
	for ext in [".glb", ".gltf", ".tscn"]:
		var p: String = MODEL_DIR + String(id) + ext
		if ResourceLoader.exists(p):
			return p
	return ""


static func glow_color(element: Enums.Element) -> Color:
	return ELEMENT_PALETTE.get(element, ELEMENT_PALETTE[Enums.Element.NEUTRAL])[1]


## The model for a creature: an imported one if present, else the recipe, else a plain capsule.
## `p_coat` washes a player form's fur (Coats, step 468); white leaves it as it is.
static func build(id: StringName, color: Color, element: Enums.Element, p_coat := Color.WHITE) -> CreatureModel:
	if NPC_IDS.has(id):
		var person := PersonModel.make(id)
		if person:
			return person
	var m := CreatureModel.new()
	m.id = id
	m.name = "Model"
	var path := override_path(id)
	if path != "":
		var packed := load(path) as PackedScene
		if packed:
			var inst := packed.instantiate()
			m.add_child(inst)
			m.imported = true
			m.anim_player = _find_anim(inst)
			return m
	var b := ModelLibrary.new()
	b.coat = p_coat
	b._begin(m, color if id in PAINTED else color * p_coat, element)   # these forms' fur is painted: _skin washes that
	if IDS.has(id):
		b.call("_r_" + String(id))
		var art := art_path(id)
		if use_art and art != "":
			b._dress(load(art) as PackedScene)
			if HIDES.has(id):
				b._hide(id)
	else:
		b._r_fallback()
	ShadowShape.dress(m)
	return m


static func art_path(id: StringName) -> String:
	if NPC_IDS.has(id):
		return PersonModel.art_of(id)
	var p := ART_DIR + String(id) + ".glb"
	return p if ResourceLoader.exists(p) else ""


## Forms whose fur is a painted texture on a skinned mesh (SkinRig).
const PAINTED: Array[StringName] = [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]


## The joints CreatureModel animates, by name: Hips, Head, Arm0.., Leg0.., Wing0.., Tail0...
static func joint_names(m: CreatureModel) -> Dictionary:
	var out := {}
	if m.hips:
		out[m.hips] = "Hips"
	if m.head:
		out[m.head] = "Head"
	for list in ["arms", "legs", "wings", "wing_tips", "tail"]:
		var nodes: Array = m.get(list)
		var stem: String = {"arms": "Arm", "legs": "Leg", "wings": "Wing", "wing_tips": "Tip", "tail": "Tail"}[list]
		for i in nodes.size():
			out[nodes[i]] = stem + str(i)
	for i in m.knees.size():
		out[m.knees[i].shin] = "Shin%d" % i
		out[m.knees[i].foot] = "Foot%d" % i
	for i in m.splays.size():
		out[m.splays[i].shin] = "Shin%d" % i
	for i in m.fores.size():
		out[m.fores[i].shin] = "Fore%d" % i
		if m.fores[i].paw:
			out[m.fores[i].paw] = "Paw%d" % i
	for i in m.elbows.size():
		out[m.elbows[i].fore] = "Fore%d" % i
	for i in m.lashes.size():
		out[m.lashes[i]] = "Lash%d" % i
	for n: String in ["Base", "Rump", "Hem", "Staff", "Neck", "Rotor"]:
		if m.get(n.to_lower()) != null:
			out[m.get(n.to_lower())] = n
	for k: String in m.extra_joints:
		out[m.extra_joints[k]] = k
	return out


## n's transform relative to the model, at rest (before the model is in a tree).
static func rest_in_model(n: Node3D, m: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = n
	while c != m and c is Node3D:
		t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


## Swaps the stand-in parts for the Blender meshes. Each mesh node is named <joint>__<what>
## and sits in model space at rest; it is hung under its joint, and its surfaces take this
## creature's materials by slot name (main, belly, glow…), so tints, flashes and glows still work.
func _dress(scene: PackedScene) -> void:
	if scene == null:
		return
	var joints := {}
	var names := joint_names(model)
	for n in names:
		joints[names[n]] = n
	var art := scene.instantiate()
	var meshes: Array = []
	var bent: Array = []   # drawn by a skeleton: a whole player form, or just the limbs that bend on an enemy (step 610)
	for mi: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() is Skeleton3D:
			bent.append(mi)
			continue
		var j := String(mi.name).get_slice("__", 0)
		var to: Node3D = joints.get(j, model)
		meshes.append([mi, to, rest_in_model(mi, art)])
	if meshes.is_empty() and not bent.is_empty():
		_dress_skinned(art, joints)
		return
	for old: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		old.get_parent().remove_child(old)
		old.free()
	for e in meshes:
		var mi: MeshInstance3D = e[0]
		var to: Node3D = e[1]
		mi.get_parent().remove_child(mi)
		mi.owner = null
		to.add_child(mi)
		mi.transform = rest_in_model(to, model).affine_inverse() * (e[2] as Transform3D) if to != model else e[2]
		_skin(mi)
	if not bent.is_empty():
		model.skin = SkinRig.fit(model, art, joints)
		for mi: MeshInstance3D in bent:
			_skin(mi)
	art.free()


## The same for a glb with a skeleton (Cindrel, step 483): its bones carry the joints' names and follow them (SkinRig).
func _dress_skinned(art: Node, joints: Dictionary) -> void:
	for old: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		old.get_parent().remove_child(old)
		old.free()
	model.skin = SkinRig.fit(model, art, joints)
	for mi: MeshInstance3D in model.skin.skeleton.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			_finish(mi.mesh.surface_get_material(s) as StandardMaterial3D)
		_skin(mi)
		var what := String(mi.name).get_slice("__", 1)
		if what in ["eyes", "lids", "core", "flame"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if what == "flame":
			mi.set_surface_override_material(0, _flame_mat(mi.mesh.surface_get_material(0)))
	art.free()


## What a glb cannot carry: fur that catches the light round its edge, and a wet film over the eyes and nose.
static func _finish(m: StandardMaterial3D) -> void:
	if m and m.resource_name == "fox_fur":
		m.rim_enabled = true
		m.rim = 0.35
		m.rim_tint = 0.6
	elif m and m.resource_name == "fox_eyes":
		m.clearcoat_enabled = true
		m.clearcoat = 0.7
		m.clearcoat_roughness = 0.12


static var _flames := {}   # one per painted texture

static func _flame_mat(src: StandardMaterial3D) -> ShaderMaterial:
	if not _flames.has(src.emission_texture):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/visuals/shaders/fox_flame.gdshader")
		m.set_shader_parameter(&"paint", src.emission_texture)
		_flames[src.emission_texture] = m
	return _flames[src.emission_texture]


## Step 319: creatures with a painted hide. Their glb carries baked shading as vertex colour (kit.py
## paint_hide), and each slot gets a surface: [colour or null (keep the slot's own), tiles per metre (low y =
## streaks: fur, cloth), bump, roughness, metallic]. Still the tracked StandardMaterial3Ds, so variant
## tints, affinities and hit flashes work as before.
const FUR := Vector3(9.0, 2.2, 6.0)
const CLOTH := Vector3(8.0, 1.2, 8.0)
const HIDES := {
	&"gristlehop": {
		"main": [null, FUR, 0.9, 0.95, 0.0], "belly": [Color("d2c398"), FUR, 0.7, 0.95, 0.0],
		"dark": [Color("4f4834"), FUR, 1.1, 0.95, 0.0], "claw": [Color("e2d6b8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"rustcarapace": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.75, 0.2], "belly": [Color("9a7050"), Vector3.ONE * 3.0, 0.6, 0.8, 0.0],
		"dark": [Color("4a3a32"), Vector3.ONE * 4.0, 0.8, 0.7, 0.0], "accent": [Color("a39a88"), Vector3.ONE * 4.0, 0.6, 0.6, 0.55],
		"claw": [Color("d8c8a4"), Vector3.ONE * 4.0, 0.4, 0.5, 0.0]},
	&"mirebulb": {
		"main": [null, Vector3(3.0, 1.2, 3.0), 0.5, 0.5, 0.0], "belly": [Color("a8c8a0"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0],
		"dark": [Color("5c5038"), Vector3(6.0, 2.0, 6.0), 1.0, 0.9, 0.0], "accent": [Color("a05878"), Vector3.ONE * 4.0, 0.4, 0.35, 0.0],
		"claw": [Color("e2d6b8"), Vector3.ONE * 4.0, 0.3, 0.45, 0.0]},
	&"hexlantern": {
		"main": [null, CLOTH, 0.8, 1.0, 0.0], "dark": [Color("3c3050"), CLOTH, 0.8, 1.0, 0.0],
		"metal": [Color("94826f"), Vector3.ONE * 5.0, 0.7, 0.65, 0.6], "claw": [Color("e0d4b8"), Vector3.ONE * 4.0, 0.3, 0.55, 0.0]},
	# Step 320.
	&"stormwing": {
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("d9d2bd"), FUR, 0.6, 0.95, 0.0], "dark": [Color("343b4c"), FUR, 0.6, 0.85, 0.0],
		"accent": [Color("6f6a60"), Vector3.ONE * 4.0, 0.5, 0.5, 0.1], "claw": [Color("d8ccb0"), Vector3.ONE * 4.0, 0.3, 0.45, 0.0]},
	&"gullrake": {
		"main": [null, FUR, 0.6, 0.95, 0.0], "belly": [Color("c2998a"), Vector3.ONE * 5.0, 0.6, 0.7, 0.0], "dark": [Color("3d3a3c"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("c29a4a"), Vector3.ONE * 4.0, 0.5, 0.5, 0.0], "claw": [Color("4a443c"), Vector3.ONE * 4.0, 0.3, 0.45, 0.0]},
	&"siltmaw": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.85, 0.0], "belly": [Color("c49a86"), Vector3(5.0, 2.0, 5.0), 0.5, 0.5, 0.0],
		"dark": [Color("5c4836"), Vector3.ONE * 4.0, 1.0, 0.95, 0.0], "accent": [Color("80684a"), Vector3.ONE * 3.0, 0.8, 0.75, 0.0],
		"claw": [Color("e6dabc"), Vector3.ONE * 4.0, 0.3, 0.45, 0.0]},
	&"reedlash": {
		"main": [null, CLOTH, 0.8, 0.9, 0.0], "belly": [Color("b5aa68"), CLOTH, 0.8, 0.9, 0.0], "dark": [Color("4e3e2a"), Vector3(6.0, 2.0, 6.0), 1.0, 0.95, 0.0],
		"accent": [Color("8a6238"), Vector3.ONE * 7.0, 1.1, 1.0, 0.0], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"brinecrab_sentinel": {
		"main": [null, Vector3.ONE * 2.5, 0.8, 0.6, 0.0], "belly": [Color("d3b49c"), Vector3.ONE * 6.0, 0.9, 0.9, 0.0],
		"dark": [Color("34434a"), Vector3.ONE * 3.0, 0.6, 0.55, 0.0], "accent": [Color("a3ac94"), Vector3.ONE * 3.0, 0.7, 0.6, 0.0],
		"metal": [Color("75593c"), Vector3(7.0, 1.5, 7.0), 1.1, 0.95, 0.0], "claw": [Color("e2d6b8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"tidepot": {
		"main": [null, Vector3.ONE * 2.5, 0.6, 0.85, 0.0], "belly": [Color("d8c8ac"), Vector3.ONE * 6.0, 0.8, 0.85, 0.0],
		"dark": [Color("33464c"), Vector3.ONE * 4.0, 0.6, 0.55, 0.0], "accent": [Color("5f8a74"), Vector3.ONE * 4.0, 0.7, 0.75, 0.0],
		"claw": [Color("e2d6b8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"warcaller": {
		"main": [null, FUR, 1.0, 0.95, 0.0], "belly": [Color("c8ab82"), FUR, 0.7, 0.95, 0.0], "dark": [Color("3a3126"), FUR, 1.1, 0.95, 0.0],
		"accent": [Color("6f5c42"), CLOTH, 0.9, 0.95, 0.0], "metal": [Color("8a8172"), Vector3.ONE * 5.0, 0.7, 0.6, 0.6],
		"claw": [Color("ddd0ae"), Vector3.ONE * 4.0, 0.5, 0.6, 0.0]},
	&"warden": {
		"main": [null, Vector3.ONE * 4.0, 0.5, 0.5, 0.25], "dark": [Color("3a3630"), Vector3.ONE * 4.0, 0.5, 0.8, 0.0],
		"accent": [Color("f0d890"), Vector3.ONE * 4.0, 0.4, 0.4, 0.55], "metal": [Color("8f8a80"), Vector3.ONE * 4.0, 0.7, 0.55, 0.6]},
	&"mender": {
		"main": [null, Vector3(4.0, 2.0, 4.0), 0.5, 0.75, 0.0], "belly": [Color("e0d4b0"), FUR, 0.8, 0.95, 0.0],
		"dark": [Color("5a432c"), Vector3(6.0, 2.0, 6.0), 1.0, 0.95, 0.0], "accent": [Color("b8a648"), Vector3(4.0, 2.0, 4.0), 0.5, 0.75, 0.0],
		"claw": [Color("d9c9a2"), Vector3(6.0, 2.0, 6.0), 0.6, 0.75, 0.0]},
	&"sluiceguard": {
		"main": [null, Vector3.ONE * 2.5, 0.6, 0.55, 0.5], "belly": [Color("cdbfa4"), Vector3.ONE * 6.0, 0.8, 0.85, 0.0],
		"dark": [Color("4c4a38"), Vector3(6.0, 2.0, 6.0), 0.9, 0.9, 0.0], "accent": [Color("a5875a"), Vector3.ONE * 3.0, 0.6, 0.5, 0.6],
		"metal": [Color("6d6a66"), Vector3.ONE * 4.0, 0.8, 0.6, 0.6]},
	&"spire_leviathan": {
		"main": [null, Vector3.ONE * 2.2, 0.8, 0.58, 0.0], "belly": [null, Vector3.ONE * 2.0, 0.5, 0.5, 0.0], "dark": [null, Vector3.ONE * 2.2, 0.8, 0.7, 0.0],
		"accent": [Color("c4c8b0"), Vector3.ONE * 3.0, 0.6, 0.5, 0.0], "claw": [Color("e8dec4"), Vector3.ONE * 2.0, 0.3, 0.4, 0.0]},
	&"spout_pup": {
		"main": [null, Vector3.ONE * 3.0, 0.8, 0.5, 0.0], "belly": [Color("c8ccb0"), Vector3.ONE * 3.0, 0.5, 0.5, 0.0], "dark": [Color("16383c"), Vector3.ONE * 3.0, 0.8, 0.7, 0.0],
		"accent": [Color("c4c8b0"), Vector3.ONE * 4.0, 0.6, 0.5, 0.0], "claw": [Color("e8dec4"), Vector3.ONE * 3.0, 0.3, 0.4, 0.0]},
	# Step 326: region 3 (tools/blender/monsters_lab.py): corroded plate, copper and moss; grafted hide, steel and glass.
	&"sentry": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.7, 0.1], "belly": [Color("5c7230"), Vector3.ONE * 8.0, 1.2, 1.0, 0.0], "dark": [Color("2a2c2b"), Vector3.ONE * 5.0, 0.6, 0.8, 0.1],
		"accent": [Color("a8683c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"bulwark": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.7, 0.1], "belly": [Color("5c7230"), Vector3.ONE * 8.0, 1.2, 1.0, 0.0], "dark": [Color("2a2c2b"), Vector3.ONE * 5.0, 0.6, 0.8, 0.1],
		"accent": [Color("a8683c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"custodian": {   # "claw" has no claws here: it is the rust-orange paint on the shoulders and back (step 639)
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.7, 0.1], "belly": [Color("5c7230"), Vector3.ONE * 8.0, 1.2, 1.0, 0.0], "dark": [Color("2a2c2b"), Vector3.ONE * 5.0, 0.6, 0.8, 0.1],
		"accent": [Color("b87838"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("e27e48"), Vector3.ONE * 3.0, 0.6, 0.8, 0.0]},
	&"overseer": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.7, 0.1], "belly": [Color("5c7230"), Vector3.ONE * 8.0, 1.2, 1.0, 0.0], "dark": [Color("2a2c2b"), Vector3.ONE * 5.0, 0.6, 0.8, 0.1],
		"accent": [Color("c08a3e"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"guard_drone": {
		"main": [null, Vector3.ONE * 3.0, 0.6, 0.55, 0.25], "belly": [Color("5c7230"), Vector3.ONE * 8.0, 1.2, 1.0, 0.0], "dark": [Color("2a2c2b"), Vector3.ONE * 5.0, 0.6, 0.8, 0.1],
		"accent": [Color("a8583a"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"repair_drone": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.7, 0.1], "belly": [Color("5c7230"), Vector3.ONE * 8.0, 1.2, 1.0, 0.0], "dark": [Color("2a2c2b"), Vector3.ONE * 5.0, 0.6, 0.8, 0.1],
		"accent": [Color("a8683c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"voltoad": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.5, 0.0], "belly": [Color("a8b09a"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0], "dark": [Color("1d3036"), Vector3.ONE * 5.0, 0.6, 0.7, 0.0],
		"accent": [Color("a8683c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"splicerling": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.5, 0.0], "belly": [Color("c09a98"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0], "dark": [Color("24333c"), Vector3.ONE * 5.0, 0.6, 0.7, 0.0],
		"accent": [Color("a8683c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"cablestalker": {
		"main": [null, Vector3(6.0, 1.6, 6.0), 0.8, 0.6, 0.1], "belly": [Color("8a8f88"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0], "dark": [Color("23262c"), Vector3.ONE * 5.0, 0.6, 0.7, 0.0],
		"accent": [Color("a8683c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"patient_nine": {   # step 655: bleached fur, a pink brain, near-black hoses; "claw" is its claws and the broken glass alike
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("e0a498"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0], "dark": [Color("3a2026"), Vector3.ONE * 5.0, 0.6, 0.7, 0.0],
		"accent": [Color("b5622c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("3c4448"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("e4f4f2"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"specimen_zero": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.5, 0.0], "belly": [Color("c09088"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0], "dark": [Color("262428"), Vector3.ONE * 5.0, 0.6, 0.7, 0.0],
		"accent": [Color("a8683c"), Vector3.ONE * 4.0, 0.6, 0.45, 0.7], "metal": [Color("8d918a"), Vector3.ONE * 5.0, 0.5, 0.45, 0.7], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	# Step 327: region 4 (tools/blender/monsters_sky.py): the Ascended, pale stone and star-glass with gold in the cracks.
	&"dawn_lion": {
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("f2dfb4"), FUR, 0.5, 0.9, 0.0], "dark": [Color("a04a1c"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("e9c98a"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"solarch": {   # step 654: cream head, gold-bronze shoulders, dark-bronze hindquarters, gold rays with dark edges; no red (red means danger)
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("cca87c"), FUR, 0.5, 0.9, 0.0], "dark": [Color("3a2812"), FUR, 0.6, 0.85, 0.0],
		"accent": [Color("c48b26"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("c8943a"), Vector3.ONE * 5.0, 0.4, 0.35, 0.4], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"tidemoth": {
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("eae6f2"), FUR, 0.5, 0.9, 0.0], "dark": [Color("4a4270"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"astrarch": {   # step 642: near-black on the Star arena's pale floor; the mane stays white and the tines gold
		"main": [Color("151a30"), FUR, 0.6, 0.85, 0.0], "belly": [Color("f2f5ff"), FUR, 0.5, 0.9, 0.0], "dark": [Color("0d1020"), FUR, 0.6, 0.7, 0.0],
		"accent": [Color("e0a83c"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("e6a83a"), Vector3.ONE * 5.0, 0.4, 0.35, 0.4], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"bellwether": {   # step 653: the soot wool ("main") is its colour in SliceContent
		"main": [null, FUR, 0.9, 0.95, 0.0], "belly": [Color("6e5440"), FUR, 0.8, 0.9, 0.0], "dark": [Color("33302a"), FUR, 0.7, 0.9, 0.0],
		"accent": [Color("cdbb8c"), Vector3(6.0, 2.0, 6.0), 0.9, 0.7, 0.0], "metal": [Color("7f7448"), Vector3(3.0, 1.4, 3.0), 0.8, 0.45, 0.45],
		"claw": [Color("d8ccb0"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"klaxon": {
		"main": [null, Vector3.ONE * 3.0, 0.8, 0.5, 0.4], "belly": [Color("85827c"), Vector3.ONE * 4.0, 0.7, 0.6, 0.3], "dark": [Color("474c57"), Vector3.ONE * 5.0, 0.6, 0.55, 0.35],
		"accent": [Color("a06c3c"), Vector3.ONE * 4.0, 0.6, 0.4, 0.5], "metal": [Color("7f7448"), Vector3(3.0, 1.4, 3.0), 0.8, 0.45, 0.45],
		"claw": [Color("8f9296"), Vector3.ONE * 5.0, 0.4, 0.35, 0.5]},
	&"vesper": {
		"main": [null, FUR, 0.8, 0.9, 0.0], "belly": [Color("8f86a8"), FUR, 0.7, 0.9, 0.0], "dark": [Color("26243c"), FUR, 0.6, 0.8, 0.0],
		"accent": [Color("cfd6ea"), Vector3.ONE * 2.5, 0.4, 0.55, 0.0], "metal": [Color("7f7448"), Vector3(3.0, 1.4, 3.0), 0.8, 0.45, 0.45],
		"claw": [Color("d2d1cf"), Vector3.ONE * 2.5, 0.3, 0.8, 0.0]},   # moon silver, matte: the wings' panels (step 652)
	&"tolmarrow": {
		"main": [Color("5f8578"), Vector3(3.0, 1.4, 3.0), 0.9, 0.55, 0.35], "belly": [Color("8c7f74"), Vector3.ONE * 5.0, 0.9, 0.85, 0.0],
		"dark": [Color("2c383c"), Vector3.ONE * 3.0, 0.7, 0.5, 0.0], "accent": [Color("b08a4a"), Vector3.ONE * 4.0, 0.6, 0.35, 0.75],
		"metal": [Color("6f5a3e"), Vector3(7.0, 1.5, 7.0), 1.1, 0.95, 0.0], "claw": [Color("d8ccb0"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"lunarch": {
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("eae6f2"), FUR, 0.5, 0.9, 0.0], "dark": [Color("3a3468"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ffffff"), Vector3.ONE * 0.15, 0.1, 0.32, 0.08]},   # moon silver, smooth (no mottle): the two carved crescents (step 662)
	&"zenith_sovereign": {
		"main": [null, CLOTH, 0.5, 0.85, 0.0], "belly": [Color("f3ead2"), CLOTH, 0.4, 0.7, 0.0], "dark": [Color("505a96"), CLOTH, 0.5, 0.8, 0.0],
		"accent": [Color("fff4de"), Vector3.ONE * 2.5, 0.5, 0.55, 0.0], "metal": [Color("ffb03e"), Vector3.ONE * 5.0, 0.3, 0.35, 0.45], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"starstag": {
		"main": [Color("6c81a4"), FUR, 0.6, 0.9, 0.0], "belly": [Color("eef0f4"), FUR, 0.5, 0.9, 0.0], "dark": [Color("2c3856"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"aurorawing": {
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("e6f0ea"), FUR, 0.5, 0.9, 0.0], "dark": [Color("3c6a8c"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"skyrake": {
		"main": [null, FUR, 0.6, 0.9, 0.0], "belly": [Color("fbf6ea"), FUR, 0.5, 0.9, 0.0], "dark": [Color("47648a"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"zenith_marshal": {
		"main": [null, Vector3.ONE * 3.0, 0.6, 0.6, 0.0], "belly": [Color("efe6d2"), Vector3.ONE * 3.0, 0.3, 0.5, 0.0], "dark": [Color("7a2c2a"), Vector3.ONE * 8.0, 0.5, 0.9, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"starmote": {
		"main": [Color("8f88c4"), Vector3.ONE * 3.0, 0.6, 0.6, 0.0], "belly": [Color("d8dcf0"), Vector3.ONE * 3.0, 0.3, 0.5, 0.0], "dark": [Color("5a5674"), Vector3.ONE * 3.0, 0.7, 0.7, 0.0],
		"accent": [Color("d9d2ee"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"comet_toad": {
		"main": [null, Vector3.ONE * 3.0, 0.6, 0.6, 0.0], "belly": [Color("cbbfd0"), Vector3.ONE * 3.0, 0.3, 0.5, 0.0], "dark": [Color("2c2836"), Vector3.ONE * 3.0, 0.7, 0.7, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"voidstalker": {
		"main": [Color("6f6a9c"), Vector3(6.0, 1.6, 6.0), 0.9, 0.8, 0.0], "belly": [Color("c8c8dc"), Vector3.ONE * 3.0, 0.3, 0.5, 0.0], "dark": [Color("2a2640"), Vector3.ONE * 3.0, 0.7, 0.7, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"prism_sentry": {
		"main": [Color("a4b6cc"), Vector3.ONE * 3.0, 0.6, 0.6, 0.0], "belly": [Color("cfe0ee"), Vector3.ONE * 3.0, 0.3, 0.5, 0.0], "dark": [Color("5a6478"), Vector3.ONE * 3.0, 0.7, 0.7, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"cloudmaw": {
		"main": [Color("7fa6c8"), Vector3.ONE * 3.0, 0.6, 0.6, 0.0], "belly": [Color("f4f4f6"), Vector3.ONE * 3.0, 0.3, 0.5, 0.0], "dark": [Color("3d5878"), Vector3.ONE * 3.0, 0.7, 0.7, 0.0],
		"accent": [Color("b9d3e4"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"starshell_sentinel": {
		"main": [Color("53749a"), Vector3.ONE * 3.0, 0.6, 0.6, 0.0], "belly": [Color("6fb2d6"), Vector3.ONE * 2.0, 0.15, 0.18, 0.1], "dark": [Color("2b3a58"), Vector3.ONE * 3.0, 0.7, 0.7, 0.0],
		"accent": [Color("e6dfd0"), Vector3.ONE * 2.5, 0.6, 0.65, 0.0], "metal": [Color("d8ac50"), Vector3.ONE * 5.0, 0.4, 0.35, 0.85], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	# Step 325: region 2 (tools/blender/monsters_gloam.py).
	&"gloomtoad": {
		"main": [null, Vector3.ONE * 3.0, 0.8, 0.55, 0.0], "belly": [Color("b0a878"), Vector3.ONE * 3.0, 0.5, 0.5, 0.0], "dark": [Color("3c4426"), Vector3.ONE * 6.0, 1.0, 0.95, 0.0],
		"accent": [Color("8c8672"), Vector3.ONE * 3.0, 0.9, 0.85, 0.0], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"brood_frog": {
		"main": [null, Vector3.ONE * 3.0, 0.6, 0.45, 0.0], "belly": [Color("c4bc84"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0], "dark": [Color("3c4426"), Vector3.ONE * 4.0, 0.6, 0.6, 0.0],
		"accent": [Color("9a5a70"), Vector3.ONE * 4.0, 0.4, 0.4, 0.0], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"leechling": {
		"main": [null, Vector3.ONE * 4.0, 0.5, 0.35, 0.0], "belly": [Color("c08c88"), Vector3.ONE * 4.0, 0.4, 0.35, 0.0], "dark": [Color("3a2634"), Vector3.ONE * 4.0, 0.5, 0.4, 0.0],
		"claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.45, 0.0]},
	&"rootstalker": {
		"main": [null, Vector3(6.0, 1.6, 6.0), 1.1, 0.95, 0.0], "belly": [Color("c9bd98"), Vector3.ONE * 4.0, 0.6, 0.7, 0.0], "dark": [Color("41301f"), Vector3(6.0, 1.6, 6.0), 1.1, 0.95, 0.0],
		"accent": [Color("5f6a34"), Vector3.ONE * 7.0, 1.2, 1.0, 0.0], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"sporewing": {
		"main": [null, FUR, 0.6, 0.95, 0.0], "belly": [Color("d3c6ae"), FUR, 0.5, 0.9, 0.0], "dark": [Color("41384a"), FUR, 0.6, 0.9, 0.0],
		"accent": [Color("8f5566"), Vector3.ONE * 4.0, 0.6, 0.6, 0.0], "claw": [Color("cfc2a0"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"hollowstump": {
		"main": [null, Vector3(6.0, 1.6, 6.0), 1.2, 0.95, 0.0], "belly": [Color("d2bfa0"), Vector3.ONE * 3.0, 0.4, 0.45, 0.0], "dark": [Color("4c4a2c"), Vector3(6.0, 2.0, 6.0), 1.1, 1.0, 0.0],
		"accent": [Color("a67c48"), Vector3.ONE * 5.0, 0.7, 0.75, 0.0], "claw": [Color("7a5636"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"bogmarshal": {
		"main": [null, Vector3.ONE * 3.0, 0.7, 0.75, 0.0], "belly": [Color("8a7a58"), Vector3.ONE * 4.0, 1.0, 0.85, 0.0], "dark": [Color("4a5030"), CLOTH, 1.0, 1.0, 0.0],
		"accent": [Color("98764c"), Vector3.ONE * 4.0, 0.7, 0.8, 0.0], "metal": [Color("8a6a52"), Vector3.ONE * 5.0, 0.9, 0.7, 0.45], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"thornwarden": {
		"main": [null, Vector3(4.0, 1.0, 4.0), 1.2, 0.95, 0.0], "belly": [Color("7d6444"), Vector3(5.0, 1.2, 5.0), 1.2, 0.95, 0.0], "dark": [Color("46341f"), Vector3(4.0, 1.0, 4.0), 1.1, 0.95, 0.0],
		"accent": [Color("5f6a34"), Vector3.ONE * 5.0, 1.2, 1.0, 0.0], "claw": [Color("a39c88"), Vector3.ONE * 3.0, 0.9, 0.85, 0.0]},
	&"gloam_matriarch": {
		"main": [null, Vector3.ONE * 2.5, 0.8, 0.55, 0.0], "belly": [Color("b0a878"), Vector3.ONE * 2.5, 0.5, 0.5, 0.0], "dark": [Color("39401f"), Vector3.ONE * 5.0, 1.0, 0.9, 0.0],
		"accent": [Color("6e5638"), Vector3(5.0, 1.6, 5.0), 1.0, 0.9, 0.0], "claw": [Color("ddd0a8"), Vector3.ONE * 4.0, 0.3, 0.5, 0.0]},
	&"glimmerwick": {
		"main": [null, Vector3.ONE * 2.5, 0.7, 0.42, 0.25], "belly": [Color("9a6a42"), Vector3(6.0, 6.0, 6.0), 0.7, 0.85, 0.0],
		"dark": [Color("40352c"), Vector3.ONE * 4.0, 0.8, 0.7, 0.0], "accent": [Color("c2a878"), Vector3.ONE * 4.0, 0.5, 0.5, 0.0],
		"metal": [Color("c08a44"), Vector3.ONE * 5.0, 0.5, 0.4, 0.6], "claw": [Color("e2d2ac"), Vector3.ONE * 4.0, 0.3, 0.45, 0.0]},
	&"wickgulper": {
		"main": [null, Vector3(5.0, 5.0, 3.0), 0.7, 0.38, 0.0], "belly": [Color("a85f66"), Vector3.ONE * 5.0, 0.5, 0.3, 0.0],
		"dark": [Color("4a4252"), Vector3.ONE * 4.0, 0.7, 0.5, 0.0], "accent": [Color("7d6678"), Vector3.ONE * 4.0, 0.6, 0.4, 0.0],
		"metal": [Color("6b5a4c"), Vector3.ONE * 5.0, 0.9, 0.6, 0.4], "claw": [Color("efe6cc"), Vector3.ONE * 4.0, 0.3, 0.32, 0.0]},
	&"lode_warden": {
		"main": [null, Vector3(6.0, 6.0, 3.0), 0.8, 0.6, 0.0], "belly": [Color("c79a92"), Vector3.ONE * 5.0, 0.5, 0.45, 0.0],
		"dark": [Color("3a322e"), CLOTH, 1.0, 0.95, 0.0], "accent": [Color("34363c"), Vector3.ONE * 2.5, 0.3, 0.38, 0.2],
		"metal": [Color("6b5a4c"), Vector3.ONE * 5.0, 0.9, 0.6, 0.55], "claw": [Color("e6d8b6"), Vector3.ONE * 4.0, 0.4, 0.45, 0.0]},
}
const HIDE_HEADROOM := 0.52   # kit.py HIDE_HEADROOM (0.8) times the paint's and the mottle texture's average, divided out here


func _hide(id: StringName) -> void:
	for slot: String in HIDES[id]:
		var h: Array = HIDES[id][slot]
		var m: StandardMaterial3D = get(slot)
		var c: Color = (h[0] if h[0] != null else m.albedo_color).srgb_to_linear()
		c = Color(minf(c.r / HIDE_HEADROOM, 1.0), minf(c.g / HIDE_HEADROOM, 1.0), minf(c.b / HIDE_HEADROOM, 1.0))
		m.albedo_color = c.linear_to_srgb()
		rough_skin(m, 1.0, h[2], h[3])
		m.uv1_scale = h[1]
		m.metallic = h[4]
		m.vertex_color_use_as_albedo = true


## Gives a Blender mesh this creature's materials, matched by slot name.
func _skin(mi: MeshInstance3D) -> void:
	var only_eyes := mi.mesh.get_surface_count() > 0
	for s in mi.mesh.get_surface_count():
		var src := mi.mesh.surface_get_material(s)
		var slot := src.resource_name if src else ""
		only_eyes = only_eyes and slot in EYE_SLOTS
		var mat: Variant = get(slot) if slot in SLOTS else null
		if mat:
			mi.set_surface_override_material(s, mat)
		elif src is StandardMaterial3D:
			mi.set_meta(&"coat", true)   # a painted coat (Cindrel's fox fur) stays as authored; flashes use an overlay
			if coat != Color.WHITE and (src as StandardMaterial3D).albedo_texture and slot != "fox_eyes":
				mi.set_surface_override_material(s, _washed(src, coat))
	if only_eyes:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Eyes are too small to cast a shadow anyone can see: leaving them out of the shadow passes saves
## their surfaces' draw calls (about 4 each, times the sun's cascades) on every creature (step 116).
const EYE_SLOTS := ["eye", "sclera", "pupil", "glint"]
const SLOTS := ["main", "belly", "dark", "accent", "glow", "eye", "sclera", "pupil", "glint", "claw", "metal"]


## The painted fur in another colour, made once per coat. The markings are black, so they stay black.
static var _washes := {}
var coat := Color.WHITE


static func _washed(src: StandardMaterial3D, c: Color) -> StandardMaterial3D:
	var key := [src, c]
	if not _washes.has(key):
		var m := src.duplicate() as StandardMaterial3D
		m.albedo_color = src.albedo_color * c
		_washes[key] = m
	return _washes[key]


static func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var a := _find_anim(c)
		if a:
			return a
	return null


func _begin(m: CreatureModel, color: Color, element: Enums.Element) -> void:
	model = m
	var pal: Array = ELEMENT_PALETTE.get(element, ELEMENT_PALETTE[Enums.Element.NEUTRAL])
	# Skin: a little sheen and a soft rim so the forms read against any ground (art README §3).
	main = _mat(color, 0.0, 0.55, 0.3)
	belly = _mat(color.lerp(Color(1.0, 0.95, 0.85), 0.45), 0.0, 0.7, 0.2)
	dark = _mat(color.darkened(0.6), 0.0, 0.5, 0.25)
	var ac: Color = pal[0]
	match element:
		Enums.Element.WATER, Enums.Element.THUNDER:
			accent = _mat(ac, 0.0, 0.35, 0.25)   # shell and slate: polished
			accent.metallic = 0.25
		Enums.Element.FIRE, Enums.Element.GROUND:
			accent = _mat(ac, 0.0, 0.9, 0.15)    # cooled rock, moss: matte
		_:
			accent = _mat(ac, 0.0, 0.6, 0.2)
	glow = _mat(pal[1], 2.2)
	eye = _mat(pal[1], 0.9, 0.3)
	sclera = _mat(Color(0.97, 0.96, 0.92), 0.0, 0.3)
	pupil = _mat(Color(0.03, 0.03, 0.05), 0.0, 0.15)
	glint = _mat(Color.WHITE, 2.5)
	claw = _mat(Color(0.93, 0.89, 0.8), 0.0, 0.4, 0.15)
	metal = _mat(Color(0.6, 0.63, 0.68), 0.0, 0.3)
	metal.metallic = 0.8
	for slot in SLOTS:
		(get(slot) as StandardMaterial3D).resource_name = slot
	if ink:
		for slot in ["main", "belly", "dark", "accent", "metal"]:
			var line := StandardMaterial3D.new()
			line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			line.cull_mode = BaseMaterial3D.CULL_FRONT
			line.grow = true
			line.grow_amount = 0.016
			line.albedo_color = color.darkened(0.8)
			(get(slot) as StandardMaterial3D).next_pass = line


## Skin textures (step 162), made once and shared: a cellular bump map (warts and pores), a soft
## mottle for the albedo (near white, so it only shades the slot's own colour) and patchy roughness
## (wet and dry). Triplanar in the model's own space, so it sticks to her as she moves.
static var _skin_tex := {}


static func _skin_noise(kind: String) -> NoiseTexture2D:
	if _skin_tex.has(kind):
		return _skin_tex[kind]
	var n := FastNoiseLite.new()
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	match kind:
		"bump":
			n.noise_type = FastNoiseLite.TYPE_CELLULAR
			n.frequency = 0.045
			n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
			n.fractal_type = FastNoiseLite.FRACTAL_FBM
			n.fractal_octaves = 3
			t.as_normal_map = true
			t.bump_strength = 6.0
		"mottle":
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.frequency = 0.012
			n.fractal_octaves = 4
			var g := Gradient.new()
			g.set_color(0, Color(0.62, 0.62, 0.58))
			g.set_color(1, Color(1.0, 1.0, 0.96))
			t.color_ramp = g
		_:   # "rough": wet and dry patches
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX
			n.frequency = 0.02
			n.fractal_octaves = 3
			var g := Gradient.new()
			g.set_color(0, Color(0.45, 0.45, 0.45))
			g.set_color(1, Color(1.0, 1.0, 1.0))
			t.color_ramp = g
	t.noise = n
	_skin_tex[kind] = t
	return t


## Gives a slot material a rough hide: `scale` tiles per model metre, `bump` the normal strength,
## `rough` the roughness the patches vary under.
static func rough_skin(m: StandardMaterial3D, scale: float = 3.0, bump: float = 1.0, rough: float = 0.8) -> void:
	if m == null:
		return
	m.uv1_triplanar = true
	m.uv1_triplanar_sharpness = 2.0
	m.uv1_scale = Vector3.ONE * scale
	m.normal_enabled = true
	m.normal_texture = _skin_noise("bump")
	m.normal_scale = bump
	m.albedo_texture = _skin_noise("mottle")
	m.roughness = rough
	m.roughness_texture = _skin_noise("rough")


func _mat(c: Color, emission: float = 0.0, rough: float = 0.75, rim: float = 0.0) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = rough
	if rim > 0.0:
		mt.rim_enabled = true
		mt.rim = rim
		mt.rim_tint = 0.6
	if emission > 0.0:
		mt.emission_enabled = true
		mt.emission = c
		mt.emission_energy_multiplier = emission
	if toon:
		mt.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mt.specular_mode = BaseMaterial3D.SPECULAR_TOON
	model.track(mt)
	return mt


# --- Part helpers ----------------------------------------------------------------------

## One unit mesh per shape, shared by every model.
static func unit_mesh(kind: String) -> Mesh:
	if _unit.has(kind):
		return _unit[kind]
	var mesh: Mesh
	match kind:
		"box":
			mesh = BoxMesh.new()
		"ball":
			var s := SphereMesh.new()
			s.radius = 0.5
			s.height = 1.0
			s.radial_segments = 24
			s.rings = 12
			mesh = s
		"pill":
			var c := CapsuleMesh.new()
			c.radius = 0.5
			c.height = 2.0
			c.radial_segments = 16
			c.rings = 6
			mesh = c
		"cyl":
			var y := CylinderMesh.new()
			y.top_radius = 0.5
			y.bottom_radius = 0.5
			y.height = 1.0
			y.radial_segments = 16
			mesh = y
		"cone":
			var k := CylinderMesh.new()
			k.top_radius = 0.0
			k.bottom_radius = 0.5
			k.height = 1.0
			k.radial_segments = 14
			mesh = k
		"wedge":
			mesh = PrismMesh.new()
		"tip":
			# A cone with a rounded base: horns, claws and spikes that sit into the body.
			var k := CylinderMesh.new()
			k.top_radius = 0.0
			k.bottom_radius = 0.5
			k.height = 1.0
			k.radial_segments = 14
			k.rings = 3
			k.cap_bottom = false
			mesh = k
		_:
			push_error("ModelLibrary: unknown shape " + kind)
			mesh = BoxMesh.new()
	_unit[kind] = mesh
	return mesh


## A part: shape scaled to size (full extents; a pill's y is its total height), rotation in degrees.
func part(parent: Node3D, kind: String, size: Vector3, pos: Vector3, mat: StandardMaterial3D,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = unit_mesh(kind)
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = Vector3(size.x, size.y * (0.5 if kind == "pill" else 1.0), size.z)
	parent.add_child(mi)
	return mi


## The same part on both sides (x mirrored; y/z rotations flipped).
func pair(parent: Node3D, kind: String, size: Vector3, pos: Vector3, mat: StandardMaterial3D,
		rot: Vector3 = Vector3.ZERO) -> void:
	part(parent, kind, size, pos, mat, rot)
	part(parent, kind, size, Vector3(-pos.x, pos.y, pos.z), mat, Vector3(rot.x, -rot.y, -rot.z))


func pivot(parent: Node3D, pos: Vector3, node_name: String = "") -> Node3D:
	var p := Node3D.new()
	p.position = pos
	if node_name != "":
		p.name = node_name
	parent.add_child(p)
	return p


func hips_at(y: float) -> Node3D:
	model.hips = pivot(model, Vector3(0, y, 0), "Hips")
	return model.hips


## Right then left (arms[0] is the weapon arm). Calls build(pivot, side) for each.
func limbs(parent: Node3D, pos: Vector3, list: String, p_build: Callable) -> void:
	for side in [1.0, -1.0]:
		var p := pivot(parent, Vector3(pos.x * side, pos.y, pos.z))
		p_build.call(p, side)
		model.get(list).append(p)


## A knee and a foot under a leg (step 553), where the form's *_hero.py has them (LEG): the knee, the ankle or hock (right leg, in the
## model), and how far forward the ball of the foot is.
func knee(leg: Node3D, side: float, at: Vector3, ankle: Vector3, ball_z: float) -> void:
	model.walk_swing = 0.45
	model.strides = true
	hock(leg, side, at, ankle, ball_z)


## The same joints in an enemy's leg (step 610), which keeps its own gait: the knee and the hock where the sculpt has them.
func hock(leg: Node3D, side: float, at: Vector3, ankle: Vector3, ball_z: float) -> void:
	var m := Vector3(side, 1, 1)
	var shin := pivot(leg, at * m - leg.position)
	var ft := pivot(shin, (ankle - at) * m)
	model.knees.append(LegIk.new(leg, shin, ft, Vector3(0, -ankle.y, ball_z - ankle.z)))


## Knees and ankles in the two legs of something that walks upright (step 619): `knee` and `ankle` in the model, right side. Its legs
## are nearly straight as modelled, so it sinks as it walks, or they would not reach (`sits`).
func walker(knee: Vector3, ankle: Vector3, ball_z: float) -> void:
	for i in 2:
		hock(model.legs[i], 1.0 - 2.0 * i, knee, ankle, ball_z)
	model.sits = true
	model.walk_swing = 0.34
	model.run_swing = 0.44
	model.run_duty = 0.40


## A knee in each leg that goes out from the body and down again (step 616), as the sculpt has it: the knee and the tip of the foot
## from the hip joint, on the right side. `fore`: how much further forward they lie on each pair of legs, front pair first (both points).
func splay(knee: Vector3, tip: Vector3, fore := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]) -> void:
	for i in model.legs.size():
		@warning_ignore("integer_division")
		var z: Vector2 = fore[i / 2]
		var m := Vector3(1.0 - 2.0 * (i % 2), 1, 1)
		var shin := pivot(model.legs[i], (knee + Vector3(0, 0, z.x)) * m)
		model.splays.append(SplayLeg.new(model.legs[i], shin, (tip + Vector3(0, 0, z.y)) * m))
	model.walk_swing = 0.45
	model.run_swing = 0.55     # many short steps: more than half the feet are always down
	model.run_duty = 0.52
	model.arm_swing = [0.2, 0.2]    # pincers carried low in front: they would rake the ground


## The hind legs of something hoofed (step 620): one joint, the hock, behind.
func hoofed(at: Vector3, tip: Vector3) -> void:
	splay(at, tip)
	model.arm_swing = []
	model.sits = true
	model.walk_swing = 0.34
	model.run_swing = 0.42
	model.run_duty = 0.42


## Forelegs with an elbow (step 620): `at` and `tip` from the shoulder, right side. With `paw`, `tip` is the wrist and the paw beyond it stays flat.
func forelegs(at: Vector3, tip: Vector3, paw := false) -> void:
	for i in 2:
		var m := Vector3(1.0 - 2.0 * i, 1, 1)
		var arm := model.arms[i]
		var shin := pivot(arm, at * m)
		var k := SplayLeg.new(arm, shin, tip * m)
		if paw:
			k.paw = pivot(shin, (tip - at) * m)
		var grip := arm.find_child("hand_?", false, false) as Node3D
		if grip:
			var to: Node3D = k.paw if paw else shin
			var pos := grip.position - (tip * m if paw else at * m)
			arm.remove_child(grip)
			to.add_child(grip)
			grip.position = pos
		model.fores.append(k)


## A hopper's front feet (step 624): `share` of a hop they stay down, the `dip` (rad) that takes it down onto them, and how far they hang
## off the ground (`low`) when it stands.
func hands(at: Vector3, wrist: Vector3, share: float, dip := 0.0, low := 0.0) -> void:
	forelegs(at, wrist, true)
	model.fore_down = share
	model.fore_dip = dip
	model.fore_low = low


## The outer half of each wing (step 617), hinged `x` out from the shoulder.
func wing_tip(x: float) -> void:
	for i in model.wings.size():
		model.wing_tips.append(pivot(model.wings[i], Vector3(x * (1.0 - 2.0 * i), 0, 0)))


## A robe's or a mantle's trailing hem, hinged at height y on the body (step 617).
func hem(y: float) -> void:
	model.hem = pivot(model.hips, Vector3(0, y, 0))


## An elbow in an arm (step 556), where the form's *_hero.py has it (ARM: the right elbow, in the model), and the hand below it.
## grip: where the fist grips, from the shoulder joint.
func elbow(arm: Node3D, side: float, at: Vector3, grip: Vector3) -> void:
	var fore := pivot(arm, at * Vector3(side, 1, 1) - rest_in_model(arm, model).origin)
	hand(fore, grip - fore.position, side)
	model.elbows.append(ElbowIk.new(arm, fore, fore.get_child(0) as Node3D))


func hand(parent: Node3D, pos: Vector3, side: float) -> void:
	pivot(parent, pos, "hand_r" if side > 0.0 else "hand_l")


## A pair of eyes at ±pos.x: white, an iris in the element's glow, a pupil and a glint, all
## looking along `look` (mirrored on the left). r is the eyeball's radius; `lid` lowers a lid
## of `lid_mat` over the top for a heavier, meaner look (0 = none, 1 = half shut).
func eyes(parent: Node3D, r: float, pos: Vector3, look: Vector3 = Vector3(0, 0, -1),
		lid: float = 0.0, lid_mat: StandardMaterial3D = null, iris: float = 0.62) -> void:
	for side in [1.0, -1.0]:
		var at := Vector3(pos.x * side, pos.y, pos.z)
		var d := Vector3(look.x * side, look.y, look.z).normalized()
		var e := pivot(parent, at)
		e.basis = Basis.looking_at(d, Vector3.UP)
		part(e, "ball", Vector3(2.0, 2.0, 1.7) * r, Vector3.ZERO, sclera)
		part(e, "ball", Vector3(2.0, 2.0, 0.5) * r * iris, Vector3(0, 0, -0.74 * r), eye)
		part(e, "ball", Vector3(2.0, 2.0, 0.5) * r * iris * 0.52, Vector3(0, 0, -0.84 * r), pupil)
		part(e, "ball", Vector3.ONE * r * 0.28, Vector3(0.22 * r * side, 0.24 * r, -0.9 * r), glint)
		if lid > 0.0:
			part(e, "ball", Vector3(2.2, 2.2, 1.9) * r, Vector3(0, r * (2.1 - 2.0 * lid), -0.02 * r),
				lid_mat if lid_mat else main, Vector3(-10, 0, 0))


## A rounded foot (w × h × len, centred at pos) with `toes` claws along its front edge.
func foot(parent: Node3D, size: Vector3, pos: Vector3, mat: StandardMaterial3D, toes: int = 3,
		toe_mat: StandardMaterial3D = null) -> void:
	part(parent, "ball", size, pos, mat)
	for i in toes:
		var u := 0.0 if toes == 1 else (float(i) / (toes - 1) - 0.5)
		var x := u * size.x * 0.7
		part(parent, "tip", Vector3(size.x * 0.22, size.z * 0.32, size.x * 0.22),
			pos + Vector3(x, -size.y * 0.15, -size.z * 0.5), toe_mat if toe_mat else claw,
			Vector3(-80, -u * 30.0, 0))


# --- Recipes ---------------------------------------------------------------------------

## Unknown id: a capsule with a core, so it is still readable.
func _r_fallback() -> void:
	var h := hips_at(0.0)
	part(h, "pill", Vector3(0.8, 1.6, 0.8), Vector3(0, 0.8, 0), main)
	part(h, "ball", Vector3(0.2, 0.2, 0.1), Vector3(0, 1.0, -0.4), glow)


## Cindrel - the starter, a bright-eyed fox cub with a flame on its tail (steps 483 and 581). The joints are
## tools/blender/cindrel_hero.py's JOINTS: change both together. The plain shapes only show with the art off.
func _r_cindrel() -> void:
	model.run_duty = 0.18   # short legs: it bounds along, more air than ground
	model.run_swing = 0.42
	var h := hips_at(0.515)
	part(h, "ball", Vector3(0.36, 0.30, 0.31), Vector3(0, -0.04, 0.01), main)
	part(h, "ball", Vector3(0.33, 0.34, 0.28), Vector3(0, 0.14, 0), main)
	part(h, "ball", Vector3(0.08, 0.10, 0.05), Vector3(0, 0.075, -0.15), glow)
	var hd := pivot(h, Vector3(0, 0.38, -0.02), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.56, 0.48, 0.5), Vector3(0, 0.26, 0), main)
	part(hd, "ball", Vector3(0.16, 0.13, 0.26), Vector3(0, 0.16, -0.23), belly)          # muzzle
	part(hd, "ball", Vector3(0.055, 0.04, 0.04), Vector3(0, 0.18, -0.36), dark)
	pair(hd, "tip", Vector3(0.22, 0.4, 0.08), Vector3(0.25, 0.6, 0.03), dark, Vector3(0, 0, -22))
	eyes(hd, 0.08, Vector3(0.117, 0.25, -0.17), Vector3(0.3, 0.05, -1.0))
	limbs(h, Vector3(0.21, 0.257, 0.0), "arms", func(p: Node3D, s: float):   # closer in, the off hand cannot reach a big gun
		part(p, "pill", Vector3(0.11, 0.3, 0.11), Vector3(0.035 * s, -0.105, 0), main, Vector3(0, 0, 28 * s))
		part(p, "ball", Vector3(0.13, 0.17, 0.13), Vector3(0.095 * s, -0.285, -0.02), dark)
		elbow(p, s, Vector3(0.285, 0.675, 0.030), Vector3(0.093 * s, -0.292, -0.040)))   # where cindrel_hero.py says the fist grips
	limbs(model, Vector3(0.105, 0.465, 0.0), "legs", func(p: Node3D, s: float):
		knee(p, s, Vector3(0.125, 0.290, -0.015), Vector3(0.138, 0.135, 0.012), -0.092)
		part(p, "pill", Vector3(0.20, 0.39, 0.20), Vector3(0.018 * s, -0.165, 0), main)
		foot(p, Vector3(0.22, 0.15, 0.32), Vector3(0.035 * s, -0.39, -0.07), dark, 3))
	var t0 := pivot(h, Vector3(0, -0.04, 0.10))
	part(t0, "pill", Vector3(0.16, 0.36, 0.16), Vector3(0, -0.05, 0.16), main, Vector3(80, 0, 0))
	var t1 := pivot(t0, Vector3(0, -0.065, 0.30))
	part(t1, "ball", Vector3(0.27, 0.34, 0.27), Vector3(0, 0.09, 0.14), main, Vector3(45, 0, 0))
	var t2 := pivot(t1, Vector3(0, 0.205, 0.24))
	part(t2, "ball", Vector3(0.29, 0.4, 0.29), Vector3(0, 0.15, 0.02), dark)
	var t3 := pivot(t2, Vector3(0, 0.31, 0.015))
	part(t3, "tip", Vector3(0.18, 0.44, 0.18), Vector3(0, 0.25, -0.04), glow)
	model.tail.assign([t0, t1, t2, t3])


## Flarelock - the gun form, a broad fox with slag chimneys on its shoulders (step 503). The joints are
## tools/blender/flarelock_hero.py's JOINTS: change both together. The plain shapes only show with the art off.
func _r_flarelock() -> void:
	model.heft = 1.35
	model.run_duty = 0.24
	model.run_swing = 0.48
	var h := hips_at(0.80)
	part(h, "ball", Vector3(0.44, 0.36, 0.38), Vector3(0, 0.02, 0.01), main)
	part(h, "ball", Vector3(0.62, 0.52, 0.42), Vector3(0, 0.32, 0), main)
	part(h, "ball", Vector3(0.12, 0.15, 0.08), Vector3(0, 0.23, -0.2), glow)
	pair(h, "cyl", Vector3(0.14, 0.34, 0.14), Vector3(0.33, 0.62, 0.13), dark, Vector3(22, 0, -20))
	pair(h, "cyl", Vector3(0.11, 0.28, 0.11), Vector3(0.19, 0.57, 0.23), dark, Vector3(36, 0, -12))
	var hd := pivot(h, Vector3(0, 0.55, -0.06), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.48, 0.4, 0.42), Vector3(0, 0.18, -0.05), main)
	part(hd, "ball", Vector3(0.18, 0.14, 0.28), Vector3(0, 0.1, -0.28), belly)
	part(hd, "ball", Vector3(0.07, 0.05, 0.04), Vector3(0, 0.13, -0.42), dark)
	pair(hd, "tip", Vector3(0.18, 0.26, 0.07), Vector3(0.21, 0.42, 0.0), dark, Vector3(0, 0, -28))
	eyes(hd, 0.06, Vector3(0.09, 0.19, -0.23), Vector3(0.3, 0.0, -1.0), 0.3)
	limbs(h, Vector3(0.33, 0.44, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.18, 0.44, 0.18), Vector3(0.05 * s, -0.17, 0.01), main, Vector3(0, 0, 22 * s))
		part(p, "ball", Vector3(0.2, 0.24, 0.2), Vector3(0.115 * s, -0.52, -0.05), dark)
		elbow(p, s, Vector3(0.415, 1.030, 0.045), Vector3(0.082 * s, -0.509, -0.048)))   # where flarelock_hero.py says the fist grips
	limbs(model, Vector3(0.14, 0.76, 0.0), "legs", func(p: Node3D, s: float):
		knee(p, s, Vector3(0.200, 0.47, -0.070), Vector3(0.215, 0.25, 0.055), -0.109)
		part(p, "pill", Vector3(0.25, 0.6, 0.27), Vector3(0.05 * s, -0.27, 0), main)
		foot(p, Vector3(0.26, 0.2, 0.4), Vector3(0.09 * s, -0.66, -0.08), dark, 3))
	var t0 := pivot(h, Vector3(0, -0.02, 0.14))
	part(t0, "pill", Vector3(0.22, 0.42, 0.22), Vector3(0, -0.08, 0.17), main, Vector3(70, 0, 0))
	var t1 := pivot(t0, Vector3(0, -0.15, 0.31))
	part(t1, "ball", Vector3(0.4, 0.38, 0.4), Vector3(0, 0.03, 0.12), main)
	var t2 := pivot(t1, Vector3(0, 0.09, 0.26))
	part(t2, "ball", Vector3(0.36, 0.4, 0.36), Vector3(0, 0.12, 0.05), dark)
	var t3 := pivot(t2, Vector3(0, 0.26, 0.06))
	part(t3, "tip", Vector3(0.11, 0.4, 0.11), Vector3(0, 0.3, -0.06), glow)
	model.tail.assign([t0, t1, t2, t3])


## Ashveil - the spell form, a slight fox whose mane and tail stream back as smoke (step 521). The joints are
## tools/blender/ashveil_hero.py's JOINTS: change both together ("Mane" is the skin's own bone, sprung by SkinRig).
func _r_ashveil() -> void:
	model.heft = 0.9
	model.run_duty = 0.26
	model.run_swing = 0.48
	var h := hips_at(0.90)
	part(h, "ball", Vector3(0.25, 0.24, 0.22), Vector3(0, 0.03, 0.03), main)
	part(h, "ball", Vector3(0.30, 0.44, 0.24), Vector3(0, 0.27, -0.02), main)
	part(h, "ball", Vector3(0.08, 0.10, 0.06), Vector3(0, 0.22, -0.13), glow)
	part(h, "tip", Vector3(0.3, 0.5, 0.26), Vector3(0, 0.5, 0.2), belly, Vector3(80, 0, 0))   # mane
	var hd := pivot(h, Vector3(0, 0.55, -0.12), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.38, 0.33, 0.37), Vector3(0, 0.14, -0.05), main)
	part(hd, "ball", Vector3(0.12, 0.10, 0.26), Vector3(0, 0.07, -0.28), belly)
	part(hd, "ball", Vector3(0.05, 0.04, 0.04), Vector3(0, 0.08, -0.40), dark)
	pair(hd, "tip", Vector3(0.15, 0.32, 0.06), Vector3(0.20, 0.37, 0.04), dark, Vector3(12, 0, -30))
	eyes(hd, 0.055, Vector3(0.08, 0.13, -0.20), Vector3(0.3, 0.0, -1.0), 0.3)
	limbs(h, Vector3(0.185, 0.39, -0.045), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.11, 0.42, 0.11), Vector3(0.02 * s, -0.18, 0.02), main, Vector3(0, 0, 14 * s))
		part(p, "ball", Vector3(0.15, 0.2, 0.15), Vector3(0.05 * s, -0.47, -0.06), dark)
		elbow(p, s, Vector3(0.228, 1.095, -0.010), Vector3(0.031 * s, -0.497, -0.065)))   # where ashveil_hero.py says the fist grips
	limbs(model, Vector3(0.10, 0.86, 0.02), "legs", func(p: Node3D, s: float):
		knee(p, s, Vector3(0.128, 0.545, -0.070), Vector3(0.140, 0.27, 0.095), -0.064)
		part(p, "pill", Vector3(0.18, 0.66, 0.19), Vector3(0.03 * s, -0.3, 0), main)
		foot(p, Vector3(0.2, 0.16, 0.32), Vector3(0.045 * s, -0.78, -0.05), dark, 3))
	var t0 := pivot(h, Vector3(0, 0, 0.13))
	part(t0, "pill", Vector3(0.14, 0.42, 0.14), Vector3(0, -0.09, 0.16), main, Vector3(65, 0, 0))
	var t1 := pivot(t0, Vector3(0, -0.18, 0.32))
	part(t1, "ball", Vector3(0.24, 0.24, 0.36), Vector3(0, 0, 0.16), main)
	var t2 := pivot(t1, Vector3(0, 0.04, 0.34))
	part(t2, "ball", Vector3(0.3, 0.32, 0.32), Vector3(0, 0.1, 0.1), dark)
	var t3 := pivot(t2, Vector3(0, 0.19, 0.18))
	part(t3, "tip", Vector3(0.16, 0.45, 0.16), Vector3(0, 0.36, 0.04), glow)
	model.tail.assign([t0, t1, t2, t3])


## Pyrefang — lean upright fire-wolf (Slash line); flame blades along the jaw, flame mane.
func _r_pyrefang() -> void:
	model.run_duty = 0.27
	model.run_swing = 0.5
	limbs(model, Vector3(0.17, 0.86, 0.04), "legs", func(p: Node3D, s: float):
		knee(p, s, Vector3(0.158, 0.53, -0.075), Vector3(0.172, 0.27, 0.110), -0.064)
		part(p, "pill", Vector3(0.22, 0.52, 0.26), Vector3(0, -0.22, 0.02), main, Vector3(-12, 0, 0))   # thigh
		part(p, "pill", Vector3(0.14, 0.44, 0.15), Vector3(0, -0.6, 0.07), main, Vector3(12, 0, 0))     # shin
		part(p, "ball", Vector3(0.17, 0.16, 0.17), Vector3(0, -0.36, -0.02), dark)                     # knee guard
		foot(p, Vector3(0.18, 0.1, 0.3), Vector3(0, -0.82, -0.06), dark, 3))
	var h := hips_at(0.9)
	part(h, "ball", Vector3(0.4, 0.3, 0.32), Vector3(0, 0, 0.02), main)
	part(h, "pill", Vector3(0.46, 0.72, 0.36), Vector3(0, 0.4, -0.06), main, Vector3(-12, 0, 0))
	part(h, "ball", Vector3(0.32, 0.44, 0.18), Vector3(0, 0.44, -0.2), belly)
	part(h, "ball", Vector3(0.14, 0.14, 0.08), Vector3(0, 0.48, -0.3), glow)
	part(h, "box", Vector3(0.36, 0.05, 0.3), Vector3(0, 0.08, -0.02), dark)                            # belt
	# Shoulder plates of cooled rock, rounded, with a glowing seam.
	pair(h, "ball", Vector3(0.26, 0.16, 0.3), Vector3(0.25, 0.74, -0.06), accent, Vector3(0, 0, -22))
	pair(h, "box", Vector3(0.16, 0.025, 0.025), Vector3(0.27, 0.79, -0.21), glow, Vector3(0, 0, -22))
	for i in 5:   # the flame mane
		var x := -0.18 + 0.09 * i
		part(h, "tip", Vector3(0.12, 0.38 - absf(x) * 0.6, 0.12), Vector3(x, 0.76, 0.14), glow, Vector3(55, 0, -x * 100.0))
	limbs(h, Vector3(0.3, 0.68, -0.06), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.14, 0.42, 0.14), Vector3(0, -0.18, 0), main)
		part(p, "pill", Vector3(0.13, 0.38, 0.13), Vector3(0, -0.48, -0.06), main, Vector3(20, 0, 0))
		part(p, "cyl", Vector3(0.15, 0.08, 0.15), Vector3(0, -0.56, -0.08), dark, Vector3(20, 0, 0))     # wrist wrap
		for k in 3:
			part(p, "tip", Vector3(0.045, 0.15, 0.045), Vector3(-0.045 + 0.045 * k, -0.72, -0.12), claw, Vector3(160, 0, 0))
		elbow(p, s, Vector3(0.325, 1.300, -0.015), Vector3(0.001 * s, -0.658, -0.066)))   # where pyrefang_hero.py says the fist grips
	var hd := pivot(h, Vector3(0, 0.86, -0.14), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.38, 0.34, 0.4), Vector3(0, 0.08, 0), main)
	# A tapering wolf muzzle (two balls, not a box), a black nose and a lighter jaw.
	part(hd, "ball", Vector3(0.24, 0.2, 0.34), Vector3(0, 0.03, -0.25), main, Vector3(-6, 0, 0))
	part(hd, "ball", Vector3(0.16, 0.14, 0.24), Vector3(0, 0.02, -0.42), main, Vector3(-8, 0, 0))
	part(hd, "ball", Vector3(0.09, 0.07, 0.07), Vector3(0, 0.06, -0.54), pupil)
	part(hd, "ball", Vector3(0.2, 0.08, 0.32), Vector3(0, -0.07, -0.3), belly)
	pair(hd, "tip", Vector3(0.035, 0.08, 0.035), Vector3(0.06, -0.05, -0.47), claw, Vector3(180, 0, 0))  # fangs
	pair(hd, "wedge", Vector3(0.05, 0.38, 0.1), Vector3(0.13, -0.06, -0.24), glow, Vector3(-100, 0, 0))  # jaw blades
	eyes(hd, 0.055, Vector3(0.11, 0.13, -0.16), Vector3(0.35, 0.0, -1.0), 0.35)
	pair(hd, "tip", Vector3(0.12, 0.3, 0.1), Vector3(0.12, 0.3, 0.08), main, Vector3(20, 0, -10))       # ears
	pair(hd, "tip", Vector3(0.06, 0.18, 0.04), Vector3(0.12, 0.28, 0.05), dark, Vector3(20, 0, -10))
	var t0 := pivot(h, Vector3(0, 0.02, 0.2))
	part(t0, "pill", Vector3(0.17, 0.5, 0.17), Vector3(0, -0.05, 0.2), main, Vector3(70, 0, 0))
	var t1 := pivot(t0, Vector3(0, -0.1, 0.42))
	part(t1, "pill", Vector3(0.15, 0.45, 0.15), Vector3(0, -0.02, 0.18), main, Vector3(80, 0, 0))
	var t2 := pivot(t1, Vector3(0, -0.04, 0.38))
	part(t2, "tip", Vector3(0.22, 0.52, 0.22), Vector3(0, 0.05, 0.18), glow, Vector3(75, 0, 0))
	part(t2, "tip", Vector3(0.11, 0.34, 0.11), Vector3(0, 0.06, 0.2), eye, Vector3(72, 0, 0))
	model.tail.assign([t0, t1, t2])


## Magmaul — hulking fire brute (Blunt line); boulder fists, glowing cracks, sunken head.
func _r_magmaul() -> void:
	model.run_duty = 0.21   # short legs under a big body: long, heavy bounds, not a patter
	model.run_swing = 0.7
	model.heft = 1.8
	limbs(model, Vector3(0.36, 0.56, 0.06), "legs", func(p: Node3D, s: float):
		knee(p, s, Vector3(0.335, 0.42, -0.055), Vector3(0.355, 0.27, 0.045), -0.139)
		part(p, "pill", Vector3(0.4, 0.52, 0.44), Vector3(0, -0.18, 0), main)
		foot(p, Vector3(0.44, 0.18, 0.52), Vector3(0, -0.47, -0.08), accent, 3, dark))
	var h := hips_at(0.62)
	part(h, "ball", Vector3(1.0, 0.9, 0.8), Vector3(0, 0.4, 0.02), main)
	part(h, "ball", Vector3(1.3, 0.85, 0.9), Vector3(0, 0.92, -0.06), main)
	part(h, "ball", Vector3(0.62, 0.5, 0.2), Vector3(0, 0.42, -0.33), belly)
	part(h, "ball", Vector3(0.3, 0.3, 0.14), Vector3(0, 0.84, -0.48), glow)
	# Glowing cracks running over the chest and back.
	part(h, "box", Vector3(0.05, 0.42, 0.04), Vector3(0.24, 0.98, -0.47), glow, Vector3(0, 0, 25))
	part(h, "box", Vector3(0.05, 0.36, 0.04), Vector3(-0.26, 0.9, -0.46), glow, Vector3(0, 0, -30))
	part(h, "box", Vector3(0.05, 0.3, 0.04), Vector3(0.12, 0.3, -0.37), glow, Vector3(0, 0, -15))
	part(h, "box", Vector3(0.05, 0.5, 0.04), Vector3(0.1, 0.95, 0.49), glow, Vector3(0, 0, 20))
	# Boulder shoulders: lumpy clusters of rock.
	for side in [1.0, -1.0]:
		part(h, "ball", Vector3(0.55, 0.45, 0.55), Vector3(0.55 * side, 1.22, 0.08), accent, Vector3(0, 30 * side, 10))
		part(h, "ball", Vector3(0.32, 0.28, 0.34), Vector3(0.3 * side, 1.36, 0.22), accent, Vector3(20, 0, 0))
		part(h, "ball", Vector3(0.26, 0.22, 0.26), Vector3(0.72 * side, 1.38, -0.06), accent)
	for i in 3:
		part(h, "wedge", Vector3(0.26, 0.3, 0.16), Vector3(0, 1.3 - i * 0.22, 0.32 + i * 0.1), accent, Vector3(35, 0, 0))
	var hd := pivot(h, Vector3(0, 1.0, -0.46), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.52, 0.44, 0.5), Vector3(0, 0.06, -0.04), main)
	pair(hd, "ball", Vector3(0.26, 0.1, 0.16), Vector3(0.12, 0.185, -0.25), accent, Vector3(0, 0, 20))  # scowling brow
	part(hd, "ball", Vector3(0.5, 0.2, 0.34), Vector3(0, -0.12, -0.14), dark)                          # jaw
	pair(hd, "tip", Vector3(0.08, 0.2, 0.08), Vector3(0.16, -0.02, -0.3), claw)                         # tusks
	eyes(hd, 0.055, Vector3(0.12, 0.1, -0.26), Vector3(0.2, 0.0, -1.0), 0.3, main)
	part(hd, "ball", Vector3(0.12, 0.08, 0.08), Vector3(0, 0.04, -0.32), main)                          # nose
	limbs(h, Vector3(0.74, 1.12, -0.04), "arms", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.42, 0.42, 0.42), Vector3.ZERO, main)
		part(p, "pill", Vector3(0.32, 0.5, 0.34), Vector3(0, -0.3, 0), main)
		part(p, "pill", Vector3(0.4, 0.5, 0.42), Vector3(0, -0.66, -0.04), main)
		# Boulder fist: a big knuckled rock, glowing between the knuckles.
		part(p, "ball", Vector3(0.58, 0.5, 0.6), Vector3(0, -1.0, -0.08), accent, Vector3(10, 20 * s, 0))
		for k in 3:
			part(p, "ball", Vector3(0.2, 0.2, 0.2), Vector3((k - 1) * 0.17, -0.98, -0.34), accent)
		part(p, "box", Vector3(0.42, 0.06, 0.06), Vector3(0, -0.9, -0.34), glow)
		elbow(p, s, Vector3(0.830, 1.300, 0.025), Vector3(-0.001 * s, -0.958, -0.074)))   # where magmaul_hero.py says the fist grips
	var t0 := pivot(h, Vector3(0, 0.1, 0.38))
	part(t0, "tip", Vector3(0.32, 0.52, 0.32), Vector3(0, 0, 0.2), accent, Vector3(75, 0, 0))
	var t1 := pivot(t0, Vector3(0, -0.1, 0.36))
	var t2 := pivot(t1, Vector3(0, 0.1, 0.31))
	model.tail.assign([t0, t1, t2])


## Brood Frog (step 289) — the Matriarch's brood: a small Gloomtoad, shrunk to a froglet.
## Its mesh is its own (step 325, monsters_gloam.py): a big head, thin legs, tadpole gills.
func _r_brood_frog() -> void:
	_toad()
	model.scale = Vector3.ONE * 0.42


## Gristlehop — neutral hopping skirmisher; huge hind legs, long ears, bone spurs.
func _r_gristlehop() -> void:
	_hopper()
	for i in 2:
		hock(model.legs[i], 1.0 - 2.0 * i, Vector3(0.28, 0.22, -0.07), Vector3(0.285, 0.145, 0.3), -0.21)
	hands(Vector3(0.02, -0.14, 0.06), Vector3(0.0, -0.36, -0.07), 0.14, 0.35, 0.13)


## Its body, which Patient Nine grew out of.
func _hopper() -> void:
	model.gait = "hop"
	limbs(model, Vector3(0.24, 0.42, 0.12), "legs", func(p: Node3D, _s: float):
		part(p, "ball", Vector3(0.3, 0.48, 0.52), Vector3(0, -0.06, 0.04), main)            # haunch
		part(p, "pill", Vector3(0.14, 0.36, 0.14), Vector3(0, -0.24, -0.06), main, Vector3(-40, 0, 0))
		# A long hare's foot, padded underneath, with three toe claws.
		part(p, "ball", Vector3(0.18, 0.1, 0.44), Vector3(0, -0.37, -0.14), main)
		part(p, "ball", Vector3(0.12, 0.04, 0.32), Vector3(0, -0.41, -0.14), belly)
		for k in 3:
			part(p, "tip", Vector3(0.04, 0.08, 0.04), Vector3((k - 1) * 0.05, -0.39, -0.36), claw, Vector3(-80, 0, 0)))
	var h := hips_at(0.6)
	part(h, "ball", Vector3(0.62, 0.7, 0.62), Vector3(0, 0.18, 0), main, Vector3(-15, 0, 0))
	part(h, "ball", Vector3(0.42, 0.5, 0.3), Vector3(0, 0.12, -0.2), belly)
	part(h, "ball", Vector3(0.14, 0.14, 0.08), Vector3(0, 0.22, -0.33), glow)
	for i in 3:   # bone spurs down the back
		part(h, "tip", Vector3(0.1, 0.22 - i * 0.03, 0.1), Vector3(0, 0.48 - i * 0.15, 0.14 + i * 0.09), claw, Vector3(40 + i * 10, 0, 0))
	var hd := pivot(h, Vector3(0, 0.52, -0.1), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.5, 0.42, 0.48), Vector3(0, 0.04, -0.06), main)
	part(hd, "ball", Vector3(0.3, 0.2, 0.24), Vector3(0, -0.04, -0.28), belly)               # muzzle
	part(hd, "ball", Vector3(0.08, 0.05, 0.05), Vector3(0, 0.02, -0.4), dark)               # nose
	pair(hd, "box", Vector3(0.045, 0.07, 0.02), Vector3(0.025, -0.12, -0.37), claw)          # buck teeth
	pair(hd, "ball", Vector3(0.1, 0.06, 0.06), Vector3(0.16, -0.04, -0.22), main)           # cheeks
	eyes(hd, 0.07, Vector3(0.15, 0.11, -0.22), Vector3(0.4, 0.05, -1.0))
	# Long ears with a pale inside, a little kink at the tip.
	for side in [1.0, -1.0]:
		var ear := pivot(hd, Vector3(0.12 * side, 0.2, 0.04))
		ear.rotation_degrees = Vector3(20, 0, -18 * side)
		part(ear, "pill", Vector3(0.13, 0.48, 0.07), Vector3(0, 0.22, 0), main)
		part(ear, "pill", Vector3(0.07, 0.36, 0.03), Vector3(0, 0.22, -0.03), belly)
		part(ear, "pill", Vector3(0.11, 0.18, 0.06), Vector3(0.03 * side, 0.48, 0.03), main, Vector3(-30, 0, -20 * side))
	part(hd, "tip", Vector3(0.08, 0.16, 0.08), Vector3(0, 0.27, -0.2), claw, Vector3(-20, 0, 0))
	limbs(h, Vector3(0.2, 0.0, -0.24), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.1, 0.3, 0.1), Vector3(0, -0.12, -0.04), main)
		part(p, "ball", Vector3(0.12, 0.08, 0.14), Vector3(0, -0.28, -0.08), main)
		pair(p, "tip", Vector3(0.025, 0.06, 0.025), Vector3(0.03, -0.3, -0.15), claw, Vector3(-80, 0, 0))
		hand(p, Vector3(0, -0.28, -0.1), s))
	var t0 := pivot(h, Vector3(0, -0.02, 0.3))
	part(t0, "ball", Vector3(0.22, 0.22, 0.2), Vector3(0, 0, 0.06), belly)
	part(t0, "ball", Vector3(0.16, 0.16, 0.14), Vector3(0.04, 0.05, 0.12), belly)
	model.tail.assign([t0])


## Mirebulb — water bulb-plant caster on root legs; a glowing bud opens to cast.
func _r_mirebulb() -> void:
	for z in [-0.18, 0.18]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.22 * side, 0.32, z))
			part(p, "pill", Vector3(0.13, 0.44, 0.13), Vector3(0.06 * side, -0.15, z * 0.3), dark,
				Vector3(-60.0 * z, 0, 25 * side))
			# A splayed root tip.
			part(p, "tip", Vector3(0.1, 0.16, 0.1), Vector3(0.12 * side, -0.34, z * 0.5), dark,
				Vector3(-140.0 * z, 0, 160 * side))
			model.legs.append(p)
	var h := hips_at(0.35)
	part(h, "ball", Vector3(0.9, 0.85, 0.9), Vector3(0, 0.38, 0), main)
	# Pale bulb-skin ridges running up the body, like a squash.
	for i in 3:
		var rib := part(h, "ball", Vector3(0.035, 0.86, 0.915), Vector3(0, 0.38, 0), dark)
		rib.rotation = Vector3(0, PI / 2.0 + (i - 1) * 0.6, 0)
	for v in [Vector3(0.6, 0.5, 0.5), Vector3(-0.7, 0.2, 0.4), Vector3(0.2, -0.2, 0.9), Vector3(-0.4, 0.7, -0.5)]:
		var d: Vector3 = v.normalized()
		var spot := part(h, "ball", Vector3(0.18, 0.05, 0.18), Vector3(0, 0.38, 0) + d * Vector3(0.45, 0.42, 0.45), belly)
		spot.basis = Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(0.18, 0.05, 0.18))
	# A round mouth with a glowing throat (its core) and lips.
	part(h, "cyl", Vector3(0.3, 0.06, 0.3), Vector3(0, 0.3, -0.42), dark, Vector3(90, 0, 0))
	part(h, "ball", Vector3(0.2, 0.2, 0.1), Vector3(0, 0.3, -0.43), glow)
	eyes(h, 0.08, Vector3(0.18, 0.55, -0.35), Vector3(0.45, 0.2, -1.0))
	part(h, "cyl", Vector3(0.14, 0.36, 0.14), Vector3(0, 0.92, 0), dark)
	part(h, "cyl", Vector3(0.22, 0.06, 0.22), Vector3(0, 0.78, 0), dark)
	var hd := pivot(h, Vector3(0, 1.05, 0), "Head")
	model.head = hd
	for i in 5:
		var a := TAU * i / 5.0
		part(hd, "wedge", Vector3(0.22, 0.42, 0.06), Vector3(sin(a) * 0.12, 0.16, cos(a) * 0.12), accent,
			Vector3(25, rad_to_deg(a), 0))
	part(hd, "ball", Vector3(0.26, 0.3, 0.26), Vector3(0, 0.18, 0), glow)
	# Leaf arms: a broad leaf with a midrib, curling at the tip.
	limbs(h, Vector3(0.42, 0.5, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.55, 0.04, 0.3), Vector3(0.25 * s, 0, 0), main, Vector3(0, 0, -20 * s))
		part(p, "box", Vector3(0.5, 0.025, 0.025), Vector3(0.24 * s, 0.02, 0), dark, Vector3(0, 0, -20 * s))
		part(p, "ball", Vector3(0.2, 0.04, 0.16), Vector3(0.5 * s, 0.06, 0), main, Vector3(0, 0, 20 * s))
		hand(p, Vector3(0.45 * s, 0, 0), s))


## Rustcarapace — ground beetle-crab brute; rusted dome shell, amber seams, a horn to ram with.
func _r_rustcarapace() -> void:
	for z in [-0.35, 0.35]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.45 * side, 0.45, z))
			# A jointed leg: upper segment out, lower segment down to a pointed foot.
			part(p, "pill", Vector3(0.18, 0.34, 0.18), Vector3(0.12 * side, -0.06, 0), dark, Vector3(0, 0, 55 * side))
			part(p, "ball", Vector3(0.16, 0.16, 0.16), Vector3(0.24 * side, -0.14, 0), accent)
			part(p, "pill", Vector3(0.14, 0.36, 0.14), Vector3(0.22 * side, -0.3, 0), dark, Vector3(0, 0, 10 * side))
			part(p, "tip", Vector3(0.1, 0.14, 0.1), Vector3(0.21 * side, -0.46, 0), claw, Vector3(180, 0, 0))
			model.legs.append(p)
	splay(Vector3(0.27, 0.1, 0), Vector3(0.4, -0.46, 0), [Vector2(-0.07, -0.16), Vector2(0.07, 0.16)])
	var h := hips_at(0.55)
	part(h, "ball", Vector3(1.0, 0.5, 1.2), Vector3(0, 0.1, 0), dark)
	part(h, "ball", Vector3(1.4, 1.0, 1.6), Vector3(0, 0.45, 0.08), main)
	# The shell's rim and its split down the middle (the seams glow).
	part(h, "cyl", Vector3(1.42, 0.08, 1.62), Vector3(0, 0.2, 0.08), accent)
	var c := Vector3(0, 0.45, 0.08)
	part(h, "ball", Vector3(0.05, 1.015, 1.615), c, glow)
	pair(h, "ball", Vector3(0.04, 0.9, 1.45), c + Vector3(0.36, 0.0, 0.0), glow, Vector3(0, 0, 38))
	# Rust patches and rivet bumps on the shell.
	for v in [Vector3(0.5, 0.75, 0.3), Vector3(-0.55, 0.7, 0.25), Vector3(0.3, 0.8, -0.45), Vector3(-0.35, 0.85, -0.3), Vector3(0.6, 0.5, -0.1)]:
		var d: Vector3 = v.normalized()
		var spot := part(h, "ball", Vector3(0.3, 0.06, 0.3), c + d * Vector3(0.7, 0.5, 0.8), accent)
		spot.basis = Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(0.32, 0.06, 0.28))
	part(h, "ball", Vector3(0.24, 0.22, 0.12), Vector3(0, 0.35, -0.66), glow)
	var hd := pivot(h, Vector3(0, 0.35, -0.7), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.6, 0.45, 0.45), Vector3(0, 0, -0.1), main)
	part(hd, "ball", Vector3(0.64, 0.14, 0.4), Vector3(0, 0.16, -0.1), accent)          # head plate
	part(hd, "tip", Vector3(0.24, 0.82, 0.24), Vector3(0, 0.32, -0.32), accent, Vector3(-35, 0, 0))
	part(hd, "tip", Vector3(0.11, 0.22, 0.11), Vector3(0, 0.62, -0.53), glow, Vector3(-35, 0, 0))
	eyes(hd, 0.06, Vector3(0.2, 0.07, -0.27), Vector3(0.6, 0.1, -1.0), 0.3, accent)
	pair(hd, "tip", Vector3(0.08, 0.3, 0.08), Vector3(0.14, -0.15, -0.32), claw, Vector3(-90, 0, 20))   # mandibles
	pair(hd, "pill", Vector3(0.03, 0.3, 0.03), Vector3(0.1, 0.22, -0.2), dark, Vector3(-40, 0, -25))   # feelers
	limbs(h, Vector3(0.55, 0.2, -0.5), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.2, 0.5, 0.2), Vector3(0, -0.1, -0.15), main, Vector3(-60, 0, 0))
		# A pincer: a heavy fixed jaw and a thinner moving one.
		part(p, "ball", Vector3(0.28, 0.24, 0.3), Vector3(0, -0.15, -0.4), accent)
		part(p, "tip", Vector3(0.14, 0.32, 0.12), Vector3(0.04 * s, -0.1, -0.6), accent, Vector3(-95, 15 * s, 0))
		part(p, "tip", Vector3(0.09, 0.26, 0.08), Vector3(-0.04 * s, -0.22, -0.58), accent, Vector3(-80, -20 * s, 0))
		hand(p, Vector3(0, -0.15, -0.5), s))


## Glimmerwick (step 402, GDD 20): the Lantern Deep's guide, a placid wagon-sized burrowing beetle. Six legs (a
## tripod gait), two digging spades for arms, and wing cases hinged at their outer edge like a lantern's shutters
## (Wing0/1, opened by `model.shutters`) over the lamp organ on its back.
func _r_glimmerwick() -> void:
	for z in [-0.42, 0.22, 0.82]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.6 * side, 0.62, z))
			part(p, "pill", Vector3(0.16, 0.5, 0.16), Vector3(0.2 * side, 0.02, 0), dark, Vector3(0, 0, 70 * side))
			part(p, "pill", Vector3(0.11, 0.6, 0.11), Vector3(0.42 * side, -0.28, 0), dark, Vector3(0, 0, 10 * side))
			model.legs.append(p)
	splay(Vector3(0.3, 0.14, 0), Vector3(0.55, -0.615, 0), [Vector2(-0.08, -0.192), Vector2(0.01, 0.024), Vector2(0.1, 0.24)])
	var h := hips_at(0.78)
	part(h, "ball", Vector3(1.4, 0.8, 2.3), Vector3(0, 0.05, 0.15), dark)
	part(h, "ball", Vector3(0.9, 0.9, 1.3), Vector3(0, 0.36, 0.4), glow)
	part(h, "ball", Vector3(1.5, 0.95, 0.9), Vector3(0, 0.18, -0.6), main)
	for side in [1.0, -1.0]:
		var w := pivot(h, Vector3(0.72 * side, 0.12, 0.4))
		part(w, "ball", Vector3(0.5, 0.9, 1.7), Vector3(-0.28 * side, 0.3, 0), main)
		model.wings.append(w)
	model.shutters = 0.35
	var hd := pivot(h, Vector3(0, -0.02, -1.0), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.62, 0.42, 0.5), Vector3(0, 0, -0.14), dark)
	pair(hd, "ball", Vector3(0.17, 0.19, 0.17), Vector3(0.24, 0.07, -0.24), eye)
	pair(hd, "pill", Vector3(0.04, 0.5, 0.04), Vector3(0.24, 0.26, -0.4), accent, Vector3(-50, 0, -30))
	limbs(h, Vector3(0.5, -0.1, -0.78), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.18, 0.4, 0.18), Vector3(0.12 * s, -0.12, -0.12), dark, Vector3(-40, 0, 40 * s))
		part(p, "ball", Vector3(0.34, 0.2, 0.44), Vector3(0.16 * s, -0.42, -0.32), accent)
		hand(p, Vector3(0.16 * s, -0.5, -0.4), s))


## The Lode Warden (step 428, GDD 20): the Drowned Gate's boss. A blind burrower, half mole and half pangolin, low and very
## wide: digging forelimbs out to the sides (arms), short hind legs, a plated tail. On its back the lode, a crag of magnetite
## with the great lamps it swallowed ("crown_lode", "sac_lamps") and the mine's iron stuck to it ("array_iron"); round its
## snout a star of feelers ("mane_star") it finds you with. The game scales it up.
func _r_lode_warden() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.46, 0.52, 0.72), "legs", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.4, 0.5, 0.52), Vector3(0.04 * s, 0.0, 0.0), dark)
		part(p, "ball", Vector3(0.28, 0.14, 0.42), Vector3(0.1 * s, -0.44, -0.12), belly))
	splay(Vector3(0.09, -0.22, -0.07), Vector3(0.12, -0.5, -0.12))
	var h := hips_at(0.78)
	part(h, "ball", Vector3(1.75, 1.2, 1.5), Vector3(0, 0.1, -0.32), main)
	part(h, "ball", Vector3(1.25, 0.95, 1.5), Vector3(0, 0.0, 0.45), main)
	part(h, "cone", Vector3(0.9, 0.7, 0.9), Vector3(0, 0.85, -0.1), accent)
	part(h, "ball", Vector3(0.36, 0.36, 0.36), Vector3(0, 0.85, 0.25), glow)
	var hd := pivot(h, Vector3(0, -0.06, -0.98), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.8, 0.5, 0.9), Vector3(0, 0, -0.2), main)
	part(hd, "ball", Vector3(0.55, 0.55, 0.16), Vector3(0, -0.06, -0.68), belly)
	pair(hd, "ball", Vector3(0.05, 0.04, 0.04), Vector3(0.27, 0.12, -0.36), eye)
	limbs(h, Vector3(0.7, 0.0, -0.52), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.4, 0.7, 0.4), Vector3(0.2 * s, -0.12, -0.1), dark, Vector3(-20, 0, 55 * s))
		part(p, "ball", Vector3(0.5, 0.2, 0.56), Vector3(0.46 * s, -0.58, -0.36), belly)
		hand(p, Vector3(0.46 * s, -0.6, -0.5), s))
	var t0 := pivot(h, Vector3(0, -0.06, 1.08))
	part(t0, "ball", Vector3(0.75, 0.42, 0.8), Vector3(0, -0.02, 0.24), main)
	var t1 := pivot(t0, Vector3(0, -0.1, 0.56))
	part(t1, "ball", Vector3(0.46, 0.24, 0.8), Vector3(0, -0.05, 0.3), main)
	model.tail.assign([t0, t1])
	model.walk_swing = 0.28     # short legs: short steps
	model.run_swing = 0.25
	model.sits = true
	forelegs(Vector3(0.42, -0.22, -0.12), Vector3(0.46, -0.52, -0.34), true)


## The Wickgulper (step 464, GDD 20): the endless Deep's colossus. A pale cave angler, all mouth, that crawls on its fins. "Jaw" and "Stalk"
## hang off the head: the fight opens one and swings the other. "Hips__sac" is the see-through gullet, "Stalk__sac" the false lamp and
## "Stalk__crown" what holds it (both break off). The game scales it up.
func _r_wickgulper() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.44, 0.42, 0.62), "legs", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.4, 0.3, 0.4), Vector3(0.18 * s, -0.12, 0.0), dark))
	splay(Vector3(0.24, -0.02, 0.04), Vector3(0.35, -0.32, 0.0))
	var h := hips_at(0.6)
	part(h, "ball", Vector3(1.5, 0.95, 1.7), Vector3(0, 0, 0.05), main)
	part(h, "ball", Vector3(1.2, 0.5, 0.9), Vector3(0, -0.03, 0.1), glow)
	var hd := pivot(h, Vector3(0, 0.12, -0.62), "Head")
	model.head = hd
	part(hd, "ball", Vector3(1.2, 0.5, 0.8), Vector3(0, 0.08, -0.14), main)
	pair(hd, "ball", Vector3(0.1, 0.1, 0.1), Vector3(0.42, 0.25, -0.28), eye)
	var jaw := pivot(hd, Vector3(0, -0.12, -0.02), "Jaw")
	model.extra_joints["Jaw"] = jaw
	part(jaw, "ball", Vector3(1.35, 0.4, 1.0), Vector3(0, -0.1, -0.3), belly)
	var stalk := pivot(hd, Vector3(0, 0.3, -0.06), "Stalk")
	model.extra_joints["Stalk"] = stalk
	part(stalk, "pill", Vector3(0.08, 0.8, 0.08), Vector3(0, 0.5, -0.3), dark, Vector3(-40, 0, 0))
	part(stalk, "ball", Vector3(0.25, 0.3, 0.25), Vector3(0, 0.45, -0.88), glow)
	limbs(h, Vector3(0.52, -0.1, -0.4), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.24, 0.6, 0.24), Vector3(0.3 * s, 0, -0.05), main, Vector3(0, 0, 70 * s))
		part(p, "ball", Vector3(0.7, 0.08, 0.8), Vector3(0.7 * s, -0.42, -0.2), accent)
		hand(p, Vector3(0.6 * s, -0.42, -0.2), s))
	var t0 := pivot(h, Vector3(0, 0.02, 1.14))
	part(t0, "ball", Vector3(0.5, 0.45, 0.8), Vector3(0, 0, 0.25), main)
	var t1 := pivot(t0, Vector3(0, -0.02, 0.6))
	part(t1, "ball", Vector3(0.3, 0.2, 0.8), Vector3(0, -0.03, 0.3), main)
	model.tail.assign([t0, t1])
	model.walk_swing = 0.28     # short legs: short steps
	model.run_swing = 0.32
	model.sits = true
	forelegs(Vector3(0.34, 0.1, -0.02), Vector3(0.55, -0.36, -0.17))


## Stormwing — thunder flyer; slate beak, lightning-edged wings, tail streamers.
func _r_stormwing() -> void:
	model.flyer = true
	var h := hips_at(0.75)
	part(h, "ball", Vector3(0.5, 0.45, 0.8), Vector3.ZERO, main)
	part(h, "ball", Vector3(0.36, 0.3, 0.5), Vector3(0, -0.1, -0.12), belly)
	part(h, "ball", Vector3(0.14, 0.14, 0.08), Vector3(0, -0.02, -0.38), glow)
	# Tucked talons.
	for side in [1.0, -1.0]:
		part(h, "pill", Vector3(0.06, 0.16, 0.06), Vector3(0.1 * side, -0.24, 0.05), accent)
		for k in 3:
			part(h, "tip", Vector3(0.03, 0.08, 0.03), Vector3(0.1 * side + (k - 1) * 0.03, -0.33, 0.02 - 0.02 * absf(k - 1)), claw, Vector3(160, 0, 0))
	var hd := pivot(h, Vector3(0, 0.12, -0.42), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.34, 0.3, 0.36), Vector3(0, 0, -0.04), main)
	# A hooked beak: upper bill curving over a short lower one.
	part(hd, "tip", Vector3(0.13, 0.32, 0.12), Vector3(0, -0.01, -0.3), accent, Vector3(-100, 0, 0))
	part(hd, "tip", Vector3(0.09, 0.18, 0.08), Vector3(0, -0.06, -0.26), dark, Vector3(-80, 0, 0))
	eyes(hd, 0.042, Vector3(0.115, 0.04, -0.15), Vector3(0.7, 0.05, -0.7), 0.35, main)
	for i in 3:
		part(hd, "tip", Vector3(0.06, 0.32 - absf(i - 1) * 0.06, 0.06), Vector3(-0.08 + 0.08 * i, 0.16, 0.1), glow, Vector3(60, 0, -(i - 1) * 20.0))
	# Wings: a shoulder arm, then fanned flight feathers tapering out, a glowing leading edge.
	limbs(h, Vector3(0.22, 0.1, 0.0), "wings", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.52, 0.07, 0.42), Vector3(0.24 * s, 0, 0.02), main)
		part(p, "ball", Vector3(0.5, 0.035, 0.07), Vector3(0.25 * s, 0.03, -0.17), glow)          # leading edge
		for k in 5:
			var yaw := (78.0 - 14.0 * k) * s
			var dir := Vector3(sin(deg_to_rad(yaw)), 0, cos(deg_to_rad(yaw)))
			var length := 0.46 - absf(k - 1.0) * 0.04
			part(p, "pill", Vector3(0.11, length, 0.025), Vector3(0.38 * s, -0.004 * k, 0.02 * k) + dir * length * 0.45,
				accent if k % 2 == 0 else main, Vector3(90, yaw, 0)))
	var t0 := pivot(h, Vector3(0, 0, 0.4))
	pair(t0, "pill", Vector3(0.07, 0.5, 0.025), Vector3(0.07, 0, 0.24), accent, Vector3(90, 10, 0))
	part(t0, "box", Vector3(0.04, 0.03, 0.55), Vector3(0, 0.02, 0.27), glow)
	part(t0, "tip", Vector3(0.1, 0.14, 0.04), Vector3(0, 0.02, 0.56), glow, Vector3(90, 0, 0))
	model.tail.assign([t0])
	wing_tip(0.42)


## Hexlantern — dark support spirit: a hooded lantern whose violet flame wards its allies.
func _r_hexlantern() -> void:
	model.flyer = true
	var h := hips_at(0.8)
	part(h, "cone", Vector3(0.7, 0.6, 0.7), Vector3(0, -0.5, 0), main, Vector3(180, 0, 0))
	part(h, "ball", Vector3(0.14, 0.14, 0.14), Vector3(0, -0.83, 0), glow)                   # a drip of flame
	part(h, "cyl", Vector3(0.54, 0.08, 0.54), Vector3(0, -0.22, 0), accent)
	part(h, "cyl", Vector3(0.6, 0.03, 0.6), Vector3(0, -0.18, 0), metal)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		part(h, "cyl", Vector3(0.045, 0.5, 0.045), Vector3(sin(a) * 0.21, 0.04, cos(a) * 0.21), metal)
	# The flame: a violet outer flame around a pale, hot heart.
	part(h, "ball", Vector3(0.32, 0.46, 0.32), Vector3(0, 0.02, 0), glow)
	part(h, "ball", Vector3(0.16, 0.24, 0.16), Vector3(0, -0.02, 0), eye)
	part(h, "cyl", Vector3(0.54, 0.08, 0.54), Vector3(0, 0.3, 0), accent)
	part(h, "cyl", Vector3(0.6, 0.03, 0.6), Vector3(0, 0.26, 0), metal)
	var hd := pivot(h, Vector3(0, 0.34, 0), "Head")
	model.head = hd
	part(hd, "cone", Vector3(0.74, 0.62, 0.74), Vector3(0, 0.3, 0.02), main)
	part(hd, "cyl", Vector3(0.78, 0.06, 0.78), Vector3(0, 0.02, 0.02), dark)                 # hood hem
	# A floppy hood tip, bent back.
	part(hd, "tip", Vector3(0.2, 0.32, 0.2), Vector3(0, 0.64, 0.16), main, Vector3(55, 0, 0))
	part(hd, "ball", Vector3(0.09, 0.09, 0.09), Vector3(0, 0.74, 0.34), glow)
	# The face in the hood's shadow: dark, with two glowing eyes.
	part(hd, "ball", Vector3(0.42, 0.3, 0.12), Vector3(0, 0.17, -0.24), accent)
	pair(hd, "ball", Vector3(0.1, 0.06, 0.04), Vector3(0.09, 0.19, -0.29), eye)
	pair(hd, "ball", Vector3(0.04, 0.025, 0.02), Vector3(0.08, 0.2, -0.31), glint)
	limbs(h, Vector3(0.38, 0.22, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.13, 0.32, 0.13), Vector3(0.02 * s, -0.12, 0), main, Vector3(0, 0, 15 * s))
		part(p, "cone", Vector3(0.2, 0.2, 0.2), Vector3(0.07 * s, -0.34, 0), main, Vector3(0, 0, 15 * s))  # bell sleeve
		part(p, "ball", Vector3(0.11, 0.11, 0.11), Vector3(0.1 * s, -0.46, 0), glow)
		hand(p, Vector3(0.1 * s, -0.46, 0), s))
	hem(-0.2)


## Warden (step 67) — a gilded floating guardian: a robe hanging from a golden breastplate, a
## faceless mask with one slit of light, a halo, a round tower shield on its left arm.
func _r_warden() -> void:
	model.flyer = true
	var h := hips_at(0.85)
	part(h, "cone", Vector3(0.62, 0.7, 0.62), Vector3(0, -0.5, 0), main, Vector3(180, 0, 0))
	part(h, "cyl", Vector3(0.5, 0.07, 0.5), Vector3(0, -0.16, 0), dark)
	part(h, "pill", Vector3(0.5, 0.5, 0.36), Vector3(0, 0.18, 0), accent)                     # breastplate
	part(h, "box", Vector3(0.1, 0.34, 0.04), Vector3(0, 0.18, -0.19), glow)                    # its seam
	pair(h, "ball", Vector3(0.26, 0.18, 0.28), Vector3(0.3, 0.42, 0), accent)                  # pauldrons
	var hd := pivot(h, Vector3(0, 0.6, 0), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.3, 0.34, 0.3), Vector3(0, 0.14, 0), main)
	part(hd, "box", Vector3(0.22, 0.04, 0.05), Vector3(0, 0.16, -0.15), eye)                   # the slit
	part(hd, "tip", Vector3(0.08, 0.26, 0.08), Vector3(0, 0.42, 0), metal)                     # crest
	part(hd, "cyl", Vector3(0.62, 0.025, 0.62), Vector3(0, 0.5, 0.0), glow)                    # halo
	limbs(h, Vector3(0.38, 0.4, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.13, 0.36, 0.13), Vector3(0.02 * s, -0.16, 0), main)
		if s > 0.0:
			# The tower shield: a round gold disc with a boss, held out in front.
			part(p, "cyl", Vector3(0.62, 0.07, 0.62), Vector3(0.1, -0.3, -0.22), accent, Vector3(90, 0, 0))
			part(p, "cyl", Vector3(0.5, 0.075, 0.5), Vector3(0.1, -0.3, -0.225), metal, Vector3(90, 0, 0))
			part(p, "ball", Vector3(0.18, 0.18, 0.1), Vector3(0.1, -0.3, -0.27), glow)
		hand(p, Vector3(0.04 * s, -0.4, -0.02), s))
	hem(-0.2)


## Mender (step 67) — a leaf-green floating healer: a layered petal robe, a wide leaf hood, a
## glowing heart-orb on its chest, a sprig staff in its right hand, a few drifting leaves.
func _r_mender() -> void:
	model.flyer = true
	var h := hips_at(0.8)
	part(h, "cone", Vector3(0.66, 0.66, 0.66), Vector3(0, -0.5, 0), main, Vector3(180, 0, 0))
	for i in 5:   # petal skirt
		var a := TAU * i / 5.0
		part(h, "tip", Vector3(0.18, 0.4, 0.06), Vector3(sin(a) * 0.3, -0.55, cos(a) * 0.3), accent,
			Vector3(180, rad_to_deg(a), 0))
	part(h, "cyl", Vector3(0.5, 0.07, 0.5), Vector3(0, -0.14, 0), dark)
	part(h, "pill", Vector3(0.42, 0.46, 0.32), Vector3(0, 0.16, 0), main)
	part(h, "ball", Vector3(0.18, 0.18, 0.1), Vector3(0, 0.18, -0.17), glow)                   # heart-orb
	part(h, "ball", Vector3(0.09, 0.09, 0.05), Vector3(0, 0.18, -0.21), eye)
	var hd := pivot(h, Vector3(0, 0.52, 0), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.3, 0.32, 0.3), Vector3(0, 0.12, 0), belly)
	pair(hd, "ball", Vector3(0.07, 0.05, 0.03), Vector3(0.08, 0.14, -0.14), eye)
	for k in 3:   # a leaf hood: three broad leaves round the head
		part(hd, "tip", Vector3(0.3, 0.5, 0.06), Vector3((k - 1) * 0.2, 0.34, 0.06 + abs(k - 1) * 0.02), accent,
			Vector3(-25, 0, (k - 1) * 28.0))
	limbs(h, Vector3(0.34, 0.36, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.12, 0.34, 0.12), Vector3(0.02 * s, -0.15, 0), main)
		if s > 0.0:
			part(p, "cyl", Vector3(0.05, 1.5, 0.05), Vector3(0.12, -0.3, -0.12), dark)           # staff
			part(p, "ball", Vector3(0.2, 0.2, 0.2), Vector3(0.12, 0.5, -0.12), glow)
			part(p, "tip", Vector3(0.1, 0.24, 0.04), Vector3(0.12, 0.72, -0.12), accent)
		hand(p, Vector3(0.04 * s, -0.38, -0.04), s))
	for k in 3:   # drifting leaves
		var a := TAU * k / 3.0 + 0.5
		part(h, "ball", Vector3(0.12, 0.04, 0.08), Vector3(sin(a) * 0.55, 0.3 + k * 0.2, cos(a) * 0.55), accent,
			Vector3(0, rad_to_deg(a), 20))
	hem(-0.2)


## Siltmaw — ground emerger (step 38): a sand-worm reared up out of its hole, a dirt collar round
## its base, banded body with back plates, a spade-shaped armoured head over a round toothed maw,
## and two short digging claws. No legs: it rocks (and mostly travels under the ground).
func _r_siltmaw() -> void:
	model.gait = "waddle"
	var h := hips_at(0.45)
	part(h, "pill", Vector3(0.74, 1.4, 0.68), Vector3(0, 0.15, 0.02), main, Vector3(-10, 0, 0))
	part(h, "ball", Vector3(0.5, 1.1, 0.2), Vector3(0, 0.15, -0.28), belly, Vector3(-10, 0, 0))
	for i in 3:   # back plates
		part(h, "ball", Vector3(0.5, 0.26, 0.22), Vector3(0, 0.55 - i * 0.32, 0.3 + i * 0.02), accent, Vector3(-20, 0, 0))
	part(h, "cyl", Vector3(1.2, 0.14, 1.2), Vector3(0, -0.4, 0), dark)                    # dirt collar
	var hd := pivot(h, Vector3(0, 0.82, -0.1), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.62, 0.46, 0.7), Vector3(0, 0.04, -0.14), main)
	part(hd, "ball", Vector3(0.74, 0.14, 0.78), Vector3(0, 0.2, -0.12), accent)              # head plate
	part(hd, "ball", Vector3(0.38, 0.34, 0.08), Vector3(0, -0.02, -0.48), dark)              # maw
	for i in 6:   # a ring of teeth round the maw
		var a := TAU * i / 6.0
		part(hd, "tip", Vector3(0.05, 0.1, 0.05), Vector3(cos(a) * 0.14, -0.02 + sin(a) * 0.12, -0.47), claw,
			Vector3(0, 0, rad_to_deg(a) + 90.0))
	eyes(hd, 0.05, Vector3(0.24, 0.14, -0.36), Vector3(0.7, 0.1, -1.0), 0.4, accent)
	limbs(h, Vector3(0.36, 0.25, -0.22), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.16, 0.36, 0.16), Vector3(0.06 * s, -0.12, -0.06), main, Vector3(-30, 0, 20 * s))
		part(p, "ball", Vector3(0.22, 0.08, 0.2), Vector3(0.1 * s, -0.3, -0.14), accent)       # shovel paw
		for k in 3:
			part(p, "tip", Vector3(0.04, 0.12, 0.04), Vector3(0.1 * s + (k - 1) * 0.06, -0.33, -0.24), claw, Vector3(-80, 0, 0))
		hand(p, Vector3(0.1 * s, -0.3, -0.14), s))
	model.base = pivot(model, Vector3.ZERO)      # the ground it stands in: the body bends up out of it


## Reedlash — water rooted plant (step 38): a reed clump on a root mound; a stalk carries a
## cattail seed head with a thorny slit mouth and two eyes; two long whip-reeds hang from it.
func _r_reedlash() -> void:
	var h := hips_at(0.25)
	part(h, "ball", Vector3(1.0, 0.4, 1.0), Vector3(0, -0.12, 0), dark)                     # root mound
	part(h, "cyl", Vector3(0.3, 1.0, 0.3), Vector3(0, 0.45, 0), main)                      # stalk
	for i in 8:   # reed blades round the stalk
		var a := TAU * i / 8.0 + 0.3
		part(h, "pill", Vector3(0.06, 1.0 - (i % 3) * 0.2, 0.06), Vector3(cos(a) * 0.3, 0.35, sin(a) * 0.3), belly,
			Vector3(sin(a) * 18.0, 0, -cos(a) * 18.0))
	var hd := pivot(h, Vector3(0, 1.0, 0), "Head")
	model.head = hd
	part(hd, "pill", Vector3(0.36, 0.62, 0.36), Vector3(0, 0.28, 0), dark)                   # seed head
	part(hd, "box", Vector3(0.05, 0.22, 0.04), Vector3(0, 0.18, -0.17), pupil)               # slit mouth
	pair(hd, "tip", Vector3(0.03, 0.07, 0.03), Vector3(0.03, 0.18, -0.18), claw, Vector3(0, 0, 90))
	eyes(hd, 0.05, Vector3(0.1, 0.38, -0.14), Vector3(0.5, 0.1, -1.0), 0.3, dark)
	part(hd, "tip", Vector3(0.08, 0.3, 0.08), Vector3(0, 0.7, 0), claw)                       # spike on top
	limbs(h, Vector3(0.2, 0.75, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.1, 0.34, 0.1), Vector3(0.15 * s, -0.04, -0.01), main, Vector3(0, 0, 75 * s))
		part(p, "pill", Vector3(0.08, 0.6, 0.08), Vector3(0.55 * s, -0.36, -0.06), main, Vector3(0, 0, 30 * s))
		for k in 3:   # thorns down the whip
			part(p, "tip", Vector3(0.03, 0.08, 0.03), Vector3((0.3 + k * 0.15) * s, -0.1 - k * 0.2, -0.05), claw, Vector3(-60, 0, 0))
		hand(p, Vector3(0.62 * s, -0.66, -0.2), s))
	model.base = pivot(model, Vector3.ZERO)      # the ground it stands in: the body bends up out of it
	for i in 2:
		model.lashes.append(pivot(model.arms[i], Vector3(0.42 * (1.0 - 2.0 * i), -0.185, -0.04)))


## Brinecrab Sentinel — water guard brute (step 39): a tall barnacled crab on six legs, eyes on
## stalks, mouthparts under a brow ridge; its right claw is a huge flat crusher held up in front
## of it like a shield, its left a small snipping pincer.
func _r_brinecrab_sentinel() -> void:
	for z in [-0.4, 0.0, 0.4]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.55 * side, 0.6, z))
			part(p, "pill", Vector3(0.16, 0.44, 0.16), Vector3(0.2 * side, 0.08, 0), dark, Vector3(0, 0, 60 * side))
			part(p, "ball", Vector3(0.15, 0.15, 0.15), Vector3(0.38 * side, 0.18, 0), accent)
			part(p, "pill", Vector3(0.12, 0.7, 0.12), Vector3(0.46 * side, -0.2, 0), dark, Vector3(0, 0, -12 * side))
			part(p, "tip", Vector3(0.08, 0.14, 0.08), Vector3(0.52 * side, -0.55, 0), claw, Vector3(180, 0, 0))
			model.legs.append(p)
	splay(Vector3(0.35, 0.2, 0), Vector3(0.58, -0.6, 0))
	var h := hips_at(0.8)
	part(h, "ball", Vector3(1.4, 0.7, 1.2), Vector3(0, 0.1, 0.05), main)                    # carapace
	part(h, "ball", Vector3(1.1, 0.35, 0.95), Vector3(0, -0.15, 0.05), belly)
	part(h, "cyl", Vector3(1.42, 0.06, 1.22), Vector3(0, 0.05, 0.05), accent)               # rim
	for v in [Vector3(0.35, 0.4, 0.2), Vector3(-0.4, 0.38, 0.1), Vector3(0.1, 0.45, 0.35), Vector3(-0.15, 0.42, -0.1)]:
		part(h, "ball", Vector3(0.14, 0.12, 0.14), v, sclera)                              # barnacles
	var hd := pivot(h, Vector3(0, 0.12, -0.55), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.55, 0.3, 0.3), Vector3(0, 0, -0.05), main)
	part(hd, "ball", Vector3(0.6, 0.1, 0.25), Vector3(0, 0.12, -0.08), accent)              # brow
	pair(hd, "pill", Vector3(0.05, 0.3, 0.05), Vector3(0.13, 0.25, -0.1), dark, Vector3(-10, 0, -15))   # eyestalks
	eyes(hd, 0.06, Vector3(0.16, 0.42, -0.12), Vector3(0.5, 0.05, -1.0), 0.35, accent)
	pair(hd, "tip", Vector3(0.05, 0.14, 0.05), Vector3(0.07, -0.14, -0.18), claw, Vector3(-150, 0, 10))  # mouthparts
	limbs(h, Vector3(0.55, 0.05, -0.45), "arms", func(p: Node3D, s: float):
		if s > 0.0:   # the big claw, held up in front like a shield
			part(p, "pill", Vector3(0.22, 0.45, 0.22), Vector3(-0.12, 0.05, -0.2), main, Vector3(-60, 0, 30))
			part(p, "ball", Vector3(0.9, 0.75, 0.32), Vector3(-0.4, 0.35, -0.45), accent, Vector3(0, 0, 10))
			part(p, "tip", Vector3(0.22, 0.5, 0.18), Vector3(-0.62, 0.82, -0.45), accent, Vector3(0, 0, 25))
			part(p, "tip", Vector3(0.16, 0.38, 0.14), Vector3(-0.2, 0.78, -0.47), accent, Vector3(0, 0, -15))
			hand(p, Vector3(-0.4, 0.35, -0.45), s)
		else:         # the small snipping claw
			part(p, "pill", Vector3(0.14, 0.4, 0.14), Vector3(0, -0.05, -0.18), main, Vector3(-70, 0, 0))
			part(p, "ball", Vector3(0.2, 0.17, 0.24), Vector3(0, -0.08, -0.38), accent)
			part(p, "tip", Vector3(0.08, 0.22, 0.08), Vector3(0.03, -0.05, -0.55), accent, Vector3(-95, 0, 0))
			part(p, "tip", Vector3(0.06, 0.18, 0.06), Vector3(-0.03, -0.13, -0.52), accent, Vector3(-80, 0, 0))
			hand(p, Vector3(0, -0.08, -0.4), s))


## Gullrake — swarm flyer (step 39): a lean raptor-gull, pale with a dark cap and wingtips, a long
## hooked bill, and its namesake: three long raking talons on each foot, hung forward to strike.
func _r_gullrake() -> void:
	model.flyer = true
	var h := hips_at(0.55)
	part(h, "ball", Vector3(0.34, 0.3, 0.6), Vector3.ZERO, main)
	part(h, "ball", Vector3(0.26, 0.2, 0.4), Vector3(0, -0.07, -0.08), belly)
	limbs(h, Vector3(0.08, -0.14, -0.02), "arms", func(p: Node3D, s: float):   # rake feet
		part(p, "pill", Vector3(0.04, 0.16, 0.04), Vector3(0, -0.07, 0), accent)
		for k in 3:
			part(p, "tip", Vector3(0.025, 0.16, 0.025), Vector3((k - 1) * 0.03 * s, -0.17, -0.05), claw, Vector3(-120, (k - 1) * 12.0, 0))
		hand(p, Vector3(0, -0.17, -0.05), s))
	var hd := pivot(h, Vector3(0, 0.1, -0.32), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.22, 0.2, 0.24), Vector3(0, 0, -0.03), main)
	part(hd, "ball", Vector3(0.23, 0.09, 0.2), Vector3(0, 0.07, -0.02), dark)                # cap
	part(hd, "tip", Vector3(0.07, 0.26, 0.07), Vector3(0, -0.01, -0.24), accent, Vector3(-95, 0, 0))   # bill
	eyes(hd, 0.03, Vector3(0.075, 0.03, -0.1), Vector3(0.7, 0.05, -0.7), 0.45, dark)
	limbs(h, Vector3(0.14, 0.06, -0.02), "wings", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.62, 0.04, 0.22), Vector3(0.3 * s, 0, 0.02), main)
		part(p, "ball", Vector3(0.3, 0.035, 0.16), Vector3(0.62 * s, 0, 0.08), dark, Vector3(0, 20 * s, 0)))
	var t0 := pivot(h, Vector3(0, 0.02, 0.28))
	part(t0, "ball", Vector3(0.18, 0.03, 0.26), Vector3(0, 0, 0.12), main)
	model.tail.assign([t0])
	wing_tip(0.42)


## Tidepot — the mimic (step 40): a hermit living in a barnacled urn. Four jointed crab legs come
## out of its base, two pincers hang over the lip, and its soft head (stalked eyes, a siphon spout,
## a barnacled lid on top) peers out of the urn's mouth. Folded up, it is just an urn (Urn).
func _r_tidepot() -> void:
	model.gait = "walk"
	for z in [-0.18, 0.18]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.24 * side, 0.46, z))
			part(p, "pill", Vector3(0.1, 0.34, 0.1), Vector3(0.14 * side, 0.05, 0), dark, Vector3(0, 0, 60 * side))
			part(p, "ball", Vector3(0.1, 0.1, 0.1), Vector3(0.27 * side, 0.1, 0), accent)
			part(p, "pill", Vector3(0.08, 0.5, 0.08), Vector3(0.32 * side, -0.17, 0), dark, Vector3(0, 0, -12 * side))
			part(p, "tip", Vector3(0.06, 0.1, 0.06), Vector3(0.36 * side, -0.42, 0), claw, Vector3(180, 0, 0))
			model.legs.append(p)
	splay(Vector3(0.23, 0.13, 0), Vector3(0.36, -0.46, 0), [Vector2(-0.07, -0.08), Vector2(0.07, 0.08)])
	var h := hips_at(0.5)
	part(h, "ball", Vector3(0.8, 0.78, 0.8), Vector3(0, 0.3, 0), main)                     # the urn's belly
	part(h, "cyl", Vector3(0.44, 0.1, 0.44), Vector3(0, -0.06, 0), dark)                   # its foot
	part(h, "cyl", Vector3(0.8, 0.05, 0.8), Vector3(0, 0.42, 0), dark)                     # a band
	part(h, "cyl", Vector3(0.36, 0.26, 0.36), Vector3(0, 0.68, 0), main)                   # neck
	part(h, "cyl", Vector3(0.5, 0.07, 0.5), Vector3(0, 0.82, 0), accent)                   # lip
	for v in [Vector3(0.3, 0.2, -0.2), Vector3(-0.33, 0.35, 0.05), Vector3(0.1, 0.12, 0.36), Vector3(-0.18, 0.05, -0.32)]:
		part(h, "ball", Vector3(0.1, 0.08, 0.1), v, sclera)                                 # barnacles
	var hd := pivot(h, Vector3(0, 0.8, -0.04), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.3, 0.22, 0.28), Vector3(0, 0.06, -0.06), belly)
	part(hd, "cyl", Vector3(0.38, 0.06, 0.38), Vector3(0, 0.2, 0.02), accent, Vector3(-15, 0, 0))   # lid
	part(hd, "pill", Vector3(0.1, 0.24, 0.1), Vector3(0, 0.0, -0.22), dark, Vector3(-80, 0, 0))    # spout
	pair(hd, "pill", Vector3(0.04, 0.2, 0.04), Vector3(0.08, 0.2, -0.12), dark, Vector3(-15, 0, -15))   # eyestalks
	eyes(hd, 0.045, Vector3(0.1, 0.3, -0.14), Vector3(0.5, 0.0, -1.0), 0.3, accent)
	limbs(h, Vector3(0.2, 0.74, -0.18), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.08, 0.3, 0.08), Vector3(0.02 * s, -0.08, -0.08), main, Vector3(-40, 0, 0))
		part(p, "ball", Vector3(0.16, 0.12, 0.2), Vector3(0.02 * s, -0.18, -0.2), accent)
		part(p, "tip", Vector3(0.05, 0.14, 0.05), Vector3(0.03 * s, -0.16, -0.32), claw, Vector3(-95, 0, 0))
		hand(p, Vector3(0.02 * s, -0.18, -0.2), s))


## Sporewing (step 125) — evolved Stormwing: the same rig (joints, flight), with spore sacs on
## its back and a fungal cap for a crest. The Blender model wraps the Stormwing's builder too.
func _r_sporewing() -> void:
	_r_stormwing()
	for v in [Vector3(0, 0.22, 0.05), Vector3(0.14, 0.18, 0.15), Vector3(-0.14, 0.18, 0.15)]:
		part(model.hips, "ball", Vector3(0.2, 0.18, 0.2), v, glow)                         # spore sacs
	part(model.head, "ball", Vector3(0.36, 0.12, 0.34), Vector3(0, 0.18, 0.04), accent)   # cap


## Hollowstump (step 125) — evolved Tidepot: the same rig (root legs, pincers, head in the
## mouth); the urn becomes a rotten stump. The Blender model wraps the Tidepot's builder.
func _r_hollowstump() -> void:
	_r_tidepot()
	part(model.hips, "cyl", Vector3(0.86, 0.5, 0.86), Vector3(0, 0.35, 0), dark)          # bark
	part(model.hips, "box", Vector3(0.36, 0.06, 0.2), Vector3(0.3, 0.6, 0.0), accent)     # fungus shelf


## Gloomtoad (step 127) — region 2's brute: a squat, warty swamp toad the size of a boulder, a
## wide mouth full of tongue, bulging eyes on top, thick forelegs it slams down with and big folded
## hind legs it leaps from. Olive and bruise-green, pale belly, a few glowing toxin warts.
func _r_gloomtoad() -> void:
	_toad()
	_toad_hocks()


## A frog's folded leg: the thigh lies forward in the haunch, the shin drops from its front (step 612).
func _toad_hocks() -> void:
	model.land_from = 1.1
	for i in 2:
		hock(model.legs[i], 1.0 - 2.0 * i, Vector3(0.67, 0.47, 0.05), Vector3(0.72, 0.1, -0.01), -0.27)
	hands(Vector3(0.02, -0.31, 0.0), Vector3(0.0, -0.55, -0.13), 0.26, 0.1)


## Its body, shared with the Matriarch and her brood (whose short legs stay straight).
func _toad() -> void:
	model.gait = "hop"
	limbs(model, Vector3(0.55, 0.5, 0.3), "legs", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.5, 0.6, 0.7), Vector3(0.04 * s, 0.0, 0.0), main)              # haunch
		part(p, "pill", Vector3(0.2, 0.5, 0.2), Vector3(0.12 * s, -0.28, -0.12), main, Vector3(-50, 0, 0))   # shin
		part(p, "ball", Vector3(0.34, 0.12, 0.5), Vector3(0.14 * s, -0.46, -0.3), belly)         # webbed foot
		for k in 3:
			part(p, "ball", Vector3(0.08, 0.06, 0.12), Vector3((0.14 + (k - 1) * 0.11) * s, -0.46, -0.56), dark))
	var h := hips_at(0.62)
	part(h, "ball", Vector3(1.4, 0.95, 1.3), Vector3(0, 0.18, 0), main)                      # body
	part(h, "ball", Vector3(1.0, 0.6, 0.9), Vector3(0, -0.05, -0.15), belly)
	for v in [Vector3(0.4, 0.62, 0.1), Vector3(-0.35, 0.58, 0.3), Vector3(0.1, 0.66, 0.35), Vector3(-0.15, 0.6, -0.2)]:
		part(h, "ball", Vector3(0.16, 0.12, 0.16), v, glow)                                  # toxin warts
	for v in [Vector3(0.55, 0.45, -0.2), Vector3(-0.5, 0.5, 0.2), Vector3(0.3, 0.55, 0.45)]:
		part(h, "ball", Vector3(0.12, 0.1, 0.12), v, dark)
	var hd := pivot(h, Vector3(0, 0.45, -0.58), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.95, 0.5, 0.7), Vector3(0, 0.0, -0.05), main)                  # broad head
	part(hd, "ball", Vector3(0.85, 0.2, 0.6), Vector3(0, -0.2, -0.06), belly)                # throat sac
	part(hd, "box", Vector3(0.82, 0.04, 0.05), Vector3(0, -0.06, -0.38), dark)               # the wide mouth line
	for side in [1.0, -1.0]:                                                                 # bulging eyes on top
		part(hd, "ball", Vector3(0.22, 0.2, 0.22), Vector3(0.28 * side, 0.3, -0.05), main)
	eyes(hd, 0.08, Vector3(0.28, 0.34, -0.12), Vector3(0.3, 0.2, -1.0), 0.35, dark)
	limbs(h, Vector3(0.62, 0.1, -0.35), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.26, 0.6, 0.26), Vector3(0, -0.28, -0.08), main, Vector3(-15, 0, 0))
		part(p, "ball", Vector3(0.34, 0.14, 0.42), Vector3(0, -0.6, -0.16), belly)           # splayed hand
		for k in 3:
			part(p, "ball", Vector3(0.08, 0.06, 0.12), Vector3((k - 1) * 0.12, -0.62, -0.42), dark)
		hand(p, Vector3(0, -0.58, -0.14), s))


## Dawn Lion (step 305, R4-09) — the Sun guard: a tawny, long-bodied lion with a mane of gold-white light
## round its head, a pale belly and a tail tipped with a sun-tuft. Forelegs reach and rake, hind legs
## coil to pounce. About 1.6 m at the shoulder.
func _r_dawn_lion() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.3, 0.55, 0.42), "legs", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.34, 0.5, 0.44), Vector3(0.02 * s, 0.0, 0.0), main)              # haunch
		part(p, "pill", Vector3(0.15, 0.5, 0.15), Vector3(0.04 * s, -0.36, -0.06), main, Vector3(-18, 0, 0))
		part(p, "ball", Vector3(0.2, 0.1, 0.3), Vector3(0.04 * s, -0.62, -0.14), belly))
	for i in 2:
		hock(model.legs[i], 1.0 - 2.0 * i, Vector3(0.345, 0.28, 0.32), Vector3(0.35, 0.18, 0.5), 0.3)
	model.walk_swing = 0.32
	model.run_swing = 0.42
	model.run_duty = 0.42
	model.sits = true
	var h := hips_at(0.75)
	part(h, "ball", Vector3(0.78, 0.7, 1.5), Vector3(0, 0.05, -0.1), main)                        # long body
	part(h, "ball", Vector3(0.6, 0.4, 1.1), Vector3(0, -0.14, -0.12), belly)
	part(h, "ball", Vector3(0.16, 0.14, 0.06), Vector3(0, 0.12, -0.7), glow)                      # a sun seal on the chest
	var hd := pivot(h, Vector3(0, 0.3, -0.78), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.52, 0.44, 0.52), Vector3(0, 0, 0), main)
	part(hd, "ball", Vector3(0.3, 0.2, 0.28), Vector3(0, -0.1, -0.26), belly)                    # muzzle
	part(hd, "ball", Vector3(0.08, 0.06, 0.06), Vector3(0, -0.04, -0.4), dark)                    # nose
	part(hd, "ball", Vector3(0.96, 0.9, 0.5), Vector3(0, 0.0, 0.2), glow)                         # the mane: a halo of light
	part(hd, "ball", Vector3(0.74, 0.7, 0.4), Vector3(0, 0.0, 0.26), accent)
	pair(hd, "ball", Vector3(0.12, 0.12, 0.08), Vector3(0.19, 0.24, 0.0), main)                   # ears
	eyes(hd, 0.05, Vector3(0.14, 0.07, -0.22), Vector3(0.3, 0.0, -1.0), 0.3, dark)
	limbs(h, Vector3(0.3, 0.1, -0.55), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.16, 0.62, 0.16), Vector3(0, -0.3, -0.04), main, Vector3(-8, 0, 0))
		part(p, "ball", Vector3(0.22, 0.12, 0.32), Vector3(0, -0.62, -0.1), belly)
		for k in 3:
			part(p, "tip", Vector3(0.03, 0.1, 0.03), Vector3((k - 1) * 0.06, -0.64, -0.3), claw, Vector3(-100, 0, 0))
		hand(p, Vector3(0, -0.6, -0.1), s))
	var t0 := pivot(h, Vector3(0, 0.1, 0.72))
	part(t0, "pill", Vector3(0.08, 0.7, 0.08), Vector3(0, 0.12, 0.3), main, Vector3(70, 0, 0))
	part(t0, "ball", Vector3(0.2, 0.2, 0.3), Vector3(0, 0.3, 0.66), glow)                         # the sun-tuft
	model.tail.assign([t0])
	forelegs(Vector3(0.01, -0.42, 0.04), Vector3(0.01, -0.72, -0.05), true)


## Solarch (step 329, R4-16) — the Sun Royal: the Dawn Lion's long body grown great (the game scales it x2.4), a gilded corona mane
## of three rings of rays (every mane part is named "mane_*": the breakable part hides them), and a pair of broad feathered
## wings folded high on the back that lift for its leap. Fire gold with a pale belly.
func _r_solarch() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.3, 0.55, 0.42), "legs", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.36, 0.52, 0.46), Vector3(0.02 * s, 0.0, 0.0), main)
		part(p, "pill", Vector3(0.16, 0.5, 0.16), Vector3(0.04 * s, -0.36, -0.06), main, Vector3(-18, 0, 0))
		part(p, "ball", Vector3(0.22, 0.1, 0.32), Vector3(0.04 * s, -0.62, -0.14), belly))
	for i in 2:
		hock(model.legs[i], 1.0 - 2.0 * i, Vector3(0.345, 0.28, 0.32), Vector3(0.35, 0.18, 0.5), 0.3)
	model.walk_swing = 0.32
	model.run_swing = 0.42
	model.run_duty = 0.42
	model.sits = true
	var h := hips_at(0.78)
	part(h, "ball", Vector3(0.84, 0.74, 1.6), Vector3(0, 0.05, -0.1), main)
	part(h, "ball", Vector3(0.64, 0.42, 1.2), Vector3(0, -0.14, -0.12), belly)
	part(h, "ball", Vector3(0.18, 0.16, 0.07), Vector3(0, 0.12, -0.74), glow)                     # the sun seal on the chest
	var hd := pivot(h, Vector3(0, 0.32, -0.8), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.52, 0.44, 0.52), Vector3(0, 0, 0), main)
	part(hd, "ball", Vector3(0.3, 0.2, 0.28), Vector3(0, -0.1, -0.26), belly)                    # muzzle
	part(hd, "ball", Vector3(0.08, 0.06, 0.06), Vector3(0, -0.04, -0.4), dark)                    # nose
	pair(hd, "ball", Vector3(0.12, 0.12, 0.08), Vector3(0.19, 0.24, 0.0), main)                   # ears
	eyes(hd, 0.05, Vector3(0.14, 0.07, -0.22), Vector3(0.3, 0.0, -1.0), 0.3, dark)
	var mane: Array[MeshInstance3D] = []
	mane.append(part(hd, "ball", Vector3(1.2, 1.1, 0.5), Vector3(0, 0.0, 0.2), glow))             # the corona: a halo of light
	mane.append(part(hd, "ball", Vector3(0.9, 0.84, 0.42), Vector3(0, 0.0, 0.27), accent))
	for k in 12:                                                                                  # the rays
		var a := deg_to_rad(30.0 * k)
		var d := Vector3(sin(a), cos(a), 0.0)
		mane.append(part(hd, "pill", Vector3(0.1, 0.5 if k % 2 == 0 else 0.4, 0.1), d * (0.62 if k % 2 == 0 else 0.55) + Vector3(0, 0, 0.24),
			metal, Vector3(0, 0, -rad_to_deg(a))))
	var mi := 0
	for m in mane:
		m.name = "mane_%d" % mi
		mi += 1
	limbs(h, Vector3(0.3, 0.1, -0.58), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.18, 0.64, 0.18), Vector3(0, -0.3, -0.04), main, Vector3(-8, 0, 0))
		part(p, "ball", Vector3(0.24, 0.12, 0.34), Vector3(0, -0.62, -0.1), belly)
		for k in 3:
			part(p, "tip", Vector3(0.03, 0.1, 0.03), Vector3((k - 1) * 0.06, -0.64, -0.3), claw, Vector3(-100, 0, 0))
		hand(p, Vector3(0, -0.6, -0.1), s))
	limbs(h, Vector3(0.3, 0.38, -0.05), "wings", func(p: Node3D, s: float):                       # folded high on the back
		part(p, "ball", Vector3(1.2, 0.07, 0.7), Vector3(0.62 * s, 0.08, 0.05), accent, Vector3(0, 0, -14 * s))
		part(p, "ball", Vector3(0.9, 0.06, 0.5), Vector3(0.52 * s, 0.04, 0.5), main, Vector3(0, 0, -10 * s))
		part(p, "pill", Vector3(0.07, 1.2, 0.07), Vector3(0.6 * s, 0.1, -0.2), metal, Vector3(0, 0, 90 - 14 * s * 0.0)))
	var t0 := pivot(h, Vector3(0, 0.1, 0.76))
	part(t0, "pill", Vector3(0.09, 0.8, 0.09), Vector3(0, 0.12, 0.34), main, Vector3(70, 0, 0))
	part(t0, "ball", Vector3(0.24, 0.24, 0.34), Vector3(0, 0.32, 0.74), glow)                     # the sun-tuft
	model.tail.assign([t0])
	forelegs(Vector3(0.01, -0.42, 0.04), Vector3(0.01, -0.72, -0.05), true)
	wing_tip(0.72)


## Tidemoth (step 305, R4-09) — the Moon guard: a silver-violet moth, soft and furred, four-lobed wings
## with a pale ring-eye on each (the gravity ring it pulses), feathered antennae. Hovers about 1.9 m up.
func _r_tidemoth() -> void:
	model.flyer = true
	var h := hips_at(1.0)
	part(h, "ball", Vector3(0.46, 0.4, 0.7), Vector3.ZERO, main)                                  # furred body
	part(h, "ball", Vector3(0.34, 0.3, 0.5), Vector3(0, -0.06, -0.08), belly)
	part(h, "ball", Vector3(0.16, 0.16, 0.1), Vector3(0, 0.0, -0.3), glow)
	var hd := pivot(h, Vector3(0, 0.1, -0.38), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.3, 0.26, 0.28), Vector3(0, 0, 0), main)
	eyes(hd, 0.06, Vector3(0.1, 0.03, -0.12), Vector3(0.4, 0.0, -1.0), 0.2, dark)
	for side in [1.0, -1.0]:                                                                      # feathered antennae
		part(hd, "pill", Vector3(0.025, 0.4, 0.025), Vector3(0.08 * side, 0.26, -0.1), dark, Vector3(-20, 0, -18 * side))
		for k in 3:
			part(hd, "pill", Vector3(0.01, 0.1, 0.01), Vector3((0.1 + 0.03 * k) * side, 0.34 + 0.04 * k, -0.14), accent, Vector3(0, 0, 70 * side))
	limbs(h, Vector3(0.2, 0.1, 0.0), "wings", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.9, 0.05, 0.62), Vector3(0.5 * s, 0.0, -0.12), accent)           # forewing
		part(p, "ball", Vector3(0.7, 0.04, 0.5), Vector3(0.42 * s, -0.01, 0.38), main)           # hindwing
		part(p, "cyl", Vector3(0.22, 0.012, 0.22), Vector3(0.62 * s, 0.03, -0.12), glow)          # the ring-eye
		part(p, "cyl", Vector3(0.1, 0.016, 0.1), Vector3(0.62 * s, 0.035, -0.12), dark))
	var t0 := pivot(h, Vector3(0, 0, 0.34))
	part(t0, "ball", Vector3(0.18, 0.14, 0.34), Vector3(0, 0, 0.16), main)
	model.tail.assign([t0])
	wing_tip(0.36)


## Astrarch (step 331, R4-20) — the Star Royal: the Starstag's frame at war scale (the game scales it x2.6,
## Astrarch.MODEL_SCALE), the same rig under its own sculpt (step 642: its antlers are one great ring); the crown in it (named "crown": it
## goes dark when the crown breaks). Without the mesh the boss draws a ring of spikes itself.
func _r_astrarch() -> void:
	_r_starstag()


## Tolmarrow (step 427) — the Drowned Bell: a hermit crab on six long legs under a piece of a great bronze bell (Hips; the part
## named "bellpiece" is the lip plate that breaks off), a shield-broad crusher claw (arm 0) and a small one. Drawn x Knellborn.model_scale().
func _r_tolmarrow() -> void:
	for z in [-0.42, 0.0, 0.42]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.5 * side, 0.55, z))
			part(p, "pill", Vector3(0.16, 0.5, 0.16), Vector3(0.22 * side, 0.08, 0), dark, Vector3(0, 0, 60 * side))
			part(p, "pill", Vector3(0.12, 0.7, 0.12), Vector3(0.5 * side, -0.2, 0), dark, Vector3(0, 0, -12 * side))
			model.legs.append(p)
	splay(Vector3(0.62, 0.2, 0), Vector3(0.95, -0.55, 0))
	var h := hips_at(0.7)
	part(h, "cyl", Vector3(1.7, 0.9, 1.7), Vector3(0, 0.45, 0.1), main)
	part(h, "ball", Vector3(1.5, 1.0, 1.5), Vector3(0, 0.95, 0.1), main)
	part(h, "ball", Vector3(1.0, 0.4, 1.0), Vector3(0, -0.05, 0), belly)
	part(h, "cyl", Vector3(1.85, 0.12, 1.85), Vector3(0, 0.05, 0.1), accent)
	var hd := pivot(h, Vector3(0, -0.02, -0.78), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.5, 0.3, 0.3), Vector3(0, 0, -0.02), dark)
	eyes(hd, 0.06, Vector3(0.16, 0.26, -0.14), Vector3(0.4, 0.05, -1.0), 0.35, dark)
	limbs(h, Vector3(0.58, -0.05, -0.6), "arms", func(p: Node3D, s: float):
		if s > 0.0:
			part(p, "pill", Vector3(0.22, 0.45, 0.22), Vector3(0.05, 0.0, -0.2), dark, Vector3(-60, 0, 0))
			part(p, "ball", Vector3(0.6, 0.5, 0.75), Vector3(0.08, 0.05, -0.62), main)
			hand(p, Vector3(0.08, 0.05, -0.7), s)
		else:
			part(p, "pill", Vector3(0.14, 0.4, 0.14), Vector3(0, -0.05, -0.18), dark, Vector3(-70, 0, 0))
			part(p, "ball", Vector3(0.2, 0.17, 0.3), Vector3(0, -0.06, -0.42), main)
		)


## Klaxon (step 438) - the Hammer-Tail: a low scorpion of riveted iron on six legs, great pincers, its piece of the bell slung in a cradle on its back,
## and a tail of four joints over it that ends in a sledge. "tail" and "curl" (EnemyMoves) swing it.
func _r_klaxon() -> void:
	for z in [-0.4, 0.1, 0.6]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.5 * side, 0.6, z))
			part(p, "pill", Vector3(0.17, 0.6, 0.17), Vector3(0.27 * side, 0.1, 0), dark, Vector3(0, 0, 62 * side))
			part(p, "pill", Vector3(0.12, 0.85, 0.12), Vector3(0.62 * side, -0.2, 0), dark, Vector3(0, 0, -14 * side))
			model.legs.append(p)
	splay(Vector3(0.5, 0.27, 0), Vector3(0.75, -0.6, 0), [Vector2(-0.13, -0.22), Vector2.ZERO, Vector2(0.15, 0.255)])
	var h := hips_at(0.66)
	part(h, "ball", Vector3(1.25, 0.6, 1.9), Vector3(0, 0.02, 0.0), main)
	part(h, "ball", Vector3(0.95, 0.34, 1.5), Vector3(0, -0.16, 0.0), belly)
	part(h, "cyl", Vector3(0.9, 0.62, 0.9), Vector3(0, 0.55, 0.12), accent)                          # the bell
	var hd := pivot(h, Vector3(0, 0.06, -0.9), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.62, 0.36, 0.46), Vector3(0, 0, -0.08), main)
	eyes(hd, 0.06, Vector3(0.18, 0.06, -0.26), Vector3(0.4, 0.05, -1.0), 0.3, dark)
	limbs(h, Vector3(0.52, -0.02, -0.72), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.2, 0.6, 0.2), Vector3(0.16 * s, 0.0, -0.22), dark, Vector3(-80, -30 * s, 0))
		part(p, "ball", Vector3(0.5, 0.38, 0.85), Vector3(0.24 * s, 0.02, -0.82), main)
		hand(p, Vector3(0.2 * s, 0.02, -1.1), s))
	var at := [Vector3(0, 0.12, 0.78), Vector3(0, 0.58, 0.55), Vector3(0, 0.75, -0.05), Vector3(0, 0.5, -0.6)]
	var last: Node3D = h
	for i in 4:
		var t := pivot(last, at[i])
		var to: Vector3 = at[i + 1] if i < 3 else Vector3(0, 0, -0.8)
		part(t, "ball", Vector3(0.36, 0.36, 0.36), Vector3.ZERO, dark)
		part(t, "pill", Vector3(0.26, to.length(), 0.26), to * 0.5, main, Vector3(rad_to_deg(atan2(to.z, to.y)), 0, 0))
		if i == 3:
			part(t, "box", Vector3(0.56, 0.86, 0.56), to, dark, Vector3(40, 0, 0))   # the sledge
		model.tail.append(t)
		last = t
	model.tail_sway = 0.3


## Vesper (step 445) - the Folded Bell: a great night bat, its piece of the bell a crown of bronze over its shoulders (the part named "bellpiece" breaks
## off), wings in two halves that shut round it into the bell's own shape ("fold", CreatureModel), hooked feet, a short tail.
func _r_vesper() -> void:
	model.flyer = true
	for m in [glow, eye]:   # starlight, not its element's lime
		m.albedo_color = Color(0.72, 0.88, 1.0)
		m.emission = Color(0.72, 0.88, 1.0)
	var h := hips_at(1.5)
	part(h, "ball", Vector3(0.62, 0.95, 0.6), Vector3(0, 0.0, 0.0), main)
	part(h, "ball", Vector3(0.44, 0.7, 0.4), Vector3(0, -0.05, -0.14), belly)
	part(h, "cyl", Vector3(0.95, 0.42, 0.95), Vector3(0, 0.42, 0.06), accent)                        # the bell, worn as a mantle
	var hd := pivot(h, Vector3(0, 0.62, -0.22), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.42, 0.38, 0.42), Vector3(0, 0, -0.05), main)
	part(hd, "ball", Vector3(0.2, 0.16, 0.22), Vector3(0, -0.06, -0.26), belly)
	eyes(hd, 0.062, Vector3(0.12, 0.05, -0.2), Vector3(0.45, 0.02, -1.0), 0.25, dark)
	for side in [1.0, -1.0]:
		part(hd, "pill", Vector3(0.14, 0.62, 0.08), Vector3(0.19 * side, 0.36, 0.0), dark, Vector3(8, 0, -20 * side))
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var w := pivot(h, Vector3(0.24 * side, 0.36, 0.04))
		part(w, "pill", Vector3(0.09, 0.95, 0.09), Vector3(0.45 * side, 0.02, -0.3), dark, Vector3(0, 0, 90))
		part(w, "ball", Vector3(0.98, 0.05, 1.0), Vector3(0.46 * side, 0.0, 0.12), accent)
		model.wings.append(w)
		var t := pivot(w, Vector3(0.92 * side, 0.0, 0.0))
		part(t, "pill", Vector3(0.06, 1.0, 0.06), Vector3(0.46 * side, 0.02, -0.26), dark, Vector3(0, -12 * side, 90))
		part(t, "ball", Vector3(1.05, 0.04, 0.85), Vector3(0.45 * side, 0.0, 0.12), main)
		model.wing_tips.append(t)
	limbs(h, Vector3(0.17, -0.42, 0.06), "legs", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.11, 0.42, 0.11), Vector3(0.02 * s, -0.18, 0.02), dark)
		part(p, "ball", Vector3(0.14, 0.1, 0.22), Vector3(0.02 * s, -0.4, -0.05), glow))
	var t0 := pivot(h, Vector3(0, -0.38, 0.2))
	part(t0, "pill", Vector3(0.12, 0.6, 0.06), Vector3(0, -0.2, 0.12), dark, Vector3(-30, 0, 0))
	model.tail.append(t0)


## Bellwether (step 434) - the Rot Shepherd: a colossal ram, wool matted with root and rot over bare ribs, great curled horns, and its piece of the
## bell yoked high on its shoulders (the part named "bellpiece" breaks off in the fight). Its forelegs are the arms. The game scales it x2.3.
func _r_bellwether() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.36, 0.86, 0.62), "legs", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.4, 0.62, 0.52), Vector3(0.02 * s, 0.02, 0.0), main)
		part(p, "pill", Vector3(0.15, 0.8, 0.15), Vector3(0.03 * s, -0.5, -0.02), dark)
		part(p, "ball", Vector3(0.19, 0.14, 0.26), Vector3(0.03 * s, -0.8, -0.06), dark))
	hoofed(Vector3(0.03, -0.46, 0.13), Vector3(0.03, -0.86, -0.05))
	model.run_swing = 0.38
	var h := hips_at(1.12)
	part(h, "ball", Vector3(1.15, 1.05, 1.85), Vector3(0, 0.08, 0.0), main)
	part(h, "ball", Vector3(0.95, 0.8, 0.8), Vector3(0, 0.36, -0.4), main)
	part(h, "ball", Vector3(0.8, 0.5, 1.3), Vector3(0, -0.24, 0.0), belly)
	part(h, "cyl", Vector3(0.95, 0.75, 0.95), Vector3(0, 1.45, -0.22), accent)                        # the bell
	var hd := pivot(h, Vector3(0, 0.42, -0.98), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.44, 0.42, 0.66), Vector3(0, 0, -0.14), dark)
	part(hd, "ball", Vector3(0.28, 0.26, 0.3), Vector3(0, -0.12, -0.42), belly)
	eyes(hd, 0.05, Vector3(0.17, 0.05, -0.24), Vector3(0.6, 0.0, -1.0), 0.3, dark)
	for side in [1.0, -1.0]:
		part(hd, "ball", Vector3(0.3, 0.72, 0.72), Vector3(0.38 * side, 0.02, 0.1), accent)
	limbs(h, Vector3(0.36, -0.1, -0.6), "arms", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.36, 0.6, 0.44), Vector3(0.0, -0.04, 0.0), main)
		part(p, "pill", Vector3(0.15, 0.86, 0.15), Vector3(0.02 * s, -0.55, -0.02), dark)
		part(p, "ball", Vector3(0.19, 0.14, 0.26), Vector3(0.02 * s, -0.95, -0.06), dark)
		hand(p, Vector3(0, -0.92, -0.06), s))
	var t0 := pivot(h, Vector3(0, 0.12, 0.92))
	part(t0, "ball", Vector3(0.2, 0.36, 0.24), Vector3(0, -0.1, 0.08), main)
	model.tail.assign([t0])
	forelegs(Vector3(0.02, -0.48, -0.04), Vector3(0.02, -1.02, -0.05))


## Starstag (step 305, R4-09) — the Star guard: a tall, slender stag of pale blue-grey with a star-field
## coat (white points along the flank) and branching antlers that end in star nodes (glowing balls).
## About 2.1 m with its antlers.
func _r_starstag() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.24, 0.8, 0.42), "legs", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.24, 0.5, 0.34), Vector3(0.0, 0.0, 0.0), main)
		part(p, "pill", Vector3(0.09, 0.8, 0.09), Vector3(0.02 * s, -0.5, -0.04), main, Vector3(-10, 0, 0))
		part(p, "ball", Vector3(0.1, 0.08, 0.16), Vector3(0.02 * s, -0.92, -0.1), dark))
	hoofed(Vector3(0.02, -0.42, 0.12), Vector3(0.02, -0.8, -0.03))
	var h := hips_at(1.05)
	part(h, "ball", Vector3(0.62, 0.6, 1.3), Vector3(0, 0.05, -0.05), main)
	part(h, "ball", Vector3(0.44, 0.34, 0.9), Vector3(0, -0.12, -0.08), belly)
	for v in [Vector3(0.28, 0.2, -0.3), Vector3(-0.26, 0.24, 0.1), Vector3(0.2, 0.3, 0.3), Vector3(-0.12, 0.3, -0.4), Vector3(0.3, 0.05, 0.4)]:
		part(h, "ball", Vector3(0.07, 0.07, 0.07), v, glow)                                       # star points on the coat
	var nk := pivot(h, Vector3(0, 0.2, -0.55), "Neck")
	model.neck = nk
	part(nk, "pill", Vector3(0.22, 0.7, 0.22), Vector3(0, 0.4, -0.12), main, Vector3(-30, 0, 0))
	var hd := pivot(nk, Vector3(0, 0.35, -0.27), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.3, 0.28, 0.46), Vector3(0, 0, 0), main)
	part(hd, "ball", Vector3(0.16, 0.14, 0.2), Vector3(0, -0.04, -0.26), belly)
	eyes(hd, 0.045, Vector3(0.12, 0.05, -0.12), Vector3(0.5, 0.0, -1.0), 0.3, dark)
	for side in [1.0, -1.0]:                                                                      # antlers ending in star nodes
		part(hd, "pill", Vector3(0.04, 0.6, 0.04), Vector3(0.12 * side, 0.4, 0.06), accent, Vector3(-10, 0, -20 * side))
		part(hd, "pill", Vector3(0.03, 0.4, 0.03), Vector3(0.28 * side, 0.58, 0.02), accent, Vector3(-10, 0, -45 * side))
		part(hd, "pill", Vector3(0.03, 0.34, 0.03), Vector3(0.05 * side, 0.7, 0.04), accent, Vector3(-10, 0, 15 * side))
		part(hd, "ball", Vector3(0.1, 0.1, 0.1), Vector3(0.42 * side, 0.72, 0.0), glow)
		part(hd, "ball", Vector3(0.09, 0.09, 0.09), Vector3(0.1 * side, 0.9, 0.04), glow)
	limbs(h, Vector3(0.22, 0.0, -0.5), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.1, 0.9, 0.1), Vector3(0, -0.45, -0.04), main)
		part(p, "ball", Vector3(0.1, 0.08, 0.16), Vector3(0, -0.92, -0.08), dark)
		hand(p, Vector3(0, -0.9, -0.06), s))
	var t0 := pivot(h, Vector3(0, 0.2, 0.62))
	part(t0, "ball", Vector3(0.12, 0.12, 0.24), Vector3(0, 0.0, 0.1), belly)
	model.tail.assign([t0])
	forelegs(Vector3(0, -0.49, -0.03), Vector3(0, -1.04, -0.03))


## Sentry (step 221, region 3's rooted security turret): a bolted base plate, a column, and a turret
## head that turns: a boxy housing with one amber lens slit and a lens ring. The right arm is its
## cannon (a long barrel along the front, the shot's source), the left a sensor mast. About 1.9 m.
func _r_sentry() -> void:
	var h := hips_at(0.35)
	part(h, "cyl", Vector3(1.1, 0.14, 1.1), Vector3(0, -0.3, 0), dark)                      # bolted base plate
	part(h, "cyl", Vector3(0.75, 0.2, 0.75), Vector3(0, -0.15, 0), main)
	part(h, "cyl", Vector3(0.36, 0.75, 0.36), Vector3(0, 0.3, 0), dark)                     # column
	part(h, "box", Vector3(0.46, 0.5, 0.4), Vector3(0, 0.2, 0.2), main)                     # rear armour block (soft back)
	var hd := pivot(h, Vector3(0, 0.7, 0), "Head")
	model.head = hd
	part(hd, "box", Vector3(0.62, 0.42, 0.62), Vector3(0, 0.1, 0), main)                    # housing
	part(hd, "box", Vector3(0.66, 0.1, 0.5), Vector3(0, 0.34, -0.04), accent)               # roof plate
	part(hd, "box", Vector3(0.5, 0.2, 0.2), Vector3(0, 0.08, -0.34), dark)                  # lens hood
	part(hd, "box", Vector3(0.36, 0.07, 0.05), Vector3(0, 0.08, -0.45), glow)               # the amber lens slit
	pair(hd, "box", Vector3(0.1, 0.34, 0.5), Vector3(0.38, 0.08, -0.04), dark)              # cheek plates
	part(hd, "cyl", Vector3(0.05, 0.4, 0.05), Vector3(0.22, 0.54, 0.1), metal)              # antenna
	limbs(h, Vector3(0.42, 0.75, 0.0), "arms", func(p: Node3D, s: float):
		if s > 0.0:   # the cannon: a housing and a long barrel pointing forward
			part(p, "box", Vector3(0.22, 0.26, 0.5), Vector3(0.05, 0.0, -0.1), dark)
			part(p, "cyl", Vector3(0.11, 0.9, 0.11), Vector3(0.05, 0.0, -0.7), metal, Vector3(90, 0, 0))
			part(p, "cyl", Vector3(0.17, 0.12, 0.17), Vector3(0.05, 0.0, -1.1), accent, Vector3(90, 0, 0))
			hand(p, Vector3(0.05, 0.0, -1.15), s)
		else:         # a sensor mast with a small dish
			part(p, "cyl", Vector3(0.07, 0.6, 0.07), Vector3(0, 0.3, 0), metal)
			part(p, "ball", Vector3(0.3, 0.1, 0.3), Vector3(0, 0.62, 0), accent, Vector3(20, 0, 0))
			hand(p, Vector3(0, 0.6, 0), s))


## Overseer (step 225, region 3's commander drone): a hovering pod over a thruster ring and cone, a dark
## visor head with one amber slit, side armour plates (its two plates), a long antenna. The right arm
## carries a command baton (the order and the lash), the left a relay dish (the cast). About 1.9 m with
## its hover.
func _r_overseer() -> void:
	model.flyer = true
	var h := hips_at(0.9)
	part(h, "ball", Vector3(0.8, 0.68, 0.8), Vector3.ZERO, main)                            # the pod
	part(h, "cyl", Vector3(0.9, 0.08, 0.9), Vector3(0, -0.24, 0), dark)                     # thruster ring
	part(h, "cone", Vector3(0.44, 0.34, 0.44), Vector3(0, -0.46, 0), metal, Vector3(180, 0, 0))
	part(h, "ball", Vector3(0.14, 0.14, 0.14), Vector3(0, -0.64, 0), glow)                  # thruster glow
	part(h, "cyl", Vector3(0.6, 0.06, 0.6), Vector3(0, 0.33, 0), accent)                    # top plate
	pair(h, "box", Vector3(0.12, 0.48, 0.5), Vector3(0.4, 0.0, 0.0), accent)                # side plates
	part(h, "cyl", Vector3(0.04, 0.5, 0.04), Vector3(0.2, 0.62, 0), metal)                  # antenna
	part(h, "ball", Vector3(0.1, 0.1, 0.1), Vector3(0.2, 0.9, 0), glow)
	var hd := pivot(h, Vector3(0, 0.15, 0), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.46, 0.36, 0.3), Vector3(0, 0.05, -0.28), dark)                # visor
	part(hd, "box", Vector3(0.34, 0.06, 0.04), Vector3(0, 0.07, -0.43), eye)                 # the amber slit
	limbs(h, Vector3(0.5, 0.05, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.12, 0.34, 0.12), Vector3(0.04 * s, -0.16, -0.05), main)
		if s > 0.0:   # the command baton
			part(p, "cyl", Vector3(0.07, 0.66, 0.07), Vector3(0.04, -0.3, -0.4), metal, Vector3(90, 0, 0))
			part(p, "ball", Vector3(0.12, 0.12, 0.12), Vector3(0.04, -0.3, -0.76), glow)
		else:         # the relay dish
			part(p, "cyl", Vector3(0.4, 0.05, 0.4), Vector3(-0.02, -0.36, -0.18), accent, Vector3(70, 0, 0))
			part(p, "ball", Vector3(0.08, 0.08, 0.08), Vector3(-0.02, -0.36, -0.22), glow)
		hand(p, Vector3(0.04 * s, -0.36, -0.1), s))


## Guard Drone (step 225): a flat grey-gold disc with a dome, a thruster and a round shield on the right
## arm (it shields the Overseer, as a Warden shields a Warcaller).
func _r_guard_drone() -> void:
	model.flyer = true
	var h := hips_at(0.7)
	part(h, "cyl", Vector3(0.6, 0.2, 0.6), Vector3.ZERO, main)
	part(h, "cyl", Vector3(0.66, 0.05, 0.66), Vector3(0, -0.05, 0), dark)
	part(h, "ball", Vector3(0.4, 0.26, 0.4), Vector3(0, 0.14, 0), accent)                   # dome
	part(h, "ball", Vector3(0.1, 0.1, 0.06), Vector3(0, 0.12, -0.2), eye)                   # its lens
	part(h, "cone", Vector3(0.24, 0.3, 0.24), Vector3(0, -0.24, 0), metal, Vector3(180, 0, 0))
	part(h, "ball", Vector3(0.1, 0.1, 0.1), Vector3(0, -0.42, 0), glow)
	var hd := pivot(h, Vector3(0, 0.2, 0), "Head")
	model.head = hd
	limbs(h, Vector3(0.34, 0.0, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.09, 0.26, 0.09), Vector3(0.02 * s, -0.12, 0), main)
		if s > 0.0:
			part(p, "cyl", Vector3(0.52, 0.06, 0.52), Vector3(0.1, -0.2, -0.2), accent, Vector3(90, 0, 0))
			part(p, "cyl", Vector3(0.4, 0.065, 0.4), Vector3(0.1, -0.2, -0.205), metal, Vector3(90, 0, 0))
			part(p, "ball", Vector3(0.14, 0.14, 0.08), Vector3(0.1, -0.2, -0.24), glow)
		hand(p, Vector3(0.03 * s, -0.28, -0.02), s))


## Repair Drone (step 225): a green-grey sphere with a glowing cross on its front, a thin rotor ring and
## a repair wand (right arm) that lifts for each healing pulse.
func _r_repair_drone() -> void:
	model.flyer = true
	var h := hips_at(0.7)
	part(h, "ball", Vector3(0.56, 0.52, 0.56), Vector3.ZERO, main)
	part(h, "box", Vector3(0.2, 0.05, 0.03), Vector3(0, 0.03, -0.28), glow)                 # the cross
	part(h, "box", Vector3(0.05, 0.2, 0.03), Vector3(0, 0.03, -0.28), glow)
	model.rotor = pivot(h, Vector3(0, 0.35, 0.02), "Rotor")
	part(model.rotor, "cyl", Vector3(0.62, 0.03, 0.62), Vector3(0, -0.01, -0.02), metal)                   # rotor ring
	part(h, "cyl", Vector3(0.04, 0.12, 0.04), Vector3(0, 0.28, 0), dark)
	part(h, "cone", Vector3(0.22, 0.26, 0.22), Vector3(0, -0.36, 0), dark, Vector3(180, 0, 0))
	part(h, "ball", Vector3(0.08, 0.08, 0.08), Vector3(0, -0.5, 0), glow)
	var hd := pivot(h, Vector3(0, 0.2, 0), "Head")
	model.head = hd
	limbs(h, Vector3(0.34, 0.0, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.09, 0.28, 0.09), Vector3(0.02 * s, -0.13, 0), main)
		if s > 0.0:   # the wand
			part(p, "cyl", Vector3(0.04, 0.5, 0.04), Vector3(0.08, -0.25, -0.22), dark, Vector3(70, 0, 0))
			part(p, "ball", Vector3(0.12, 0.12, 0.12), Vector3(0.08, -0.3, -0.44), glow)
		hand(p, Vector3(0.03 * s, -0.3, -0.03), s))


## Bulwark (step 221, region 3's loader-mech guard): a squat armoured biped. A wide torso under
## a low sensor head, a slab shield on the right arm held up in front (guard_arc), a heavy ram
## fist on the left, four bolted plates on the shoulders and chest. About 2.3 m.
func _r_bulwark() -> void:
	limbs(model, Vector3(0.42, 0.95, 0.0), "legs", func(p: Node3D, _s: float):
		part(p, "box", Vector3(0.4, 0.5, 0.42), Vector3(0, -0.05, 0), dark)                  # thigh
		part(p, "box", Vector3(0.3, 0.5, 0.34), Vector3(0.0, -0.55, -0.02), main)            # shin
		part(p, "box", Vector3(0.5, 0.18, 0.7), Vector3(0, -0.86, -0.12), dark))             # foot
	walker(Vector3(0.42, 0.51, -0.05), Vector3(0.42, 0.19, 0.0), -0.28)
	var h := hips_at(1.15)
	part(h, "box", Vector3(1.15, 0.7, 0.8), Vector3(0, 0.25, 0), main)                       # torso
	part(h, "box", Vector3(0.9, 0.4, 0.7), Vector3(0, -0.2, 0), dark)                        # pelvis block
	part(h, "box", Vector3(0.95, 0.5, 0.2), Vector3(0, 0.3, -0.45), accent)                  # chest plate
	part(h, "box", Vector3(0.7, 0.1, 0.06), Vector3(0, 0.12, -0.56), glow)                   # vent glow (dim amber)
	pair(h, "box", Vector3(0.5, 0.2, 0.6), Vector3(0.62, 0.62, 0.0), accent)                 # shoulder plates
	part(h, "box", Vector3(0.6, 0.55, 0.3), Vector3(0, 0.3, 0.5), dark)                      # power pack
	var hd := pivot(h, Vector3(0, 0.72, -0.15), "Head")
	model.head = hd
	part(hd, "box", Vector3(0.5, 0.3, 0.45), Vector3(0, 0.12, 0), main)                      # low sensor head
	part(hd, "box", Vector3(0.4, 0.07, 0.05), Vector3(0, 0.14, -0.24), glow)                 # amber optic slit
	part(hd, "box", Vector3(0.54, 0.08, 0.4), Vector3(0, 0.3, -0.02), accent)
	limbs(h, Vector3(0.78, 0.5, -0.1), "arms", func(p: Node3D, s: float):
		if s > 0.0:   # the shield: a slab held up in front
			part(p, "box", Vector3(0.2, 0.3, 0.3), Vector3(0.0, -0.05, -0.12), dark)
			part(p, "box", Vector3(1.0, 1.35, 0.14), Vector3(-0.38, 0.2, -0.55), accent)
			part(p, "box", Vector3(0.9, 0.12, 0.16), Vector3(-0.38, 0.82, -0.55), dark)
			part(p, "box", Vector3(0.5, 0.5, 0.06), Vector3(-0.38, 0.25, -0.65), main)
			hand(p, Vector3(-0.38, 0.2, -0.6), s)
		else:         # the ram fist
			part(p, "box", Vector3(0.28, 0.5, 0.28), Vector3(0, -0.25, -0.05), dark)
			part(p, "box", Vector3(0.5, 0.45, 0.5), Vector3(0, -0.62, -0.1), main)
			part(p, "box", Vector3(0.54, 0.1, 0.54), Vector3(0, -0.4, -0.1), accent)
			hand(p, Vector3(0, -0.65, -0.1), s))
	model.arm_swing = [0.12, 1.0]      # a shield held where it covers, whatever the legs do


## Gloam Matriarch (step 156) — Blightroot Hollow's boss: the Gloomtoad's frame (the game scales
## it x3.0, GloamMatriarch.MODEL_SCALE) as a toad queen: a swollen, glowing venom sac on her back
## (nodes named "sac": hidden when it bursts), a frill of fungal crests round the head, rot-bark
## plates on the shoulders.
func _r_gloam_matriarch() -> void:
	_toad()
	_toad_hocks()
	# Step 162: a rough, warty hide instead of smooth plastic (the slot materials stay
	# StandardMaterial3D, so variant tints and hit flashes still work through albedo_color).
	rough_skin(main, 3.0, 1.0, 0.8)
	rough_skin(belly, 2.4, 0.5, 0.65)
	rough_skin(dark, 4.0, 0.8, 0.85)
	rough_skin(accent, 3.5, 1.2, 0.9)
	var h := model.hips
	var sac := Node3D.new()
	sac.name = "sac"
	h.add_child(sac)
	part(sac, "ball", Vector3(0.95, 0.75, 0.85), Vector3(0, 0.72, 0.22), glow)               # the venom sac
	part(sac, "ball", Vector3(0.5, 0.35, 0.45), Vector3(0, 1.02, 0.3), accent)
	for side in [1.0, -1.0]:
		part(h, "ball", Vector3(0.45, 0.22, 0.5), Vector3(0.5 * side, 0.55, -0.3), dark)      # bark plates
	var hd := model.head
	for k in 5:
		var a := (k - 2) * 0.42
		part(hd, "cone", Vector3(0.16, 0.42, 0.16), Vector3(sin(a) * 0.42, 0.34, 0.12 + cos(a) * 0.08), accent,
			Vector3(-25, rad_to_deg(a), 0))                                                    # the queen's frill


## Lunarch (step 330, R4-18) — the Moon Royal: the Tidemoth's frame (the game scales it x3.2, Lunarch.MODEL_SCALE) with a
## crescent over each wing and a glowing moon-disk on its back (nodes named "disk": hidden when it shatters). Its own art since step 337.
func _r_lunarch() -> void:
	_r_tidemoth()
	var disk := pivot(model.hips, Vector3(0, 0.42, 0.1), "disk")   # the stand-in's disk; the art (step 337) has its own mesh "Hips__disk"
	part(disk, "cyl", Vector3(0.62, 0.08, 0.62), Vector3.ZERO, glow)


## Specimen Zero (step 247, R3-16) — the Crucible's boss: a hunched grafted creature locked in a containment harness
## mech (the game scales it x2.2, SpecimenZero.MODEL_SCALE). Heavy mech legs, a cage of alloy ribs round a creature
## torso, a glowing core in its chest (nodes "core"), the emitter array on its shoulders (nodes "array": hidden when it
## breaks), the creature's head pushed out through a collar, a grafted claw for a right arm and a harness ram on the left.
func _r_specimen_zero() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.46, 1.0, 0.04), "legs", func(p: Node3D, _s: float):
		part(p, "box", Vector3(0.44, 0.52, 0.46), Vector3(0, -0.06, 0), dark)                 # thigh frame
		part(p, "box", Vector3(0.34, 0.52, 0.38), Vector3(0, -0.56, -0.02), metal)            # shin
		part(p, "box", Vector3(0.56, 0.2, 0.78), Vector3(0, -0.9, -0.12), dark))              # foot
	walker(Vector3(0.46, 0.56, -0.01), Vector3(0.46, 0.24, 0.04), -0.34)
	var h := hips_at(1.2)
	part(h, "box", Vector3(0.95, 0.4, 0.75), Vector3(0, -0.15, 0), dark)                      # pelvis frame
	part(h, "ball", Vector3(0.95, 0.85, 0.8), Vector3(0, 0.42, 0.05), main)                   # the creature's hunched torso
	part(h, "ball", Vector3(0.6, 0.55, 0.5), Vector3(0, 0.3, -0.2), belly)
	for k in 4:                                                                                # the cage's ribs
		part(h, "box", Vector3(1.15, 0.07, 0.95), Vector3(0, 0.12 + k * 0.2, 0.02), metal)
	var core := pivot(h, Vector3(0, 0.42, -0.42), "core")
	part(core, "ball", Vector3(0.3, 0.3, 0.2), Vector3.ZERO, glow)                            # the core
	part(core, "cyl", Vector3(0.42, 0.06, 0.42), Vector3(0, 0, 0.02), accent, Vector3(90, 0, 0))
	pair(h, "box", Vector3(0.12, 0.3, 0.5), Vector3(0.52, 0.45, 0.3), accent)                 # vent housings
	var arr := pivot(h, Vector3(0, 0.95, 0.15), "array")
	for side in [1.0, -1.0]:                                                                   # the emitter array
		part(arr, "box", Vector3(0.38, 0.2, 0.5), Vector3(0.48 * side, 0.0, 0), dark)
		for j in 3:
			part(arr, "cyl", Vector3(0.08, 0.36, 0.08), Vector3((0.36 + j * 0.12) * side, 0.12, -0.18), metal, Vector3(70, 0, 0))
			part(arr, "ball", Vector3(0.07, 0.07, 0.07), Vector3((0.36 + j * 0.12) * side, 0.18, -0.35), glow)
	var hd := pivot(h, Vector3(0, 0.88, -0.38), "Head")
	model.head = hd
	part(hd, "cyl", Vector3(0.5, 0.14, 0.5), Vector3(0, -0.05, 0.05), metal)                  # the collar
	part(hd, "ball", Vector3(0.42, 0.34, 0.5), Vector3(0, 0.1, -0.12), main)                  # the creature's head
	part(hd, "ball", Vector3(0.34, 0.16, 0.36), Vector3(0, 0.0, -0.3), belly)                 # jaw
	eyes(hd, 0.045, Vector3(0.13, 0.17, -0.32), Vector3(0, -0.1, -1), 0.4, dark)
	limbs(h, Vector3(0.72, 0.62, -0.05), "arms", func(p: Node3D, s: float):
		if s > 0.0:   # the grafted claw
			part(p, "ball", Vector3(0.36, 0.36, 0.36), Vector3(0, -0.05, 0), main)
			part(p, "ball", Vector3(0.28, 0.62, 0.28), Vector3(0.04, -0.42, -0.05), main)
			part(p, "box", Vector3(0.3, 0.08, 0.3), Vector3(0.04, -0.3, -0.05), metal)
			for j in 3:
				part(p, "cone", Vector3(0.08, 0.36, 0.08), Vector3(0.04 + (j - 1) * 0.1, -0.86, -0.12), accent, Vector3(160, 0, 0))
			hand(p, Vector3(0.04, -0.8, -0.1), s)
		else:         # the harness ram
			part(p, "box", Vector3(0.3, 0.52, 0.3), Vector3(0, -0.26, -0.05), dark)
			part(p, "box", Vector3(0.52, 0.48, 0.52), Vector3(0, -0.66, -0.1), metal)
			part(p, "box", Vector3(0.56, 0.1, 0.56), Vector3(0, -0.44, -0.1), accent)
			hand(p, Vector3(0, -0.7, -0.1), s))


## Zenith Sovereign (step 334, R4-22; drawn in Blender since step 367: monsters_sky.zenith_sovereign) — the master of the orrery: a tall robed celestial in white stone and gold (the game scales it
## x3.6, ZenithSovereign.MODEL_SCALE): a long robe that ends in a hem (short, slow legs), a gold-veined chest with a glowing core, two
## raised-able arms, a halo behind the head and a crown of three gems (nodes "gem_sun", "gem_moon", "gem_star": each hides when its
## gem breaks; a diamond, a hoop and a spike like the rings' emblems).
func _r_zenith_sovereign() -> void:
	model.gait = "walk"
	for m: StandardMaterial3D in [glow, eye]:   # its own light: warm starlight, not the neutral green
		m.albedo_color = Color(1.0, 0.86, 0.55)
		m.emission = m.albedo_color
	limbs(model, Vector3(0.22, 0.9, 0.04), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.14, 0.9, 0.14), Vector3(0, -0.45, 0), dark)
		part(p, "box", Vector3(0.2, 0.1, 0.34), Vector3(0, -0.92, -0.08), metal))
	var h := hips_at(1.0)
	part(h, "cone", Vector3(0.95, 1.25, 0.95), Vector3(0, -0.2, 0), main, Vector3(180, 0, 0))   # the robe, wide at the hem
	part(h, "cyl", Vector3(1.0, 0.1, 1.0), Vector3(0, -0.78, 0), accent)                           # gold hem
	part(h, "ball", Vector3(0.62, 0.78, 0.4), Vector3(0, 0.62, 0), belly)                          # chest
	part(h, "box", Vector3(0.7, 0.08, 0.44), Vector3(0, 0.2, 0), accent)                           # sash
	var core := pivot(h, Vector3(0, 0.66, -0.2), "core")
	part(core, "ball", Vector3(0.2, 0.2, 0.12), Vector3.ZERO, glow)
	for side in [1.0, -1.0]:
		part(h, "ball", Vector3(0.3, 0.2, 0.3), Vector3(0.42 * side, 0.98, 0), accent)         # pauldrons
	var hd := pivot(h, Vector3(0, 1.12, -0.02), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.3, 0.34, 0.3), Vector3(0, 0.1, 0), main)
	part(hd, "ball", Vector3(0.22, 0.1, 0.1), Vector3(0, 0.12, -0.14), glow)                      # a band of light for a face
	part(hd, "cyl", Vector3(1.1, 0.04, 1.1), Vector3(0, 0.3, 0.45), accent, Vector3(90, 0, 0))     # the halo
	part(hd, "cyl", Vector3(0.5, 0.05, 0.5), Vector3(0, 0.34, 0), metal)                           # the crown's band
	var gs := pivot(hd, Vector3(0, 0.4, 0), "gems")
	var gem_sun := pivot(gs, Vector3(-0.2, 0.1, 0), "gem_sun")
	part(gem_sun, "box", Vector3(0.16, 0.16, 0.16), Vector3.ZERO, glow, Vector3(45, 45, 0))
	var gem_moon := pivot(gs, Vector3(0, 0.2, 0), "gem_moon")
	part(gem_moon, "cyl", Vector3(0.22, 0.05, 0.22), Vector3.ZERO, glow, Vector3(90, 0, 0))
	var gem_star := pivot(gs, Vector3(0.2, 0.1, 0), "gem_star")
	part(gem_star, "cone", Vector3(0.14, 0.3, 0.14), Vector3.ZERO, glow)
	limbs(h, Vector3(0.5, 0.92, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.14, 0.62, 0.14), Vector3(0, -0.3, 0), main)
		part(p, "ball", Vector3(0.26, 0.5, 0.26), Vector3(0, -0.2, 0), main)                       # a wide sleeve
		part(p, "cyl", Vector3(0.28, 0.06, 0.28), Vector3(0, -0.5, 0), accent)
		hand(p, Vector3(0, -0.68, 0), s))


## Leechling (step 127) — region 2's swarm: a small leech-slug, ribbed and dark, a round toothed
## sucker for a mouth, a wriggling tail; pale underneath. About knee-high.
func _r_leechling() -> void:
	model.gait = "hop"
	var h := hips_at(0.2)
	part(h, "ball", Vector3(0.3, 0.26, 0.58), Vector3(0, 0, 0), main)
	part(h, "ball", Vector3(0.22, 0.14, 0.44), Vector3(0, -0.07, -0.02), belly)
	for z in [-0.12, 0.0, 0.12]:
		part(h, "cyl", Vector3(0.31, 0.03, 0.31), Vector3(0, 0.0, z), dark, Vector3(90, 0, 0))   # ribs
	part(h, "ball", Vector3(0.08, 0.06, 0.08), Vector3(0, 0.12, 0.05), glow)
	var hd := pivot(h, Vector3(0, 0.0, -0.3), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.24, 0.22, 0.2), Vector3(0, 0, -0.04), main)
	part(hd, "cyl", Vector3(0.2, 0.05, 0.2), Vector3(0, -0.01, -0.15), dark, Vector3(90, 0, 0))   # the sucker
	for k in 6:
		var a := TAU * k / 6.0
		part(hd, "tip", Vector3(0.025, 0.06, 0.025), Vector3(cos(a) * 0.07, sin(a) * 0.07 - 0.01, -0.17), claw, Vector3(-90, 0, 0))
	eyes(hd, 0.025, Vector3(0.08, 0.08, -0.1), Vector3(0.6, 0.2, -1.0))
	model.rump = pivot(h, Vector3(0, 0.0, 0.02))
	var t0 := pivot(model.rump, Vector3(0, 0.0, 0.26))
	part(t0, "ball", Vector3(0.18, 0.16, 0.3), Vector3(0, 0, 0.12), main)
	var t1 := pivot(t0, Vector3(0, 0, 0.26))
	part(t1, "ball", Vector3(0.1, 0.1, 0.22), Vector3(0, 0, 0.1), dark)
	model.tail.assign([t0, t1])


## Rootstalker (step 128) — region 2's emerger: a hunched tangle of roots on two thick root legs,
## long raking root arms that nearly drag on the ground, a bark skull with a split jaw and two
## sickly glowing eye hollows, root tendrils trailing off its back. About 1.5 m.
func _r_rootstalker() -> void:
	model.gait = "walk"
	model.walk_swing = 0.38     # what the unbent leg reaches without lifting its foot (step 611)
	model.run_swing = 0.47
	model.run_duty = 0.34
	limbs(model, Vector3(0.24, 0.62, 0.06), "legs", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.24, 0.6, 0.24), Vector3(0.02 * s, -0.28, 0), main)
		for k in 3:   # splayed root toes
			var a := deg_to_rad(-40.0 + 40.0 * k)
			part(p, "pill", Vector3(0.08, 0.3, 0.08), Vector3(sin(a) * 0.12 * s, -0.58, -cos(a) * 0.12), dark,
				Vector3(-75, rad_to_deg(a) * s, 0)))
	var h := hips_at(0.66)
	part(h, "ball", Vector3(0.78, 0.82, 0.66), Vector3(0, 0.3, -0.05), main, Vector3(-28, 0, 0))   # hunched trunk
	part(h, "ball", Vector3(0.12, 0.12, 0.08), Vector3(0, 0.3, -0.31), glow)                      # heart knot
	for i in 4:   # tendrils trailing off the back
		var x := (i - 1.5) * 0.14
		part(h, "tip", Vector3(0.07, 0.5, 0.07), Vector3(x, 0.62, 0.3), dark, Vector3(55 + i * 6, 0, x * 60))
	var hd := pivot(h, Vector3(0, 0.6, -0.36), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.44, 0.36, 0.5), Vector3(0, 0.04, -0.1), belly)                    # bark skull
	part(hd, "ball", Vector3(0.4, 0.12, 0.26), Vector3(0, 0.15, -0.2), accent)                   # mossy brow
	part(hd, "box", Vector3(0.3, 0.06, 0.2), Vector3(0, -0.12, -0.28), dark)                     # split jaw
	pair(hd, "tip", Vector3(0.04, 0.1, 0.04), Vector3(0.1, -0.1, -0.36), claw, Vector3(180, 0, 0))   # fangs
	eyes(hd, 0.045, Vector3(0.11, 0.08, -0.3), Vector3(0.3, -0.1, -1.0), 0.5, dark)
	limbs(h, Vector3(0.4, 0.42, -0.18), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.16, 0.5, 0.16), Vector3(0.04 * s, -0.22, -0.06), main, Vector3(-20, 0, 10 * s))
		part(p, "pill", Vector3(0.12, 0.46, 0.12), Vector3(0.08 * s, -0.6, -0.18), main, Vector3(-30, 0, 0))
		for k in 3:   # root claws
			part(p, "tip", Vector3(0.04, 0.18, 0.04), Vector3(0.08 * s + (k - 1) * 0.05, -0.86, -0.3), claw, Vector3(-120, 0, 0))
		elbow(p, s, rest_in_model(p, model).origin * Vector3(s, 1, 1) + Vector3(0.1, -0.42, -0.07), Vector3(0.08 * s, -0.82, -0.26)))
	for i in 2:
		hock(model.legs[i], 1.0 - 2.0 * i, Vector3(0.31, 0.4, -0.03), Vector3(0.24, 0.2, 0.12), -0.08)


## Voltoad (step 222, R3-07) — evolved Gloomtoad: the same frame and rig, charged. A glowing capacitor
## on its back with two electrode spikes, aether-blue throat sac. The Blender model wraps the Gloomtoad's.
func _r_voltoad() -> void:
	_r_gloomtoad()
	part(model.hips, "cyl", Vector3(0.3, 0.4, 0.3), Vector3(0, 0.62, 0.1), dark)           # capacitor
	part(model.hips, "ball", Vector3(0.2, 0.14, 0.2), Vector3(0, 0.86, 0.1), glow)         # its charge
	for side in [1.0, -1.0]:
		part(model.head, "tip", Vector3(0.05, 0.3, 0.05), Vector3(0.18 * side, 0.34, -0.05), accent)   # electrodes


## Splicerling (step 222, R3-07) — evolved Leechling: the same rig, a spliced leech with a cable stub
## and a glowing coil along its back.
func _r_splicerling() -> void:
	_r_leechling()
	part(model.hips, "cyl", Vector3(0.1, 0.34, 0.1), Vector3(0, 0.14, 0.02), accent, Vector3(90, 0, 0))   # coil
	part(model.hips, "ball", Vector3(0.1, 0.08, 0.1), Vector3(0, 0.17, -0.12), glow)


## Cablestalker (step 222, R3-07) — evolved Rootstalker: the same rig, roots replaced by braided
## cables with sparking ends; a socket plate on the chest.
func _r_cablestalker() -> void:
	_r_rootstalker()
	part(model.hips, "box", Vector3(0.26, 0.2, 0.06), Vector3(0, 0.3, -0.34), dark)         # socket plate
	part(model.hips, "ball", Vector3(0.1, 0.1, 0.06), Vector3(0, 0.3, -0.37), glow)
	for i in 3:
		part(model.hips, "tip", Vector3(0.05, 0.4, 0.05), Vector3((i - 1) * 0.18, 0.7, 0.34), glow, Vector3(60, 0, (i - 1) * 20))


## Cloudmaw (step 311, R4-06) — evolved Siltmaw: the same rig, a ring of cloud puffs round the collar and a star seam.
func _r_cloudmaw() -> void:
	_r_siltmaw()
	for a in 6:
		var ang := TAU * a / 6.0
		part(model.hips, "ball", Vector3(0.3, 0.2, 0.3), Vector3(cos(ang) * 0.62, -0.38, sin(ang) * 0.62), belly)
	part(model.hips, "cyl", Vector3(0.05, 0.9, 0.05), Vector3(0, 0.1, 0.34), glow)


## Starshell Sentinel (step 311, R4-06) — evolved Brinecrab: the same rig under a dome of star-glass shell with glow ribs.
func _r_starshell_sentinel() -> void:
	_r_brinecrab_sentinel()
	part(model.hips, "ball", Vector3(1.5, 0.55, 1.25), Vector3(0, 0.28, 0.05), accent)
	for x in [-0.3, 0.0, 0.3]:
		part(model.hips, "box", Vector3(0.05, 0.05, 1.0), Vector3(x, 0.52, 0.05), glow)
	part(model.hips, "tip", Vector3(0.1, 0.3, 0.1), Vector3(0, 0.68, 0.05), glow)


## Skyrake (step 311, R4-06) — evolved Gullrake: the same rig, a streamer of light off the tail and glow seams on the back.
func _r_skyrake() -> void:
	_r_gullrake()
	part(model.hips, "cyl", Vector3(0.03, 0.5, 0.03), Vector3(0, -0.02, 0.4), glow, Vector3(90, 0, 0))
	part(model.hips, "box", Vector3(0.5, 0.015, 0.03), Vector3(0, 0.12, 0.0), glow)


## Aurorawing (step 304, R4-07) — evolved Stormwing: the same rig, pale sky-blue, a halo ring behind the head
## and a gold-white seam along each wing. The Blender model wraps the Stormwing's builder.
func _r_aurorawing() -> void:
	_r_stormwing()
	part(model.head, "ball", Vector3(0.44, 0.04, 0.44), Vector3(0, 0.2, 0.1), glow)   # halo
	for side in [1.0, -1.0]:
		part(model.hips, "tip", Vector3(0.04, 0.5, 0.04), Vector3(0.28 * side, 0.1, 0.0), glow, Vector3(0, 0, 90))


## Zenith Marshal (step 304, R4-07) — evolved Bogmarshal's rig (Warcaller's): upright, a halo of star points
## and gold-white tabard seams.
func _r_zenith_marshal() -> void:
	_r_warcaller()
	part(model.head, "ball", Vector3(0.6, 0.04, 0.6), Vector3(0, 0.32, 0.16), glow)       # halo
	part(model.hips, "box", Vector3(0.04, 0.5, 0.04), Vector3(0, 0.6, -0.22), glow)       # seam


## Starmote (step 304, R4-07) — evolved Splicerling's rig (Leechling's): star points round a glowing back seam.
func _r_starmote() -> void:
	_r_leechling()
	part(model.hips, "cyl", Vector3(0.06, 0.34, 0.06), Vector3(0, 0.16, 0.02), glow, Vector3(90, 0, 0))
	for v in [Vector3(0.1, 0.22, 0.05), Vector3(-0.1, 0.22, 0.05), Vector3(0.0, 0.24, -0.1)]:
		part(model.hips, "tip", Vector3(0.04, 0.12, 0.04), v, accent)


## Comet Toad (step 312, R4-08) — evolved Voltoad: the same rig, a cracked star-iron shell on the back in place of
## the capacitor, a tail of gold-white ember streaks and a glowing seam.
func _r_comet_toad() -> void:
	_r_gloomtoad()
	part(model.hips, "ball", Vector3(0.5, 0.3, 0.56), Vector3(0, 0.62, 0.14), dark)         # the shell
	part(model.hips, "box", Vector3(0.05, 0.06, 0.5), Vector3(0, 0.78, 0.14), glow)         # its seam
	for i in 3:
		part(model.hips, "tip", Vector3(0.05, 0.4, 0.05), Vector3((i - 1) * 0.14, 0.5, 0.52), accent, Vector3(80, 0, (i - 1) * 14))   # streaks


## Voidstalker (step 312, R4-08) — evolved Cablestalker: the same rig, moon-pale, a ring of cold light on the
## chest and long trailing strands.
func _r_voidstalker() -> void:
	_r_rootstalker()
	part(model.hips, "ball", Vector3(0.22, 0.04, 0.22), Vector3(0, 0.3, -0.35), glow, Vector3(90, 0, 0))   # the moon ring
	for i in 3:
		part(model.hips, "tip", Vector3(0.04, 0.5, 0.04), Vector3((i - 1) * 0.2, 0.7, 0.36), accent, Vector3(60, 0, (i - 1) * 24))


## Prism Sentry (step 312, R4-08) — evolved Sentry: the same rig; a crystal lens ring round the muzzle and
## faceted prism fins on the housing.
func _r_prism_sentry() -> void:
	_r_sentry()
	part(model.head, "ball", Vector3(0.34, 0.34, 0.06), Vector3(0, 0.1, -0.42), glow)       # the lens
	for side in [1.0, -1.0]:
		part(model.head, "tip", Vector3(0.08, 0.5, 0.08), Vector3(0.3 * side, 0.4, 0.0), accent, Vector3(0, 0, -20 * side))


## Bogmarshal (step 126) — evolved Warcaller: the same rig (legs, arms, head, staff), a hunched,
## mud-caked commander with a reed cloak and a spore cap. The Blender model wraps the Warcaller's.
func _r_bogmarshal() -> void:
	_r_warcaller()
	part(model.hips, "ball", Vector3(0.62, 0.3, 0.46), Vector3(0, 0.82, 0.12), dark)      # reed cloak
	part(model.hips, "ball", Vector3(0.2, 0.14, 0.2), Vector3(0.0, 1.0, 0.0), glow)       # spore sac
	part(model.head, "ball", Vector3(0.4, 0.12, 0.38), Vector3(0, 0.3, 0.0), accent)      # cap


## Sluiceguard — water mini-boss: an armoured gate-keeper with a sluice-gate shield and anchor mace.
func _r_sluiceguard() -> void:
	limbs(model, Vector3(0.32, 0.78, 0.04), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.36, 0.6, 0.38), Vector3(0, -0.28, 0), main)
		part(p, "ball", Vector3(0.3, 0.22, 0.24), Vector3(0, -0.36, -0.14), accent)                # knee plate
		part(p, "box", Vector3(0.42, 0.16, 0.56), Vector3(0, -0.7, -0.08), dark)                    # heavy sabaton
		part(p, "ball", Vector3(0.4, 0.14, 0.24), Vector3(0, -0.66, -0.3), dark))
	walker(Vector3(0.33, 0.42, 0.02), Vector3(0.33, 0.14, 0.04), -0.2)
	var h := hips_at(0.85)
	part(h, "box", Vector3(0.7, 0.3, 0.5), Vector3(0, 0.05, 0), dark)
	pair(h, "box", Vector3(0.24, 0.3, 0.06), Vector3(0.2, -0.06, -0.26), accent, Vector3(-10, 0, 0))     # tassets
	part(h, "box", Vector3(1.1, 0.8, 0.7), Vector3(0, 0.5, 0), main)
	part(h, "box", Vector3(1.14, 0.08, 0.74), Vector3(0, 0.88, 0), accent)                             # collar trim
	part(h, "box", Vector3(0.8, 0.5, 0.12), Vector3(0, 0.55, -0.36), accent)
	part(h, "cyl", Vector3(0.3, 0.06, 0.3), Vector3(0, 0.55, -0.42), metal, Vector3(90, 0, 0))         # core housing
	part(h, "ball", Vector3(0.22, 0.22, 0.1), Vector3(0, 0.55, -0.45), glow)
	for x in [-0.32, 0.32]:
		for y in [0.38, 0.72]:
			part(h, "ball", Vector3(0.05, 0.05, 0.03), Vector3(x, y, -0.43), metal)                     # rivets
	# Rounded pauldrons with a rim.
	pair(h, "ball", Vector3(0.52, 0.38, 0.52), Vector3(0.62, 0.86, 0), accent)
	pair(h, "cyl", Vector3(0.5, 0.05, 0.5), Vector3(0.62, 0.74, 0), metal)
	# Two sluice pipes on the back, glowing at the vents.
	pair(h, "cyl", Vector3(0.15, 0.7, 0.15), Vector3(0.25, 0.75, 0.4), dark)
	pair(h, "cyl", Vector3(0.19, 0.06, 0.19), Vector3(0.25, 1.08, 0.4), metal)
	pair(h, "cyl", Vector3(0.1, 0.3, 0.1), Vector3(0.25, 1.2, 0.4), glow)
	var hd := pivot(h, Vector3(0, 0.9, -0.04), "Head")
	model.head = hd
	part(hd, "box", Vector3(0.42, 0.42, 0.44), Vector3(0, 0.18, 0), main)
	part(hd, "box", Vector3(0.46, 0.12, 0.48), Vector3(0, 0.36, 0), accent)                             # helm brim
	part(hd, "box", Vector3(0.36, 0.09, 0.05), Vector3(0, 0.2, -0.22), dark)                            # visor slit
	part(hd, "box", Vector3(0.3, 0.035, 0.05), Vector3(0, 0.2, -0.235), eye)
	part(hd, "wedge", Vector3(0.08, 0.26, 0.46), Vector3(0, 0.55, 0), accent)                           # crest
	pair(hd, "box", Vector3(0.04, 0.24, 0.3), Vector3(0.22, 0.12, -0.04), metal)                        # cheek guards
	limbs(h, Vector3(0.72, 0.76, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.3, 0.5, 0.3), Vector3(0, -0.25, 0), main)
		part(p, "box", Vector3(0.36, 0.36, 0.36), Vector3(0, -0.6, -0.02), accent)
		part(p, "box", Vector3(0.38, 0.05, 0.38), Vector3(0, -0.45, -0.02), metal)
		if s > 0.0:
			# The anchor mace: a haft, a heavy head with flukes, a glowing band.
			part(p, "cyl", Vector3(0.08, 0.9, 0.08), Vector3(0, -0.7, -0.35), dark, Vector3(-60, 0, 0))
			part(p, "box", Vector3(0.4, 0.3, 0.3), Vector3(0, -0.48, -0.74), metal, Vector3(-60, 0, 0))
			pair(p, "tip", Vector3(0.1, 0.26, 0.1), Vector3(0.2, -0.36, -0.8), metal, Vector3(-60, 0, -70))
			part(p, "box", Vector3(0.42, 0.05, 0.05), Vector3(0, -0.4, -0.78), glow, Vector3(-60, 0, 0))
			hand(p, Vector3(0, -0.65, -0.06), s)
		else:
			# The sluice-gate shield: planks banded with metal, a glowing slot.
			part(p, "box", Vector3(0.9, 1.1, 0.12), Vector3(0.1, -0.55, -0.42), main)
			for k in 3:
				part(p, "box", Vector3(0.02, 1.08, 0.13), Vector3(-0.2 + 0.3 * k, -0.55, -0.42), dark)
			part(p, "box", Vector3(0.94, 0.1, 0.14), Vector3(0.1, -0.2, -0.42), metal)
			part(p, "box", Vector3(0.94, 0.1, 0.14), Vector3(0.1, -0.9, -0.42), metal)
			part(p, "box", Vector3(0.06, 0.6, 0.03), Vector3(0.1, -0.55, -0.5), glow))


## Warcaller — Ground commander (GDD 17 C): a tall, horned biped in a hide tabard, a banner-staff in
## its right hand and a drum-gourd slung on its left hip.
func _r_warcaller() -> void:
	limbs(model, Vector3(0.2, 1.02, 0.03), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.24, 0.6, 0.27), Vector3(0, -0.27, 0.02), main, Vector3(-10, 0, 0))   # thigh
		part(p, "pill", Vector3(0.16, 0.52, 0.17), Vector3(0, -0.7, 0.07), main, Vector3(10, 0, 0))    # shin
		part(p, "ball", Vector3(0.2, 0.18, 0.19), Vector3(0, -0.45, -0.04), accent)                    # knee wrap
		foot(p, Vector3(0.2, 0.1, 0.32), Vector3(0, -0.98, -0.06), dark, 3))
	walker(Vector3(0.22, 0.54, -0.04), Vector3(0.22, 0.11, 0.03), -0.1)
	var h := hips_at(1.06)
	part(h, "ball", Vector3(0.44, 0.3, 0.34), Vector3(0, 0, 0.02), main)
	part(h, "pill", Vector3(0.52, 0.8, 0.38), Vector3(0, 0.44, -0.02), main, Vector3(-8, 0, 0))
	part(h, "ball", Vector3(0.34, 0.46, 0.2), Vector3(0, 0.46, -0.16), belly)
	part(h, "box", Vector3(0.36, 0.6, 0.06), Vector3(0, -0.16, -0.2), accent, Vector3(-8, 0, 0))        # tabard
	part(h, "box", Vector3(0.48, 0.06, 0.36), Vector3(0, 0.1, 0), dark)                                 # belt
	pair(h, "ball", Vector3(0.3, 0.2, 0.32), Vector3(0.3, 0.8, -0.02), accent, Vector3(0, 0, -20))      # pauldrons
	part(h, "ball", Vector3(0.12, 0.12, 0.06), Vector3(0, 0.56, -0.27), glow)                          # war sigil
	# The drum-gourd slung on its left hip.
	part(h, "ball", Vector3(0.3, 0.36, 0.3), Vector3(-0.34, -0.04, 0.06), belly)
	part(h, "cyl", Vector3(0.24, 0.04, 0.24), Vector3(-0.34, 0.13, 0.06), dark)
	var hd := pivot(h, Vector3(0, 0.92, -0.08), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.34, 0.36, 0.36), Vector3(0, 0.1, 0), main)
	part(hd, "ball", Vector3(0.24, 0.18, 0.24), Vector3(0, 0.0, -0.17), belly)                        # muzzle
	eyes(hd, 0.05, Vector3(0.09, 0.16, -0.14), Vector3(0.3, 0.0, -1.0), 0.45)
	pair(hd, "tip", Vector3(0.1, 0.42, 0.1), Vector3(0.18, 0.34, 0.06), claw, Vector3(-30, 0, -40))     # horns
	limbs(h, Vector3(0.36, 0.76, -0.02), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.16, 0.46, 0.16), Vector3(0, -0.2, 0), main)
		part(p, "pill", Vector3(0.14, 0.42, 0.14), Vector3(0, -0.52, -0.06), main, Vector3(18, 0, 0))
		part(p, "cyl", Vector3(0.17, 0.1, 0.17), Vector3(0, -0.6, -0.08), accent, Vector3(18, 0, 0))   # bracer
		part(p, "ball", Vector3(0.14, 0.13, 0.14), Vector3(0, -0.76, -0.12), main)
		if s > 0.0:
			# The banner-staff: a long haft, a horned finial and a pennant hung under it.
			part(p, "cyl", Vector3(0.06, 2.3, 0.06), Vector3(0, -0.4, -0.16), dark)
			part(p, "tip", Vector3(0.1, 0.3, 0.1), Vector3(0, 0.88, -0.16), metal)
			part(p, "box", Vector3(0.4, 0.54, 0.036), Vector3(0.22, 0.36, -0.17), accent)
			part(p, "box", Vector3(0.12, 0.12, 0.045), Vector3(0.22, 0.42, -0.17), glow, Vector3(0, 0, 45))
		elbow(p, s, Vector3(0.37, 1.42, -0.01), Vector3(0, -0.78, -0.14)))
	model.staff = pivot(model.elbows[0].hand, Vector3(0, 0, -0.03))


## Thornwarden (step 149) — Blightroot Hollow's mini-boss: a hulking warden of living root, about
## 3 m tall: a barrel trunk under overlapping bark plates, a mossy hump with thorns, a small head
## sunk between the shoulders (two glowing knots for eyes), thick root-bound legs splaying into
## the ground, a root-knot maul for a right fist and a long-clawed root hand on the left.
## Patient Nine (step 246, R3-15) — the Crucible's first mini-boss: a Gristlehop grown long in a tank. The
## same hopper rig with graft clamps on the haunches, a feed tube and glowing splice seams down the back.
func _r_patient_nine() -> void:
	_hopper()
	for i in 2:   # the Gristlehop's joints: the same leg, shaved
		hock(model.legs[i], 1.0 - 2.0 * i, Vector3(0.28, 0.22, -0.07), Vector3(0.285, 0.145, 0.3), -0.21)
	hands(Vector3(0.03, -0.22, 0.05), Vector3(0.01, -0.49, -0.06), 0.16, 0.15)
	part(model.hips, "cyl", Vector3(0.12, 0.5, 0.12), Vector3(0, 0.5, 0.22), dark, Vector3(55, 0, 0))   # feed tube
	part(model.hips, "ball", Vector3(0.14, 0.1, 0.14), Vector3(0, 0.7, 0.36), glow)                      # its socket
	for i in 3:   # splice seams
		part(model.hips, "box", Vector3(0.5, 0.03, 0.05), Vector3(0, 0.05 + i * 0.14, -0.22 + i * 0.03), glow)
	pair(model.hips, "cyl", Vector3(0.36, 0.08, 0.36), Vector3(0.24, -0.04, 0.02), accent)              # clamps
## The Custodian (step 249, R3-15b): the Bulwark's frame (the game scales it x2, Custodian.MODEL_SCALE) with a
## glowing sweeper emitter ring on the chest, a back vent panel (its heat sink) and a tall sensor mast.
func _r_custodian() -> void:
	_r_bulwark()
	var h := model.hips
	part(h, "cyl", Vector3(0.5, 0.1, 0.5), Vector3(0, 0.3, -0.62), glow, Vector3(90, 0, 0))   # emitter ring
	part(h, "box", Vector3(0.7, 0.5, 0.06), Vector3(0, 0.3, 0.68), glow)                      # vent panel
	part(h, "cyl", Vector3(0.05, 0.7, 0.05), Vector3(0.3, 1.0, 0.3), dark)                    # mast


func _r_thornwarden() -> void:
	model.gait = "walk"
	limbs(model, Vector3(0.42, 1.12, 0.04), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.44, 0.66, 0.46), Vector3(0, -0.28, 0), main)                         # thigh
		part(p, "pill", Vector3(0.36, 0.6, 0.38), Vector3(0, -0.72, 0.04), main)                       # shin
		part(p, "ball", Vector3(0.36, 0.26, 0.3), Vector3(0, -0.5, -0.14), accent)                     # bark knee
		part(p, "ball", Vector3(0.5, 0.18, 0.56), Vector3(0, -1.04, -0.06), dark)                      # root foot
		for k in 3:
			part(p, "tip", Vector3(0.08, 0.24, 0.08), Vector3((k - 1) * 0.16, -1.08, -0.32), claw, Vector3(-80, 0, 0)))
	walker(Vector3(0.46, 0.67, -0.02), Vector3(0.42, 0.2, 0.07), -0.2)
	var h := hips_at(1.12)
	part(h, "ball", Vector3(0.9, 0.5, 0.66), Vector3(0, 0.02, 0), dark)                               # pelvis of roots
	part(h, "ball", Vector3(1.3, 1.2, 1.0), Vector3(0, 0.72, 0.02), main)                             # barrel trunk
	for v in [Vector3(-0.2, 0.42, -0.48), Vector3(0.2, 0.42, -0.48), Vector3(-0.3, 0.7, -0.46), Vector3(0.0, 0.7, -0.5),
			Vector3(0.3, 0.7, -0.46), Vector3(-0.17, 0.98, -0.44), Vector3(0.17, 0.98, -0.44)]:
		part(h, "ball", Vector3(0.32, 0.26, 0.1), v, accent)                                         # bark plates
	part(h, "ball", Vector3(1.1, 0.6, 0.8), Vector3(0, 1.18, 0.22), belly)                            # mossy hump
	for v in [Vector3(0.3, 1.42, 0.3), Vector3(-0.28, 1.4, 0.36), Vector3(0.0, 1.5, 0.12), Vector3(0.42, 1.2, 0.5)]:
		part(h, "tip", Vector3(0.1, 0.36, 0.1), v, claw, Vector3(-25, 0, 0))                           # thorns
	part(h, "ball", Vector3(0.16, 0.16, 0.08), Vector3(0, 0.66, -0.54), glow)                         # heart-knot
	var hd := pivot(h, Vector3(0, 1.22, -0.3), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.46, 0.4, 0.44), Vector3(0, 0.08, -0.04), main)
	part(hd, "box", Vector3(0.52, 0.12, 0.3), Vector3(0, 0.22, -0.12), accent, Vector3(-10, 0, 0))   # bark brow
	eyes(hd, 0.06, Vector3(0.12, 0.12, -0.22), Vector3(0.3, 0.0, -1.0), 0.4, accent)
	pair(hd, "tip", Vector3(0.1, 0.4, 0.1), Vector3(0.18, 0.34, 0.06), claw, Vector3(-35, 0, -35))      # antler roots
	limbs(h, Vector3(0.78, 1.02, -0.02), "arms", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.56, 0.44, 0.56), Vector3(0, 0.0, 0), accent)                         # bark pauldron
		part(p, "pill", Vector3(0.34, 0.66, 0.34), Vector3(0, -0.36, 0), main)
		part(p, "pill", Vector3(0.3, 0.62, 0.3), Vector3(0, -0.86, -0.06), main, Vector3(12, 0, 0))
		if s > 0.0:
			# The maul: a great knot of root and stone for a fist.
			part(p, "ball", Vector3(0.62, 0.56, 0.62), Vector3(0, -1.28, -0.12), dark)
			part(p, "ball", Vector3(0.3, 0.26, 0.3), Vector3(0.18, -1.42, -0.3), accent)
			pair(p, "tip", Vector3(0.1, 0.28, 0.1), Vector3(0.22, -1.32, -0.18), claw, Vector3(0, 0, -80))
		else:
			# The root hand: long clawed fingers.
			part(p, "ball", Vector3(0.34, 0.26, 0.34), Vector3(0, -1.22, -0.1), dark)
			for k in 3:
				part(p, "tip", Vector3(0.07, 0.42, 0.07), Vector3((k - 1) * 0.1, -1.44, -0.16), claw, Vector3(15, 0, 0))
		elbow(p, s, Vector3(0.82, 1.57, 0.0), Vector3(0, -1.24, -0.12)))


## Spire Leviathan's head (GDD 18): a long eel-dragon skull (Hips) and its jaw (Head, hinged
## at the back), a crown of aether crystals (nodes named "crown": hidden when it breaks).
## The body is SerpentBody. Origin on the ground under the head.
func _r_spire_leviathan() -> void:
	var h := hips_at(1.4)
	part(h, "ball", Vector3(1.4, 1.0, 1.7), Vector3(0, 0.15, 0.3), main)                     # cranium
	part(h, "ball", Vector3(0.95, 0.5, 1.9), Vector3(0, 0.0, -1.0), main)                    # snout
	part(h, "ball", Vector3(1.2, 0.4, 1.6), Vector3(0, -0.3, 0.2), belly)                    # throat
	part(h, "ball", Vector3(1.3, 1.3, 1.0), Vector3(0, 0.02, 0.85), main)                    # neck root
	eyes(h, 0.12, Vector3(0.45, 0.3, -0.42), Vector3(0.85, 0.0, -0.55), 0.35, main)
	for i in 6:   # needle teeth
		pair(h, "tip", Vector3(0.06, 0.22, 0.06), Vector3(0.2 + 0.05 * i, -0.28, -1.65 + 0.22 * i), claw, Vector3(180, 0, 0))
	pair(h, "tip", Vector3(0.2, 1.1, 0.2), Vector3(0.85, 0.15, 0.75), accent, Vector3(70, 0, -60))   # cheek spines
	pair(h, "wedge", Vector3(0.9, 0.8, 0.06), Vector3(0.85, 0.0, 0.55), accent, Vector3(0, 25, -80))  # gill fans
	pair(h, "pill", Vector3(0.05, 0.8, 0.05), Vector3(0.35, -0.6, -1.45), dark, Vector3(-25, 0, 20))  # barbels
	var crown := Node3D.new()
	crown.name = "crown"
	h.add_child(crown)
	part(crown, "cone", Vector3(0.28, 0.95, 0.28), Vector3(0, 1.0, 0.25), glow, Vector3(-20, 0, 0))
	pair(crown, "cone", Vector3(0.22, 0.75, 0.22), Vector3(0.38, 0.85, 0.4), glow, Vector3(-25, 0, -30))
	pair(crown, "cone", Vector3(0.18, 0.55, 0.18), Vector3(0.6, 0.65, 0.65), glow, Vector3(-30, 0, -45))
	var jaw := pivot(h, Vector3(0, -0.22, 0.3), "Head")
	model.head = jaw
	part(jaw, "ball", Vector3(0.85, 0.3, 1.9), Vector3(0, -0.12, -0.95), belly)
	for i in 5:
		pair(jaw, "tip", Vector3(0.05, 0.18, 0.05), Vector3(0.18 + 0.05 * i, 0.06, -1.7 + 0.22 * i), claw)


## One segment of the Leviathan's coil: a ball with a dorsal plate and (optionally) a crystal spine.
static func coil_segment(radius: float, color: Color, element: Enums.Element, spine: bool) -> Node3D:
	var m := CreatureModel.new()
	var b := ModelLibrary.new()
	b._begin(m, color, element)
	var art := art_path(&"spire_leviathan_coil")
	if use_art and art != "":
		var scene := (load(art) as PackedScene).instantiate()
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("Spine") and not spine:
				continue
			var t := rest_in_model(mi, scene)
			mi.get_parent().remove_child(mi)
			mi.owner = null
			m.add_child(mi)
			mi.transform = Transform3D(Basis.from_scale(Vector3.ONE * radius), Vector3.ZERO) * t
			b._skin(mi)
		scene.free()
		return m
	b.part(m, "ball", Vector3.ONE * radius * 2.0, Vector3.ZERO, b.main)
	b.part(m, "ball", Vector3(radius * 1.4, radius * 0.5, radius * 1.6), Vector3(0, radius * 0.75, 0), b.accent)
	b.pair(m, "wedge", Vector3(radius * 0.8, radius * 0.6, 0.06), Vector3(radius * 0.95, 0, 0), b.dark, Vector3(0, 90, -70))
	if spine:
		b.part(m, "cone", Vector3(radius * 0.35, radius * 1.1, radius * 0.35), Vector3(0, radius * 1.2, 0), b.glow)
	return m


## The Spout Pup's skull, jaw and neck (step 327), keyed by joint (Hips, Head, Tail0) and placed in that joint's
## space, plus its main material (the pup lights it as it spits). Empty without the art.
static func pup_parts(color: Color, element: Enums.Element) -> Dictionary:
	var art := art_path(&"spout_pup")
	if not use_art or art == "":
		return {}
	var b := ModelLibrary.new()
	var m := CreatureModel.new()
	b._begin(m, color, element)
	b._hide(&"spout_pup")
	var at := {"Hips": Vector3.ZERO, "Head": PUP_JAW, "Tail0": Vector3.ZERO}
	var out := {"main": b.main}
	for joint: String in at:
		var n := Node3D.new()
		n.name = joint
		out[joint] = n
	var scene := (load(art) as PackedScene).instantiate()
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var t := rest_in_model(mi, scene)
		var joint := String(mi.name).get_slice("__", 0)
		mi.get_parent().remove_child(mi)
		mi.owner = null
		out[joint].add_child(mi)
		mi.transform = Transform3D(Basis.IDENTITY, -at[joint]) * t
		b._skin(mi)
	scene.free()
	m.free()
	return out


## The pup's jaw hinge in the skull's space (tools/blender/build_creatures.py, RIG["spout_pup"]).
const PUP_JAW := Vector3(0, -0.25, -0.125)


## Held weapons are built for a 1.6 m creature; bigger forms hold them scaled up to their size.
const WEAPON_SCALE := {&"pyrefang": 1.15, &"magmaul": 1.4, &"flarelock": 1.2, &"ashveil": 1.1}


static func weapon_scale(id: StringName) -> float:
	return WEAPON_SCALE.get(id, 1.0)


## Two-handed families: where the off hand holds the weapon, a segment from one point to another
## in the weapon's own space (grip at the origin, -Z along the blade), and the most the weapon
## arm may turn in mid-swing (rad) to meet it. CreatureModel puts the off hand on the point of the
## segment the arm can reach (art README §7, Two-handed weapons). Long hafts need no turn: the
## hand finds the haft; a Greatblade's short grip does, or a short-armed form's hand trails it.
const TWO_HAND_GRIP := {
	"Greatblade": [Vector3(0, 0, 0.1), Vector3(0, 0, 0.22), 0.5],      # below the sword hand
	"Spear": [Vector3(0, 0, -1.0), Vector3(0, 0, 0.4), 0.3],           # anywhere on the haft
	"Staff": [Vector3(0, 0, -0.6), Vector3(0, 0, 0.4), 0.4],           # anywhere on the haft below the ring
	"Warhammer": [Vector3(0, 0, -0.7), Vector3(0, 0, 0.15), 0.75],      # up the haft, or by the butt
	"Rifle": [Vector3(0, -0.02, -0.34), Vector3(0, -0.02, -0.12), 0.0], # under the fore-end
	"Scattergun": [Vector3(0, -0.03, -0.42), Vector3(0, -0.03, -0.3), 0.0], # on the pump
	"Launcher": [Vector3(0, -0.03, -0.45), Vector3(0, -0.03, -0.2), 0.0],   # under the tube
	"Lobber": [Vector3(0, 0.0, -0.45), Vector3(0, 0.0, -0.3), 0.0],
	"Burner": [Vector3(0, 0.03, -0.6), Vector3(0, 0.03, -0.3), 0.0],    # on the nozzle
}


## Each family's metal (multiplied into the weapon's colour), so families read apart at a glance.
const FAMILY_TINT := {
	"Longblade": Color(0.88, 0.92, 1.0), "Twinblades": Color(0.72, 0.95, 1.0),
	"Greatblade": Color(0.7, 0.73, 0.82), "Double-Head Axe": Color(1.0, 0.8, 0.55),
	"Honed Axe": Color(0.95, 0.97, 1.0), "Thin Axe": Color(0.78, 0.95, 0.78),
	"Spear": Color(0.9, 0.88, 0.8), "Rapier": Color(0.95, 0.95, 1.0), "Lance": Color(0.85, 0.82, 1.0),
	"Warhammer": Color(0.62, 0.62, 0.66), "Mace": Color(1.0, 0.86, 0.7), "Flail": Color(0.8, 0.8, 0.9),
	"Gauntlets": Color(0.9, 0.92, 1.0), "Talons": Color(0.75, 0.75, 0.82), "Breakers": Color(0.85, 0.75, 0.6),
}

## Families whose metal is their own rather than tinted from the colour of their rounds.
const FAMILY_METAL := {"Launcher": Color(0.42, 0.48, 0.36), "Lobber": Color(0.55, 0.6, 0.52),
	"Burner": Color(0.8, 0.62, 0.32), "Staff": Color(0.66, 0.7, 0.78), "Wand": Color(0.7, 0.72, 0.8)}
## Families whose cloth isn't a duller shade of the weapon's colour.
const FAMILY_CLOTH := {"Staff": Color(0.27, 0.2, 0.45), "Wand": Color(0.27, 0.2, 0.45)}
## How far ahead of the hand a casting weapon's light sits (m, before WEAPON_SCALE): the staff's crystal, the wand's star.
const CAST_HEAD := {"Staff": 1.3, "Wand": 0.72}

## The trim (guards, sockets, bands, cuffs) of each grade, Alpha → Omega, for a family with no
## palette of its own: iron, bronze, silver, gold, blued steel, black steel, and aether-forged at
## Omega (the one grade whose trim glows, because it's aether).
const GRADE_TRIM := [Color(0.22, 0.22, 0.25), Color(0.5, 0.32, 0.16), Color(0.62, 0.64, 0.68),
	Color(0.78, 0.6, 0.2), Color(0.2, 0.3, 0.55), Color(0.12, 0.1, 0.14), Color(0.45, 0.85, 1.0)]

## Each family's own trim ladder, Alpha → Zeta (step 138, art README §7 The grade): a plain metal
## first, rarer and stranger ones after. Omega is GRADE_TRIM's aether for every family, so the top
## grade reads the same everywhere. No saturated red (danger), and gold only where it fits.
const FAMILY_GRADE_TRIM := {
	"Longblade": [Color(0.22, 0.22, 0.25), Color(0.52, 0.34, 0.17), Color(0.66, 0.68, 0.72), Color(0.8, 0.62, 0.22), Color(0.2, 0.3, 0.58), Color(0.1, 0.09, 0.13)],
	"Twinblades": [Color(0.2, 0.2, 0.22), Color(0.66, 0.52, 0.24), Color(0.24, 0.52, 0.4), Color(0.72, 0.46, 0.4), Color(0.4, 0.28, 0.6), Color(0.08, 0.08, 0.1)],
	"Greatblade": [Color(0.25, 0.23, 0.22), Color(0.6, 0.36, 0.22), Color(0.36, 0.38, 0.42), Color(0.7, 0.56, 0.26), Color(0.16, 0.24, 0.52), Color(0.16, 0.08, 0.14)],
	"Double-Head Axe": [Color(0.23, 0.22, 0.22), Color(0.52, 0.36, 0.18), Color(0.3, 0.52, 0.46), Color(0.68, 0.7, 0.74), Color(0.26, 0.36, 0.54), Color(0.1, 0.1, 0.12)],
	"Honed Axe": [Color(0.24, 0.22, 0.2), Color(0.6, 0.36, 0.22), Color(0.5, 0.36, 0.18), Color(0.62, 0.64, 0.66), Color(0.7, 0.48, 0.16), Color(0.14, 0.1, 0.08)],
	"Thin Axe": [Color(0.22, 0.22, 0.24), Color(0.64, 0.52, 0.26), Color(0.2, 0.46, 0.5), Color(0.66, 0.68, 0.72), Color(0.26, 0.22, 0.52), Color(0.08, 0.1, 0.12)],
	"Spear": [Color(0.22, 0.22, 0.24), Color(0.5, 0.33, 0.16), Color(0.64, 0.66, 0.7), Color(0.78, 0.6, 0.22), Color(0.2, 0.46, 0.56), Color(0.1, 0.09, 0.12)],
	"Rapier": [Color(0.4, 0.42, 0.45), Color(0.68, 0.54, 0.26), Color(0.76, 0.5, 0.44), Color(0.74, 0.76, 0.8), Color(0.84, 0.82, 0.9), Color(0.12, 0.1, 0.16)],
	"Lance": [Color(0.22, 0.22, 0.25), Color(0.5, 0.34, 0.17), Color(0.66, 0.68, 0.72), Color(0.8, 0.62, 0.24), Color(0.16, 0.22, 0.6), Color(0.1, 0.09, 0.12)],
	"Warhammer": [Color(0.24, 0.23, 0.22), Color(0.6, 0.36, 0.22), Color(0.52, 0.36, 0.18), Color(0.4, 0.42, 0.46), Color(0.3, 0.36, 0.5), Color(0.12, 0.11, 0.1)],
	"Mace": [Color(0.23, 0.22, 0.22), Color(0.52, 0.36, 0.18), Color(0.62, 0.48, 0.2), Color(0.66, 0.68, 0.72), Color(0.38, 0.26, 0.56), Color(0.09, 0.08, 0.11)],
	"Flail": [Color(0.32, 0.24, 0.18), Color(0.6, 0.36, 0.22), Color(0.52, 0.36, 0.18), Color(0.36, 0.38, 0.42), Color(0.34, 0.22, 0.48), Color(0.1, 0.08, 0.1)],
	"Handcannon": [Color(0.28, 0.29, 0.31), Color(0.66, 0.52, 0.24), Color(0.68, 0.7, 0.72), Color(0.76, 0.52, 0.44), Color(0.18, 0.28, 0.62), Color(0.08, 0.08, 0.1)],
	"Rifle": [Color(0.2, 0.22, 0.26), Color(0.66, 0.52, 0.24), Color(0.46, 0.32, 0.2), Color(0.68, 0.7, 0.74), Color(0.2, 0.46, 0.46), Color(0.08, 0.09, 0.1)],
	"Scattergun": [Color(0.36, 0.25, 0.17), Color(0.66, 0.52, 0.24), Color(0.6, 0.36, 0.22), Color(0.68, 0.7, 0.72), Color(0.18, 0.28, 0.6), Color(0.09, 0.08, 0.08)],
	"Launcher": [Color(0.24, 0.24, 0.22), Color(0.56, 0.5, 0.28), Color(0.52, 0.36, 0.18), Color(0.62, 0.64, 0.66), Color(0.2, 0.44, 0.44), Color(0.1, 0.1, 0.09)],
	"Lobber": [Color(0.24, 0.23, 0.22), Color(0.66, 0.52, 0.24), Color(0.6, 0.36, 0.22), Color(0.66, 0.68, 0.7), Color(0.22, 0.48, 0.4), Color(0.08, 0.09, 0.09)],
	"Burner": [Color(0.18, 0.17, 0.17), Color(0.6, 0.36, 0.22), Color(0.66, 0.52, 0.24), Color(0.62, 0.64, 0.66), Color(0.18, 0.28, 0.6), Color(0.08, 0.08, 0.09)],
	"Gauntlets": [Color(0.22, 0.22, 0.25), Color(0.52, 0.34, 0.17), Color(0.66, 0.68, 0.72), Color(0.8, 0.62, 0.22), Color(0.5, 0.7, 0.82), Color(0.1, 0.09, 0.12)],
	"Talons": [Color(0.2, 0.2, 0.22), Color(0.62, 0.54, 0.38), Color(0.24, 0.5, 0.38), Color(0.66, 0.68, 0.72), Color(0.4, 0.26, 0.58), Color(0.08, 0.07, 0.09)],
	"Staff": [Color(0.2, 0.2, 0.24), Color(0.52, 0.36, 0.2), Color(0.7, 0.72, 0.78), Color(0.78, 0.62, 0.3), Color(0.3, 0.24, 0.6), Color(0.09, 0.08, 0.13)],
	"Wand": [Color(0.22, 0.22, 0.26), Color(0.54, 0.38, 0.24), Color(0.72, 0.74, 0.8), Color(0.8, 0.64, 0.32), Color(0.26, 0.28, 0.62), Color(0.1, 0.08, 0.14)],
	"Breakers": [Color(0.24, 0.24, 0.25), Color(0.6, 0.36, 0.22), Color(0.66, 0.52, 0.24), Color(0.76, 0.78, 0.8), Color(0.18, 0.28, 0.6), Color(0.09, 0.09, 0.1)],
}


## The trim colour of a family's grade (FAMILY_GRADE_TRIM, else GRADE_TRIM; Omega is aether for all).
static func grade_trim(family: String, grade: int) -> Color:
	grade = clampi(grade, 0, GRADE_TRIM.size() - 1)
	if grade == Enums.Grade.OMEGA or not FAMILY_GRADE_TRIM.has(family):
		return GRADE_TRIM[grade]
	return FAMILY_GRADE_TRIM[family][grade]


## How finished a grade's steel is, 0 (Alpha: plain, a little rough) → 1 (Omega: polished, bright edges).
static func grade_polish(grade: int) -> float:
	return clampf(float(grade) / float(Enums.Grade.OMEGA), 0.0, 1.0)


## A held weapon at the hand_r marker: a stand-in shape for each family (docs/art/README.md
## §7, Weapon models), or by weapon type for anything else. Origin at the grip, -Z along the
## blade or barrel. Swords are flat across (their edges lead a sweep); axe blades stand below
## the haft (their edge leads a chop).
## `art`: a boss Mythic's own model in place of the family's (MythicLooks.art).
static func weapon_shape(w: WeaponDef, art: String = "") -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon"
	var c := w.color if w else Color(0.8, 0.8, 0.8)
	var family := w.family if w else ""
	if TWO_HAND_GRIP.has(family):
		root.set_meta("off_grip", TWO_HAND_GRIP[family])
	if FAMILY_METAL.has(family):
		c = FAMILY_METAL[family]
	elif FAMILY_TINT.has(family):
		c *= FAMILY_TINT[family]
	var steel := _weapon_mat(c, 0.6, 0.35, 0.4)
	var edge := _weapon_mat(c.lerp(Color.WHITE, 0.45), 0.7, 0.2, 0.55)   # bright cutting edges
	var grade := int(w.grade) if w else 0
	var trim := _weapon_mat(grade_trim(family, grade), 0.5 if grade == 0 else 0.75, 0.45 if grade == 0 else 0.3,
		0.8 if grade == Enums.Grade.OMEGA else 0.0)                         # guards, barrels, sockets: the grade
	var grip := _weapon_mat(Color(0.25, 0.18, 0.12), 0.0, 0.8, 0.0)
	var add := func(kind: String, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO):
		var mi := MeshInstance3D.new()
		mi.mesh = unit_mesh(kind)
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot
		mi.scale = Vector3(size.x, size.y * (0.5 if kind == "pill" else 1.0), size.z)
		root.add_child(mi)
	if use_art:
		var art_mesh := _weapon_mesh_at(family if art == "" else art, grade)
		if art_mesh != null:
			_weapon_from_art(root, art_mesh, w, c, steel, edge, trim, grip, art)
			if grade == Enums.Grade.OMEGA:
				root.add_child(omega_aura(art_mesh.get_aabb()))
			return root
	var along := Vector3(-90, 0, 0)       # a cylinder or cone lying along the weapon, tip forward
	var below := Vector3(0, 90, 0)        # a wedge whose point is at the haft and edge below
	var above := Vector3(0, 90, 180)      # ... edge above
	match family:
		"Longblade":
			# A straight arming sword: crossguard, a long even blade, pommel.
			add.call("cyl", Vector3(0.05, 0.22, 0.05), Vector3(0, 0, 0.01), grip, along)
			add.call("ball", Vector3(0.08, 0.08, 0.08), Vector3(0, 0, 0.14), trim)
			add.call("box", Vector3(0.26, 0.045, 0.06), Vector3(0, 0, -0.12), trim)
			add.call("box", Vector3(0.075, 0.025, 0.8), Vector3(0, 0, -0.55), steel)
			add.call("box", Vector3(0.012, 0.03, 0.78), Vector3(0, 0, -0.55), edge)    # the fuller
			add.call("cone", Vector3(0.075, 0.14, 0.025), Vector3(0, 0, -1.02), steel, along)
		"Twinblades":
			# Short, slightly curved blades with a small guard.
			add.call("cyl", Vector3(0.045, 0.15, 0.045), Vector3(0, 0, 0.0), grip, along)
			add.call("box", Vector3(0.14, 0.035, 0.05), Vector3(0, 0, -0.085), trim)
			add.call("box", Vector3(0.065, 0.022, 0.3), Vector3(0, 0, -0.25), steel)
			add.call("box", Vector3(0.06, 0.022, 0.22), Vector3(0, 0.025, -0.5), steel, Vector3(12, 0, 0))
			add.call("cone", Vector3(0.06, 0.12, 0.022), Vector3(0, 0.05, -0.66), steel, Vector3(-78, 0, 0))
		"Greatblade":
			# A two-hander: long grip, a heavy guard, a broad blade as long as the wielder's arm span.
			add.call("cyl", Vector3(0.055, 0.38, 0.055), Vector3(0, 0, 0.06), grip, along)
			add.call("ball", Vector3(0.11, 0.11, 0.11), Vector3(0, 0, 0.27), trim)
			add.call("box", Vector3(0.44, 0.07, 0.09), Vector3(0, 0, -0.16), trim)
			add.call("box", Vector3(0.17, 0.035, 1.25), Vector3(0, 0, -0.83), steel)
			add.call("box", Vector3(0.03, 0.04, 1.15), Vector3(0, 0, -0.8), edge)
			add.call("cone", Vector3(0.17, 0.22, 0.035), Vector3(0, 0, -1.56), steel, along)
		"Double-Head Axe":
			# A mid-length haft with a broad blade on both sides of a socket, and a spike on top.
			add.call("cyl", Vector3(0.055, 1.0, 0.055), Vector3(0, 0, -0.35), grip, along)
			add.call("box", Vector3(0.09, 0.14, 0.13), Vector3(0, 0, -0.74), trim)
			add.call("wedge", Vector3(0.34, 0.26, 0.035), Vector3(0, -0.13, -0.74), steel, below)
			add.call("wedge", Vector3(0.34, 0.26, 0.035), Vector3(0, 0.13, -0.74), steel, above)
			add.call("ball", Vector3(0.04, 0.08, 0.38), Vector3(0, -0.27, -0.74), edge)
			add.call("ball", Vector3(0.04, 0.08, 0.38), Vector3(0, 0.27, -0.74), edge)
			add.call("cone", Vector3(0.06, 0.14, 0.06), Vector3(0, 0, -0.92), trim, along)
		"Honed Axe":
			# One heavy bearded blade on a short, thick haft, a hammer poll behind it.
			add.call("cyl", Vector3(0.07, 0.78, 0.07), Vector3(0, 0, -0.26), grip, along)
			add.call("box", Vector3(0.1, 0.16, 0.15), Vector3(0, 0.03, -0.63), trim)
			add.call("box", Vector3(0.11, 0.12, 0.1), Vector3(0, 0.13, -0.63), trim)
			add.call("wedge", Vector3(0.46, 0.36, 0.045), Vector3(0, -0.2, -0.63), steel, below)
			add.call("ball", Vector3(0.05, 0.1, 0.5), Vector3(0, -0.38, -0.63), edge)
		"Thin Axe":
			# A long, slender haft with a small narrow blade near the end and a back spike.
			add.call("cyl", Vector3(0.04, 1.35, 0.04), Vector3(0, 0, -0.52), grip, along)
			add.call("box", Vector3(0.06, 0.08, 0.08), Vector3(0, 0, -1.1), trim)
			add.call("wedge", Vector3(0.2, 0.2, 0.025), Vector3(0, -0.1, -1.1), steel, below)
			add.call("ball", Vector3(0.03, 0.05, 0.22), Vector3(0, -0.2, -1.1), edge)
			add.call("cone", Vector3(0.04, 0.12, 0.03), Vector3(0, 0.1, -1.1), trim)
			add.call("cone", Vector3(0.045, 0.1, 0.045), Vector3(0, 0, -1.22), trim, along)
		"Handcannon":
			# Short, fat and one-handed: a pistol grip under a stubby wide barrel.
			add.call("box", Vector3(0.07, 0.17, 0.08), Vector3(0, -0.07, 0.02), grip, Vector3(-15, 0, 0))
			add.call("box", Vector3(0.12, 0.13, 0.24), Vector3(0, 0.05, -0.08), steel)
			add.call("cyl", Vector3(0.13, 0.28, 0.13), Vector3(0, 0.06, -0.33), steel, along)
			add.call("cyl", Vector3(0.16, 0.05, 0.16), Vector3(0, 0.06, -0.48), trim, along)
		"Rifle":
			# Long and slim: stock to the shoulder, a scope, a long thin barrel.
			add.call("box", Vector3(0.05, 0.14, 0.06), Vector3(0, -0.06, 0.02), grip, Vector3(-15, 0, 0))
			add.call("box", Vector3(0.07, 0.13, 0.34), Vector3(0, -0.01, 0.24), grip)
			add.call("box", Vector3(0.07, 0.09, 0.36), Vector3(0, 0.04, -0.1), steel)
			add.call("cyl", Vector3(0.035, 0.7, 0.035), Vector3(0, 0.05, -0.62), trim, along)
			add.call("cyl", Vector3(0.05, 0.24, 0.05), Vector3(0, 0.13, -0.12), trim, along)
			add.call("cyl", Vector3(0.065, 0.03, 0.065), Vector3(0, 0.13, -0.25), steel, along)
		"Scattergun":
			# Short and wide: two barrels side by side, a pump under them, a stubby stock.
			add.call("box", Vector3(0.06, 0.15, 0.07), Vector3(0, -0.07, 0.02), grip, Vector3(-15, 0, 0))
			add.call("box", Vector3(0.08, 0.11, 0.2), Vector3(0, -0.01, 0.17), grip)
			add.call("box", Vector3(0.12, 0.11, 0.28), Vector3(0, 0.04, -0.06), steel)
			for x in [-0.032, 0.032]:
				add.call("cyl", Vector3(0.06, 0.48, 0.06), Vector3(x, 0.07, -0.42), trim, along)
			add.call("box", Vector3(0.1, 0.07, 0.16), Vector3(0, 0.0, -0.36), grip)
		"Spear":
			# A long ash haft held two-handed, a leaf-shaped head with a socket and a crossbar.
			add.call("cyl", Vector3(0.045, 1.85, 0.045), Vector3(0, 0, -0.45), grip, along)
			add.call("cyl", Vector3(0.06, 0.08, 0.06), Vector3(0, 0, 0.5), trim, along)
			add.call("cyl", Vector3(0.06, 0.14, 0.06), Vector3(0, 0, -1.42), trim, along)
			add.call("box", Vector3(0.2, 0.03, 0.03), Vector3(0, 0, -1.4), trim)
			add.call("box", Vector3(0.14, 0.03, 0.26), Vector3(0, 0, -1.62), steel)
			add.call("box", Vector3(0.02, 0.04, 0.3), Vector3(0, 0, -1.62), edge)
			add.call("cone", Vector3(0.14, 0.2, 0.03), Vector3(0, 0, -1.85), steel, along)
		"Rapier":
			# A long needle of a blade, a swept cup guard with a knuckle bow, a heavy pommel.
			add.call("cyl", Vector3(0.04, 0.16, 0.04), Vector3(0, 0, 0.02), grip, along)
			add.call("ball", Vector3(0.07, 0.07, 0.07), Vector3(0, 0, 0.12), trim)
			add.call("ball", Vector3(0.16, 0.16, 0.08), Vector3(0, 0, -0.08), trim)
			add.call("cyl", Vector3(0.018, 0.22, 0.018), Vector3(0, -0.07, 0.0), trim, Vector3(-90, 0, 0))
			add.call("box", Vector3(0.2, 0.02, 0.02), Vector3(0, 0, -0.11), trim)
			add.call("box", Vector3(0.024, 0.016, 0.9), Vector3(0, 0, -0.56), steel)
			add.call("cone", Vector3(0.024, 0.1, 0.016), Vector3(0, 0, -1.06), edge, along)
		"Lance":
			# A tall tapering lance: a wide round vamplate over the hand, the shaft narrowing to a point.
			add.call("cyl", Vector3(0.06, 0.5, 0.06), Vector3(0, 0, 0.2), grip, along)
			add.call("cone", Vector3(0.36, 0.28, 0.36), Vector3(0, 0, -0.12), trim, along)
			add.call("cone", Vector3(0.15, 2.0, 0.15), Vector3(0, 0, -1.2), steel, along)
			add.call("cyl", Vector3(0.12, 0.05, 0.12), Vector3(0, 0, -0.3), edge, along)
			add.call("cyl", Vector3(0.08, 0.04, 0.08), Vector3(0, 0, -1.05), edge, along)
		"Warhammer":
			# A long haft and a great square head standing across it: a flat face below to land on,
			# a spike above, banded with iron.
			add.call("cyl", Vector3(0.06, 1.2, 0.06), Vector3(0, 0, -0.4), grip, along)
			add.call("cyl", Vector3(0.075, 0.12, 0.075), Vector3(0, 0, 0.22), trim, along)
			add.call("box", Vector3(0.24, 0.46, 0.24), Vector3(0, -0.06, -1.04), steel)
			add.call("box", Vector3(0.27, 0.06, 0.27), Vector3(0, -0.29, -1.04), edge)
			add.call("box", Vector3(0.26, 0.05, 0.26), Vector3(0, 0.04, -1.04), trim)
			add.call("cone", Vector3(0.12, 0.24, 0.12), Vector3(0, 0.29, -1.04), trim)
		"Mace":
			# A one-handed haft and a round head ringed with six flanges.
			add.call("cyl", Vector3(0.05, 0.66, 0.05), Vector3(0, 0, -0.2), grip, along)
			add.call("ball", Vector3(0.08, 0.08, 0.08), Vector3(0, 0, 0.15), trim)
			add.call("ball", Vector3(0.2, 0.2, 0.24), Vector3(0, 0, -0.66), steel)
			for k in 6:
				var a := k * 60.0
				var d := Vector3(cos(deg_to_rad(a)), sin(deg_to_rad(a)), 0) * 0.12
				add.call("box", Vector3(0.035, 0.12, 0.26), Vector3(d.x, d.y, -0.66), steel, Vector3(0, 0, a - 90.0))
			add.call("cone", Vector3(0.08, 0.12, 0.08), Vector3(0, 0, -0.84), trim, along)
		"Flail":
			# A short handle, a chain of links, and a spiked ball swinging at its end.
			add.call("cyl", Vector3(0.05, 0.4, 0.05), Vector3(0, 0, -0.05), grip, along)
			add.call("cyl", Vector3(0.07, 0.06, 0.07), Vector3(0, 0, -0.27), trim, along)
			for k in 4:
				add.call("cyl", Vector3(0.045, 0.1, 0.045), Vector3(0, -0.03 * k, -0.35 - 0.11 * k), trim,
					Vector3(-90 + 12 * k, 0, 0))
			add.call("ball", Vector3(0.24, 0.24, 0.24), Vector3(0, -0.16, -0.9), steel)
			for d in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD]:
				var rot := Vector3.ZERO
				if d == Vector3.DOWN: rot = Vector3(180, 0, 0)
				elif d == Vector3.LEFT: rot = Vector3(0, 0, 90)
				elif d == Vector3.RIGHT: rot = Vector3(0, 0, -90)
				elif d == Vector3.FORWARD: rot = along
				add.call("cone", Vector3(0.07, 0.12, 0.07), Vector3(0, -0.16, -0.9) + d * 0.15, edge, rot)
		"Launcher":
			# A fat tube over the shoulder, grip and trigger under it, a flared rear and a shell's
			# nose showing at the muzzle.
			add.call("box", Vector3(0.06, 0.16, 0.07), Vector3(0, -0.08, 0.02), grip, Vector3(-15, 0, 0))
			add.call("cyl", Vector3(0.22, 1.0, 0.22), Vector3(0, 0.1, -0.2), steel, along)
			add.call("cone", Vector3(0.3, 0.14, 0.3), Vector3(0, 0.1, 0.36), trim, along)
			add.call("cyl", Vector3(0.25, 0.06, 0.25), Vector3(0, 0.1, -0.68), trim, along)
			add.call("cone", Vector3(0.15, 0.14, 0.15), Vector3(0, 0.1, -0.74), edge, along)
			add.call("box", Vector3(0.05, 0.08, 0.16), Vector3(0, 0.25, -0.1), trim)
		"Lobber":
			# Stubby and broad: a revolving drum of shells behind a short, wide barrel.
			add.call("box", Vector3(0.07, 0.16, 0.08), Vector3(0, -0.08, 0.02), grip, Vector3(-15, 0, 0))
			add.call("box", Vector3(0.08, 0.12, 0.26), Vector3(0, 0.0, 0.2), grip)
			add.call("cyl", Vector3(0.3, 0.2, 0.3), Vector3(0, 0.08, -0.1), trim, along)
			for k in 6:
				var a := deg_to_rad(k * 60.0)
				add.call("cyl", Vector3(0.07, 0.21, 0.07), Vector3(cos(a) * 0.1, 0.08 + sin(a) * 0.1, -0.1), steel, along)
			add.call("cyl", Vector3(0.17, 0.36, 0.17), Vector3(0, 0.08, -0.38), steel, along)
			add.call("cyl", Vector3(0.21, 0.05, 0.21), Vector3(0, 0.08, -0.56), trim, along)
		"Burner":
			# A fuel tank slung under the arm, a hose, and a long nozzle that flares at the mouth.
			add.call("box", Vector3(0.06, 0.15, 0.07), Vector3(0, -0.07, 0.02), grip, Vector3(-15, 0, 0))
			add.call("pill", Vector3(0.16, 0.42, 0.16), Vector3(0, -0.1, 0.12), steel, Vector3(90, 0, 0))
			add.call("box", Vector3(0.09, 0.1, 0.3), Vector3(0, 0.05, -0.12), trim)
			add.call("cyl", Vector3(0.06, 0.55, 0.06), Vector3(0, 0.06, -0.5), trim, along)
			add.call("cone", Vector3(0.14, 0.12, 0.14), Vector3(0, 0.06, -0.8), edge, Vector3(90, 0, 0))
		"Gauntlets":
			# An armoured fist on each hand: a cuff up the forearm, plated fingers, knuckle plates.
			# (Along the arm is -Y here: the fist leads a punch.)
			add.call("cyl", Vector3(0.25, 0.32, 0.25), Vector3(0, 0.2, 0), trim)
			add.call("box", Vector3(0.25, 0.22, 0.26), Vector3(0, -0.06, 0), steel)
			add.call("box", Vector3(0.27, 0.08, 0.2), Vector3(0, -0.21, 0.0), edge)
			add.call("box", Vector3(0.08, 0.13, 0.1), Vector3(0.15, -0.06, -0.08), steel)
		"Talons":
			# A light bracer and three long hooked claws reaching well past the knuckles.
			add.call("cyl", Vector3(0.2, 0.28, 0.2), Vector3(0, 0.18, 0), trim)
			add.call("box", Vector3(0.2, 0.16, 0.22), Vector3(0, -0.03, 0), grip)
			for x in [-0.07, 0.0, 0.07]:
				add.call("box", Vector3(0.05, 0.24, 0.05), Vector3(x, -0.22, -0.02), steel)
				add.call("cone", Vector3(0.065, 0.32, 0.05), Vector3(x, -0.48, -0.07), edge, Vector3(160, 0, 0))
		"Breakers":
			# Huge bunker fists: a heavy cuff with a piston along the forearm, a block of a fist and
			# a thick striking plate.
			add.call("cyl", Vector3(0.32, 0.4, 0.32), Vector3(0, 0.28, 0), trim)
			add.call("cyl", Vector3(0.09, 0.46, 0.09), Vector3(0, 0.34, 0.18), steel)
			add.call("box", Vector3(0.38, 0.32, 0.38), Vector3(0, -0.1, 0), steel)
			add.call("box", Vector3(0.42, 0.12, 0.32), Vector3(0, -0.3, 0), edge)
			add.call("box", Vector3(0.1, 0.22, 0.16), Vector3(0.22, -0.08, -0.06), trim)
		_:
			var t: Enums.WeaponType = w.type if w else Enums.WeaponType.SLASH
			match t:
				Enums.WeaponType.BLUNT, Enums.WeaponType.CRUSH:
					add.call("cyl", Vector3(0.06, 0.8, 0.06), Vector3(0, 0, -0.3), grip, along)
					add.call("box", Vector3(0.3, 0.26, 0.26), Vector3(0, 0, -0.72), steel)
				Enums.WeaponType.SHOT, Enums.WeaponType.BLAST:
					add.call("box", Vector3(0.12, 0.16, 0.5), Vector3(0, 0.02, -0.18), steel)
					add.call("cyl", Vector3(0.08, 0.3, 0.08), Vector3(0, 0.06, -0.5), grip, along)
				_:
					add.call("cyl", Vector3(0.05, 0.2, 0.05), Vector3(0, 0, 0), grip, along)
					add.call("box", Vector3(0.22, 0.04, 0.06), Vector3(0, 0, -0.1), grip)
					add.call("box", Vector3(0.07, 0.03, 0.85), Vector3(0, 0, -0.55), steel)
	return root


const WEAPON_ART_DIR := "res://art/weapons/"
static var _weapon_meshes := {}


## The glb's mesh of a family (tools/blender/build_weapons.py), or null for the primitive stand-in.
static func _weapon_mesh(family: String) -> ArrayMesh:
	if family == "":
		return null
	var id := family.to_lower().replace("-", "_").replace(" ", "_")
	if _weapon_meshes.has(id):
		return _weapon_meshes[id]
	var found: ArrayMesh = null
	var path := WEAPON_ART_DIR + id + ".glb"
	if ResourceLoader.exists(path):
		var scene := (load(path) as PackedScene).instantiate()
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh:
				found = mi.mesh
				break
		scene.free()
	_weapon_meshes[id] = found
	return found


## Omega's aura (step 138): an aether haze clinging to the weapon and motes rising off it. The
## motes live in world space, so a swing leaves a faint trail of them. Aether blue: glow is aether.
static func omega_aura(box: AABB) -> Node3D:
	var aura := Node3D.new()
	aura.name = "OmegaAura"
	var col: Color = GRADE_TRIM[Enums.Grade.OMEGA]
	var ext := (box.size * 0.5).max(Vector3.ONE * 0.04)
	# The glow falls off with distance: a bright core tight on the weapon, a faint haze around it.
	for layer in [["Core", 18, 1.0, 0.2, 0.45, 0.62], ["Haze", 12, 1.6, 0.46, 0.95, 0.16]]:
		var haze := GroundFx._particles(layer[1], layer[2], layer[3], true)
		haze.name = layer[0]
		var hm: ParticleProcessMaterial = haze.process_material
		hm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		hm.emission_box_extents = ext * float(layer[4])
		hm.gravity = Vector3.ZERO
		hm.scale_min = 0.7
		hm.scale_max = 1.3
		hm.color_ramp = GroundFx._ramp([Color(col, 0.0), Color(col, layer[5]), Color(col, 0.0)])
		haze.position = box.get_center()
		haze.visibility_aabb = AABB(-ext * 2.0, ext * 4.0)
		aura.add_child(haze)
	var motes := GroundFx._particles(48, 1.2, 0.05, true)
	motes.name = "Motes"
	motes.local_coords = false
	var mm: ParticleProcessMaterial = motes.process_material
	mm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mm.emission_box_extents = ext * 0.7   # born on the weapon
	mm.direction = Vector3.UP
	mm.spread = 35.0
	mm.initial_velocity_min = 0.15
	mm.initial_velocity_max = 0.45
	mm.gravity = Vector3(0, 0.5, 0)
	mm.scale_min = 0.35   # specks to beads: motes of every size
	mm.scale_max = 2.2
	mm.color_ramp = GroundFx._ramp([Color(col.lightened(0.08), 0.6), Color(col.lightened(0.08), 1.0),
		Color(col, 0.45), Color(col, 0.15), Color(col, 0.0)])   # bright off the weapon, dimmer as they drift
	motes.position = box.get_center()
	motes.visibility_aabb = AABB(-ext * 3.0, ext * 6.0 + Vector3(0, 1.0, 0))
	aura.add_child(motes)
	# A few big, slow glowing motes drifting up among the small ones.
	var orbs := GroundFx._particles(7, 2.0, 0.13, true)
	orbs.name = "Orbs"
	orbs.local_coords = false
	var om: ParticleProcessMaterial = orbs.process_material
	om.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	om.emission_box_extents = ext * 0.7
	om.direction = Vector3.UP
	om.spread = 25.0
	om.initial_velocity_min = 0.08
	om.initial_velocity_max = 0.22
	om.gravity = Vector3(0, 0.15, 0)
	om.scale_min = 0.7
	om.scale_max = 1.3
	om.color_ramp = GroundFx._ramp([Color(col, 0.3), Color(col.lightened(0.2), 0.75), Color(col, 0.3),
		Color(col, 0.08), Color(col, 0.0)])
	orbs.position = box.get_center()
	orbs.visibility_aabb = AABB(-ext * 3.0, ext * 6.0 + Vector3(0, 1.0, 0))
	aura.add_child(orbs)
	return aura


## A family's mesh as one grade shows it: tier parts (slots named "<slot>_g<n>", shown from grade n
## up; build_weapons.py `w.tier(n)`) above the grade are left out, and so are the family's other silhouettes
## (slots "<slot>_g<a>to<b>", shown from grade a to b; `w.shape(n)`, step 625). Cached per family and grade.
static func _weapon_mesh_at(family: String, grade: int) -> ArrayMesh:
	var full := _weapon_mesh(family)
	if full == null:
		return null
	var key := "%s@%d" % [family, grade]
	if _weapon_meshes.has(key):
		return _weapon_meshes[key]
	var keep: Array[int] = []
	for i in full.get_surface_count():
		var shown := _slot_grades(_surface_slot(full, i))
		if shown.x <= grade and grade <= shown.y:
			keep.append(i)
	var out := full
	if keep.size() < full.get_surface_count():
		out = ArrayMesh.new()
		for i in keep:
			out.add_surface_from_arrays(full.surface_get_primitive_type(i), full.surface_get_arrays(i))
			var at := out.get_surface_count() - 1
			out.surface_set_material(at, full.surface_get_material(i))
			out.surface_set_name(at, _surface_slot(full, i))
	_weapon_meshes[key] = out
	return out


## Step 419 (docs/PLAN-top-tier.md row T7; art README section 7): each power's colour in an Ascended weapon's veins. No
## red (danger), and none is Omega's aether blue.
const VEIN_COLORS := {
	&"stormcaller": Color(1.0, 0.92, 0.3), &"bloodletter": Color(0.95, 0.35, 0.85), &"unbroken": Color(1.0, 0.72, 0.3),
	&"quaking": Color(0.62, 0.4, 1.0), &"hungering": Color(0.4, 0.95, 0.35), &"swift": Color(0.45, 1.0, 0.75),
	&"echoing": Color(0.88, 0.88, 1.0), &"piercing": Color(0.4, 0.42, 1.0), &"searing": Color(1.0, 0.55, 0.15),
	&"overfull": Color(0.85, 0.65, 1.0), &"awakened": Color(1.0, 0.96, 0.75),
}
const LAYER_SHADER := preload("res://scripts/visuals/shaders/weapon_layers.gdshader")


## The weapon of a gear item, wearing its layers: Ascended veins, the Aetherforged rim and gleam, Deep gear's lamplight (null = bare hands).
static func item_shape(g: GearItem) -> Node3D:
	if g and g.armor:
		return ArmorShapes.item_shape(g)
	var root := weapon_shape(g.weapon if g else null, MythicLooks.art(g))
	if g:
		dress_layers(root, g)
	return root


## A second pass on the steel (slots metal and edge): two more draws, only on a weapon that has a layer.
static func dress_layers(root: Node3D, g: GearItem) -> void:
	if not g.is_ascended() and not g.aetherforged and not DeepGear.is_deep(g) and not g.prime:
		return
	var mi := root.get_node_or_null("Mesh") as MeshInstance3D
	if mi == null:
		return
	var box := mi.mesh.get_aabb()
	var worn := -box.position.y > -box.position.z   # fist weapons reach along -y
	var m := ShaderMaterial.new()
	m.shader = LAYER_SHADER
	m.set_shader_parameter("veins", 1.0 if g.is_ascended() else 0.0)
	m.set_shader_parameter("vein_color", VEIN_COLORS.get(g.implicit, Color.WHITE))
	m.set_shader_parameter("forged", 1.0 if g.aetherforged else 0.0)
	m.set_shader_parameter("lantern", 1.0 if DeepGear.is_deep(g) else 0.0)   # step 676
	m.set_shader_parameter("axis", Vector3(0, -1, 0) if worn else Vector3(0, 0, -1))
	m.set_shader_parameter("reach", maxf(-box.position.y if worn else -box.position.z, 0.2))
	if g.prime:   # step 730
		var span := _steel_span(mi.mesh as ArrayMesh, worn)
		m.set_shader_parameter("prime", 1.0 if g.prime_level < Tuning.PRIME_MAX_LEVEL else 2.0)
		m.set_shader_parameter("bands", 1.0 + PrimeUpgrade.effects_unlocked(g.prime_level))
		m.set_shader_parameter("steel_from", span.x)
		m.set_shader_parameter("steel_to", span.y)
	for slot in ["metal", "edge"]:
		var mat := weapon_slot_material(root, slot)
		if mat:
			mat.next_pass = m


## The layer pass a weapon made by `item_shape` wears, or null.
static func layer_material(root: Node3D) -> ShaderMaterial:
	for slot in ["metal", "edge"]:
		var mat := weapon_slot_material(root, slot)
		if mat and mat.next_pass is ShaderMaterial:
			return mat.next_pass
	return null


static var _spans := {}

## Where a weapon's steel starts and ends, in metres from the grip: a hammer's is all at its head.
static func _steel_span(mesh: ArrayMesh, worn: bool) -> Vector2:
	if mesh == null:
		return Vector2(0.2, 1.2)
	if not _spans.has(mesh):
		var box := AABB()
		for i in mesh.get_surface_count():
			if _slot_base(_surface_slot(mesh, i)) in ["metal", "edge"]:
				var one := ArrayMesh.new()
				one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(i))
				box = one.get_aabb() if box.size == Vector3.ZERO else box.merge(one.get_aabb())
		_spans[mesh] = Vector2(-box.end.y, -box.position.y) if worn else Vector2(-box.end.z, -box.position.z)
	return _spans[mesh]


## Frees a model at once, also one made this same frame. The renderer looks a new model over on its next update,
## and freeing a node drops its materials before its instance, so without the update here the free itself logs
## 'Parameter "material" is null' for every part.
static func discard(n: Node) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.root.find_world_3d() != null:
		RenderingServer.instances_cull_aabb(AABB(), tree.root.find_world_3d().scenario)   # any cull runs the update
	n.free()


## A surface's slot name: its material's name, else the surface's.
static func _surface_slot(mesh: ArrayMesh, i: int) -> String:
	var orig := mesh.surface_get_material(i)
	if orig != null and orig.resource_name != "":
		return orig.resource_name
	return mesh.surface_get_name(i)


## "dark_g3" and "dark_g3to4" → "dark"; a slot without a grade tag is itself.
static func _slot_base(slot: String) -> String:
	return slot.substr(0, slot.rfind("_g")) if _slot_grades(slot) != ANY_GRADE else slot


const ANY_GRADE := Vector2i(0, Enums.Grade.OMEGA)

## The first and last grade a slot shows at: "dark_g3" → Delta up, "metal_g3to4" → Delta and Epsilon only,
## an untagged slot → every grade.
static func _slot_grades(slot: String) -> Vector2i:
	var at := slot.rfind("_g")
	if at <= 0:
		return ANY_GRADE
	var tag := slot.substr(at + 2).split("to")
	if not tag[0].is_valid_int() or tag.size() > 2 or (tag.size() == 2 and not tag[1].is_valid_int()):
		return ANY_GRADE
	return Vector2i(int(tag[0]), int(tag[1]) if tag.size() == 2 else ANY_GRADE.y)


## Dresses the glb's surfaces by slot name: metal, edge, dark, grip as the primitives had them;
## cloth takes the weapon's own colour (dulled), glow is aether in it, bone is horn.
static func _weapon_from_art(root: Node3D, mesh: ArrayMesh, w: WeaponDef, c: Color, p_metal: Material,
		_edge: Material, p_dark: Material, grip: Material, art: String = "") -> void:
	var wc := w.color if w else Color(0.8, 0.8, 0.8)
	var p := grade_polish(int(w.grade) if w else 0)   # higher grades: smoother steel, brighter edges
	var mats := {
		"metal": _weapon_mat(c, lerpf(0.5, 0.66, p), lerpf(0.42, 0.24, p), 0.0),        # steel lit by the sun, not glowing
		"edge": _weapon_mat(c.lerp(Color.WHITE, lerpf(0.38, 0.6, p)), 0.65, lerpf(0.3, 0.16, p), lerpf(0.08, 0.2, p)),
		"dark": p_dark, "grip": grip,
		"cloth": _weapon_mat(FAMILY_CLOTH.get(w.family if w else "", Color.from_hsv(wc.h, wc.s * 0.8, wc.v * 0.7)), 0.0, 0.9, 0.0),
		"glow": _weapon_mat(wc.lightened(0.1), 0.0, 0.3, 1.1),
		"bone": _weapon_mat(Color(0.86, 0.8, 0.66), 0.0, 0.7, 0.0),
	}
	if art != "":
		MythicLooks.recolour(mats, art)
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mats.get(_slot_base(_surface_slot(mesh, i)), p_metal))
	ShadowShape.give(mi)
	root.add_child(mi)


## The material a held weapon wears on a slot (metal, edge, dark, grip, cloth, glow, bone), or null.
static func weapon_slot_material(weapon: Node3D, slot: String) -> Material:
	for mi in weapon.get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh is ArrayMesh:
			var m := (mi as MeshInstance3D).mesh as ArrayMesh
			for i in m.get_surface_count():
				if _slot_base(_surface_slot(m, i)) == slot:
					return (mi as MeshInstance3D).get_surface_override_material(i)
	return null


static func _weapon_mat(c: Color, metallic: float, rough: float, p_glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	if p_glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = p_glow
	return m
