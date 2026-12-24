shader_type spatial;
// The floor of the evolution films (step 502): dark basalt under a ring of runes, with cracks that open outward from the
// middle and glow from below. `scroll` slides the rock under a runner who stays put; the runes stay with them.
render_mode cull_back;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 rock : source_color = vec3(0.10, 0.10, 0.12);
uniform vec3 rune_color : source_color = vec3(0.45, 0.85, 1.0);
uniform vec3 crack_color : source_color = vec3(1.0, 0.42, 0.08);
uniform vec2 scroll = vec2(0.0);
uniform float rune = 0.0;         // how far round the ring is drawn, 0..1
uniform float rune_power = 1.0;
uniform float crack = 0.0;        // metres from the middle the cracks have reached
uniform float crack_power = 1.0;
uniform float crack_width = 0.05;
uniform float ring_wave = -1.0;   // metres: a shock ring running outward (below 0: none)

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 cell_at(vec2 c) {
	return vec2(hash12(c), hash12(c + 57.3)) * 0.8 + 0.1;
}

// Distance to the nearest border between two cells: straight-sided plates, like cooled lava.
float plates(vec2 p, out float id) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 best_c = vec2(0.0);
	vec2 best_r = vec2(0.0);
	float best = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 r = c + cell_at(n + c) - f;
			float d = dot(r, r);
			if (d < best) {
				best = d;
				best_c = c;
				best_r = r;
			}
		}
	}
	id = hash12(n + best_c + 3.1);
	float edge = 8.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 c = best_c + vec2(float(x), float(y));
			vec2 r = c + cell_at(n + c) - f;
			vec2 dr = r - best_r;
			if (dot(dr, dr) > 0.0001) {
				edge = min(edge, dot(0.5 * (best_r + r), normalize(dr)));
			}
		}
	}
	return edge;
}

float band(float d, float at, float w) {
	return 1.0 - smoothstep(w * 0.5, w, abs(d - at));
}

void fragment() {
	vec2 p = wp.xz + scroll;
	float r = length(wp.xz);
	vec2 warp = vec2(fbm(p * 0.9), fbm(p * 0.9 + 17.0)) - 0.5;
	float id;
	float e = plates(p * 0.62 + warp * 0.55, id);
	float grain = fbm(p * 3.1);
	float fine = fbm(p * 11.0);
	vec3 col = rock * (0.55 + 0.55 * id) * (0.6 + 0.6 * grain) * (0.8 + 0.4 * fine);
	float seam = smoothstep(0.0, 0.09, e);
	col *= mix(0.25, 1.0, seam);
	// Small bumps from the noise, so the low light rakes over it.
	float s = 0.05;
	float hx = fbm((p + vec2(s, 0.0)) * 3.1) - grain;
	float hz = fbm((p + vec2(0.0, s)) * 3.1) - grain;
	float near = 1.0 / (1.0 + r * r * 0.02);   // flat far off: a rough far floor glitters like water
	vec3 bump = normalize(vec3(-hx * 2.6 * near, 1.0, -hz * 2.6 * near));
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	// Cracks: open from the middle, thinner toward their front.
	float reach = 1.0 - smoothstep(crack * 0.55, crack + 0.01, r + (id - 0.5) * 1.6);
	reach *= step(0.01, crack);
	float w = crack_width * (0.35 + 1.1 * fbm(p * 1.7 + 9.0)) * reach;
	float hot = (1.0 - smoothstep(w * 0.25, w + 0.004, e)) * step(0.002, w);
	float halo = exp(-e * 9.0) * reach * 0.22;
	float flow = 0.7 + 0.5 * fbm(p * 2.3 - vec2(0.0, TIME * 0.5));
	vec3 glow = mix(crack_color, vec3(1.0, 0.86, 0.5), hot * 0.55) * (hot * 3.4 + halo) * flow * crack_power;
	// The runes: two rings and a band of strokes between them, drawn round from the front.
	float a = fract(atan(wp.x, -wp.z) / TAU + 0.5);
	float drawn = smoothstep(rune, rune - 0.04, a) * step(0.001, rune);
	float rings = band(r, 2.5, 0.035) + band(r, 3.05, 0.02) + 0.6 * band(r, 1.5, 0.02);
	float k = a * 30.0;
	float cell = floor(k);
	float fx = fract(k) - 0.5;
	float ry = (r - 2.775) / 0.19;
	float h1 = hash12(vec2(cell, 4.0));
	float h2 = hash12(vec2(cell, 9.0));
	float stroke = band(fx, 0.16 * (h1 - 0.5), 0.09) + band(ry, h2 * 1.2 - 0.6, 0.22) * step(abs(fx), 0.28)
		+ band(fx + ry * (h2 - 0.5) * 0.5, 0.2 * sign(h1 - 0.5), 0.08);
	rings += clamp(stroke, 0.0, 1.0) * step(abs(ry), 0.8) * 0.9;
	glow += rune_color * rings * drawn * rune_power * 2.2;
	glow += rune_color * exp(-abs(r - 2.6) * 2.2) * drawn * rune_power * 0.10;
	if (ring_wave > 0.0) {
		float d = r - ring_wave;
		glow += crack_color * (exp(-abs(d) * 5.0) * 2.4 + step(d, 0.0) * exp(d * 0.9) * 0.5) * exp(-ring_wave * 0.14);
	}
	ALBEDO = col;
	ROUGHNESS = mix(0.72, 1.0, grain);
	SPECULAR = 0.12;
	EMISSION = glow;
}
