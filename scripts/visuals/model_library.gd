class_name ModelLibrary
extends RefCounted
## Stand-in creature models built from primitive parts (docs/art). Every recipe is in meters
## with the origin between the feet and -Z forward, sized to the creature's collision body,
## so a real model made to the same contract can replace it without code changes:
##   res://art/models/<id>.glb  (or .tscn)  wins over the recipe when it exists.
## Colour comes from the creature's main colour plus its element palette (docs/art/README.md):
## every creature shows a glowing aether core in its element's glow colour.

const MODEL_DIR := "res://art/models/"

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
const IDS: Array[StringName] = [&"cindrel", &"pyrefang", &"magmaul", &"gristlehop", &"mirebulb",
	&"rustcarapace", &"stormwing", &"hexlantern", &"sluiceguard", &"spire_leviathan"]

static var _unit := {}

var model: CreatureModel
var main: StandardMaterial3D
var belly: StandardMaterial3D
var dark: StandardMaterial3D
var accent: StandardMaterial3D
var glow: StandardMaterial3D
var eye: StandardMaterial3D


## "Spire Leviathan" → &"spire_leviathan"
static func id_for(display_name: String) -> StringName:
	return StringName(display_name.strip_edges().to_lower().replace(" ", "_"))


static func has_recipe(id: StringName) -> bool:
	return IDS.has(id)


static func override_path(id: StringName) -> String:
	for ext in [".glb", ".gltf", ".tscn"]:
		var p: String = MODEL_DIR + String(id) + ext
		if ResourceLoader.exists(p):
			return p
	return ""


static func glow_color(element: Enums.Element) -> Color:
	return ELEMENT_PALETTE.get(element, ELEMENT_PALETTE[Enums.Element.NEUTRAL])[1]


## The model for a creature: an imported one if present, else the recipe, else a plain capsule.
static func build(id: StringName, color: Color, element: Enums.Element) -> CreatureModel:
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
	b._begin(m, color, element)
	if has_recipe(id):
		b.call("_r_" + String(id))
	else:
		b._r_fallback()
	return m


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
	main = _mat(color)
	belly = _mat(color.lerp(Color(1.0, 0.95, 0.85), 0.45))
	dark = _mat(color.darkened(0.6))
	accent = _mat(pal[0])
	glow = _mat(pal[1], 2.2)
	eye = _mat(pal[1].lerp(Color.WHITE, 0.6), 3.0)


func _mat(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	mt.roughness = 0.75
	if emission > 0.0:
		mt.emission_enabled = true
		mt.emission = c
		mt.emission_energy_multiplier = emission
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
			s.radial_segments = 16
			s.rings = 8
			mesh = s
		"pill":
			var c := CapsuleMesh.new()
			c.radius = 0.5
			c.height = 2.0
			c.radial_segments = 12
			c.rings = 4
			mesh = c
		"cyl":
			var y := CylinderMesh.new()
			y.top_radius = 0.5
			y.bottom_radius = 0.5
			y.height = 1.0
			y.radial_segments = 12
			mesh = y
		"cone":
			var k := CylinderMesh.new()
			k.top_radius = 0.0
			k.bottom_radius = 0.5
			k.height = 1.0
			k.radial_segments = 10
			mesh = k
		"wedge":
			mesh = PrismMesh.new()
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
func limbs(parent: Node3D, pos: Vector3, list: String, build: Callable) -> void:
	for side in [1.0, -1.0]:
		var p := pivot(parent, Vector3(pos.x * side, pos.y, pos.z))
		build.call(p, side)
		model.get(list).append(p)


func hand(parent: Node3D, pos: Vector3, side: float) -> void:
	pivot(parent, pos, "hand_r" if side > 0.0 else "hand_l")


# --- Recipes ---------------------------------------------------------------------------

## Unknown id: a capsule with a core, so it is still readable.
func _r_fallback() -> void:
	var h := hips_at(0.0)
	part(h, "pill", Vector3(0.8, 1.6, 0.8), Vector3(0, 0.8, 0), main)
	part(h, "ball", Vector3(0.2, 0.2, 0.1), Vector3(0, 1.0, -0.4), glow)


## Cindrel — rookie fire salamander, bipedal; cooled-magma back plates, flame tail tip.
func _r_cindrel() -> void:
	var h := hips_at(0.56)
	part(h, "ball", Vector3(0.66, 0.72, 0.56), Vector3(0, 0.22, 0), main)
	part(h, "ball", Vector3(0.46, 0.52, 0.26), Vector3(0, 0.18, -0.17), belly)
	part(h, "ball", Vector3(0.16, 0.16, 0.1), Vector3(0, 0.3, -0.29), glow)
	for i in 3:
		part(h, "wedge", Vector3(0.18, 0.2, 0.1), Vector3(0, 0.5 - i * 0.17, 0.2 + i * 0.05), accent, Vector3(30, 0, 0))
	var hd := pivot(h, Vector3(0, 0.56, -0.04), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.56, 0.46, 0.56), Vector3(0, 0.12, -0.04), main)
	part(hd, "ball", Vector3(0.4, 0.24, 0.36), Vector3(0, 0.04, -0.32), main)
	part(hd, "ball", Vector3(0.34, 0.1, 0.3), Vector3(0, -0.05, -0.28), belly)
	pair(hd, "ball", Vector3(0.11, 0.13, 0.08), Vector3(0.16, 0.2, -0.28), eye)
	part(hd, "cone", Vector3(0.14, 0.34, 0.14), Vector3(0, 0.4, 0.04), glow, Vector3(30, 0, 0))
	pair(hd, "cone", Vector3(0.08, 0.22, 0.08), Vector3(0.12, 0.33, 0.12), glow, Vector3(45, 0, -15))
	limbs(h, Vector3(0.34, 0.38, -0.02), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.15, 0.42, 0.15), Vector3(0, -0.18, -0.02), main, Vector3(0, 0, 10 * s))
		part(p, "ball", Vector3(0.18, 0.16, 0.18), Vector3(0.03 * s, -0.4, -0.05), dark)
		hand(p, Vector3(0.03 * s, -0.42, -0.08), s))
	limbs(model, Vector3(0.19, 0.5, 0.02), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.24, 0.42, 0.26), Vector3(0, -0.2, 0), main)
		part(p, "box", Vector3(0.24, 0.1, 0.34), Vector3(0, -0.45, -0.07), dark))
	var t0 := pivot(h, Vector3(0, 0.02, 0.26))
	part(t0, "ball", Vector3(0.3, 0.28, 0.44), Vector3(0, -0.04, 0.18), main)
	var t1 := pivot(t0, Vector3(0, -0.06, 0.38))
	part(t1, "ball", Vector3(0.22, 0.2, 0.38), Vector3(0, -0.04, 0.16), main)
	var t2 := pivot(t1, Vector3(0, -0.05, 0.33))
	part(t2, "cone", Vector3(0.22, 0.42, 0.22), Vector3(0, 0.1, 0.1), glow, Vector3(60, 0, 0))
	model.tail.assign([t0, t1, t2])


## Pyrefang — lean upright fire-wolf (Slash line); flame blades along the jaw, flame mane.
func _r_pyrefang() -> void:
	limbs(model, Vector3(0.17, 0.86, 0.04), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.2, 0.5, 0.24), Vector3(0, -0.22, 0.02), main, Vector3(-12, 0, 0))
		part(p, "pill", Vector3(0.14, 0.46, 0.14), Vector3(0, -0.6, 0.06), dark, Vector3(10, 0, 0))
		part(p, "box", Vector3(0.17, 0.08, 0.34), Vector3(0, -0.82, -0.06), dark))
	var h := hips_at(0.9)
	part(h, "ball", Vector3(0.4, 0.3, 0.32), Vector3(0, 0, 0.02), main)
	part(h, "pill", Vector3(0.46, 0.72, 0.36), Vector3(0, 0.4, -0.06), main, Vector3(-12, 0, 0))
	part(h, "ball", Vector3(0.34, 0.44, 0.2), Vector3(0, 0.44, -0.2), belly)
	part(h, "ball", Vector3(0.14, 0.14, 0.08), Vector3(0, 0.48, -0.3), glow)
	pair(h, "box", Vector3(0.22, 0.1, 0.26), Vector3(0.24, 0.72, -0.06), accent, Vector3(0, 0, -20))
	for i in 4:
		var x := -0.15 + 0.1 * i
		part(h, "cone", Vector3(0.12, 0.36, 0.12), Vector3(x, 0.74, 0.14), glow, Vector3(55, 0, -x * 100.0))
	limbs(h, Vector3(0.3, 0.68, -0.06), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.13, 0.42, 0.13), Vector3(0, -0.18, 0), main)
		part(p, "pill", Vector3(0.12, 0.38, 0.12), Vector3(0, -0.48, -0.06), main, Vector3(20, 0, 0))
		for k in 3:
			part(p, "cone", Vector3(0.04, 0.14, 0.04), Vector3(-0.04 + 0.04 * k, -0.7, -0.12), dark, Vector3(160, 0, 0))
		hand(p, Vector3(0, -0.68, -0.1), s))
	var hd := pivot(h, Vector3(0, 0.86, -0.14), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.38, 0.34, 0.42), Vector3(0, 0.08, 0), main)
	part(hd, "box", Vector3(0.22, 0.16, 0.4), Vector3(0, 0.02, -0.34), main)
	part(hd, "ball", Vector3(0.1, 0.08, 0.08), Vector3(0, 0.08, -0.54), dark)
	part(hd, "box", Vector3(0.2, 0.07, 0.32), Vector3(0, -0.08, -0.28), belly)
	pair(hd, "wedge", Vector3(0.05, 0.38, 0.1), Vector3(0.13, -0.06, -0.26), glow, Vector3(-100, 0, 0))
	pair(hd, "ball", Vector3(0.08, 0.07, 0.06), Vector3(0.12, 0.14, -0.17), eye)
	pair(hd, "cone", Vector3(0.1, 0.26, 0.1), Vector3(0.12, 0.3, 0.08), accent, Vector3(20, 0, -10))
	var t0 := pivot(h, Vector3(0, 0.02, 0.2))
	part(t0, "pill", Vector3(0.16, 0.5, 0.16), Vector3(0, -0.05, 0.2), main, Vector3(70, 0, 0))
	var t1 := pivot(t0, Vector3(0, -0.1, 0.42))
	part(t1, "pill", Vector3(0.13, 0.45, 0.13), Vector3(0, -0.02, 0.18), main, Vector3(80, 0, 0))
	var t2 := pivot(t1, Vector3(0, -0.04, 0.38))
	part(t2, "cone", Vector3(0.2, 0.5, 0.2), Vector3(0, 0.05, 0.18), glow, Vector3(75, 0, 0))
	model.tail.assign([t0, t1, t2])


## Magmaul — hulking fire brute (Blunt line); boulder fists, glowing cracks, sunken head.
func _r_magmaul() -> void:
	limbs(model, Vector3(0.36, 0.56, 0.06), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.38, 0.5, 0.42), Vector3(0, -0.18, 0), main)
		part(p, "box", Vector3(0.4, 0.16, 0.5), Vector3(0, -0.48, -0.08), dark))
	var h := hips_at(0.62)
	part(h, "ball", Vector3(1.0, 0.9, 0.8), Vector3(0, 0.4, 0.02), main)
	part(h, "ball", Vector3(1.3, 0.85, 0.9), Vector3(0, 0.92, -0.06), main)
	part(h, "ball", Vector3(0.6, 0.5, 0.2), Vector3(0, 0.42, -0.33), belly)
	part(h, "ball", Vector3(0.3, 0.3, 0.14), Vector3(0, 0.84, -0.48), glow)
	part(h, "box", Vector3(0.05, 0.42, 0.04), Vector3(0.24, 0.98, -0.47), glow, Vector3(0, 0, 25))
	part(h, "box", Vector3(0.05, 0.36, 0.04), Vector3(-0.26, 0.9, -0.46), glow, Vector3(0, 0, -30))
	part(h, "box", Vector3(0.05, 0.3, 0.04), Vector3(0.12, 0.3, -0.37), glow, Vector3(0, 0, -15))
	part(h, "box", Vector3(0.05, 0.5, 0.04), Vector3(0.1, 0.95, 0.49), glow, Vector3(0, 0, 20))
	pair(h, "ball", Vector3(0.55, 0.45, 0.55), Vector3(0.55, 1.22, 0.08), accent)
	pair(h, "ball", Vector3(0.3, 0.26, 0.3), Vector3(0.28, 1.34, 0.24), accent)
	for i in 3:
		part(h, "wedge", Vector3(0.26, 0.3, 0.16), Vector3(0, 1.3 - i * 0.22, 0.32 + i * 0.1), accent, Vector3(35, 0, 0))
	var hd := pivot(h, Vector3(0, 1.0, -0.46), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.52, 0.44, 0.5), Vector3(0, 0.06, -0.04), main)
	part(hd, "box", Vector3(0.56, 0.12, 0.2), Vector3(0, 0.2, -0.2), accent)
	part(hd, "box", Vector3(0.48, 0.16, 0.32), Vector3(0, -0.12, -0.14), dark)
	pair(hd, "ball", Vector3(0.09, 0.06, 0.05), Vector3(0.13, 0.12, -0.28), eye)
	pair(hd, "cone", Vector3(0.07, 0.18, 0.07), Vector3(0.16, -0.02, -0.3), belly)
	limbs(h, Vector3(0.74, 1.12, -0.04), "arms", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.42, 0.42, 0.42), Vector3.ZERO, main)
		part(p, "pill", Vector3(0.32, 0.5, 0.34), Vector3(0, -0.3, 0), main)
		part(p, "pill", Vector3(0.4, 0.5, 0.42), Vector3(0, -0.66, -0.04), main)
		part(p, "box", Vector3(0.56, 0.5, 0.56), Vector3(0, -1.02, -0.08), accent, Vector3(0, 15 * s, 0))
		part(p, "box", Vector3(0.42, 0.08, 0.06), Vector3(0, -0.94, -0.37), glow)
		hand(p, Vector3(0, -1.0, -0.1), s))
	var t0 := pivot(h, Vector3(0, 0.1, 0.38))
	part(t0, "cone", Vector3(0.3, 0.5, 0.3), Vector3(0, 0, 0.2), accent, Vector3(75, 0, 0))
	model.tail.assign([t0])


## Gristlehop — neutral hopping skirmisher; huge hind legs, long ears, bone spurs.
func _r_gristlehop() -> void:
	model.gait = "hop"
	limbs(model, Vector3(0.24, 0.42, 0.12), "legs", func(p: Node3D, _s: float):
		part(p, "ball", Vector3(0.28, 0.46, 0.5), Vector3(0, -0.06, 0.04), main)
		part(p, "pill", Vector3(0.14, 0.36, 0.14), Vector3(0, -0.24, -0.06), dark, Vector3(-40, 0, 0))
		part(p, "box", Vector3(0.18, 0.08, 0.42), Vector3(0, -0.38, -0.14), dark))
	var h := hips_at(0.6)
	part(h, "ball", Vector3(0.62, 0.7, 0.62), Vector3(0, 0.18, 0), main, Vector3(-15, 0, 0))
	part(h, "ball", Vector3(0.42, 0.5, 0.3), Vector3(0, 0.12, -0.2), belly)
	part(h, "ball", Vector3(0.14, 0.14, 0.08), Vector3(0, 0.22, -0.33), glow)
	part(h, "cone", Vector3(0.1, 0.22, 0.1), Vector3(0, 0.48, 0.14), accent, Vector3(40, 0, 0))
	part(h, "cone", Vector3(0.1, 0.2, 0.1), Vector3(0, 0.34, 0.28), accent, Vector3(50, 0, 0))
	var hd := pivot(h, Vector3(0, 0.52, -0.1), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.5, 0.42, 0.48), Vector3(0, 0.04, -0.06), main)
	part(hd, "ball", Vector3(0.3, 0.2, 0.24), Vector3(0, -0.04, -0.28), belly)
	pair(hd, "ball", Vector3(0.12, 0.12, 0.08), Vector3(0.15, 0.12, -0.24), eye)
	pair(hd, "pill", Vector3(0.12, 0.5, 0.06), Vector3(0.13, 0.42, 0.06), main, Vector3(20, 0, -18))
	pair(hd, "pill", Vector3(0.06, 0.36, 0.03), Vector3(0.13, 0.42, 0.03), belly, Vector3(20, 0, -18))
	part(hd, "cone", Vector3(0.08, 0.16, 0.08), Vector3(0, 0.27, -0.2), accent, Vector3(-20, 0, 0))
	limbs(h, Vector3(0.2, 0.0, -0.24), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.1, 0.3, 0.1), Vector3(0, -0.12, -0.04), main)
		part(p, "ball", Vector3(0.12, 0.08, 0.14), Vector3(0, -0.28, -0.08), dark)
		hand(p, Vector3(0, -0.28, -0.1), s))
	var t0 := pivot(h, Vector3(0, -0.02, 0.3))
	part(t0, "ball", Vector3(0.2, 0.2, 0.2), Vector3(0, 0, 0.06), belly)
	model.tail.assign([t0])


## Mirebulb — water bulb-plant caster on root legs; a glowing bud opens to cast.
func _r_mirebulb() -> void:
	for z in [-0.18, 0.18]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.22 * side, 0.32, z))
			part(p, "pill", Vector3(0.12, 0.44, 0.12), Vector3(0.06 * side, -0.15, z * 0.3), dark,
				Vector3(-60.0 * z, 0, 25 * side))
			model.legs.append(p)
	var h := hips_at(0.35)
	part(h, "ball", Vector3(0.9, 0.85, 0.9), Vector3(0, 0.38, 0), main)
	for v in [Vector3(0.6, 0.5, 0.5), Vector3(-0.7, 0.2, 0.4), Vector3(0.2, -0.2, 0.9), Vector3(-0.4, 0.7, -0.5)]:
		var d: Vector3 = v.normalized()
		var spot := part(h, "ball", Vector3(0.18, 0.05, 0.18), Vector3(0, 0.38, 0) + d * Vector3(0.44, 0.41, 0.44), belly)
		spot.basis = Basis(Quaternion(Vector3.UP, d)) * Basis.from_scale(Vector3(0.18, 0.05, 0.18))
	part(h, "ball", Vector3(0.22, 0.22, 0.12), Vector3(0, 0.36, -0.42), glow)
	pair(h, "ball", Vector3(0.1, 0.12, 0.06), Vector3(0.17, 0.52, -0.38), eye)
	part(h, "cyl", Vector3(0.14, 0.36, 0.14), Vector3(0, 0.92, 0), dark)
	var hd := pivot(h, Vector3(0, 1.05, 0), "Head")
	model.head = hd
	for i in 5:
		var a := TAU * i / 5.0
		part(hd, "wedge", Vector3(0.22, 0.42, 0.06), Vector3(sin(a) * 0.12, 0.16, cos(a) * 0.12), accent,
			Vector3(25, rad_to_deg(a), 0))
	part(hd, "ball", Vector3(0.26, 0.3, 0.26), Vector3(0, 0.18, 0), glow)
	limbs(h, Vector3(0.42, 0.5, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "ball", Vector3(0.55, 0.05, 0.28), Vector3(0.25 * s, 0, 0), dark, Vector3(0, 0, -20 * s))
		hand(p, Vector3(0.45 * s, 0, 0), s))


## Rustcarapace — ground beetle-crab brute; rusted dome shell, amber seams, a horn to ram with.
func _r_rustcarapace() -> void:
	for z in [-0.35, 0.35]:
		for side in [1.0, -1.0]:
			var p := pivot(model, Vector3(0.45 * side, 0.45, z))
			part(p, "pill", Vector3(0.18, 0.56, 0.18), Vector3(0.1 * side, -0.2, 0), dark, Vector3(0, 0, 30 * side))
			model.legs.append(p)
	var h := hips_at(0.55)
	part(h, "ball", Vector3(1.0, 0.5, 1.2), Vector3(0, 0.1, 0), dark)
	part(h, "ball", Vector3(1.4, 1.0, 1.6), Vector3(0, 0.45, 0.08), main)
	part(h, "box", Vector3(0.05, 0.06, 1.3), Vector3(0, 0.95, 0.08), glow)
	pair(h, "box", Vector3(0.04, 0.05, 1.0), Vector3(0.52, 0.66, 0.1), glow, Vector3(0, 0, 50))
	pair(h, "ball", Vector3(0.4, 0.12, 0.4), Vector3(0.3, 0.86, 0.32), accent)
	part(h, "ball", Vector3(0.36, 0.12, 0.3), Vector3(-0.1, 0.9, -0.2), accent)
	part(h, "ball", Vector3(0.24, 0.22, 0.12), Vector3(0, 0.35, -0.66), glow)
	var hd := pivot(h, Vector3(0, 0.35, -0.7), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.6, 0.45, 0.45), Vector3(0, 0, -0.1), main)
	part(hd, "cone", Vector3(0.22, 0.8, 0.22), Vector3(0, 0.32, -0.32), accent, Vector3(-35, 0, 0))
	part(hd, "cone", Vector3(0.1, 0.2, 0.1), Vector3(0, 0.62, -0.53), glow, Vector3(-35, 0, 0))
	pair(hd, "ball", Vector3(0.09, 0.08, 0.06), Vector3(0.2, 0.08, -0.3), eye)
	pair(hd, "cone", Vector3(0.08, 0.3, 0.08), Vector3(0.18, -0.15, -0.32), dark, Vector3(-90, 0, 20))
	limbs(h, Vector3(0.55, 0.2, -0.5), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.2, 0.5, 0.2), Vector3(0, -0.1, -0.15), main, Vector3(-60, 0, 0))
		part(p, "box", Vector3(0.28, 0.22, 0.36), Vector3(0, -0.15, -0.45), accent, Vector3(0, -15 * s, 0))
		hand(p, Vector3(0, -0.15, -0.5), s))


## Stormwing — thunder flyer; slate beak, lightning-edged wings, tail streamers.
func _r_stormwing() -> void:
	model.flyer = true
	var h := hips_at(0.75)
	part(h, "ball", Vector3(0.5, 0.45, 0.8), Vector3.ZERO, main)
	part(h, "ball", Vector3(0.36, 0.3, 0.5), Vector3(0, -0.1, -0.12), belly)
	part(h, "ball", Vector3(0.14, 0.14, 0.08), Vector3(0, -0.02, -0.38), glow)
	pair(h, "cone", Vector3(0.06, 0.18, 0.06), Vector3(0.1, -0.28, 0.05), dark, Vector3(180, 0, 0))
	var hd := pivot(h, Vector3(0, 0.12, -0.42), "Head")
	model.head = hd
	part(hd, "ball", Vector3(0.34, 0.3, 0.36), Vector3(0, 0, -0.04), main)
	part(hd, "cone", Vector3(0.12, 0.3, 0.12), Vector3(0, -0.02, -0.3), accent, Vector3(-90, 0, 0))
	pair(hd, "ball", Vector3(0.08, 0.07, 0.06), Vector3(0.12, 0.06, -0.16), eye)
	for i in 3:
		part(hd, "cone", Vector3(0.06, 0.3, 0.06), Vector3(-0.08 + 0.08 * i, 0.16, 0.1), glow, Vector3(60, 0, -(i - 1) * 20.0))
	limbs(h, Vector3(0.22, 0.1, 0.0), "wings", func(p: Node3D, s: float):
		part(p, "box", Vector3(0.48, 0.05, 0.42), Vector3(0.24 * s, 0, 0.04), main)
		for k in 3:
			part(p, "box", Vector3(0.3, 0.04, 0.1), Vector3((0.56 - 0.04 * k) * s, 0, -0.08 + 0.12 * k), accent,
				Vector3(0, -15.0 * k * s, 0))
		part(p, "box", Vector3(0.66, 0.03, 0.04), Vector3(0.36 * s, 0.03, -0.17), glow))
	var t0 := pivot(h, Vector3(0, 0, 0.4))
	pair(t0, "box", Vector3(0.05, 0.03, 0.45), Vector3(0.07, 0, 0.22), accent, Vector3(0, 10, 0))
	part(t0, "box", Vector3(0.04, 0.03, 0.55), Vector3(0, 0.02, 0.27), glow)
	model.tail.assign([t0])


## Hexlantern — dark support spirit: a hooded lantern whose violet flame wards its allies.
func _r_hexlantern() -> void:
	model.flyer = true
	var h := hips_at(0.8)
	part(h, "cone", Vector3(0.7, 0.6, 0.7), Vector3(0, -0.5, 0), main, Vector3(180, 0, 0))
	part(h, "cyl", Vector3(0.5, 0.08, 0.5), Vector3(0, -0.22, 0), accent)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		part(h, "box", Vector3(0.04, 0.5, 0.04), Vector3(sin(a) * 0.2, 0.04, cos(a) * 0.2), accent)
	part(h, "ball", Vector3(0.32, 0.44, 0.32), Vector3(0, 0.04, 0), glow)
	part(h, "cyl", Vector3(0.5, 0.08, 0.5), Vector3(0, 0.3, 0), accent)
	var hd := pivot(h, Vector3(0, 0.34, 0), "Head")
	model.head = hd
	part(hd, "cone", Vector3(0.72, 0.62, 0.72), Vector3(0, 0.3, 0.02), main)
	part(hd, "cone", Vector3(0.18, 0.3, 0.18), Vector3(0, 0.62, 0.18), main, Vector3(50, 0, 0))
	part(hd, "ball", Vector3(0.4, 0.28, 0.1), Vector3(0, 0.18, -0.24), accent)
	pair(hd, "ball", Vector3(0.1, 0.06, 0.04), Vector3(0.09, 0.2, -0.29), eye)
	limbs(h, Vector3(0.38, 0.22, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.12, 0.5, 0.12), Vector3(0.04 * s, -0.2, 0), main, Vector3(0, 0, 15 * s))
		part(p, "ball", Vector3(0.12, 0.12, 0.12), Vector3(0.1 * s, -0.46, 0), glow)
		hand(p, Vector3(0.1 * s, -0.46, 0), s))


## Sluiceguard — water mini-boss: an armoured gate-keeper with a sluice-gate shield and anchor mace.
func _r_sluiceguard() -> void:
	limbs(model, Vector3(0.32, 0.78, 0.04), "legs", func(p: Node3D, _s: float):
		part(p, "pill", Vector3(0.36, 0.6, 0.38), Vector3(0, -0.28, 0), main)
		part(p, "box", Vector3(0.42, 0.18, 0.56), Vector3(0, -0.69, -0.08), accent))
	var h := hips_at(0.85)
	part(h, "box", Vector3(0.7, 0.3, 0.5), Vector3(0, 0.05, 0), dark)
	part(h, "box", Vector3(1.1, 0.8, 0.7), Vector3(0, 0.5, 0), main)
	part(h, "box", Vector3(0.8, 0.5, 0.12), Vector3(0, 0.55, -0.36), accent)
	part(h, "ball", Vector3(0.22, 0.22, 0.1), Vector3(0, 0.55, -0.43), glow)
	pair(h, "ball", Vector3(0.5, 0.36, 0.5), Vector3(0.62, 0.86, 0), accent)
	pair(h, "cyl", Vector3(0.14, 0.7, 0.14), Vector3(0.25, 0.75, 0.4), dark)
	pair(h, "cyl", Vector3(0.1, 0.3, 0.1), Vector3(0.25, 1.15, 0.4), glow)
	var hd := pivot(h, Vector3(0, 0.9, -0.04), "Head")
	model.head = hd
	part(hd, "box", Vector3(0.42, 0.42, 0.44), Vector3(0, 0.18, 0), main)
	part(hd, "box", Vector3(0.32, 0.05, 0.05), Vector3(0, 0.2, -0.23), eye)
	part(hd, "wedge", Vector3(0.08, 0.22, 0.44), Vector3(0, 0.5, 0), accent)
	limbs(h, Vector3(0.72, 0.76, 0.0), "arms", func(p: Node3D, s: float):
		part(p, "pill", Vector3(0.3, 0.5, 0.3), Vector3(0, -0.25, 0), main)
		part(p, "box", Vector3(0.34, 0.36, 0.34), Vector3(0, -0.6, -0.02), accent)
		if s > 0.0:
			part(p, "cyl", Vector3(0.08, 0.9, 0.08), Vector3(0, -0.7, -0.35), dark, Vector3(-60, 0, 0))
			part(p, "box", Vector3(0.4, 0.3, 0.3), Vector3(0, -0.48, -0.74), accent, Vector3(-60, 0, 0))
			part(p, "box", Vector3(0.42, 0.05, 0.05), Vector3(0, -0.4, -0.78), glow, Vector3(-60, 0, 0))
			hand(p, Vector3(0, -0.65, -0.06), s)
		else:
			part(p, "box", Vector3(0.9, 1.1, 0.12), Vector3(0.1, -0.55, -0.42), main)
			part(p, "box", Vector3(0.94, 0.1, 0.14), Vector3(0.1, -0.2, -0.42), accent)
			part(p, "box", Vector3(0.94, 0.1, 0.14), Vector3(0.1, -0.9, -0.42), accent)
			part(p, "box", Vector3(0.06, 0.6, 0.03), Vector3(0.1, -0.55, -0.5), glow))


## Spire Leviathan's head (the coil is coil_segment). Origin on the ground under the head.
func _r_spire_leviathan() -> void:
	var h := hips_at(1.4)
	part(h, "ball", Vector3(1.6, 1.2, 2.0), Vector3(0, 0.1, 0.1), main)
	part(h, "ball", Vector3(1.1, 0.5, 1.3), Vector3(0, 0.0, -0.95), main)
	part(h, "ball", Vector3(0.9, 0.2, 1.0), Vector3(0, -0.22, -0.9), dark)
	part(h, "ball", Vector3(0.5, 0.36, 0.2), Vector3(0, 0.0, -0.78), glow)
	for i in 4:
		pair(h, "cone", Vector3(0.08, 0.18, 0.08), Vector3(0.18 + 0.08 * i, -0.16, -1.4 + 0.15 * i), belly, Vector3(180, 0, 0))
	pair(h, "ball", Vector3(0.22, 0.16, 0.14), Vector3(0.48, 0.42, -0.6), eye)
	pair(h, "cone", Vector3(0.25, 1.1, 0.25), Vector3(0.45, 0.8, 0.45), accent, Vector3(55, 0, -20))
	for i in 3:
		part(h, "cone", Vector3(0.2, 0.6, 0.2), Vector3(0, 0.72, 0.1 + 0.36 * i), glow, Vector3(40, 0, 0))
	pair(h, "wedge", Vector3(0.7, 0.6, 0.08), Vector3(0.85, 0.1, 0.25), dark, Vector3(0, 30, -80))
	var jaw := pivot(h, Vector3(0, -0.3, -0.3), "Head")
	model.head = jaw
	part(jaw, "ball", Vector3(1.0, 0.3, 1.1), Vector3(0, -0.12, -0.55), belly)
	for i in 3:
		pair(jaw, "cone", Vector3(0.07, 0.16, 0.07), Vector3(0.18 + 0.08 * i, 0.04, -0.95 + 0.15 * i), belly)


## One segment of the Leviathan's coil: a ball with a dorsal plate and (optionally) a crystal spine.
static func coil_segment(radius: float, color: Color, element: Enums.Element, spine: bool) -> Node3D:
	var m := CreatureModel.new()
	var b := ModelLibrary.new()
	b._begin(m, color, element)
	b.part(m, "ball", Vector3.ONE * radius * 2.0, Vector3.ZERO, b.main)
	b.part(m, "ball", Vector3(radius * 1.4, radius * 0.5, radius * 1.6), Vector3(0, radius * 0.75, 0), b.accent)
	b.pair(m, "wedge", Vector3(radius * 0.8, radius * 0.6, 0.06), Vector3(radius * 0.95, 0, 0), b.dark, Vector3(0, 90, -70))
	if spine:
		b.part(m, "cone", Vector3(radius * 0.35, radius * 1.1, radius * 0.35), Vector3(0, radius * 1.2, 0), b.glow)
	return m


## Held weapons are built for a 1.6 m creature; bigger forms hold them scaled up to their size.
const WEAPON_SCALE := {&"pyrefang": 1.15, &"magmaul": 1.4}


static func weapon_scale(id: StringName) -> float:
	return WEAPON_SCALE.get(id, 1.0)


## Each family's metal (multiplied into the weapon's colour), so families read apart at a glance.
const FAMILY_TINT := {
	"Longblade": Color(0.88, 0.92, 1.0), "Twinblades": Color(0.72, 0.95, 1.0),
	"Greatblade": Color(0.7, 0.73, 0.82), "Double-Head Axe": Color(1.0, 0.8, 0.55),
	"Honed Axe": Color(0.95, 0.97, 1.0), "Thin Axe": Color(0.78, 0.95, 0.78),
}


## A held weapon at the hand_r marker: a stand-in shape for each family (docs/art/README.md
## §7, Weapon models), or by weapon type for anything else. Origin at the grip, -Z along the
## blade or barrel. Swords are flat across (their edges lead a sweep); axe blades stand below
## the haft (their edge leads a chop).
static func weapon_shape(w: WeaponDef) -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon"
	var c := w.color if w else Color(0.8, 0.8, 0.8)
	var family := w.family if w else ""
	if FAMILY_TINT.has(family):
		c *= FAMILY_TINT[family]
	var metal := _weapon_mat(c, 0.6, 0.35, 0.4)
	var edge := _weapon_mat(c.lerp(Color.WHITE, 0.45), 0.7, 0.2, 0.55)   # bright cutting edges
	var dark := _weapon_mat(Color(0.22, 0.22, 0.25), 0.5, 0.45, 0.0)       # guards, barrels, sockets
	var grip := _weapon_mat(Color(0.25, 0.18, 0.12), 0.0, 0.8, 0.0)
	var add := func(kind: String, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO):
		var mi := MeshInstance3D.new()
		mi.mesh = unit_mesh(kind)
		mi.material_override = mat
		mi.position = pos
		mi.rotation_degrees = rot
		mi.scale = Vector3(size.x, size.y * (0.5 if kind == "pill" else 1.0), size.z)
		root.add_child(mi)
	var along := Vector3(-90, 0, 0)       # a cylinder or cone lying along the weapon, tip forward
	var below := Vector3(0, 90, 0)        # a wedge whose point is at the haft and edge below
	var above := Vector3(0, 90, 180)      # ... edge above
	match family:
		"Longblade":
			# A straight arming sword: crossguard, a long even blade, pommel.
			add.call("cyl", Vector3(0.05, 0.22, 0.05), Vector3(0, 0, 0.01), grip, along)
			add.call("ball", Vector3(0.08, 0.08, 0.08), Vector3(0, 0, 0.14), dark)
			add.call("box", Vector3(0.26, 0.045, 0.06), Vector3(0, 0, -0.12), dark)
			add.call("box", Vector3(0.075, 0.025, 0.8), Vector3(0, 0, -0.55), metal)
			add.call("box", Vector3(0.012, 0.03, 0.78), Vector3(0, 0, -0.55), edge)    # the fuller
			add.call("cone", Vector3(0.075, 0.14, 0.025), Vector3(0, 0, -1.02), metal, along)
		"Twinblades":
			# Short, slightly curved blades with a small guard.
			add.call("cyl", Vector3(0.045, 0.15, 0.045), Vector3(0, 0, 0.0), grip, along)
			add.call("box", Vector3(0.14, 0.035, 0.05), Vector3(0, 0, -0.085), dark)
			add.call("box", Vector3(0.065, 0.022, 0.3), Vector3(0, 0, -0.25), metal)
			add.call("box", Vector3(0.06, 0.022, 0.22), Vector3(0, 0.025, -0.5), metal, Vector3(12, 0, 0))
			add.call("cone", Vector3(0.06, 0.12, 0.022), Vector3(0, 0.05, -0.66), metal, Vector3(-78, 0, 0))
		"Greatblade":
			# A two-hander: long grip, a heavy guard, a broad blade as long as the wielder's arm span.
			add.call("cyl", Vector3(0.055, 0.38, 0.055), Vector3(0, 0, 0.06), grip, along)
			add.call("ball", Vector3(0.11, 0.11, 0.11), Vector3(0, 0, 0.27), dark)
			add.call("box", Vector3(0.44, 0.07, 0.09), Vector3(0, 0, -0.16), dark)
			add.call("box", Vector3(0.17, 0.035, 1.25), Vector3(0, 0, -0.83), metal)
			add.call("box", Vector3(0.03, 0.04, 1.15), Vector3(0, 0, -0.8), edge)
			add.call("cone", Vector3(0.17, 0.22, 0.035), Vector3(0, 0, -1.56), metal, along)
		"Double-Head Axe":
			# A mid-length haft with a broad blade on both sides of a socket, and a spike on top.
			add.call("cyl", Vector3(0.055, 1.0, 0.055), Vector3(0, 0, -0.35), grip, along)
			add.call("box", Vector3(0.09, 0.14, 0.13), Vector3(0, 0, -0.74), dark)
			add.call("wedge", Vector3(0.34, 0.26, 0.035), Vector3(0, -0.13, -0.74), metal, below)
			add.call("wedge", Vector3(0.34, 0.26, 0.035), Vector3(0, 0.13, -0.74), metal, above)
			add.call("ball", Vector3(0.04, 0.08, 0.38), Vector3(0, -0.27, -0.74), edge)
			add.call("ball", Vector3(0.04, 0.08, 0.38), Vector3(0, 0.27, -0.74), edge)
			add.call("cone", Vector3(0.06, 0.14, 0.06), Vector3(0, 0, -0.92), dark, along)
		"Honed Axe":
			# One heavy bearded blade on a short, thick haft, a hammer poll behind it.
			add.call("cyl", Vector3(0.07, 0.78, 0.07), Vector3(0, 0, -0.26), grip, along)
			add.call("box", Vector3(0.1, 0.16, 0.15), Vector3(0, 0.03, -0.63), dark)
			add.call("box", Vector3(0.11, 0.12, 0.1), Vector3(0, 0.13, -0.63), dark)
			add.call("wedge", Vector3(0.46, 0.36, 0.045), Vector3(0, -0.2, -0.63), metal, below)
			add.call("ball", Vector3(0.05, 0.1, 0.5), Vector3(0, -0.38, -0.63), edge)
		"Thin Axe":
			# A long, slender haft with a small narrow blade near the end and a back spike.
			add.call("cyl", Vector3(0.04, 1.35, 0.04), Vector3(0, 0, -0.52), grip, along)
			add.call("box", Vector3(0.06, 0.08, 0.08), Vector3(0, 0, -1.1), dark)
			add.call("wedge", Vector3(0.2, 0.2, 0.025), Vector3(0, -0.1, -1.1), metal, below)
			add.call("ball", Vector3(0.03, 0.05, 0.22), Vector3(0, -0.2, -1.1), edge)
			add.call("cone", Vector3(0.04, 0.12, 0.03), Vector3(0, 0.1, -1.1), dark)
			add.call("cone", Vector3(0.045, 0.1, 0.045), Vector3(0, 0, -1.22), dark, along)
		"Handcannon":
			# Short, fat and one-handed: a pistol grip under a stubby wide barrel.
			add.call("box", Vector3(0.07, 0.17, 0.08), Vector3(0, -0.07, 0.02), grip, Vector3(-15, 0, 0))
			add.call("box", Vector3(0.12, 0.13, 0.24), Vector3(0, 0.05, -0.08), metal)
			add.call("cyl", Vector3(0.13, 0.28, 0.13), Vector3(0, 0.06, -0.33), metal, along)
			add.call("cyl", Vector3(0.16, 0.05, 0.16), Vector3(0, 0.06, -0.48), dark, along)
		"Rifle":
			# Long and slim: stock to the shoulder, a scope, a long thin barrel.
			add.call("box", Vector3(0.05, 0.14, 0.06), Vector3(0, -0.06, 0.02), grip, Vector3(-15, 0, 0))
			add.call("box", Vector3(0.07, 0.13, 0.34), Vector3(0, -0.01, 0.24), grip)
			add.call("box", Vector3(0.07, 0.09, 0.36), Vector3(0, 0.04, -0.1), metal)
			add.call("cyl", Vector3(0.035, 0.7, 0.035), Vector3(0, 0.05, -0.62), dark, along)
			add.call("cyl", Vector3(0.05, 0.24, 0.05), Vector3(0, 0.13, -0.12), dark, along)
			add.call("cyl", Vector3(0.065, 0.03, 0.065), Vector3(0, 0.13, -0.25), metal, along)
		"Scattergun":
			# Short and wide: two barrels side by side, a pump under them, a stubby stock.
			add.call("box", Vector3(0.06, 0.15, 0.07), Vector3(0, -0.07, 0.02), grip, Vector3(-15, 0, 0))
			add.call("box", Vector3(0.08, 0.11, 0.2), Vector3(0, -0.01, 0.17), grip)
			add.call("box", Vector3(0.12, 0.11, 0.28), Vector3(0, 0.04, -0.06), metal)
			for x in [-0.032, 0.032]:
				add.call("cyl", Vector3(0.06, 0.48, 0.06), Vector3(x, 0.07, -0.42), dark, along)
			add.call("box", Vector3(0.1, 0.07, 0.16), Vector3(0, 0.0, -0.36), grip)
		_:
			var t: Enums.WeaponType = w.type if w else Enums.WeaponType.SLASH
			match t:
				Enums.WeaponType.BLUNT, Enums.WeaponType.CRUSH:
					add.call("cyl", Vector3(0.06, 0.8, 0.06), Vector3(0, 0, -0.3), grip, along)
					add.call("box", Vector3(0.3, 0.26, 0.26), Vector3(0, 0, -0.72), metal)
				Enums.WeaponType.SHOT, Enums.WeaponType.BLAST:
					add.call("box", Vector3(0.12, 0.16, 0.5), Vector3(0, 0.02, -0.18), metal)
					add.call("cyl", Vector3(0.08, 0.3, 0.08), Vector3(0, 0.06, -0.5), grip, along)
				_:
					add.call("cyl", Vector3(0.05, 0.2, 0.05), Vector3(0, 0, 0), grip, along)
					add.call("box", Vector3(0.22, 0.04, 0.06), Vector3(0, 0, -0.1), grip)
					add.call("box", Vector3(0.07, 0.03, 0.85), Vector3(0, 0, -0.55), metal)
	return root


static func _weapon_mat(c: Color, metallic: float, rough: float, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metallic
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m
