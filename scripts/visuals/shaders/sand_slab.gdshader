shader_type spatial;
// Step 534: the stepping slabs and plinth over the quicksand: old cut stone with a worn, paler rim and sand drifted up
// its sides. `cracked` draws the split you can read before you trust it.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.5, 0.48, 0.44);
uniform vec3 sand : source_color = vec3(0.8, 0.7, 0.5);
uniform vec3 half_size = vec3(0.9, 0.17, 0.9);
uniform float cracked : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;
varying vec3 up;
varying vec3 wpos;

void vertex() {
	at = VERTEX;
	up = NORMAL;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float split(vec2 p, vec2 dir, float off) {
	float d = dot(p, vec2(-dir.y, dir.x)) - off + (vnoise(p * 4.0 + off * 9.0) - 0.5) * 0.34;
	return 1.0 - smoothstep(0.015, 0.06, abs(d));
}

void fragment() {
	float top = step(0.5, up.y);
	vec2 in_edge = half_size.xz - abs(at.xz);
	float rim = 1.0 - smoothstep(0.03, 0.13, min(in_edge.x, in_edge.y) + (fbm(wpos.xz * 6.0) - 0.5) * 0.06);
	float grain = fbm(wpos.xz * 3.1 + wpos.y * 2.0);
	vec3 c = stone * (0.72 + 0.5 * grain);
	c = mix(c, stone * 1.35, rim * top * 0.7);
	// An inner cut line, half worn away.
	float line = 1.0 - smoothstep(0.012, 0.03, abs(min(in_edge.x, in_edge.y) - 0.26));
	c *= 1.0 - 0.3 * line * top * step(0.35, fbm(wpos.xz * 2.0));
	float cr = max(split(at.xz, vec2(0.8, 0.6), 0.1), max(split(at.xz, vec2(-0.35, 0.94), -0.2), split(at.xz, vec2(0.96, -0.28), 0.38)));
	c = mix(c, stone * 0.12, cr * top * cracked);
	// Sand blown over the top and banked up the sides.
	float drift = smoothstep(0.5, 0.68, fbm(wpos.xz * 1.3 + 11.0)) * top * 0.75;
	float bank = (1.0 - top) * smoothstep(half_size.y * 0.5, -half_size.y, at.y);
	c = mix(c, sand * 0.8, clamp(drift * (1.0 - cr * cracked) + bank, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.25;
}
