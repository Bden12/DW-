shader_type canvas_item;
render_mode blend_add;
// Ashveil's arms: candle smoke with writing burning in it. Shut: a grey thread, nothing written yet.
#include "asc_noise.gdshaderinc"
#include "asc_link.gdshaderinc"
float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	float t = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * t);
}
void fragment() {
	float x = UV.x * len + seed * 53.0;
	float v = (UV.y - 0.5) * wide;
	float lit = lit_at(UV.x);
	float ends = smoothstep(0.0, 0.16, UV.x) * smoothstep(1.0, 0.84, UV.x);
	vec3 silk = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		float k = float(i);
		float y = sin(x * (0.016 + 0.004 * k) - TIME * (0.7 + 0.13 * k) + k * 1.9) * (9.0 + 5.0 * k) * (0.35 + 0.65 * ends) + (vn(vec2(x * 0.02 - TIME * 0.4, k * 7.0)) - 0.5) * 22.0 * ends;
		float d = abs(v - y);
		silk += mix(vec3(0.62, 0.52, 0.95), vec3(0.95, 0.86, 1.0), k / 3.0) * (exp(-d * d * 0.10) * 0.42 + exp(-d * 0.10) * 0.16);
	}
	silk *= 0.55 + 0.8 * fbm(vec2(x * 0.02 - TIME * 0.5, v * 0.05));
	// The writing: little marks of two or three strokes, carried along with the smoke.
	float sx = x - TIME * 15.0;
	float cell = floor(sx / 19.0);
	vec2 q = vec2(fract(sx / 19.0) - 0.5, (v + sin(x * 0.02 - TIME * 0.7) * 6.0) / 19.0);
	float r1 = h21(vec2(cell, 1.7)), r2 = h21(vec2(cell, 5.1)), r3 = h21(vec2(cell, 9.3));
	float d = stroke(q, vec2(-0.25 + 0.3 * r1, -0.42), vec2(-0.1 + 0.3 * r2, 0.42));
	d = min(d, stroke(q, vec2(-0.3, -0.3 + 0.6 * r2), vec2(0.3, -0.35 + 0.6 * r3)));
	if (r3 > 0.4) { d = min(d, abs(length(q - vec2(0.12 - 0.24 * r1, 0.18 - 0.4 * r2)) - 0.15)); }
	float ink = smoothstep(0.10, 0.03, d) + exp(-d * 9.0) * 0.35;
	ink *= step(0.12, r1) * smoothstep(0.75, 0.55, abs(q.y));
	vec3 on = silk * (1.0 + surge) + vec3(1.0, 0.70, 0.30) * ink * (1.0 + surge) * (0.75 + 0.25 * sin(TIME * 2.0 + cell));
	float t = v + (fbm(vec2(x * 0.02 - TIME * 0.25, 2.0)) - 0.48) * 26.0 * ends;
	vec3 off = vec3(0.36, 0.33, 0.46) * (exp(-t * t * 0.14) * 0.75 + exp(-abs(t) * 0.16) * 0.22);
	vec3 sp = vec3(1.0, 0.85, 0.6) * spark_at(UV.x) * exp(-v * v * 0.012) * 1.8;
	float edge = smoothstep(0.5, 0.36, abs(UV.y - 0.5));
	COLOR = vec4((on * lit + off * (1.0 - lit) + sp) * edge, 1.0);
}
