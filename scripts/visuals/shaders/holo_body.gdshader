shader_type spatial;
// A creature shown as a hologram (step 309, the camp's trophy): rim light and rising scanlines.
render_mode unshaded, depth_draw_always, shadows_disabled, blend_mix;

uniform vec3 tint : source_color = vec3(0.3, 0.75, 1.0);
varying float wy;

void vertex() {
	wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.4);
	float scan = 0.82 + 0.18 * sin(wy * 34.0 - TIME * 4.0);
	ALBEDO = tint * (0.12 + 0.3 * clamp(dot(normalize(NORMAL), normalize(vec3(0.4, 0.8, 0.4))), 0.0, 1.0) + rim * 1.1) * scan;
	ALPHA = 0.82;
}
