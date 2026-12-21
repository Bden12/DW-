shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// The deep sky under the Skyreach Isles (step 349): what you see between the isles, far below. A dark indigo
// night with a slow teal/indigo nebula, a faint gold star-dust band and three layers of star points that
// twinkle slowly. The stars and the dust are starlight (aether), so they are the only parts bright enough to
// glow. The base stays dark and muted: the open sky is not safe ground, so it is never the bright safe blue,
// never red, and violet only as a faint edge (violet belongs to the Moon hazards). Unshaded and fog-free: it
// is a backdrop, so the sun and the haze leave it alone (the approved lighting is untouched).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.012, 0.014, 0.04);
uniform vec3 mid_color : source_color = vec3(0.04, 0.05, 0.11);
uniform vec3 nebula_a : source_color = vec3(0.04, 0.19, 0.19);
uniform vec3 nebula_b : source_color = vec3(0.17, 0.11, 0.3);
uniform vec3 dust_color : source_color = vec3(0.95, 0.78, 0.45);
uniform vec3 star_warm : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 star_cool : source_color = vec3(0.75, 0.86, 1.0);
uniform float star_energy = 2.2;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// One layer of star points on a grid of `cell` metres: about `density` of the cells hold one star.
float stars(vec2 p, float cell, float density, float size, float seed, out float warm) {
	vec2 g = floor(p / cell);
	vec2 f = p / cell - g;
	float h = hash12(g + seed);
	warm = hash12(g + seed + 17.0);
	if (h > density) {
		return 0.0;
	}
	vec2 at = vec2(hash12(g + seed + 3.1), hash12(g + seed + 7.7)) * 0.7 + 0.15;
	float d = length(f - at) * cell;
	float twinkle = 0.7 + 0.3 * sin(TIME * (0.6 + 1.4 * hash12(g + seed + 11.0)) + h * 40.0);
	return smoothstep(size, 0.0, d) * twinkle * (0.5 + 0.5 * hash12(g + seed + 5.3));
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 drift = vec2(TIME * 0.12, TIME * 0.05);
	float n1 = fbm(p * 0.006 + drift * 0.002);
	float n2 = fbm(p * 0.011 - drift * 0.003 + 5.0);
	vec3 col = mix(deep_color, mid_color, smoothstep(0.25, 0.75, n1));
	col += nebula_a * smoothstep(0.42, 0.8, n2) * 1.1;
	col += nebula_b * smoothstep(0.5, 0.85, n1 * 0.6 + n2 * 0.5) * 0.55;
	// A faint river of gold star-dust running diagonally across the deep.
	float band = exp(-pow((p.x * 0.6 + p.y * 0.8) * 0.012 + (n2 - 0.5) * 1.2, 2.0) * 3.0);
	col += dust_color * band * fbm(p * 0.05 + 2.0) * 0.28;
	float w1;
	float w2;
	float w3;
	float s1 = stars(p, 2.6, 0.14, 0.13, 1.0, w1);
	float s2 = stars(p, 6.0, 0.2, 0.24, 9.0, w2);
	float s3 = stars(p, 15.0, 0.22, 0.5, 23.0, w3);
	col += mix(star_cool, star_warm, step(0.5, w1)) * s1 * star_energy * (0.45 + band);
	col += mix(star_cool, star_warm, step(0.45, w2)) * s2 * star_energy;
	col += mix(star_cool, star_warm, step(0.6, w3)) * s3 * star_energy * 1.4;
	ALBEDO = col;
}
