shader_type canvas_item;
render_mode blend_add;
// Flarelock's arms: the path of a shot. Owned: a burning trail with rounds still flying down it. Shut: the dotted line it would take.
#include "asc_noise.gdshaderinc"
#include "asc_link.gdshaderinc"
void fragment() {
	float x = UV.x * len;
	float v = (UV.y - 0.5) * wide;
	float lit = lit_at(UV.x);
	float n = fbm(vec2(x * 0.018 - TIME * 0.35 + seed, v * 0.05 + seed));
	float n2 = fbm(vec2(x * 0.05 - TIME * 0.9 + seed, v * 0.09));
	float puff = smoothstep(wide * 0.46, 0.0, abs(v + (n - 0.48) * wide * 0.55)) * (0.25 + 1.1 * n2);
	float line = exp(-v * v * 0.16);
	float soft = exp(-v * v * 0.010);
	float at = fract((x - TIME * 330.0) / 230.0 + seed * 0.37);
	float shell = exp(-pow((1.0 - at) * 230.0 / 7.0, 2.0)) + smoothstep(0.55, 1.0, at) * 0.55;
	vec3 on = vec3(0.30, 0.20, 0.17) * puff * 0.75 + vec3(1.0, 0.46, 0.14) * soft * 0.55 + vec3(1.0, 0.80, 0.42) * line * 0.75;
	on += vec3(1.0, 0.92, 0.70) * exp(-v * v * 0.045) * shell * 1.2;
	on *= 1.0 + surge * 0.9;
	float dash = smoothstep(0.55, 0.45, abs(fract(x / 17.0) - 0.5) * 2.0);
	vec3 off = vec3(0.50, 0.70, 0.74) * exp(-v * v * 0.5) * dash * 0.75;
	vec3 sp = vec3(1.0, 0.95, 0.8) * spark_at(UV.x) * exp(-v * v * 0.012) * 2.0;
	COLOR = vec4(on * lit + off * (1.0 - lit) + sp, 1.0);
}
