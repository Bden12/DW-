class_name GroundFx
extends RefCounted
## Shared looks for everything on the ground (GDD 14 "How hazards look and sound"): flat shapes
## drawn by ground_fx.gdshader (telegraphs, fields, hazard rings, wet stains) and small particle
## presets (sparks, steam, spray, spores). Use these so every ground effect matches.

enum Shape { CIRCLE, RECT, LINE, WEDGE }
enum Mode { FILL, CLOSING, CRAWL, STAIN }

const SHADER := preload("res://scripts/visuals/shaders/ground_fx.gdshader")
const DANGER := Color(1.0, 0.08, 0.05)
const STORM := Color(1.0, 0.92, 0.3)    # Thunder's glow (art README §2)
const SPORE := Color(0.62, 0.3, 0.85)   # Dark's violet, a little greyed
const TOXIC := Color(0.5, 0.82, 0.42)   # a toxic pool's green-violet glow: Dark poison, never red

static var _soft: GradientTexture2D
static var _fill_shader: Shader


## The same shader with depth writing on: the fill layer of an attack telegraph (see `layer`).
static func fill_shader() -> Shader:
	if _fill_shader == null:
		_fill_shader = Shader.new()
		_fill_shader.code = SHADER.code.replace("depth_draw_never", "depth_draw_always")
	return _fill_shader


## A flat shape lying at local y = `lift`. `size`: circle/wedge (radius, -), rect (half x, half z),
## line (half width, length). Returns the MeshInstance3D (its ShaderMaterial is material_override).
static func decal(p_shape: Shape, p_mode: Mode, size: Vector2, rim: Color, fill: Color,
		rim_width: float = 0.12, lift: float = 0.02, mesh: Mesh = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if mesh == null:
		var pm := PlaneMesh.new()
		match p_shape:
			Shape.RECT:
				pm.size = size * 2.0 + Vector2(0.1, 0.1)
			Shape.LINE:
				pm.size = Vector2(size.x * 2.0 + 0.1, size.y + 0.1)
				pm.center_offset = Vector3(0, 0, -size.y * 0.5)
			_:
				pm.size = Vector2.ONE * (size.x * 2.0 + 0.1)
		mesh = pm
	m.mesh = mesh
	rim = SignalPalette.map_signal(rim)
	fill = SignalPalette.map_signal(fill)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("stripes", SignalPalette.stripes())
	mat.set_shader_parameter("shape", int(p_shape))
	mat.set_shader_parameter("mode", int(p_mode))
	mat.set_shader_parameter("size", size)
	mat.set_shader_parameter("rim_color", rim)
	mat.set_shader_parameter("fill_color", fill)
	mat.set_shader_parameter("rim_width", rim_width)
	m.material_override = mat
	m.position.y = lift
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func set_param(m: MeshInstance3D, param: StringName, value: Variant) -> void:
	if m and m.material_override is ShaderMaterial:
		(m.material_override as ShaderMaterial).set_shader_parameter(param, value)


# --- Particles ----------------------------------------------------------------------------------

## A soft round sprite, shared by every preset.
static func soft_texture() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.45, Color(1, 1, 1, 0.55))
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64
	return _soft


static func _particles(amount: int, life: float, quad: float, add: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var q := QuadMesh.new()
	q.size = Vector2.ONE * quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = soft_texture()
	mat.disable_receive_shadows = true
	q.material = mat
	p.draw_pass_1 = q
	p.process_material = ParticleProcessMaterial.new()
	return p


static func _ramp(cols: Array) -> GradientTexture1D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(range(cols.size()).map(func(i): return float(i) / (cols.size() - 1)))
	g.colors = PackedColorArray(cols)
	var t := GradientTexture1D.new()
	t.gradient = g
	return t


## Little bright sparks hopping off a surface. `extents`: the box they start in (half sizes).
static func sparks(extents: Vector3, amount: int = 10) -> GPUParticles3D:
	var p := _particles(amount, 0.35, 0.09, true)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3.UP
	pm.spread = 70.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color_ramp = _ramp([Color(1, 1, 0.85, 1), Color(STORM, 0.9), Color(STORM, 0.0)])
	return p


## Slow pale wisps rising.
static func steam(radius: float, amount: int = 6, life: float = 1.8) -> GPUParticles3D:
	var p := _particles(amount, life, 0.9, false)
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.4
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0, 0.15, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.3
	pm.scale_curve = _curve(0.5, 1.6)
	pm.color_ramp = _ramp([Color(0.85, 0.9, 0.92, 0.0), Color(0.85, 0.9, 0.92, 0.28), Color(0.85, 0.9, 0.92, 0.0)])
	return p


## A burst of white water thrown up and falling back (one shot: call restart()).
static func spray(radius: float, height_speed: float = 9.0, amount: int = 36) -> GPUParticles3D:
	var p := _particles(amount, 1.1, 0.35, false)
	p.one_shot = true
	p.explosiveness = 0.85
	p.emitting = false
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.35
	pm.direction = Vector3.UP
	pm.spread = 22.0
	pm.initial_velocity_min = height_speed * 0.55
	pm.initial_velocity_max = height_speed
	pm.gravity = Vector3(0, -14.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.5
	pm.color_ramp = _ramp([Color(0.95, 0.98, 1.0, 0.85), Color(0.85, 0.93, 0.96, 0.6), Color(0.85, 0.93, 0.96, 0.0)])
	return p


## A small ring of dust kicked up by a landing (one shot: call restart()).
static func dust(radius: float) -> GPUParticles3D:
	var p := _particles(10, 0.55, 0.5, false)
	p.one_shot = true
	p.explosiveness = 0.95
	p.emitting = false
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius * 0.4
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0, -0.5, 0)
	pm.damping_min = 1.5
	pm.damping_max = 2.5
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.scale_curve = _curve(0.6, 1.5)
	pm.color_ramp = _ramp([Color(0.78, 0.72, 0.62, 0.0), Color(0.78, 0.72, 0.62, 0.35), Color(0.78, 0.72, 0.62, 0.0)])
	return p


## A low rolling cloud of spores: soft violet puffs that hug the ground up to about `height`.
static func spores(radius: float, height: float = 1.2, amount: int = 36) -> GPUParticles3D:
	var p := _particles(amount, 2.2, 1.1, false)
	p.preprocess = 1.2
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radius * 0.8
	pm.emission_ring_inner_radius = 0.0
	pm.emission_ring_height = 0.2
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.5
	pm.gravity = Vector3(0, height * 0.12, 0)
	pm.damping_min = 0.4
	pm.damping_max = 0.8
	pm.scale_min = 0.7
	pm.scale_max = 1.2
	pm.scale_curve = _curve(0.6, 1.3)
	pm.color_ramp = _ramp([Color(SPORE, 0.0), Color(SPORE.lightened(0.1), 0.75), Color(SPORE, 0.55), Color(SPORE, 0.0)])
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_speed_random = 0.3
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.12
	p.position.y = 0.35
	p.visibility_aabb = AABB(Vector3(-radius - 1, -1, -radius - 1), Vector3(radius * 2 + 2, height + 2, radius * 2 + 2))
	return p


## A short puff of spore jets straight up (one shot).
static func spore_jets(radius: float) -> GPUParticles3D:
	var p := _particles(14, 0.6, 0.35, false)
	p.one_shot = true
	p.explosiveness = 0.4
	p.emitting = false
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 4.0
	pm.color_ramp = _ramp([Color(SPORE.lightened(0.3), 0.8), Color(SPORE, 0.0)])
	return p


## Bubbles rising off a toxic pool and bursting at the top: small green glints, `rate` scales the count.
static func bubbles(radius: float, amount: int = 14) -> GPUParticles3D:
	var p := _particles(amount, 1.1, 0.22, true)
	p.preprocess = 1.0
	var pm: ParticleProcessMaterial = p.process_material
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_radius = radius
	pm.emission_ring_inner_radius = 0.0
	pm.emission_ring_height = 0.05
	pm.direction = Vector3.UP
	pm.spread = 12.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.8
	pm.gravity = Vector3(0, -0.4, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color_ramp = _ramp([Color(TOXIC, 0.0), Color(TOXIC.lightened(0.2), 0.7), Color(TOXIC, 0.0)])
	p.position.y = 0.08
	p.visibility_aabb = AABB(Vector3(-radius - 1, -1, -radius - 1), Vector3(radius * 2 + 2, 3, radius * 2 + 2))
	return p


static func _curve(a: float, b: float) -> CurveTexture:
	var c := Curve.new()
	c.max_value = maxf(a, b)
	c.add_point(Vector2(0, a))
	c.add_point(Vector2(1, b))
	var t := CurveTexture.new()
	t.curve = c
	return t
