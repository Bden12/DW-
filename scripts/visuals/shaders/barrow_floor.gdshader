shader_type spatial;
// The Wether Barrow's floor (step 434): cropped turf over chalk, with flat fieldstones trodden into it. Paths (style 0) are mostly turf worn
// through to the chalk; rooms (style 1) are paved, every stone its own shape, and here and there one carries a cup-and-ring carving.
// Low contrast, so red and blue read on top.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.36, 0.36, 0.32);
uniform vec3 turf_color : source_color = vec3(0.2, 0.26, 0.13);
uniform int style = 0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 hash22(vec2 p) {
	return vec2(hash12(p), hash12(p + 37.0));
}

// Irregular paving: (distance to the joint, the stone's own number, x and y off its middle).
vec4 paving(vec2 p) {
	vec2 i = floor(p);
	vec2 best = vec2(0.0);
	vec2 to = vec2(0.0);
	float d1 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = i + vec2(float(x), float(y));
			vec2 o = g + 0.18 + 0.64 * hash22(g) - p;
			float d = dot(o, o);
			if (d < d1) {
				d1 = d;
				best = g;
				to = o;
			}
		}
	}
	float e = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 g = i + vec2(float(x), float(y));
			vec2 o = g + 0.18 + 0.64 * hash22(g) - p;
			vec2 v = o - to;
			if (dot(v, v) > 0.0001) {
				e = min(e, dot(0.5 * (o + to), normalize(v)));
			}
		}
	}
	return vec4(e, hash12(best + 11.0), to);
}

void fragment() {
	vec2 q = wpos.xz;
	float grain = fbm(q * 2.6);
	float broad = fbm(q * 0.22 + 7.0);
	float size = style == 1 ? 1.7 : 1.35;
	vec4 s = paving(q / size + 0.1 * vec2(fbm(q * 0.9), fbm(q * 0.9 + 9.0)));
	float joint = smoothstep(0.03, 0.09, s.x + 0.03 * (grain - 0.5));
	vec3 st = stone_color * (0.78 + 0.34 * s.y) * (0.8 + 0.4 * grain);
	st *= 0.92 + 0.12 * smoothstep(0.09, 0.3, s.x);
	// Cup and ring: a few big stones in the rooms.
	float carve = 0.0;
	if (style == 1 && s.y > 0.86) {
		float r = length(s.zw) * size;
		carve = 1.0 - smoothstep(0.02, 0.05, abs(fract(r / 0.17) - 0.5) * 0.17);
		carve = r < 0.6 ? max(carve * step(0.08, r), 1.0 - smoothstep(0.05, 0.08, r)) : 0.0;
		carve *= smoothstep(0.03, 0.12, s.x);
	}
	st *= 1.0 - 0.42 * carve;
	vec3 turf = turf_color * (0.7 + 0.6 * fbm(q * 7.0)) * (0.8 + 0.4 * broad);
	vec3 chalk = mix(turf_color, stone_color * vec3(1.12, 1.06, 0.92), 0.72) * (0.78 + 0.4 * grain);
	vec3 ground = mix(turf, chalk, smoothstep(0.42, 0.62, broad + 0.18 * (grain - 0.5)));
	// How much of the paving still shows.
	float shown = style == 1 ? smoothstep(0.24, 0.4, broad + 0.25 * s.y) : step(0.72, s.y);
	vec3 c = mix(ground * (0.72 + 0.28 * smoothstep(0.0, 0.03, abs(joint - 0.5))), st, joint * shown);
	ALBEDO = c;
	ROUGHNESS = mix(0.96, 0.84, joint * shown);
	SPECULAR = 0.25;
}
