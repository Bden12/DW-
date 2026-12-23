class_name FirstlightDell
extends FieldArea
## Firstlight Dell (step 448, docs/PLAN-first-ten.md row T1): the small bowl of meadow above the camp where a new game
## begins. A star lands, you come up out of its crater, and one road leads north through a clearing to the camp:
##   the crater (X) -> Pell's spot (N) -> the clearing by the tarn (both taught fights) -> the lantern road -> E
## About 65 m from the crater to E, one way through. A one-off place like the Long Wager's arena: it is in no portal
## list and rolls none of a field's events, hunts, Rampagers or bounties. The ground of the crater is its own mesh (a
## bowl with a raised rim), cut into the flat field; its colours come from the same ground material, so there is no seam.
## Night at the crater, first light at the road: `dawn_at` gives the blend for `WorldLook.apply_dell`.

const ID := &"firstlight_dell"
const NAME := "Firstlight Dell"
## x = the crater's own ground, X = its centre, E = where the road leaves for the camp (the rows past it are only seen).
const MAP := [
	"########...,,,#",
	"#######...,..##",
	"######...,.####",
	"######..E.#####",
	"#####..,..#####",
	"####...,..#####",
	"###T....,...###",
	"##s~~s..,....##",
	"##~~~s..,...T##",
	"##s~~s.,.....##",
	"###....,....###",
	"####...N..#####",
	"####...,..#####",
	"###....,...####",
	"###..xxxxx..###",
	"###..xxxxx..###",
	"###..xxXxx.####",
	"###..xxxxx..###",
	"####.xxxxx.####",
	"####.......####",
	"######...######",
]
const ORIGIN_COL := 7
const TOP_Z := 1200.0
## The crater's shape (m): the bowl's floor below the meadow, the rim's radius and height, where the rim meets the field.
## At LIP_R the bowl's side breaks off in a ledge LIP high: too steep to walk, an easy jump (the first one you make).
const DEPTH := 1.7
const LIP_R := 5.3
const LIP := 0.8
const RIM_R := 6.4
const RIM_H := 0.75
const FOOT_R := 11.0
const PATCH := 25.0          # the square of ground it replaces (the 5 x 5 x cells)
const PATCH_STEP := 0.25
## Grass lies flat, blown outward, from the rim to here.
const BLOWN_R := 19.0
const STAR := Color(0.36, 0.74, 1.0)
const LANTERN := Color(1.0, 0.68, 0.32)
## Render layer only the crater's ground is on besides the usual one, so the scorch never paints whoever stands in it.
const SCORCH_LAYER := 1 << 9

var star_at := Vector3.ZERO
var pell_at := Vector3.ZERO
var exit_at := Vector3.ZERO
## The middle of the clearing by the tarn, where the fights are.
var clearing_at := Vector3.ZERO
var star_light: OmniLight3D
var lanterns: Array[Vector3] = []
var _dent := FastNoiseLite.new()
## What the star made (its ground, crystals, scorch, thrown rock, light), and the plain meadow shown before it lands.
var _star_things: Array = []
var _before: MeshInstance3D


func _init() -> void:
	name = "FirstlightDell"
	theme = SaltmereFlats.THEME.duplicate()
	theme.merge({
		"grass": Color(0.25, 0.4, 0.2), "dry": Color(0.42, 0.47, 0.27), "tuft": Color(0.34, 0.5, 0.26),
		"cliff_grass": Color(0.26, 0.4, 0.2), "flower_share": 0.5, "cliff_tree_share": 0.5,
		"flowers": [Color(0.95, 0.95, 0.9), Color(0.7, 0.8, 1.0), Color(0.86, 0.78, 0.98)],
	}, true)
	rng.seed = 448
	_dent.seed = 448
	_dent.frequency = 0.16


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


func build() -> void:
	super()
	var gulls := get_node_or_null("Gulls")   # nothing circles over the tarn at night
	if gulls:
		gulls.free()


# --- None of a field's own business --------------------------------------------------------------

func _roll_events() -> void:
	pass


func _roll_hunt() -> void:
	pass


func _roll_rampager() -> void:
	pass


func _place_bounty_post() -> void:
	pass


# --- Light ------------------------------------------------------------------------------------------

## How far the night has turned to dawn for someone standing at `at`: 0 up to Pell's spot, 1 at the road's end.
func dawn_at(at: Vector3) -> float:
	return smoothstep(pell_at.z, exit_at.z, at.z) if pell_at.z < exit_at.z \
		else 1.0 - smoothstep(exit_at.z, pell_at.z, at.z)


# --- The crater ----------------------------------------------------------------------------------------

func arrival_point() -> Vector3:
	return star_at + Vector3(0, ground_y(star_at.x, star_at.z) + 0.1, 0)


## The walkable ground's height: 0 on the meadow, the bowl and its rim round the star.
func ground_y(x: float, z: float) -> float:
	var v := Vector2(x - star_at.x, z - star_at.z)
	var d := v.length()
	if d >= FOOT_R:
		return 0.0
	var ragged := _dent.get_noise_2d(x, z)
	var h: float
	if d < RIM_R:
		var ledge := smoothstep(LIP_R - 0.12, LIP_R + 0.16, d + ragged * 0.5)
		h = lerpf(-DEPTH, RIM_H - LIP, pow(d / RIM_R, 2.1)) + LIP * ledge
	else:
		var k := 1.0 - (d - RIM_R) / (FOOT_R - RIM_R)
		h = RIM_H * k * k * (3.0 - 2.0 * k)
	return h + ragged * 0.45 * smoothstep(FOOT_R, RIM_R, d) * smoothstep(0.0, 4.0, d)


func _grounded(c: int, r: int) -> bool:
	return super(c, r) and not layout.at(c, r) in ["x", "X"]


## The crystal crown is solid on every side of the star but the north: routes leave that way.
func _nav_blocked(cell: Vector2i) -> bool:
	var k := cell - layout.cell_of(star_at)
	return super(cell) or (k != Vector2i.ZERO and k != Vector2i(0, -1) and absi(k.x) <= 1 and absi(k.y) <= 1)


## The path runs on through Pell's spot.
func _on_track(c: int, r: int) -> bool:
	return layout.at(c, r) == "N" or super(c, r)


## Nothing the field scatters (stones, flowers) lands in the crater, whose ground isn't flat.
func _clear(p: Vector3, radius: float) -> bool:
	return Vector2(p.x - star_at.x, p.z - star_at.z).length() > FOOT_R and super(p, radius)


func surface_at(p: Vector3) -> String:
	return "dirt" if Vector2(p.x - star_at.x, p.z - star_at.z).length() < RIM_R + 1.5 else super(p)


func _build_ground() -> void:
	star_at = layout.center_v(layout.find("X")[0])
	pell_at = layout.center_v(layout.find("N")[0])
	exit_at = layout.center_v(layout.find("E")[0])
	clearing_at = layout.center_v(Vector2i(8, 8))
	super()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(PATCH / PATCH_STEP)
	for iz in n + 1:
		for ix in n + 1:
			var x := star_at.x - PATCH * 0.5 + ix * PATCH_STEP
			var z := star_at.z - PATCH * 0.5 + iz * PATCH_STEP
			var e := PATCH_STEP
			st.set_normal(Vector3(ground_y(x - e, z) - ground_y(x + e, z), 2.0 * e, ground_y(x, z - e) - ground_y(x, z + e)).normalized())
			st.add_vertex(Vector3(x, ground_y(x, z), z))
	for iz in n:
		for ix in n:
			var a := iz * (n + 1) + ix
			for i in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(i)
	var mesh := st.commit()
	var body := StaticBody3D.new()
	body.name = "Crater"
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	# The field's ground without its scattered stones: stretched down the bowl they read as pale discs.
	mi.material_override = _ground_like((_ground_mat() as ShaderMaterial).get_shader_parameter("field_mask"))
	mi.layers = 1 | SCORCH_LAYER
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_trimesh_shape()
	body.add_child(cs)
	add_child(body)
	_map_rect(star_at, Vector2(PATCH, PATCH), "field")


## The field's paint with bare earth in the crater and thrown out of it in streaks.
func _paint_mask(b: Rect2) -> ImageTexture:
	var img := super(b).get_image()
	for y in img.get_height():
		for x in img.get_width():
			var v := Vector2(b.position.x + x + 0.5 - star_at.x, b.position.y + y + 0.5 - star_at.z)
			var d := v.length()
			if d > BLOWN_R:
				continue
			var ray := pow(0.5 + 0.5 * _dent.get_noise_2d(v.angle() * 34.0, 7.0), 1.6)
			var earth := 1.0 - smoothstep(RIM_R + 0.8, lerpf(RIM_R + 2.4, BLOWN_R - 2.0, ray), d)
			var px := img.get_pixel(x, y)
			px.r = maxf(px.r, earth)
			img.set_pixel(x, y, px)
	return ImageTexture.create_from_image(img)


# --- What stands in it -----------------------------------------------------------------------------------

func _populate() -> void:
	_keep.append(pell_at)


func _grass_ok(at: Vector3) -> bool:
	return Vector2(at.x - star_at.x, at.z - star_at.z).length() > BLOWN_R


func _build_dressing() -> void:
	_road_lanterns()
	_flush()   # everything the star didn't bring, in its own batches
	var first := get_child_count()
	_scorch()
	_crystals()
	_blown_grass()
	_thrown()
	_flush()
	_star_dust()
	_star_things = get_children().slice(first)
	_star_things.append(get_node("Crater"))
	_fireflies()


## False: the meadow as it lay before the star came down (Opening shows it for the fall). True: the crater.
func set_landed(on: bool) -> void:
	for n in _star_things:
		if n is Node3D:
			n.visible = on
	if on and _before:
		_before.queue_free()
		_before = null
	elif not on and _before == null:
		_before = MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(PATCH, PATCH)
		_before.mesh = pm
		_before.material_override = _ground_like(super._paint_mask(layout.bounds()))
		_before.position = star_at
		add_child(_before)


## The field's ground material without its scattered stones, over `mask`.
func _ground_like(mask: Texture2D) -> ShaderMaterial:
	var b := layout.bounds()
	return EnvMaterials.shader_material(EnvMaterials.GROUND, {"grass_color": theme.grass, "dry_color": theme.dry,
		"earth_color": theme.earth, "sand_color": theme.sand, "use_mask": 1.0, "path_amount": 0.0, "pebbles": 0.0,
		"field_mask": mask, "mask_rect": Vector4(b.position.x, b.position.y, b.size.x, b.size.y)})


## Burnt earth and glowing cracks, drawn onto the crater's ground alone.
func _scorch() -> void:
	const PX := 512
	const HOT := 13.0   # m across the cracked middle
	var cells := FastNoiseLite.new()
	cells.seed = 12
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cells.frequency = 0.62
	var burnt := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	var glow := Image.create(PX, PX, false, Image.FORMAT_RGBA8)
	for y in PX:
		for x in PX:
			var uv := Vector2(x, y) / PX - Vector2(0.5, 0.5)
			var v := uv * PATCH
			var d := v.length() + _dent.get_noise_2d(v.x * 3.0, v.y * 3.0) * 1.2
			var ray := 0.5 + 0.5 * _dent.get_noise_2d(v.angle() * 40.0, 31.0)
			burnt.set_pixel(x, y, Color(0.05, 0.05, 0.075, 0.72 * (1.0 - smoothstep(1.5, lerpf(4.5, 9.5, ray), d))))
			v = uv * HOT
			d = v.length()
			var bend := Vector2(_dent.get_noise_2d(v.x * 6.0, v.y * 6.0), _dent.get_noise_2d(v.x * 6.0 + 50.0, v.y * 6.0)) * 0.5
			var edge := cells.get_noise_2d(v.x + bend.x, v.y + bend.y) + 1.0   # 0 on the line between two cells
			var heat := 1.0 - smoothstep(0.6, 5.8, d)
			var line := 1.0 - smoothstep(0.02, 0.05 + 0.16 * heat, edge)
			var c := STAR.lerp(Color.WHITE, heat * heat * 0.25) * (line * heat + 0.1 * heat * heat)
			glow.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
	_decal("Scorch", PATCH - 0.2, burnt, null)
	_decal("Cracks", HOT, null, glow)
	star_light = OmniLight3D.new()
	star_light.name = "StarLight"
	star_light.light_color = STAR
	star_light.light_energy = 9.0
	star_light.omni_range = 26.0
	star_light.omni_attenuation = 1.1
	star_light.shadow_enabled = true
	star_light.position = star_at + Vector3(0, 2.6, 0)
	add_child(star_light)


func _decal(id: String, across: float, paint: Image, glow: Image) -> void:
	var decal := Decal.new()
	decal.name = id
	decal.size = Vector3(across, 8.0, across)
	decal.position = star_at
	if paint:
		paint.generate_mipmaps()
		decal.texture_albedo = ImageTexture.create_from_image(paint)
	if glow:
		glow.generate_mipmaps()
		decal.texture_emission = ImageTexture.create_from_image(glow)
		decal.emission_energy = 2.4
	decal.upper_fade = 0.0001
	decal.lower_fade = 0.0001
	decal.cull_mask = SCORCH_LAYER
	add_child(decal)


## Star crystal: a crown round the place you wake, leaning out, open to the north (the way on) and low to the south
## (the camera's side); smaller ones up the bowl and a few flung toward the road.
func _crystals() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.62, 1.0)
	mat.vertex_color_use_as_albedo = true   # each face its own shade (_crystal_mesh), so it reads as cut
	mat.roughness = 0.16
	mat.emission_enabled = true
	mat.emission = Color(0.1, 0.42, 0.95)
	mat.emission_energy_multiplier = 0.45
	for i in 15:
		var a := TAU * i / 15.0 + rng.randf_range(-0.12, 0.12)
		var out := Vector3(sin(a), 0, cos(a))   # a = 0 points south
		if out.z < -0.82:
			continue
		var tall := lerpf(2.5, 0.8, smoothstep(-0.3, 0.8, out.z)) * rng.randf_range(0.75, 1.2)
		_crystal(star_at + out * rng.randf_range(2.3, 3.2), tall, out, rng.randf_range(0.25, 0.55), mat, true)
		if rng.randf() < 0.7:
			_crystal(star_at + out.rotated(Vector3.UP, 0.2) * rng.randf_range(2.9, 3.9), tall * 0.5, out, 0.6, mat, false)
	for i in 26:
		var a := rng.randf() * TAU
		var out := Vector3(sin(a), 0, cos(a))
		_crystal(star_at + out * rng.randf_range(4.2, 13.5), rng.randf_range(0.2, 0.65), out, rng.randf_range(0.2, 0.9), mat, false)


func _crystal(at: Vector3, tall: float, out: Vector3, lean: float, mat: Material, solid: bool) -> void:
	at.y = ground_y(at.x, at.z) - 0.1 * tall
	var wide := tall * rng.randf_range(0.17, 0.24)
	var turned := Basis(out.cross(Vector3.DOWN).normalized(), lean) * Basis(Vector3.UP, rng.randf() * TAU)
	_add("star_crystal", _crystal_mesh(), mat, Transform3D(turned * Basis.from_scale(Vector3(wide, tall, wide)), at))
	_count("star_crystal")
	if solid:
		_solid_cylinder(at + out * tall * 0.2, maxf(wide, 0.25), tall * 0.8)


## A six-sided crystal, 1 m tall and 1 m in radius, flat faces, its point off centre.
static func _crystal_mesh() -> Mesh:
	if _meshes.has("star_crystal"):
		return _meshes["star_crystal"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var tip := Vector3(0.25, 1.0, 0.1)
	for i in 6:
		var p := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
		var q := Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0))
		var hp := p * 0.82 + Vector3(0, 0.62 + 0.1 * (i % 2), 0)
		var hq := q * 0.82 + Vector3(0, 0.62 + 0.1 * ((i + 1) % 2), 0)
		var shade: float = [0.2, 0.62, 0.32, 0.8, 0.26, 0.5][i]
		var pts := [p, q, hp, q, hq, hp, hp, hq, tip]   # clockwise from outside
		for j in pts.size():
			st.set_color(Color.WHITE * (minf(shade + 0.3, 1.0) if j >= 6 else shade))   # the point catches more light
			st.add_vertex(pts[j])
	st.generate_normals()
	_meshes["star_crystal"] = st.commit()
	return _meshes["star_crystal"]


## Grass pressed flat and combed outward by the landing, standing up again the farther out it grows.
func _blown_grass() -> void:
	var foliage := EnvMaterials.foliage(Color.WHITE, 0.14, 0.85)
	for i in 900:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf_range(pow(RIM_R + 1.6, 2.0), pow(BLOWN_R, 2.0)))
		var out := Vector3(sin(a), 0, cos(a))
		var at := star_at + out * d
		var cell := layout.cell_of(at)
		if not walkable(cell.x, cell.y) or _on_track(cell.x, cell.y):
			continue
		var near := 1.0 - smoothstep(RIM_R + 1.0, BLOWN_R, d)
		if rng.randf() < near * 0.75:
			continue
		at.y = ground_y(at.x, at.z)
		var s := rng.randf_range(0.7, 1.15)
		var turned := Basis(out.cross(Vector3.DOWN).normalized(), near * 1.15) * Basis(Vector3.UP, rng.randf() * TAU)
		_add("tuft", _tuft_for(rng.randi()), foliage, Transform3D(turned * Basis.from_scale(Vector3(s, s, s)), at),
			(theme.tuft as Color).lerp(theme.dry, near * 0.5).lightened(rng.randf_range(-0.1, 0.1)))
		_count("blown_tuft")


## Clods and rocks thrown out of the ground, and two trees knocked flat, pointing away from the star.
func _thrown() -> void:
	var rock := EnvMaterials.cliff(theme.rock, theme.strata, theme.cliff_grass)
	for i in 22:
		var a := rng.randf() * TAU
		if cos(a) < -0.86:
			continue   # the way north stays clear
		var at := star_at + Vector3(sin(a), 0, cos(a)) * rng.randf_range(RIM_R - 0.4, RIM_R + 3.2)
		at.y = ground_y(at.x, at.z) - 0.08
		_boulder(at, 0 if rng.randf() < 0.8 else 1, rock)
	for a in [-2.15, 1.95]:
		var out := Vector3(sin(a), 0, cos(a))
		_felled_tree(star_at + out * (RIM_R + 3.4), out)


func _felled_tree(at: Vector3, out: Vector3) -> void:
	var id: StringName = FieldKit.TREES[0]
	var trunk := FieldKit.part(id, "bark")
	var crown := FieldKit.part(id, "leaf")
	if trunk == null or crown == null:
		return
	at.y = ground_y(at.x, at.z) + 0.25
	var xf := Transform3D(Basis(out.cross(Vector3.DOWN).normalized(), PI * 0.47) * Basis.from_scale(Vector3.ONE * 1.05), at)
	_add("trunk", trunk, EnvMaterials.bark(theme.bark), xf)
	_add("canopy", crown, EnvMaterials.foliage(Color.WHITE, 0.03), xf, (theme.leaves[0] as Color).darkened(0.1))
	_solid_box(at + out * 1.7 + Vector3(0, 0.1, 0), Vector3(0.6, 0.9, 3.6), atan2(out.x, out.z))
	_count("felled_tree")


## The villagers' lanterns: warm against the star's blue, one by one up the road.
func _road_lanterns() -> void:
	for spot in [[11, -1], [8, 1], [5, -1], [3, 1], [1, -1]]:
		var row: int = spot[0]
		var col := 0
		for c in layout.width:
			if _on_track(c, row) or layout.at(c, row) in ["N", "E"]:
				col = c
				break
		var at := layout.center(col, row) + Vector3(spot[1] * 2.7, 0, rng.randf_range(-0.8, 0.8))
		_lantern(at, -float(spot[1]))
		lanterns.append(at)


func _lantern(at: Vector3, side: float) -> void:
	var wood := EnvMaterials.bark(theme.bark)
	var iron := EnvMaterials.flat(Color(0.12, 0.12, 0.13))
	var lit := EnvMaterials.flat(LANTERN, LANTERN, 2.4, 0.5)
	_mesh_box("lantern_wood", wood, at + Vector3(0, 1.2, 0), Vector3(0.14, 2.4, 0.14))
	_mesh_box("lantern_wood", wood, at + Vector3(side * 0.3, 2.3, 0), Vector3(0.75, 0.1, 0.1))
	var hang := at + Vector3(side * 0.58, 1.92, 0)
	_mesh_box("lantern_iron", iron, hang + Vector3(0, 0.23, 0), Vector3(0.3, 0.06, 0.3))
	_mesh_box("lantern_iron", iron, hang - Vector3(0, 0.2, 0), Vector3(0.28, 0.05, 0.28))
	_mesh_box("lantern_lit", lit, hang, Vector3(0.2, 0.34, 0.2))
	_solid_cylinder(at, 0.14, 2.4)
	var light := OmniLight3D.new()
	light.light_color = LANTERN
	light.light_energy = 1.7
	light.omni_range = 7.5
	light.position = hang + Vector3(0, -0.1, 0)
	add_child(light)


## Star dust lifting out of the crater.
func _star_dust() -> void:
	var dust := []
	for i in 46:
		var a := rng.randf() * TAU
		var at := star_at + Vector3(sin(a), 0, cos(a)) * sqrt(rng.randf()) * 8.0
		dust.append({"at": at + Vector3(0, ground_y(at.x, at.z) + rng.randf_range(0.5, 4.5), 0),
			"size": rng.randf_range(0.05, 0.11), "extent": rng.randf_range(0.5, 1.4), "speed": rng.randf_range(0.5, 1.0)})
	_specks("StarDust", dust, Color(0.6, 0.86, 1.0), 2.4)
	counts["ambient_mote"] = dust.size()


func _fireflies() -> void:
	var flies := []
	for r in range(1, 13):
		for c in layout.width:
			if walkable(c, r) and rng.randf() < 0.45:
				flies.append({"at": layout.center(c, r) + Vector3(rng.randf_range(-2.4, 2.4), rng.randf_range(0.5, 1.7), rng.randf_range(-2.4, 2.4)),
					"size": rng.randf_range(0.08, 0.13), "extent": rng.randf_range(0.6, 1.6), "speed": rng.randf_range(0.6, 1.1)})
	_specks("Fireflies", flies, Color(0.95, 0.95, 0.45), 2.4)
	counts["ambient_mote"] += flies.size()


func _specks(id: String, items: Array, color: Color, emit: float) -> void:
	var m := AmbientLife.batch(self, id, AmbientLife.MOTE, items, color, 3.0, emit, rng)
	if m:
		m.material_override = EnvMaterials.shader_material(AmbientLife.SHADER,
			{"kind": AmbientLife.MOTE, "color": color, "emit": emit, "soft": 1.0})
