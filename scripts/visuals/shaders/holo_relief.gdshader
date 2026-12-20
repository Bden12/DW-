shader_type spatial;
// The holo table's map (step 309): a round of frontier land projected as light: hills raised in the
// vertex stage, contour lines, a scan ring sweeping out, faded at the rim. Aether blue, friendly.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.3, 0.75, 1.0);
uniform float relief = 0.75;

varying float h;

float land(vec2 p) {
	float n = fbm(p * 1.9 + 4.0);
	float river = smoothstep(0.0, 0.16, abs(p.x + 0.28 * sin(p.y * 3.2)));
	float spire = exp(-dot(p - vec2(0.3, -0.45), p - vec2(0.3, -0.45)) * 70.0) * 0.9;
	return smoothstep(0.3, 0.85, n) * river * 0.75 + spire;
}

void vertex() {
	vec2 p = (UV - 0.5) * 2.0;
	h = land(p) * smoothstep(1.0, 0.7, length(p));
	VERTEX.y += h * relief;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float k = h * 9.0;
	float c = abs(fract(k) - 0.5) / max(fwidth(k), 0.001);
	float contour = 1.0 - smoothstep(0.6, 1.6, c);
	vec2 g = abs(fract(p * 5.0) - 0.5) / fwidth(p * 5.0);
	float grid = 1.0 - smoothstep(0.4, 1.2, min(g.x, g.y));
	float sweep = fract(TIME * 0.22);
	float scan = smoothstep(0.14, 0.0, abs(r - sweep)) * (1.0 - sweep);
	float rim = smoothstep(0.95, 0.985, r);
	float v = 0.03 + h * 0.16 + contour * 0.5 + grid * 0.06 + scan * 0.4 + rim * 0.9;
	v *= 0.95 + 0.05 * sin(TIME * 19.0);
	ALBEDO = mix(tint, vec3(0.8, 0.95, 1.0), clamp(h, 0.0, 1.0) * 0.5) * v;
	ALPHA = 0.8;
}
