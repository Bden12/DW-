class_name EnvMaterials
## Shared, cached environment materials (stone, flagstone, water, plain colours) so a dungeon's
## hundreds of pieces use a handful of materials. Colours come from a dungeon's dressing theme.

const FLAGSTONE := "res://scripts/visuals/shaders/flagstone.gdshader"
const STONE_WALL := "res://scripts/visuals/shaders/stone_wall.gdshader"
const WATER := "res://scripts/visuals/shaders/water.gdshader"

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


static func flagstone(stone: Color, moss: Color, moss_amount: float = 0.5) -> ShaderMaterial:
	return shader_material(FLAGSTONE, {"stone_color": stone, "moss_color": moss, "moss_amount": moss_amount})


static func stone_wall(stone: Color, moss: Color, vein: Color, wall_top: float, vein_share: float = 0.04) -> ShaderMaterial:
	return shader_material(STONE_WALL, {"stone_color": stone, "moss_color": moss, "vein_color": vein,
		"wall_top": wall_top, "vein_share": vein_share})


static func water(deep: Color, shallow: Color) -> ShaderMaterial:
	return shader_material(WATER, {"deep_color": deep, "shallow_color": shallow})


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
