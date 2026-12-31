shader_type canvas_item;
#include "asc_noise.gdshaderinc"
#include "asc_back.gdshaderinc"
// Pyrefang: the dark round a hunt, lit only by what it burns.
void fragment() {
	vec2 p = place(UV);
	vec2 h = p - vec2(0.42, 0.50);
	float sm = fbm(p * 2.3 + vec2(-TIME * 0.05, TIME * 0.03) + fbm(p * 3.0) * 1.4);
	float g = exp(-dot(h, h) * 2.6);
	vec2 e = p - vec2(1.23, 0.49);
	vec3 c = vec3(0.018, 0.013, 0.022) + vec3(0.42, 0.10, 0.025) * g * (0.25 + 1.1 * sm * sm) * (0.55 + 0.75 * power);
	c += vec3(0.60, 0.15, 0.03) * arm_light(p) * (0.12 + 1.1 * sm * sm);
	c += vec3(0.05, 0.03, 0.055) * sm + vec3(0.75, 0.24, 0.05) * cap * exp(-dot(e, e) * 5.0) * (0.35 + 0.9 * sm);
	COLOR = vec4(c * shade(UV), 1.0);
}
