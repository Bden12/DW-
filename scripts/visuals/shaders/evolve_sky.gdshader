shader_type spatial;
// The sky of the evolution films (step 502), drawn on the inside of a sphere: a dark dome with slow banks of cloud, stars, a
// ridge of far mountains lit from behind, and (the Hunt) a big moon.
// Opaque on purpose: with depth writes off it is drawn among the see-through things and wipes out fire and dust in front of it.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 zenith : source_color = vec3(0.01, 0.015, 0.035);
uniform vec3 horizon : source_color = vec3(0.10, 0.14, 0.24);
uniform vec3 cloud : source_color = vec3(0.16, 0.2, 0.32);
uniform float stars = 1.0;
uniform float ridge = 0.12;        // height of the far mountains (0: none)
uniform float lift = 1.0;          // brightness of it all
uniform float glow_at_horizon = 0.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.4, 0.08);
uniform vec3 moon_dir = vec3(0.0, 0.35, -1.0);
uniform float moon = 0.0;
uniform float moon_size = 0.10;
uniform vec3 moon_tint : source_color = vec3(1.0);   // the title films' low sun is this moon, gold
uniform float slide = 0.0;         // turns the ridge past a runner

varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float y = d.y;
	float a = atan(d.x, -d.z) + slide;
	vec3 col = mix(horizon, zenith, smoothstep(0.0, 0.55, y));
	vec2 q = d.xz / max(y + 0.22, 0.05);
	float c = fbm(q * 1.4 + vec2(TIME * 0.03, TIME * 0.012));
	float c2 = fbm(q * 3.3 - vec2(TIME * 0.05, 0.0) + c * 1.5);
	float banks = smoothstep(0.42, 0.85, c * 0.65 + c2 * 0.45);
	vec3 md = normalize(moon_dir);
	float m = acos(clamp(dot(d, md), -1.0, 1.0));
	vec2 sp = vec2(a * 70.0, y * 110.0);
	float st = hash12(floor(sp));
	float tw = 0.6 + 0.4 * sin(TIME * 2.0 + st * 80.0);
	float star = step(0.984, st) * smoothstep(0.22, 0.0, length(fract(sp) - 0.5)) * tw;
	col += vec3(0.8, 0.9, 1.0) * star * stars * smoothstep(0.1, 0.4, y) * (1.0 - banks);
	if (moon > 0.0) {
		float disc = smoothstep(moon_size, moon_size - 0.004, m);
		vec3 side = normalize(cross(md, vec3(0.0, 1.0, 0.0)));
		vec2 mp = vec2(dot(d, side), dot(d, cross(side, md))) / moon_size;
		float seas = smoothstep(0.35, 0.75, fbm(mp * 1.6 + 5.0));
		col = mix(col, vec3(0.92, 0.95, 1.0) * moon_tint * mix(1.02, 0.55, seas), disc * moon);
		col += vec3(0.45, 0.58, 0.85) * moon_tint * (exp(-m * 5.0) * 0.45 + exp(-max(m - moon_size, 0.0) * 22.0) * 0.5) * moon * (1.0 - disc);
	}
	col = mix(col, cloud * (0.6 + 0.8 * c2) + vec3(0.35, 0.42, 0.55) * moon_tint * exp(-m * 4.0) * moon * 0.6, banks * 0.75 * smoothstep(-0.02, 0.2, y));
	col += glow_color * exp(-max(y, 0.0) * 7.0) * glow_at_horizon * (0.7 + 0.6 * c);
	// The ridge: jagged, near black, with the light just catching its edge.
	float h = ridge * (0.25 + 0.75 * abs(fract(a * 1.1 + 0.3 * fbm(vec2(a * 3.0, 1.0))) * 2.0 - 1.0)) + ridge * 0.5 * fbm(vec2(a * 9.0, 3.0));
	float solid = smoothstep(h + 0.004, h - 0.004, y) * step(0.0001, ridge);
	col = mix(col, horizon * 0.12 + glow_color * glow_at_horizon * 0.05, solid);
	ALBEDO = col * lift;
}
