// A holo sign (GDD 21 §2 C2): the sign's face (drawn once into a texture in the UiStyle palette)
// projected as light: scanlines that drift up, a soft flicker, a brighter edge, faded toward the
// emitter at the bottom. Unshaded and lit by itself, so it reads at night and in shade alike.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D face : source_color, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.45, 0.9, 1.0);
uniform float energy = 1.4;
uniform float seed = 0.0;

void fragment() {
	vec4 f = texture(face, UV);
	float t = TIME + seed * 7.3;
	float scan = 0.82 + 0.18 * sin((UV.y * 90.0 - t * 2.5));
	float band = smoothstep(0.0, 0.08, fract(UV.y * 1.2 - t * 0.12)) * 0.12 + 0.88;
	float flick = 0.94 + 0.06 * sin(t * 23.0) * sin(t * 3.1);
	// A thin frame of light round the panel, in the sign's colour.
	vec2 e = min(UV, 1.0 - UV);
	float edge = 1.0 - smoothstep(0.0, 0.025, min(e.x * 0.35, e.y));
	vec3 col = f.rgb * scan * band * flick + tint * edge * 0.8;
	ALBEDO = col;
	EMISSION = col * (energy - 1.0);
	ALPHA = clamp(max(f.a * 0.92, edge * 0.7) * flick, 0.0, 1.0);
}
