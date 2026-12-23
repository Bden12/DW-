shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_mix;
// The Hush (step 402, GDD 20): the dark that hurts, as one screen-wide mask instead of many lights. Every point is
// measured in plan against the safe circles (DeepLight: the beetle, glowseeds, waylamps). Inside, nothing changes.
// Outside, the world drains to a cold violet-black, with slow smoke curling in at the rim, so the edge the rules use
// is the edge you see. What truly glows (eyes, deepglass) still shows through it, and danger marks, drawn after this
// pass, stay at full strength: you are never hit by something the dark hid.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec4 lights[24];          // x, z, radius, strength 0..1
uniform int light_count = 0;
uniform vec4 veils[16];           // x, z, radius, strength 0..1: enemies the dark hides (step 451)
uniform int veil_count = 0;
uniform float floor_y = 0.0;
uniform float grip : hint_range(0.0, 1.0) = 0.0;      // the dark closing on you: the edge of the screen
uniform vec4 eyes = vec4(0.0, 0.0, 1.0, 0.0);         // x, z, radius, strength: what you make out round your own feet
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec3 hush_color : source_color = vec3(0.175, 0.155, 0.25);
uniform vec3 rim_color : source_color = vec3(0.36, 0.30, 0.52);
uniform float sight : hint_range(0.0, 1.0) = 0.36;   // how much of the world is left in the dark

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	vec3 col = texture(screen, SCREEN_UV).rgb;
	// Smoke: two drifting layers, warped, so it curls rather than slides.
	vec2 q = w.xz * 0.32 + w.y * vec2(0.27, -0.31);   // height too, so it does not smear up the walls
	float t = TIME * 0.09;
	vec2 warp = vec2(fbm(q + vec2(t, -t * 0.7)), fbm(q + vec2(5.2 - t * 0.8, t))) - 0.5;
	float smoke = fbm(q * 1.7 + warp * 2.6 + vec2(0.0, t));
	float inside = -8.0;             // metres inside the nearest circle's edge (+ is safe)
	for (int i = 0; i < light_count; i++) {
		float r = lights[i].z * lights[i].w;
		inside = max(inside, r - distance(w.xz, lights[i].xy));
	}
	// The true edge is at 0. Smoke reaches about a metre in and thins; past the edge it is closed.
	float lit = smoothstep(-0.5, 1.5, inside - (smoke - 0.42) * 2.4 * smoothstep(3.2, 0.0, inside));
	float dark = (1.0 - lit) * strength;
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	float glows = smoothstep(0.9, 2.2, max(col.r, max(col.g, col.b)));
	vec3 cold = mix(vec3(lum), col, 0.35) * vec3(0.86, 0.88, 1.06) * sight;
	float deep = smoothstep(-1.0, -7.0, inside);
	float own = smoothstep(eyes.z, eyes.z * 0.15, distance(w.xz, eyes.xy)) * eyes.w;
	vec3 haze = hush_color * (0.09 + 0.36 * smoothstep(0.36, 0.78, smoke) * (0.6 + 0.8 * fbm(q * 4.1 + warp * 5.0 - vec2(t * 2.0, 0.0)))) * mix(1.0, 0.22, deep);
	// A hidden enemy: its body, off the floor, goes into the smoke. What glows (its eyes) still shows; close to your feet you half see it.
	float hid = 0.0;
	for (int i = 0; i < veil_count; i++) {
		hid = max(hid, smoothstep(veils[i].z, veils[i].z * 0.75, distance(w.xz, veils[i].xy)) * veils[i].w);
	}
	hid *= smoothstep(0.03, 0.15, w.y - floor_y) * (1.0 - 0.6 * own);
	cold *= 1.0 - 0.93 * hid;
	vec3 hush = mix(cold * mix(mix(1.0, 0.5, deep), 2.6, own) + haze * 0.6, col * 0.7, glows);
	float rim = smoothstep(1.4, 0.0, abs(inside + 0.25)) * smoothstep(0.40, 0.75, smoke) * smoothstep(0.25, 0.8, fbm(q * 5.3 + warp * 4.0));
	hush += rim_color * rim * 0.34;
	vec3 seen = mix(col, hush, dark);
	vec2 e = (SCREEN_UV - 0.5) * vec2(1.25, 1.0);
	float edge = smoothstep(0.82 - 0.52 * grip, 1.0 - 0.42 * grip, length(e) * 1.25 + (smoke - 0.5) * 0.25 * grip);
	ALBEDO = mix(seen, hush_color * 0.10 + rim_color * 0.05 * smoke, edge * smoothstep(0.0, 0.35, grip) * 0.94);
	ALPHA = 1.0;
}
