class_name WaterBeam
extends Node3D
## A jet of water across the floor (the Leviathan's wall pipes, step 51): a rounded column with
## streaks of foam racing along it (a shader, no textures), white-capped edges, a fine mist
## thrown off all along its length, droplets arcing out, and a big plume where it hits the far
## wall and a puff at the pipe's mouth. It fades over `life` seconds and frees itself.

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform float fade = 1.0;
uniform float len = 30.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float along = UV.y * len;
	vec2 q = vec2(UV.x * 18.0, along * 0.55 - TIME * 38.0);
	float s = 0.55 * n(q) + 0.3 * n(q * vec2(2.1, 1.7) + 7.0) + 0.15 * n(q * vec2(4.3, 3.1) + 3.0);
	float fr = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float foam = clamp(smoothstep(0.4, 0.75, s) + fr * 1.1, 0.0, 1.0);
	vec3 deep = vec3(0.16, 0.5, 0.85);
	vec3 col = mix(deep, vec3(0.95, 0.99, 1.0), foam);
	float ends = smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.86, UV.y);
	float rag = n(vec2(UV.x * 9.0, along * 0.9 - TIME * 55.0));
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float ragged = 1.0 - smoothstep(0.55, 0.95, edge + (rag - 0.5) * 0.7);
	float a = (0.5 + 0.4 * s + 0.25 * fr) * ends * fade * (0.35 + 0.65 * ragged);
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 0.92);
}
"""

static var _shader: Shader


static func spawn(parent: Node, start: Vector3, dir: Vector3, length: float, width: float,
		life: float = 0.6) -> WaterBeam:
	var b := WaterBeam.new()
	parent.add_child(b)
	var d := Vector3(dir.x, 0, dir.z).normalized()
	b.global_position = start + d * length * 0.5 + Vector3(0, 1.1, 0)
	b.rotation.y = atan2(-d.x, -d.z)
	b._build(length, width, life)
	return b


func _build(length: float, width: float, life: float) -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("len", length)
	var core := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = length
	cyl.radial_segments = 20
	cyl.rings = 1
	core.mesh = cyl
	core.material_override = mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.rotation.x = PI * 0.5
	core.scale = Vector3(width * 0.42, 1.0, 0.85)   # after the turn: x = width, z (up) = height
	add_child(core)
	# Mist and droplets all along the beam, then plumes at the far end and the pipe's mouth.
	add_child(_jet(Vector3(width * 0.4, 0.3, length * 0.5), 700, 1.1, 5.0, 10.0, 45.0, 1.2, life, 0.0))
	add_child(_jet(Vector3(width * 0.45, 0.2, length * 0.5), 420, 0.9, 3.0, 9.0, 85.0, 0.3, life, 0.1))
	var far := _jet(Vector3(width * 0.4, 0.2, 0.6), 160, 1.4, 7.0, 14.0, 32.0, 1.8, life * 0.8, 0.5)
	far.position = Vector3(0, -0.8, -length * 0.5 + 0.6)
	add_child(far)
	var near := _jet(Vector3(width * 0.3, 0.3, 0.4), 110, 1.1, 3.0, 8.0, 60.0, 1.5, life * 0.6, 0.0)
	near.position = Vector3(0, -0.8, length * 0.5 - 0.4)
	add_child(near)
	var tw := create_tween()
	tw.tween_method(func(k: float): mat.set_shader_parameter("fade", k), 1.0, 0.0, life).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(core, "scale:x", width * 0.15, life).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.1)
	tw.tween_callback(queue_free)


## A burst of white spray from a box (half-sizes `ext`), `amount` quads of size `quad`, thrown up
## at v_min..v_max with `spread` degrees, over `emit` seconds.
func _jet(ext: Vector3, amount: int, life: float, v_min: float, v_max: float, spread: float,
		quad: float, emit: float, delay: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.0
	p.preprocess = 0.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.speed_scale = maxf(0.2, life / maxf(emit, 0.1))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = GroundFx.soft_texture()
	q.material = m
	p.draw_pass_1 = q
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = ext
	pm.direction = Vector3.UP
	pm.spread = spread
	pm.initial_velocity_min = v_min
	pm.initial_velocity_max = v_max
	pm.gravity = Vector3(0, -11.0, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.3
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(0.97, 0.99, 1.0, 0.95), Color(0.85, 0.94, 1.0, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	p.emitting = true
	if delay > 0.0:
		p.emitting = false
		var p_ref: WeakRef = weakref(p)
		get_tree().create_timer(delay, false).timeout.connect(func():
			var pp = p_ref.get_ref()
			if pp != null:
				pp.emitting = true)
	return p
