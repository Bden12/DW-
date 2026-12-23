shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The Eclipse Walk's light (step 445): starlight burning over the floor in slow caustics, with round holes of shade in it. A shade has a double
// blue rim (safe), dashed when it is about to go. `shade` holds x, z, radius and how much of it is there (over 1: going, the rim dashes).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec4 shade[10];
uniform vec4 rests[4];          // x from, x to
uniform float strength = 1.0;
uniform vec3 hot : source_color = vec3(1.0, 0.36, 0.14);
uniform vec3 safe : source_color = vec3(0.45, 0.8, 1.0);

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	vec2 q = lpos.xz;
	float w = fbm(q * 0.7 + vec2(TIME * 0.35, TIME * 0.2));
	float lines = pow(1.0 - abs(fract(w * 5.0 + TIME * 0.12) - 0.5) * 2.0, 5.0);
	float a = 0.46 + 0.36 * lines;
	vec3 c = mix(hot, vec3(1.0, 0.86, 0.55), lines);
	for (int i = 0; i < 4; i++) {
		float d = max(rests[i].x - q.x, q.x - rests[i].y);
		a *= smoothstep(-0.05, 0.12, d);
	}
	float rim = 0.0;
	for (int i = 0; i < 10; i++) {
		if (shade[i].w <= 0.0) {
			continue;
		}
		vec2 o = q - shade[i].xy;
		float d = length(o) - shade[i].z;
		float there = min(shade[i].w, 1.0);
		a *= mix(1.0, smoothstep(-0.1, 0.05, d), there);
		float r = (1.0 - smoothstep(0.05, 0.11, abs(d + 0.1))) + 0.6 * (1.0 - smoothstep(0.03, 0.07, abs(d + 0.36)));
		if (shade[i].w > 1.0) {
			r *= step(0.0, sin(atan(o.y, o.x) * 9.0 + TIME * 5.0));
		}
		rim = max(rim, r * there);
	}
	c = mix(c, safe * 1.3, clamp(rim, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = clamp(max(a * strength, rim * min(strength * 2.0, 1.0)), 0.0, 0.95);
}
