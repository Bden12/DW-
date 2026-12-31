class_name EnvMaterials
## Shared, cached environment materials (stone, flagstone, water, plain colours) so a dungeon's
## hundreds of pieces use a handful of materials. Colours come from a dungeon's dressing theme.

const FLAGSTONE := "res://scripts/visuals/shaders/flagstone.gdshader"
const STONE_WALL := "res://scripts/visuals/shaders/stone_wall.gdshader"
const ROOT_FLOOR := "res://scripts/visuals/shaders/root_floor.gdshader"
const WATER := "res://scripts/visuals/shaders/water.gdshader"
const CLIFF := "res://scripts/visuals/shaders/cliff.gdshader"
const GROUND := "res://scripts/visuals/shaders/ground.gdshader"
const FOLIAGE := "res://scripts/visuals/shaders/foliage.gdshader"
const TECH_PANEL := "res://scripts/visuals/shaders/tech_panel.gdshader"
const MONOLITH := "res://scripts/visuals/shaders/monolith.gdshader"
const VOID := "res://scripts/visuals/shaders/void.gdshader"
const LAB_FLOOR := "res://scripts/visuals/shaders/lab_floor.gdshader"
const BARROW_FLOOR := "res://scripts/visuals/shaders/barrow_floor.gdshader"
const STRIKE_FLOOR := "res://scripts/visuals/shaders/strike_floor.gdshader"
const NADIR_FLOOR := "res://scripts/visuals/shaders/nadir_floor.gdshader"
const BELFRY_FLOOR := "res://scripts/visuals/shaders/belfry_floor.gdshader"
const LAB_WALL := "res://scripts/visuals/shaders/lab_wall.gdshader"

const QUICKSAND := "res://scripts/visuals/shaders/quicksand.gdshader"
const SAND_SLAB := "res://scripts/visuals/shaders/sand_slab.gdshader"

static var _cache := {}


static func shader_material(path: String, params: Dictionary) -> ShaderMaterial:
	var key := path + str(params)
	if _cache.has(key):
		return _cache[key]
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	_cache[key] = m
	return m


## A dungeon door's opening: an animated void swirling back into the rock, tinted `glow`.
static func void_portal(glow: Color, aspect: float, arch_spring: float = 0.0, intensity: float = 1.0) -> ShaderMaterial:
	return shader_material(VOID, {"glow_color": glow, "aspect": aspect, "arch_spring": arch_spring, "intensity": intensity})


static func flagstone(stone: Color, moss: Color, moss_amount: float = 0.5) -> ShaderMaterial:
	return shader_material(FLAGSTONE, {"stone_color": stone, "moss_color": moss, "moss_amount": moss_amount})


static func stone_wall(stone: Color, moss: Color, vein: Color, wall_top: float, vein_share: float = 0.04,
		style: int = 0) -> ShaderMaterial:
	if style == 2:   # step 274: the Crucible's enamelled lab panels
		return shader_material(LAB_WALL, {"panel_color": stone, "moss_color": moss, "wall_top": wall_top})
	var params := {"stone_color": stone, "moss_color": moss, "vein_color": vein,
		"wall_top": wall_top, "vein_share": vein_share}
	if style != 0:
		params["style"] = style   # step 180: 1 = root-bound peat (Blightroot Hollow)
	return shader_material(STONE_WALL, params)


## The quicksand's surface (step 534): its own copy, because each room's vortex turns by itself.
static func quicksand(tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(QUICKSAND)
	m.set_shader_parameter("tint", tint)
	return m


static func sand_slab(stone: Color, sand: Color, half: Vector3, cracked: bool) -> ShaderMaterial:
	return shader_material(SAND_SLAB, {"stone": stone, "sand": sand, "half_size": half, "cracked": 1.0 if cracked else 0.0})


## Blightroot Hollow's floor (step 180): peat under a net of roots, moss and wet hollows; no tiles.
static func root_floor(earth: Color, moss: Color, root: Color, moss_amount: float = 0.5) -> ShaderMaterial:
	return shader_material(ROOT_FLOOR, {"earth_color": earth, "moss_color": moss, "root_color": root,
		"moss_amount": moss_amount})


## The Crucible's floors (step 274): lab tiles in the rooms (0), steel deck in the corridors (1).
static func lab_floor(tile: Color, moss: Color, moss_amount: float, style: int) -> ShaderMaterial:
	return shader_material(LAB_FLOOR, {"tile_color": tile, "moss_color": moss, "moss_amount": moss_amount, "style": style})


## The Sunken Belfry's floors (step 427): herringbone slate in bronze-framed bays; rooms (1) have a bell mouth inlaid in every fourth.
static func belfry_floor(slate: Color, weed: Color, style: int) -> ShaderMaterial:
	return shader_material(BELFRY_FLOOR, {"slate_color": slate, "weed_color": weed, "style": style})


## The Wether Barrow's floors (step 434): turf over chalk with fieldstones trodden into it; rooms (1) are paved, with cup-and-ring carvings.
static func barrow_floor(stone: Color, turf: Color, style: int) -> ShaderMaterial:
	return shader_material(BARROW_FLOOR, {"stone_color": stone, "turf_color": turf, "style": style})


## The Strike Floor's decks (step 438): checkerplate in the ways (0), riveted heat-stained plates with a copper bus-bar in the rooms (1).
static func strike_floor(iron: Color, rust: Color, style: int) -> ShaderMaterial:
	return shader_material(STRIKE_FLOOR, {"iron_color": iron, "rust_color": rust, "style": style})


## The Nadir's floors (step 445): night stone with silver threads in the ways (0), a sky chart cut across the rooms (1).
static func nadir_floor(stone: Color, silver: Color, style: int) -> ShaderMaterial:
	return shader_material(NADIR_FLOOR, {"stone_color": stone, "silver_color": silver, "style": style})


static func water(deep: Color, shallow: Color) -> ShaderMaterial:
	return shader_material(WATER, {"deep_color": deep, "shallow_color": shallow})


## Field areas: rock cliffs with a grass cap. style 1 (step 274, Aetherworks): concrete retaining walls.
## `relief`: the world rectangle (x, z) that gets surface relief (step 628, relief.gdshaderinc); none by default.
static func cliff(rock: Color, strata: Color, grass: Color, style: int = 0, relief := Rect2()) -> ShaderMaterial:
	var params := {"rock_color": rock, "strata_color": strata, "grass_color": grass}
	if style != 0:
		params["style"] = style
	_add_relief(params, relief)
	return shader_material(CLIFF, params)


static var _relief_tiles := {}


## The four noise tiles of relief.gdshaderinc, made once by the game and shared by ground and rock.
static func _add_relief(params: Dictionary, rect: Rect2) -> void:
	if not rect.has_area():
		return
	if _relief_tiles.is_empty():
		_relief_tiles = {"blade_bump": _noise_tile(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.03, 5.0, true),
			"blade_tone": _noise_tile(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.03, 0.0, false),
			"grit_bump": _noise_tile(FastNoiseLite.TYPE_CELLULAR, 0.035, 5.0, true),
			"grit_tone": _noise_tile(FastNoiseLite.TYPE_SIMPLEX, 0.03, 0.0, false)}
	params["relief_rect"] = Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	params.merge(_relief_tiles)


static func _noise_tile(type: FastNoiseLite.NoiseType, frequency: float, bump: float, as_normal: bool) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = type
	n.frequency = frequency
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.as_normal_map = as_normal
	if as_normal:
		t.bump_strength = bump
	t.noise = n
	return t


## Field areas: meadow with the track and sand painted by `mask` (see FieldArea), or with no
## mask, meadow worn to dirt by `path` (0..1) everywhere (the camp floor).
static func ground(grass: Color, dry: Color, earth: Color, sand: Color, mask: Texture2D = null,
		mask_rect := Rect2(), path: float = 0.0, wet: float = 0.0, relief := Rect2(), stone_tone: float = 1.0, flags: float = 0.0) -> ShaderMaterial:
	var params := {"grass_color": grass, "dry_color": dry, "earth_color": earth, "sand_color": sand,
		"use_mask": 1.0 if mask else 0.0, "path_amount": path}
	if wet > 0.0:
		params["wet"] = wet   # step 180: a swamp's mud shores, puddles and wet ruts (0 = as before)
	if mask:
		params["field_mask"] = mask
		params["mask_rect"] = Vector4(mask_rect.position.x, mask_rect.position.y, mask_rect.size.x, mask_rect.size.y)
	if stone_tone != 1.0:
		params["stone_tone"] = stone_tone
	if flags > 0.0:
		params["flags"] = flags
	_add_relief(params, relief)
	return shader_material(GROUND, params)


## Field areas: grass, reeds and leaves coloured by the mesh's vertex colours, swaying in the wind.
## up_normal 0..1: how far the surface is lit as if it faced the sky (grass blades: so thin
## blades are lit like the ground they stand in, not dark from the side).
static func foliage(tint: Color = Color.WHITE, sway: float = 0.12, up_normal: float = 0.0) -> ShaderMaterial:
	return shader_material(FOLIAGE, {"tint": tint, "sway": sway, "up_normal": up_normal})


## Tree bark: a plain lit colour shaded by the mesh's vertex colour (darker at the foot).
static func bark(color: Color) -> StandardMaterial3D:
	var key := "bark%s" % color
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	_cache[key] = m
	return m


## The Frontier Camp: alloy plating in square panels, with a few glowing aether conduits.
static func tech_panel(alloy: Color, dark: Color, glow: Color, panel_size: float = 2.0,
		glow_share: float = 0.12, glow_energy: float = 2.4, dark_share: float = 0.3) -> ShaderMaterial:
	return shader_material(TECH_PANEL, {"alloy_color": alloy, "alloy_dark": dark, "glow_color": glow,
		"panel_size": panel_size, "glow_share": glow_share, "glow_energy": glow_energy, "dark_share": dark_share})


## A plain lit colour, optionally glowing; cached by its settings.
static func flat(color: Color, emission: Color = Color.BLACK, energy: float = 0.0, roughness: float = 0.9,
		metallic: float = 0.0) -> StandardMaterial3D:
	var key := "flat%s%s%f%f%f" % [color, emission, energy, roughness, metallic]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	_cache[key] = m
	return m
