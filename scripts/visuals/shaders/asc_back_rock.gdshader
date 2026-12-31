shader_type canvas_item;
#include "asc_noise.gdshaderinc"
#include "asc_back.gdshaderinc"
// Magmaul: inside the mountain. Blocks of basalt; the seams between them glow as it wakes.
vec3 blocks(vec2 p) {   // distance to the nearest seam, block id
	vec2 g = floor(p), f = fract(p);
	float a = 8.0, b = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) {
		vec2 o = vec2(float(i), float(j));
		vec2 q = o + 0.15 + 0.7 * vec2(h21(g + o), h21(g + o + 31.7)) - f;
		float d = dot(q, q);
		if (d < a) { b = a; a = d; id = g + o; } else if (d < b) { b = d; }
	} }
	return vec3(sqrt(b) - sqrt(a), id);
}
void fragment() {
	vec2 p = place(UV);
	vec2 q = p * vec2(4.2, 3.0) + (fbm(p * 5.0) - 0.5) * 0.35;
	vec3 b = blocks(q);
	float face = h21(b.yz + 2.0);
	float grain = fbm(p * 26.0) * 0.6 + fbm(p * 7.0) * 0.6;
	float bevel = smoothstep(0.0, 0.16, b.x);
	vec2 h = p - vec2(0.42, 0.52);
	float hot = exp(-dot(h, h) * 2.4) * (0.35 + 0.9 * power) + arm_light(p) * 1.2 + smoothstep(0.72, 1.15, p.y) * (0.35 + 0.5 * power);
	vec2 e = p - vec2(1.23, 0.49);
	hot += cap * exp(-dot(e, e) * 7.0) * 1.3;
	vec3 rock = vec3(0.066, 0.050, 0.050) * (0.45 + 0.75 * face) * (0.5 + 0.75 * grain) * (0.35 + 0.65 * bevel);
	rock *= 1.0 + vec3(2.2, 0.75, 0.4) * hot;
	float flow = 0.55 + 0.75 * fbm(p * 4.0 + vec2(0.0, TIME * 0.10));
	float seam = smoothstep(0.075, 0.0, b.x) * flow;
	rock += vec3(1.0, 0.22, 0.03) * seam * hot * 0.26 + vec3(1.0, 0.65, 0.25) * smoothstep(0.022, 0.0, b.x) * hot * flow * 0.10;
	COLOR = vec4(rock * shade(UV), 1.0);
}
