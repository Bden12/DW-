class_name WorldLook
## The approved lighting (art README §6 Lighting): the environment and sun every area shares,
## and the two looks it blends between (outdoors, the Spire's gloom). Used by TestArena and the
## title screen, so the menu's backdrop is lit exactly like the game.


static func build(parent: Node) -> Dictionary:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.08, 0.11)
	# Ambient light comes from a sky (never drawn: the camera never sees the horizon), so faces
	# turned up get the cool sky and faces turned down a dim, warm bounce off the ground, which
	# gives shapes form even in shade. Indoors it fades to a flat colour (apply_look).
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.42, 0.58, 0.8)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.84)
	sky_mat.ground_horizon_color = Color(0.5, 0.5, 0.42)
	sky_mat.ground_bottom_color = Color(0.24, 0.24, 0.18)
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_color = Color(0.55, 0.6, 0.7)
	e.ambient_light_energy = 0.6
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# ACES with a little extra contrast and colour: deeper shadows, brighter sunlit tops.
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	e.tonemap_white = 6.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.06
	# Contact shading: creatures, props and the feet of cliffs sit in the ground (Forward+).
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.2
	e.ssao_power = 1.6
	e.ssao_detail = 0.6
	e.ssao_light_affect = 0.15
	# Step 13: a haze so the far spire fades into the water, and a soft glow on emissive aether
	# (crystals, runes, veins). Glow needs the Forward+ / Mobile renderer.
	e.fog_enabled = true
	e.fog_light_color = Color(0.07, 0.13, 0.17)
	e.fog_density = 0.006
	e.fog_sky_affect = 0.0
	e.fog_aerial_perspective = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.4   # aether glows; sunlit white flowers and sand don't
	env.environment = e
	env.add_to_group(GraphicsQuality.ENV_GROUP)
	GraphicsQuality.dress_env(e)   # step 485: High leaves all of this as it is
	parent.add_child(env)
	# The sun: low enough for shadows you can read (about 48° up), from the south-west, so
	# shadows fall north-east, away from the camera and across the ground.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN_ANGLE
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.add_to_group(GraphicsQuality.SUN_GROUP)
	GraphicsQuality.dress_sun(sun)
	parent.add_child(sun)
	return {"env": e, "sun": sun}


## Outdoor light (camp and field) and the Spire's gloom, as [background, ambient colour, ambient
## energy, fog colour, fog density, sun colour, sun energy, sky share of the ambient, contrast].
## Outdoors: a warm, strong sun over cool sky light, so sunlit ground is bright and shade
## reads blue; only a light haze. The Spire: flat cool ambient and teal fog, lit by its lamps.
const OUTDOOR_LOOK := [Color(0.5, 0.58, 0.64), Color(0.62, 0.68, 0.78), 0.5, Color(0.62, 0.7, 0.78), 0.0016,
	Color(1.0, 0.9, 0.74), 1.75, 1.0, 1.12]
const DUNGEON_LOOK := [Color(0.05, 0.08, 0.11), Color(0.55, 0.6, 0.7), 0.6, Color(0.07, 0.13, 0.17), 0.006,
	Color(1.0, 1.0, 1.0), 1.1, 0.0, 1.06]


## Region 4's night (step 349, the owner's pick): a region whose `look` has `"night": true` swaps both looks for
## these and the ambient sky for NIGHT_SKY. A cool silver moon where the sun was (same angle, so shadows still read),
## indigo sky light a little stronger than the day's share so shapes keep their form, dark navy fog. Every other
## region and the camp keep the approved day look. Glow is unchanged: aether (stars, aurora, seams, glyphs) carries the night.
const NIGHT_OUTDOOR_LOOK := [Color(0.02, 0.03, 0.07), Color(0.44, 0.47, 0.62), 0.85, Color(0.05, 0.07, 0.15), 0.0016,
	Color(0.78, 0.82, 0.96), 1.15, 0.75, 1.1]
const NIGHT_DUNGEON_LOOK := [Color(0.02, 0.03, 0.07), Color(0.48, 0.5, 0.64), 0.65, Color(0.04, 0.06, 0.13), 0.005,
	Color(0.8, 0.83, 0.96), 0.95, 0.0, 1.06]
const DAY_SKY := [Color(0.42, 0.58, 0.8), Color(0.72, 0.78, 0.84), Color(0.5, 0.5, 0.42), Color(0.24, 0.24, 0.18)]
const NIGHT_SKY := [Color(0.24, 0.28, 0.44), Color(0.32, 0.35, 0.48), Color(0.2, 0.2, 0.3), Color(0.08, 0.08, 0.13)]


static func _set_sky(env: Environment, night: bool) -> void:
	if env.sky == null or not (env.sky.sky_material is ProceduralSkyMaterial):
		return
	var m := env.sky.sky_material as ProceduralSkyMaterial
	var c: Array = NIGHT_SKY if night else DAY_SKY
	m.sky_top_color = c[0]
	m.sky_horizon_color = c[1]
	m.ground_horizon_color = c[2]
	m.ground_bottom_color = c[3]


## Blends the environment between the Spire's look (0) and outdoors (1). `look` is the region's
## tint over OUTDOOR_LOOK (`RegionDef.look`, empty for Saltmere and the camp): only the fog and the
## background may change (keys `background`, `fog_color`, `fog_density`, `fog_sun_scatter`,
## `fog_height`, `fog_height_density`, and indoors `dungeon_fog_color`, `dungeon_background`); the sun,
## ambient, sky share and contrast never do.
static func apply(env: Environment, sun: DirectionalLight3D, t: float, look: Dictionary = {}) -> void:
	if env == null or sun == null:
		return
	var night: bool = look.get("night", false)
	var a := (NIGHT_DUNGEON_LOOK if night else DUNGEON_LOOK).duplicate()
	_set_sky(env, night)
	# Step 191: the region's dungeon may tint its fog and background too (Blightroot Hollow's
	# olive murk); nothing else of the dungeon light changes.
	a[0] = look.get("dungeon_background", a[0])
	a[3] = look.get("dungeon_fog_color", a[3])
	var b := (NIGHT_OUTDOOR_LOOK if night else OUTDOOR_LOOK).duplicate()
	b[0] = look.get("background", b[0])
	b[3] = look.get("fog_color", b[3])
	b[4] = look.get("fog_density", b[4])
	var k := smoothstep(0.0, 1.0, t)
	env.fog_sun_scatter = lerpf(0.0, look.get("fog_sun_scatter", 0.0), k)
	env.fog_height = look.get("fog_height", 0.0)
	env.fog_height_density = lerpf(0.0, look.get("fog_height_density", 0.0), k)
	env.background_color = (a[0] as Color).lerp(b[0], k)
	env.ambient_light_color = (a[1] as Color).lerp(b[1], k)
	env.ambient_light_energy = lerpf(a[2], b[2], k)
	env.fog_light_color = (a[3] as Color).lerp(b[3], k)
	env.fog_density = lerpf(a[4], b[4], k)
	sun.light_color = (a[5] as Color).lerp(b[5], k)
	sun.light_energy = lerpf(a[6], b[6], k)
	env.ambient_light_sky_contribution = lerpf(a[7], b[7], k)
	env.adjustment_contrast = lerpf(a[8], b[8], k)


## The Lantern Deep (step 402, GDD 20; approved by the owner: keep it): no sun and no sky. Same order as the looks above.
## A cold, faint light from overhead keeps shapes from going flat; the beetle's lamp does the rest. Used only under the
## Deep, so the approved looks stay exactly as they are.
const DEEP_LOOK := [Color(0.004, 0.005, 0.010), Color(0.50, 0.55, 0.74), 0.42, Color(0.035, 0.045, 0.085), 0.004,
	Color(0.62, 0.70, 0.95), 0.40, 0.0, 1.06]


## `biome`: the air over the approved look (step 422, DeepBiome.AIR); the Flooded Workings add nothing.
static func apply_deep(env: Environment, sun: DirectionalLight3D, biome := DeepBiome.WORKINGS) -> void:
	env.background_color = DEEP_LOOK[0]
	env.ambient_light_color = DEEP_LOOK[1]
	env.ambient_light_energy = DEEP_LOOK[2]
	env.fog_light_color = DEEP_LOOK[3]
	env.fog_density = DEEP_LOOK[4]
	env.fog_sun_scatter = 0.0
	sun.light_color = DEEP_LOOK[5]
	sun.light_energy = DEEP_LOOK[6]
	sun.shadow_enabled = false
	env.ambient_light_sky_contribution = DEEP_LOOK[7]
	env.adjustment_contrast = DEEP_LOOK[8]
	# Damp air, so the lamp has a body and its shutters throw shafts.
	env.set_meta(GraphicsQuality.DAMP, true)
	GraphicsQuality.dress_env(env)
	env.volumetric_fog_density = 0.011
	env.volumetric_fog_albedo = Color(0.75, 0.78, 0.9)
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_ambient_inject = 0.0
	var air: Array = DeepBiome.AIR[biome]
	if not air.is_empty():
		env.ambient_light_color = air[0]
		env.fog_light_color = air[1]
		env.volumetric_fog_albedo = air[2]
		env.volumetric_fog_density = air[3]


## Puts back what `apply` does not set.
static func leave_deep(env: Environment, sun: DirectionalLight3D) -> void:
	env.remove_meta(GraphicsQuality.DAMP)
	GraphicsQuality.dress_env(env)
	sun.shadow_enabled = true


## Firstlight Dell (step 448, PLAN-first-ten): the opening's night, darker than region 4's so the fallen star is the
## brightest thing in the picture, turning to a low, rosy first light by the road. Same order as the looks above. Used
## only in the dell: `apply` sets every value back, and `leave_dell` the sun's height.
const DELL_NIGHT_LOOK := [Color(0.02, 0.03, 0.07), Color(0.46, 0.50, 0.68), 1.0, Color(0.06, 0.08, 0.17), 0.0020,
	Color(0.70, 0.78, 0.98), 1.05, 0.7, 1.06]
const DELL_DAWN_LOOK := [Color(0.62, 0.54, 0.58), Color(0.64, 0.63, 0.80), 0.68, Color(0.80, 0.66, 0.68), 0.0030,
	Color(1.0, 0.82, 0.70), 1.4, 1.0, 1.08]
const DELL_DAWN_SKY := [Color(0.40, 0.48, 0.74), Color(0.88, 0.68, 0.62), Color(0.48, 0.42, 0.4), Color(0.22, 0.2, 0.2)]
const SUN_ANGLE := Vector3(-48, -38, 0)
const DELL_MOON_ANGLE := Vector3(-52, -38, 0)
const DELL_DAWN_ANGLE := Vector3(-27, -38, 0)


## `t`: 0 the night the star falls on, 1 first light (FirstlightDell.dawn_at).
static func apply_dell(env: Environment, sun: DirectionalLight3D, t: float) -> void:
	var a := DELL_NIGHT_LOOK
	var b := DELL_DAWN_LOOK
	env.background_color = (a[0] as Color).lerp(b[0], t)
	env.ambient_light_color = (a[1] as Color).lerp(b[1], t)
	env.ambient_light_energy = lerpf(a[2], b[2], t)
	env.fog_light_color = (a[3] as Color).lerp(b[3], t)
	env.fog_density = lerpf(a[4], b[4], t)
	env.fog_sun_scatter = 0.0
	env.fog_height_density = 0.0
	sun.light_color = (a[5] as Color).lerp(b[5], t)
	sun.light_energy = lerpf(a[6], b[6], t)
	sun.rotation_degrees = DELL_MOON_ANGLE.lerp(DELL_DAWN_ANGLE, t)
	env.ambient_light_sky_contribution = lerpf(a[7], b[7], t)
	env.adjustment_contrast = lerpf(a[8], b[8], t)
	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var m := env.sky.sky_material as ProceduralSkyMaterial
		m.sky_top_color = (NIGHT_SKY[0] as Color).lerp(DELL_DAWN_SKY[0], t)
		m.sky_horizon_color = (NIGHT_SKY[1] as Color).lerp(DELL_DAWN_SKY[1], t)
		m.ground_horizon_color = (NIGHT_SKY[2] as Color).lerp(DELL_DAWN_SKY[2], t)
		m.ground_bottom_color = (NIGHT_SKY[3] as Color).lerp(DELL_DAWN_SKY[3], t)


## Puts back what `apply` does not set.
static func leave_dell(sun: DirectionalLight3D) -> void:
	sun.rotation_degrees = SUN_ANGLE
