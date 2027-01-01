class_name ArmorShapes
extends RefCounted
## Armor's models (docs/art/armor.md): art/armor/<family>.glb, built by tools/blender/build_armor_*.py. One glb
## holds a family's named PARTS, each with the weapons' material slots and grade tags (`<slot>_g<n>`,
## `<slot>_g<a>to<b>`). Worn, each part hangs from its joint (`dress`); on a card or a Bag row the same parts
## stand on the reference torso (`item_shape`). Presentation only: no stat or save reads anything here.

const ART_DIR := "res://art/armor/"

## Part name -> how it hangs (docs/art/armor.md "Parts"): on the torso or the arms, and whether it is a mirrored pair.
const PARTS := {
	&"chest": {"on": "torso", "pair": false},
	&"shoulder": {"on": "torso", "pair": true},
	&"cap": {"on": "arms", "pair": true},
	&"belt": {"on": "torso", "pair": false},
	&"back": {"on": "torso", "pair": false},
	# Deep gear's one mark, shown on Deep pieces only: on the left or right pauldron (modelled in the right one's
	# space), or on a board.
	&"mark_l": {"on": "torso", "pair": false, "deep": true},
	&"mark_r": {"on": "torso", "pair": false, "deep": true},
	&"mark": {"on": "torso", "pair": false, "deep": true},
}
const NO_SHADOW: Array[StringName] = [&"chest", &"cap", &"belt"]
const NODE_PREFIX := "Armor_"   ## every node `dress` adds is named with this

## The reference body the parts are modelled round (tools/blender/armor_kit.py).
const REF_SHOULDER_X := 0.28
const REF_ARM_X := 0.21
const REF_HIPS_Y := -0.29
const BOARD_TILT := deg_to_rad(-38.0)   ## a worn board's face leans up to the game camera: its foot stands off the back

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
	if part in NO_SHADOW:   # thin straps under the fur: their shadows cost draws and show nothing
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ShadowShape.give(mi)
	return mi


## Slot -> material. A family without a LOOKS row wears plain steel.
static func materials(a: ArmorDef) -> Dictionary:
	var look: Dictionary = LOOKS.get(a.family, LOOKS["Bark Plate"])
	var grade := int(a.grade)
	var omega := grade == Enums.Grade.OMEGA
	var trim: Color = ModelLibrary.GRADE_TRIM[grade] if omega else look.trim[grade]
	var metal: Color = look.metal
	# Satin, coloured: weapons stay the polished steel.
	return {
		"metal": ModelLibrary._weapon_mat(metal, 0.3, 0.55, 0.0),
		"edge": ModelLibrary._weapon_mat(look.edge, 0.35, 0.45, 0.0),
		"dark": ModelLibrary._weapon_mat(trim, 0.45 if grade == 0 else 0.65, 0.5 if grade == 0 else 0.35, 0.8 if omega else 0.0),
		"grip": ModelLibrary._weapon_mat(look.grip, 0.0, 0.75, 0.0),
		"cloth": ModelLibrary._weapon_mat(look.cloth, 0.0, 0.9, 0.0),
		"glow": ModelLibrary._weapon_mat(ModelLibrary.GRADE_TRIM[Enums.Grade.OMEGA], 0.0, 0.3, 1.1),
		"bone": ModelLibrary._weapon_mat(Color(0.86, 0.8, 0.66), 0.0, 0.7, 0.0),
	}


## Family -> metal, edge, grip, cloth and the trim ladder Alpha -> Zeta (docs/art/armor.md "Palettes"). No saturated
## red, and no blue glow but aether's.
const LOOKS := {
	"Bark Plate": {"metal": Color("#6B5A3A"), "edge": Color("#A4915E"), "grip": Color("#332A1F"), "cloth": Color("#4F6137"),
		"trim": [Color("#3A3630"), Color("#85572C"), Color("#9AA0A6"), Color("#B8923A"), Color("#3F7A52"), Color("#1F1A14")]},
	"Tide Mail": {"metal": Color("#3F7F72"), "edge": Color("#A5D3C0"), "grip": Color("#1D3836"), "cloth": Color("#2E5A55"),
		"trim": [Color("#38424A"), Color("#8A5E34"), Color("#B9C4C8"), Color("#C58A78"), Color("#5A4C8A"), Color("#15272A")]},
	"Cinder Coat": {"metal": Color("#5F514B"), "edge": Color("#C08A52"), "grip": Color("#251F1E"), "cloth": Color("#7A4A2A"),
		"trim": [Color("#3A3434"), Color("#95562E"), Color("#A5A29E"), Color("#C89432"), Color("#6A4A6E"), Color("#141010")]},
	"Storm Harness": {"metal": Color("#4B5578"), "edge": Color("#D5CB8C"), "grip": Color("#23273A"), "cloth": Color("#39415F"),
		"trim": [Color("#34363E"), Color("#8E6230"), Color("#C4C9D2"), Color("#C9A84A"), Color("#2E7A80"), Color("#111320")]},
	"Gloam Shroud": {"metal": Color("#5D5066"), "edge": Color("#A595A8"), "grip": Color("#27222C"), "cloth": Color("#453A4E"),
		"trim": [Color("#36333A"), Color("#7C5A40"), Color("#98949E"), Color("#8F8A5A"), Color("#4A6A62"), Color("#120F16")]},
	"Bloodrust Cage": {"metal": Color("#7D5236"), "edge": Color("#BC906A"), "grip": Color("#30221B"), "cloth": Color("#57483A"),
		"trim": [Color("#3B332E"), Color("#9A6434"), Color("#8C9094"), Color("#B08A3C"), Color("#4C6470"), Color("#1A100C")]},
	"Scout Board": {"metal": Color("#5F7A4A"), "edge": Color("#BCD092"), "grip": Color("#222B20"), "cloth": Color("#42573A"),
		"trim": [Color("#34383A"), Color("#8E6030"), Color("#B5BCC0"), Color("#C29A38"), Color("#2F6E70"), Color("#10150F")]},
	"Sage Board": {"metal": Color("#9B8455"), "edge": Color("#DCC890"), "grip": Color("#2C2720"), "cloth": Color("#6E5C7A"),
		"trim": [Color("#3C3834"), Color("#8C5C30"), Color("#C2C4CC"), Color("#C9A040"), Color("#3E4A88"), Color("#17130E")]},
	"Bulwark Board": {"metal": Color("#7A7D70"), "edge": Color("#BABEAE"), "grip": Color("#2A2D2A"), "cloth": Color("#55604E"),
		"trim": [Color("#353535"), Color("#90602F"), Color("#ACB2B8"), Color("#B89240"), Color("#35587A"), Color("#121312")]},
	"Catalyst Board": {"metal": Color("#7E8A3A"), "edge": Color("#C6CF6C"), "grip": Color("#272B18"), "cloth": Color("#56632E"),
		"trim": [Color("#393A30"), Color("#986A2E"), Color("#A9B0A4"), Color("#C4A244"), Color("#2E7C6A"), Color("#13160A")]},
	"Siege Board": {"metal": Color("#6E6450"), "edge": Color("#B3A27A"), "grip": Color("#26231D"), "cloth": Color("#4E4434"),
		"trim": [Color("#33312E"), Color("#86502A"), Color("#93989E"), Color("#AE8434"), Color("#3C4C66"), Color("#100E0B")]},
	"Longsight Board": {"metal": Color("#56606A"), "edge": Color("#AEB9C0"), "grip": Color("#20252B"), "cloth": Color("#5E5140"),
		"trim": [Color("#2F3134"), Color("#946634"), Color("#BFC6CC"), Color("#BE983E"), Color("#286068"), Color("#0E1013")]},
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
	for part: StringName in _family(a.family):
		var how: Dictionary = PARTS[part]
		if how.get("deep", false) and not DeepGear.is_deep(g):
			continue
		for side: float in ([1.0, -1.0] if how.pair else [-1.0 if part == &"mark_l" else 1.0]):
			var mi := _piece(a, part, mats)
			if mi == null:
				break
			var at := Node3D.new()
			at.name = "%s%d_%s_%s" % [NODE_PREFIX, a.slot, part, "l" if side < 0.0 else "r"]
			var joint: Node3D = model.hips
			var arm := _arm(model, side)
			match part:
				&"chest":
					at.position = Vector3(0.0, fit.core[2], fit.core[3])
					at.scale = Vector3.ONE * fit.core[0]
				&"shoulder", &"mark_l", &"mark_r":
					at.position = Vector3(fit.core[1] * side, fit.core[2], fit.core[3])
					at.scale = Vector3(fit.core[0] * side, fit.core[0], fit.core[0])
					if arm:
						at.set_script(ArmorRoll)
						at.arm = arm
						at.side = side
				&"cap":
					if arm == null:
						mi.free()
						at.free()
						continue
					joint = arm
					at.scale = Vector3(fit.core[0] * side, fit.core[0], fit.core[0])
				&"belt":
					at.scale = fit.belt
				&"back", &"mark":
					at.position = Vector3(0.0, fit.board[1], fit.board[2])
					at.rotation.x = BOARD_TILT
					at.scale = Vector3.ONE * fit.board[0]
			joint.add_child(at)
			at.add_child(mi)
			_layers(mi, g)


## The arm on `side` (+1 right), or null.
static func _arm(model: CreatureModel, side: float) -> Node3D:
	for arm: Node3D in model.arms:
		if arm.position.x * side > 0.0:
			return arm
	return null


## form -> "core": [scale, pauldron x, y, z], "board": [scale, y, z], "belt": scale. Metres from the hips joint
## (docs/art/armor.md "Per-form fit").
const FIT := {
	&"cindrel": {"core": [0.95, 0.33, 0.29, 0.0], "board": [1.3, 0.04, 0.42], "belt": Vector3(1.0, 0.85, 1.0)},
	&"pyrefang": {"core": [1.1, 0.42, 0.70, 0.0], "board": [1.35, 0.30, 0.40], "belt": Vector3(1.05, 1.2, 0.8)},
	&"magmaul": {"core": [1.3, 1.00, 1.00, 0.0], "board": [1.7, 0.55, 0.78], "belt": Vector3(2.4, 1.6, 1.6)},
	&"flarelock": {"core": [1.15, 0.46, 0.47, 0.0], "board": [1.3, 0.14, 0.46], "belt": Vector3(1.35, 1.1, 1.1)},
	&"ashveil": {"core": [1.0, 0.30, 0.41, 0.0], "board": [1.25, 0.10, 0.40], "belt": Vector3(0.95, 1.1, 0.7)},
}


# --- The item on its own -------------------------------------------------------------------------

## Pauldrons sit this far out on a card (closer than worn).
const CARD_SHOULDER_X := 0.20


## The piece standing alone: a core's pauldrons (and arm caps), a board showing its outer face.
## `small` (Bag rows, slots): a core shows one pauldron, large enough to read.
static func item_shape(g: GearItem, small: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Armor"
	root.set_meta(&"family", g.armor.family)
	var a := g.armor
	var mats := materials(a)
	for part: StringName in _family(a.family):
		if PARTS[part].get("deep", false) and not DeepGear.is_deep(g):
			continue
		if small and a.slot == ArmorDef.Slot.CORE and part != &"shoulder":
			continue
		# A core's card is its pauldrons, close together: the collar and belt read as thin hoops.
		if a.slot == ArmorDef.Slot.CORE and (part == &"chest" or part == &"belt"):
			continue
		var both: bool = PARTS[part].pair and not (small and part == &"shoulder")
		for side: float in ([1.0, -1.0] if both else [-1.0 if part == &"mark_l" else 1.0]):
			var mi := _piece(a, part, mats)
			if mi == null:
				break
			match part:
				&"shoulder", &"mark_l", &"mark_r":
					mi.position.x = (CARD_SHOULDER_X if a.slot == ArmorDef.Slot.CORE else REF_SHOULDER_X) * side
				&"cap":
					mi.position.x = REF_ARM_X * side
				&"belt":
					mi.position.y = REF_HIPS_Y
			mi.scale.x = side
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
	m.set_shader_parameter("veins", 0.6 if g.is_ascended() else 0.0)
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
