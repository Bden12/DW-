// The camp Realm Portal's aether sheet (GDD 21 §2 C3): a disc of soft blue light (friendly) that
// turns slowly inward, brighter at the rim, thin at the centre. On a quad: the circle is cut out.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform vec3 tint : source_color = vec3(0.35, 0.68, 1.0);
uniform float energy = 1.0;

void fragment() {
	vec2 p = UV - 0.5;
	float r = length(p) * 2.0;
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float t = TIME;
	float swirl = sin(a * 5.0 + r * 9.0 - t * 1.6) * 0.5 + 0.5;
	float swirl2 = sin(a * 3.0 - r * 6.0 + t * 1.1) * 0.5 + 0.5;
	float rim = smoothstep(0.55, 0.98, r) * (1.0 - smoothstep(0.98, 1.0, r));
	float body = (0.38 + 0.4 * swirl * swirl2) * (1.0 - smoothstep(0.96, 1.0, r));
	ALBEDO = tint * (0.55 + 0.6 * swirl * swirl2 + rim * 0.8) * energy;
	ALPHA = clamp(body + rim * 0.7, 0.0, 0.85);
}
