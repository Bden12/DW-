class_name WaterSplash
extends RefCounted
## The Spout Pup's blast (step 51): a wobbling blob of water that flies in an arc trailing
## droplets (`blob`), and the splash where it lands (`splash`): a crown of water thrown up and out,
## a central spout, a shock ring racing across the floor and a foam ring that lingers and fades.

const BLOB_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;
uniform float wob = 0.0;
uniform vec3 deep = vec3(0.08, 0.42, 0.85);
uniform vec3 pale = vec3(0.96, 0.99, 1.0);
void vertex() {
	float w = sin(VERTEX.y * 7.0 + TIME * 22.0) * 0.07 + sin(VERTEX.x * 6.0 - TIME * 17.0) * 0.06;
	VERTEX += NORMAL * w * (1.0 + wob);
}
void fragment() {
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.7);
	ALBEDO = mix(deep, pale, clamp(fr * 1.1, 0.0, 1.0));
	ALPHA = 0.8 + 0.2 * fr;
}
"""

const RING_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float p = 0.0;      // 0..1 over the splash's life
uniform float fade = 1.0;
uniform vec3 foam_col = vec3(0.55, 0.82, 1.0);
uniform vec3 crest_col = vec3(1.0);
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float nz(vec2 q) {
	vec2 i = floor(q); vec2 f = fract(q); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float ang = atan(c.y, c.x);
	float front = 0.2 + 0.8 * (1.0 - pow(1.0 - p, 2.2));        // the ring races out and slows
	float band = smoothstep(0.16, 0.0, abs(r - front));           // the shock ring
	float foam = smoothstep(front + 0.05, front - 0.5, r) * (1.0 - smoothstep(front - 0.5, front - 0.05, r) * 0.0);
	vec2 fq = vec2(cos(ang), sin(ang)) * r * 5.0 + vec2(p * 2.0);
	float lace = 0.6 * nz(fq) + 0.4 * nz(fq * 2.3 + 5.0);
	float froth = foam * smoothstep(0.5, 0.75, lace) * 0.6 * smoothstep(1.0, 0.7, r);
	float a = clamp(band * 0.95 + froth, 0.0, 1.0) * fade * smoothstep(1.0, 0.9, r);
	ALBEDO = mix(foam_col, crest_col, clamp(band + froth, 0.0, 1.0));
	ALPHA = a;
}
"""

## Step 391: the same splash in another liquid: [deep, pale, drops]. The Gloam Matriarch's mud and venom.
const WATER := [Color(0.08, 0.42, 0.85), Color(0.96, 0.99, 1.0), Color(0.95, 0.99, 1.0)]
const MUD := [Color(0.16, 0.13, 0.06), Color(0.42, 0.38, 0.2), Color(0.3, 0.26, 0.13)]
const VENOM := [Color(0.2, 0.5, 0.05), Color(0.8, 1.0, 0.4), Color(0.6, 0.9, 0.25)]

static var _blob_shader: Shader
static var _ring_shader: Shader


## A blob of water from `from` to `at` over `time`, in an arc, trailing droplets. Frees itself.
static func blob(parent: Node, from: Vector3, at: Vector3, time: float, look: Array = WATER, size: float = 1.0) -> void:
	if _blob_shader == null:
		_blob_shader = Shader.new()
		_blob_shader.code = BLOB_SHADER
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = from
	var mat := ShaderMaterial.new()
	mat.shader = _blob_shader
	mat.set_shader_parameter("deep", look[0])
	mat.set_shader_parameter("pale", look[1])
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.6 * size
	s.height = 1.2 * size
	s.radial_segments = 24
	s.rings = 12
	m.mesh = s
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	var trail := _drops(40, 0.7, 0.35 * size, 0.5, 8.0, false, look[2])
	trail.emitting = true
	root.add_child(trail)
	var tw := root.create_tween()
	tw.tween_method(func(k: float):
		var p := from.lerp(at, k)
		p.y = lerpf(from.y, 0.3, k) + sin(k * PI) * 4.5
		var ahead := from.lerp(at, minf(k + 0.03, 1.0))
		ahead.y = lerpf(from.y, 0.3, minf(k + 0.03, 1.0)) + sin(minf(k + 0.03, 1.0) * PI) * 4.5
		root.global_position = p
		var v := ahead - p
		if v.length() > 0.001:
			m.look_at_from_position(p, p + v, Vector3.UP)
		m.scale = Vector3(1.0, 1.0, 1.0 + 0.25 * sin(k * PI)), 0.0, 1.0, time)
	tw.tween_callback(root.queue_free)


## The splash at `at`, `radius` wide (the landing circle).
static func splash(parent: Node, at: Vector3, radius: float, look: Array = WATER) -> void:
	if _ring_shader == null:
		_ring_shader = Shader.new()
		_ring_shader.code = RING_SHADER
	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = Vector3(at.x, 0.06, at.z)
	var mat := ShaderMaterial.new()
	mat.shader = _ring_shader
	if look != WATER:
		mat.set_shader_parameter("foam_col", look[0])
		mat.set_shader_parameter("crest_col", look[1])
	var disc := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * radius * 2.3
	disc.mesh = q
	disc.material_override = mat
	disc.rotation.x = -PI * 0.5
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	# The crown: droplets thrown up and out all round; the spout: a taller, tighter column; the
	# fine mist that hangs after.
	for spec in [[110, 1.0, 0.55, 5.0, 9.0, 62.0, 0.0], [44, 1.2, 0.6, 9.0, 13.0, 14.0, 0.0],
			[90, 0.6, 0.18, 3.0, 7.0, 80.0, 0.0]]:
		var d := _drops(spec[0], spec[1], spec[2], spec[3], spec[4], true, look[2])
		(d.process_material as ParticleProcessMaterial).spread = spec[5]
		(d.process_material as ParticleProcessMaterial).emission_sphere_radius = radius * 0.22
		root.add_child(d)
		d.emitting = true
	var tw := root.create_tween()
	tw.tween_method(func(k: float):
		mat.set_shader_parameter("p", k)
		mat.set_shader_parameter("fade", 1.0 - smoothstep(0.55, 1.0, k)), 0.0, 1.0, 0.9)
	tw.tween_interval(0.8)
	tw.tween_callback(root.queue_free)


## White spray quads. `burst`: all at once (a splash); otherwise a steady trail.
static func _drops(amount: int, life: float, quad: float, v_min: float, v_max: float, burst: bool,
		col: Color = WATER[2]) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = burst
	p.explosiveness = 0.95 if burst else 0.0
	p.emitting = false
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = GroundFx.soft_texture()
	qm.material = m
	p.draw_pass_1 = qm
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.2
	pm.direction = Vector3.UP if burst else Vector3.ZERO
	pm.spread = 180.0 if not burst else 60.0
	pm.initial_velocity_min = v_min * (1.0 if burst else 0.15)
	pm.initial_velocity_max = v_max * (1.0 if burst else 0.3)
	pm.gravity = Vector3(0, -14.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(col, 0.0), Color(col, 0.95), Color(col.darkened(0.12), 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	return p
