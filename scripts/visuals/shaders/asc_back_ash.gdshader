shader_type canvas_item;
#include "asc_noise.gdshaderinc"
#include "asc_back.gdshaderinc"
// Ashveil: a dark room, one candle, and a circle of writing on the air that turns as it is read.
float ring(vec2 d, float r0, float cells, float spin, float s) {
	float r = length(d);
	float a = (atan(d.y, d.x) + spin) / 6.28318 * cells;
	float id = floor(a);
	vec2 q = vec2(fract(a) - 0.5, (r - r0) / (6.28318 * r0 / cells));
	float r1 = h21(vec2(id, s)), r2 = h21(vec2(id, s + 4.0)), r3 = h21(vec2(id, s + 7.0));
	float m = abs(q.x + (r1 - 0.5) * 0.5 + q.y * (r2 - 0.5)) + step(0.45, abs(q.y));
	m = min(m, abs(q.y - (r3 - 0.5) * 0.8) + step(0.34, abs(q.x)));
	if (r2 > 0.55) { m = min(m, abs(length(q - vec2(0.1, 0.12)) - 0.17)); }
	return smoothstep(0.10, 0.02, m) * step(abs(q.y), 0.5) * step(0.15, r1);
}
void fragment() {
	vec2 p = place(UV);
	float sm = fbm(p * vec2(2.2, 1.5) + vec2(0.0, TIME * 0.035) + fbm(p * 2.6 + 2.0) * 1.5);
	vec3 c = vec3(0.020, 0.016, 0.036) + vec3(0.075, 0.062, 0.125) * sm * sm * 1.5;
	vec2 h = p - vec2(0.42, 0.50);
	c += vec3(0.40, 0.20, 0.10) * exp(-dot(h, h) * 3.4) * (0.28 + 0.55 * power) * (0.4 + sm);
	vec2 d = p - vec2(0.86, 0.49);
	float r = length(d);
	float ink = ring(d, 0.415, 74.0, TIME * 0.020, 1.0) + ring(d, 0.30, 50.0, -TIME * 0.027, 2.0) + ring(d, 0.185, 30.0, TIME * 0.036, 3.0);
	float lines = smoothstep(0.0022, 0.0004, abs(r - 0.448)) + smoothstep(0.0022, 0.0004, abs(r - 0.383)) + smoothstep(0.0018, 0.0004, abs(r - 0.333)) + smoothstep(0.0018, 0.0004, abs(r - 0.268));
	float read = arm_light(p);
	c += mix(vec3(0.34, 0.30, 0.55), vec3(1.0, 0.62, 0.28), clamp(read * 1.3 + cap, 0.0, 1.0)) * (ink * 0.8 + lines * 0.6) * (0.10 + 0.20 * power + 0.55 * read + 0.25 * cap);
	c += vec3(0.30, 0.20, 0.42) * read * (0.1 + sm * sm);
	vec2 e = p - vec2(1.23, 0.49);
	c += vec3(0.85, 0.52, 0.30) * cap * exp(-dot(e, e) * 6.0) * (0.25 + 0.6 * sm);
	COLOR = vec4(c * shade(UV), 1.0);
}
