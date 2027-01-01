class_name ArmorShapes
extends RefCounted
## Armor's models (docs/art/armor.md): art/armor/<family>.glb, built by tools/blender/build_armor_*.py. One glb
## holds a family's named PARTS, each with the weapons' material slots and grade tags (`<slot>_g<n>`,
## `<slot>_g<a>to<b>`). Worn, each part hangs from its joint (`dress`); on a card or a Bag row the same parts
## stand on the reference torso (`item_shape`). Presentation only: no stat or save reads anything here.

const ART_DIR := "res://art/armor/"

## Part name -> the joint it hangs from ("hips" or "arms": one per arm, the left one mirrored).
const PARTS := {&"chest": "hips", &"shoulder": "arms", &"belt": "hips", &"back": "hips"}
const NODE_PREFIX := "Armor_"   ## every node `dress` adds is named with this

## The reference torso the parts are modelled round (tools/blender/armor_kit.py): the shoulder joint
## and the hips' height under the chest origin.
const REF_SHOULDER := 0.21
const REF_HIPS_Y := -0.26

static var _meshes := {}   ## "family" -> {part: ArrayMesh}; "family/part@grade" -> ArrayMesh


static func file_id(family: String) -> String:
	return family.to_lower().replace("-", "_").replace(" ", "_")


static func has_model(a: ArmorDef) -> bool:
	return a != null and ResourceLoader.exists(ART_DIR + file_id(a.family) + ".glb")


## A family's parts as built, by name (every grade's geometry).
static func _family(family: String) -> Dictionary:
	var id := file_id(family)
	if _meshes.has(id):
		return _meshes[id]
	var out := {}
	var path := ART_DIR + id + ".glb"
	if ResourceLoader.exists(path):
		var scene := (load(path) as PackedScene).instantiate()
		for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh is ArrayMesh and PARTS.has(StringName(mi.name)):
				out[StringName(mi.name)] = mi.mesh
		scene.free()
	_meshes[id] = out
	return out


## One part as a grade shows it (null where that grade has none of it).
static func part_mesh(family: String, part: StringName, grade: int) -> ArrayMesh:
	var full: ArrayMesh = _family(family).get(part)
	if full == null:
		return null
	var key := "%s/%s@%d" % [file_id(family), part, grade]
	if _meshes.has(key):
		return _meshes[key]
	var out := ArrayMesh.new()
	for i in full.get_surface_count():
		var slot := ModelLibrary._surface_slot(full, i)
		var shown := ModelLibrary._slot_grades(slot)
		if shown.x <= grade and grade <= shown.y:
			out.add_surface_from_arrays(full.surface_get_primitive_type(i), full.surface_get_arrays(i))
			out.surface_set_name(out.get_surface_count() - 1, slot)
	if out.get_surface_count() == 0:
		out = null
	_meshes[key] = out
	return out


## One part's MeshInstance3D in the family's colours and the grade's trim, or null.
static func _piece(a: ArmorDef, part: StringName, mats: Dictionary) -> MeshInstance3D:
	var mesh := part_mesh(a.family, part, int(a.grade))
	if mesh == null:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		mi.set_surface_override_material(i, mats.get(ModelLibrary._slot_base(mesh.surface_get_name(i)), mats.metal))
	mi.set_meta(&"coat", true)   # takes the hit flash, as the painted fur does
	ShadowShape.give(mi)
	return mi


## Slot -> material. A family without a LOOKS row wears plain steel.
static func materials(a: ArmorDef) -> Dictionary:
	var look: Dictionary = LOOKS.get(a.family, LOOKS[""])
	var grade := int(a.grade)
	var p := ModelLibrary.grade_polish(grade)
	var metal: Color = look.metal
	var trim: Color = ModelLibrary.GRADE_TRIM[grade] if grade == Enums.Grade.OMEGA else look.trim[grade]
	return {
		"metal": ModelLibrary._weapon_mat(metal, look.get("metallic", 0.5), lerpf(0.5, 0.3, p), 0.0),
		"edge": ModelLibrary._weapon_mat(look.edge, look.get("metallic", 0.5), lerpf(0.4, 0.2, p), lerpf(0.0, 0.12, p)),
		"dark": ModelLibrary._weapon_mat(trim, 0.5 if grade == 0 else 0.75, 0.45 if grade == 0 else 0.3,
			0.8 if grade == Enums.Grade.OMEGA else 0.0),
		"grip": ModelLibrary._weapon_mat(look.grip, 0.0, 0.8, 0.0),
		"cloth": ModelLibrary._weapon_mat(look.cloth, 0.0, 0.9, 0.0),
		"glow": ModelLibrary._weapon_mat(look.glow, 0.0, 0.3, 1.1),
		"bone": ModelLibrary._weapon_mat(look.get("bone", Color(0.86, 0.8, 0.66)), 0.0, 0.7, 0.0),
	}


## Family -> {metal, edge, grip, cloth, glow, trim: [Alpha..Zeta]} (docs/art/armor.md). No saturated red, and
## no blue glow but aether's.
const LOOKS := {
	"": {"metal": Color(0.6, 0.64, 0.7), "edge": Color(0.85, 0.88, 0.94), "grip": Color(0.28, 0.19, 0.12),
		"cloth": Color(0.35, 0.33, 0.4), "glow": Color(0.3, 0.85, 1.0),
		"trim": [Color(0.25, 0.25, 0.28), Color(0.35, 0.36, 0.4), Color(0.75, 0.78, 0.82), Color(0.8, 0.65, 0.3),
			Color(0.25, 0.2, 0.3), Color(0.95, 0.9, 0.75)]},
}


# --- Worn ----------------------------------------------------------------------------------------

## Puts the worn core and board on a creature (null: none), taking off what was there. Safe to call often.
static func dress(model: CreatureModel, core: GearItem, board: GearItem) -> void:
	if model == null or model.hips == null:
		return
	var key := "%s|%s" % [_key(core), _key(board)]
	if model.get_meta(&"armor_key", "|") == key:
		return
	model.set_meta(&"armor_key", key)
	for n in model.find_children(NODE_PREFIX + "*", "Node3D", true, false):
		n.get_parent().remove_child(n)
		ModelLibrary.discard(n)
	for g: GearItem in [core, board]:
		if g != null and g.armor != null and has_model(g.armor):
			_wear(model, g)


static func _key(g: GearItem) -> String:
	return GearArt.look_key(g) if g != null and g.armor != null else ""


static func _wear(model: CreatureModel, g: GearItem) -> void:
	var a := g.armor
	var mats := materials(a)
	var fit: Dictionary = FIT.get(model.id, FIT[&"cindrel"])
	var shoulder_y := _local(model.arms[0], model.hips).y if not model.arms.is_empty() else 0.3
	for part: StringName in _family(a.family):
		var f: Array = fit.get(part, [Vector3.ZERO, Vector3.ONE])
		var offset: Vector3 = f[0]
		var scale: Vector3 = f[1]
		var joints: Array = model.arms if PARTS[part] == "arms" else [model.hips]
		for i in joints.size():
			var mi := _piece(a, part, mats)
			if mi == null:
				break
			var joint: Node3D = joints[i]
			var side := 1.0
			if PARTS[part] == "arms":
				side = 1.0 if joint.position.x >= 0.0 else -1.0
			mi.name = "%s%s_%s_%d" % [NODE_PREFIX, ArmorDef.Slot.keys()[a.slot], part, i]
			mi.position = Vector3(offset.x * side, offset.y, offset.z)
			if part == &"chest" or part == &"back":
				mi.position.y += shoulder_y
			mi.scale = Vector3(scale.x * side, scale.y, scale.z)
			joint.add_child(mi)
			_layers(mi, g)


## `n`'s position in `of`'s space (an ancestor).
static func _local(n: Node3D, of: Node3D) -> Vector3:
	var t := n.transform
	var p := n.get_parent() as Node3D
	while p != null and p != of:
		t = p.transform * t
		p = p.get_parent() as Node3D
	return t.origin


## form -> part -> [offset from the joint, scale]. "chest" and "back" are also lifted to shoulder height.
const FIT := {
	&"cindrel": {},
	&"pyrefang": {},
	&"magmaul": {},
	&"flarelock": {},
	&"ashveil": {},
}


# --- The item on its own -------------------------------------------------------------------------

## The piece standing alone: its parts on the reference torso, as meshes under one node.
static func item_shape(g: GearItem) -> Node3D:
	var root := Node3D.new()
	root.name = "Armor"
	var a := g.armor
	var mats := materials(a)
	for part: StringName in _family(a.family):
		var sides := [1.0, -1.0] if PARTS[part] == "arms" else [1.0]
		for side: float in sides:
			var mi := _piece(a, part, mats)
			if mi == null:
				break
			if PARTS[part] == "arms":
				mi.position = Vector3(REF_SHOULDER * side, 0.0, 0.0)
				mi.scale.x = side
			elif part == &"belt":
				mi.position.y = REF_HIPS_Y
			root.add_child(mi)
			_layers(mi, g)
	return root


## The Ascended veins, Aetherforged rim and Deep gear's lamplight, as on a weapon (ModelLibrary.dress_layers),
## running up the piece.
static func _layers(mi: MeshInstance3D, g: GearItem) -> void:
	if not g.is_ascended() and not g.aetherforged and not DeepGear.is_deep(g):
		return
	var m := ShaderMaterial.new()
	m.shader = ModelLibrary.LAYER_SHADER
	m.set_shader_parameter("veins", 1.0 if g.is_ascended() else 0.0)
	m.set_shader_parameter("vein_color", ModelLibrary.VEIN_COLORS.get(g.implicit, Color(0.95, 0.9, 0.7)))
	m.set_shader_parameter("forged", 1.0 if g.aetherforged else 0.0)
	m.set_shader_parameter("lantern", 1.0 if DeepGear.is_deep(g) else 0.0)
	m.set_shader_parameter("axis", Vector3(0, 1, 0))
	m.set_shader_parameter("reach", maxf(mi.mesh.get_aabb().end.y, 0.2))
	for i in mi.mesh.get_surface_count():
		var slot := ModelLibrary._slot_base(mi.mesh.surface_get_name(i))
		if slot == "metal" or slot == "edge":
			var mat := mi.get_surface_override_material(i).duplicate() as StandardMaterial3D
			mat.next_pass = m
			mi.set_surface_override_material(i, mat)
