class_name Affinity
## Elemental affinities (GDD 17 B): colour variants, a second roll separate from rank. An enemy
## with an affinity deals its element, carries its status on every blow that lands, leaves a
## field where its special lands, resists its own element and is weak to another. It looks the
## part (tinted body, a rim light, an aura and the striking joint alight) and pays ×1.5 rewards,
## with drops that lean toward the matching resistance.
##
## Colour rule (art README): blue means safe or friendly, so Frost is ice-white with a cyan rim and
## reads by its frost (white body, cold mist), never the friendly blue.

enum Kind { NONE, VENOM, EMBER, FROST, SHADE }

const NAMES := ["", "Venom", "Ember", "Frost", "Shade"]

## Per affinity:
##   element    what its blows and specials deal (and its resistance-leaning drops resist)
##   status     carried by every blow that lands (one stack)
##   field      the field its specials leave where they land, for `field_time` seconds
##   weak       the element it takes extra damage from
##   tint       body colour it shifts toward; rim the rim light; glow its eyes and core
##   aura       "drip" (falls), "spark" (rises), "mist" (drifts down), "smoke" (curls up)
const DATA := {
	Kind.VENOM: {"element": Enums.Element.DARK, "status": Enums.Status.POISON, "field": Enums.Status.POISON,
		"field_time": 4.0, "weak": Enums.Element.FIRE, "tint": Color(0.42, 0.62, 0.16),
		"rim": Color(0.55, 1.0, 0.2), "glow": Color(0.6, 1.0, 0.25), "aura": "drip"},
	Kind.EMBER: {"element": Enums.Element.FIRE, "status": Enums.Status.BURN, "field": Enums.Status.BURN,
		"field_time": 4.0, "weak": Enums.Element.WATER, "tint": Color(0.55, 0.2, 0.08),
		"rim": Color(1.0, 0.42, 0.1), "glow": Color(1.0, 0.55, 0.12), "aura": "spark"},
	Kind.FROST: {"element": Enums.Element.WATER, "status": Enums.Status.CHILL, "field": Enums.Status.CHILL,
		"field_time": 4.0, "weak": Enums.Element.FIRE, "tint": Color(0.9, 0.94, 0.96),
		"rim": Color(0.7, 0.97, 1.0), "glow": Color(0.85, 1.0, 1.0), "aura": "mist"},
	Kind.SHADE: {"element": Enums.Element.DARK, "status": Enums.Status.WEAKEN, "field": Enums.Status.WEAKEN,
		"field_time": 5.0, "weak": Enums.Element.THUNDER, "tint": Color(0.2, 0.12, 0.3),
		"rim": Color(0.62, 0.3, 1.0), "glow": Color(0.8, 0.45, 1.0), "aura": "smoke"},
}

## How much of the body colour moves toward the affinity's tint.
const TINT := 0.5
## And how far its shell, rock or spines (the accent material) go.
const ACCENT_TINT := 0.6
## Resistance to its own element, and the drop toward its weakness (RES_K = 400: ×0.8 / ×1.33).
const RES_OWN := 100.0
const RES_WEAK := -100.0
## Its specials' fields: radius by special, warning before they bite.
const FIELD_RADIUS := 2.0
const FIELD_WARN := 0.8
## A damage-over-time status a blow carries (Burn, Poison) ticks on this share of the blow, so an
## affinity adds about a third to a blow, not double.
const ON_HIT_DOT := 0.5
## A gear drop from an affinity enemy carries the matching resistance this often; a resistance or
## element chip leans to its element this often.
const LEAN_GEAR := 1.0
const LEAN_CHIP := 0.6


static func data(k: int) -> Dictionary:
	return DATA.get(k, {})


static func name_of(k: int) -> String:
	return NAMES[k] if k >= 0 and k < NAMES.size() else ""


## The chance of an affinity for one spawn: by mode, higher for Elites, certain for Super Elites.
static func chance(variant: Enums.Variant, mode: Enums.Mode) -> float:
	if variant == Enums.Variant.SUPER_ELITE:
		return Tuning.AFFINITY_SUPER
	var c: float = Tuning.AFFINITY_ODDS[mode]
	if variant == Enums.Variant.ELITE:
		c = maxf(c, Tuning.AFFINITY_ELITE)
	return c


## Rolls an affinity for a spawn. `weights` [venom, ember, frost, shade] lean it toward a region's
## theme (Tuning.AFFINITY_WEIGHTS).
static func roll(rng: RandomNumberGenerator, variant: Enums.Variant, mode: Enums.Mode,
		weights: Array = Tuning.AFFINITY_WEIGHTS.default) -> int:
	if rng.randf() >= chance(variant, mode):
		return Kind.NONE
	return pick(rng, weights)


## One affinity by weight (a forced colour pack picks once for the whole pack).
static func pick(rng: RandomNumberGenerator, weights: Array = Tuning.AFFINITY_WEIGHTS.default) -> int:
	var total := 0.0
	for w in weights:
		total += float(w)
	var r := rng.randf() * total
	for i in weights.size():
		r -= float(weights[i])
		if r < 0.0:
			return i + 1
	return Kind.VENOM


## Whether a blow really landed on `target` (its status rides only on those): it lost HP, and
## no shield, auto-block or parry stopped it. Blocking is the answer to an affinity's blows.
static func landed(target: Combatant, result: Dictionary, hp_before: float) -> bool:
	if target.hp >= hp_before or result.get("blocked", false):
		return false
	return not (result.get("guardable", false) and target.get("guarding") == true)


## Its resistances: its own element up, its weakness down.
static func apply_res(k: int, res: Array) -> void:
	var d := data(k)
	if d.is_empty():
		return
	res[d.element] += RES_OWN
	res[d.weak] += RES_WEAK


## Where a body colour goes for this affinity.
static func tint(k: int, base: Color) -> Color:
	var d := data(k)
	return base if d.is_empty() else base.lerp(d.tint, TINT)


## The element a resistance-leaning drop resists (NEUTRAL for none).
static func lean_element(k: int) -> Enums.Element:
	var d := data(k)
	return d.element if not d.is_empty() else Enums.Element.NEUTRAL


# --- Looks ----------------------------------------------------------------------------------------

static var _rim_shader: Shader
static var _dot: GradientTexture2D


## A soft round mote (particles are round puffs, not squares).
static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
		_dot.width = 32
		_dot.height = 32
	return _dot


## A fresnel rim in the affinity's colour, added on top of a material (its next pass).
static func rim_material(k: int) -> ShaderMaterial:
	if _rim_shader == null:
		_rim_shader = Shader.new()
		_rim_shader.code = """shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back;
uniform vec4 rim_color : source_color = vec4(1.0);
uniform float power = 2.6;
uniform float strength = 0.85;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
	ALBEDO = rim_color.rgb * f * strength;
	ALPHA = 1.0;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _rim_shader
	m.set_shader_parameter("rim_color", data(k).get("rim", Color.WHITE))
	return m


## Dresses a model: rim light on every tracked material, eyes and core in the affinity's glow.
static func dress_model(k: int, model: CreatureModel) -> void:
	var d := data(k)
	if d.is_empty() or model == null:
		return
	var rim := rim_material(k)
	for m in model._mats:
		var mat := m as StandardMaterial3D
		if mat == null:
			continue
		match mat.resource_name:
			"glint", "sclera", "pupil":
				continue
			"glow", "eye":
				mat.albedo_color = d.glow
				mat.emission = d.glow
				continue
			"accent":
				# Shell, rock, spines: crusted over in the affinity (frost crust, char, slime, soot).
				mat.albedo_color = mat.albedo_color.lerp(d.tint, ACCENT_TINT)
		if mat.next_pass == null:
			mat.next_pass = rim


## Particles for an affinity: the aura round the body (`joint` false) or the striking joint alight
## (`joint` true: flames, dripping venom, frost breath, smoke). World-space, so a moving joint
## leaves a trail.
static func particles(k: int, joint: bool) -> CPUParticles3D:
	var d := data(k)
	var p := CPUParticles3D.new()
	p.name = "AffinityJoint" if joint else "AffinityAura"
	var mesh := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _soft_dot()
	mesh.material = mat
	p.mesh = mesh
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var col: Color = d.rim
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.95))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16 if joint else 0.5
	match String(d.aura):
		"drip":    # venom beads that fall
			mesh.size = Vector2(0.06, 0.09)
			p.gravity = Vector3(0, -6.0, 0)
			p.direction = Vector3.DOWN
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.3
			p.lifetime = 0.6
			p.amount = 8 if joint else 10
		"spark":   # embers and flame tongues that rise
			mesh.size = Vector2(0.12, 0.16) if joint else Vector2(0.05, 0.05)
			col = Color(1.0, 0.55, 0.12) if joint else d.rim
			if joint:
				fade.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
				fade.set_color(1, Color(0.9, 0.15, 0.02, 0.0))
			p.gravity = Vector3(0, 2.5, 0)
			p.direction = Vector3.UP
			p.spread = 20.0
			p.initial_velocity_min = 0.3
			p.initial_velocity_max = 0.9
			p.lifetime = 0.45 if joint else 0.9
			p.amount = 22 if joint else 12
		"mist":    # cold breath and frost motes drifting down
			mesh.size = Vector2(0.14, 0.14) if joint else Vector2(0.05, 0.05)
			col = Color(0.92, 1.0, 1.0)
			p.gravity = Vector3(0, -0.6, 0)
			p.direction = Vector3(0, -0.2, -1) if joint else Vector3.DOWN
			p.spread = 25.0
			p.initial_velocity_min = 0.2
			p.initial_velocity_max = 0.6
			p.lifetime = 0.8 if joint else 1.4
			p.amount = 12 if joint else 14
		_:         # shade: smoke that curls up from its edges
			mesh.size = Vector2(0.2, 0.2) if joint else Vector2(0.24, 0.24)
			col = Color(0.3, 0.12, 0.45)
			p.gravity = Vector3(0, 0.6, 0)
			p.direction = Vector3.UP
			p.spread = 40.0
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.35
			p.lifetime = 0.9 if joint else 1.3
			p.amount = 10 if joint else 12
	p.color = col
	return p
