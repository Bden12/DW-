shader_type canvas_item;
render_mode blend_add;
// Pyrefang's arms: tails of fire. Shut: a thread of smoke.
#include "asc_noise.gdshaderinc"
#include "asc_link.gdshaderinc"
uniform float gain = 1.0;
void fragment() {
	float u = UV.x * len / 90.0 + seed;
	float v = (UV.y - 0.5) * 2.0;
	float n = fbm(vec2(u * 1.5 - TIME * 1.6, v * 1.7 + seed * 3.0));
	float n2 = fbm(vec2(u * 3.6 - TIME * 2.6, v * 3.2 + 9.0));
	float w = v + (n - 0.48) * 0.95 + (n2 - 0.5) * 0.35;
	float lit = lit_at(UV.x) * gain * (1.0 + surge);
	float body = smoothstep(0.62 + 0.2 * surge, 0.0, abs(w)) * (0.55 + 0.9 * n2);
	float core = exp(-w * w * 46.0);
	float edge = smoothstep(1.0, 0.72, abs(v));
	vec3 c = vec3(0.85, 0.12, 0.02) * body * 0.9 + vec3(1.0, 0.45, 0.08) * pow(body, 1.8) * 1.1 + vec3(1.0, 0.9, 0.6) * core * 0.95;
	float wisp = smoothstep(0.16, 0.0, abs(v + (n - 0.48) * 0.35));
	vec3 off = vec3(0.32, 0.16, 0.12) * wisp * (0.35 + 0.7 * n2) * gain;
	vec3 sp = vec3(1.0, 0.85, 0.55) * spark_at(UV.x) * exp(-v * v * 9.0) * 1.6;
	COLOR = vec4((c * lit + off * (1.0 - min(lit, 1.0)) + sp) * edge, 1.0);
}
