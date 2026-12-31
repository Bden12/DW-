shader_type canvas_item;
// Magmaul's arms: lava forcing a crack open. Shut: the empty crack, with a lip that catches the light.
#include "asc_noise.gdshaderinc"
#include "asc_link.gdshaderinc"
uniform float groove = 15.0;
void fragment() {
	float x = UV.x * len;
	float v = (UV.y - 0.5) * wide;
	float w = v + (vn(vec2(x * 0.06, seed)) - 0.5) * 9.0 + (vn(vec2(x * 0.19, seed + 4.0)) - 0.5) * 5.0;
	float lit = lit_at(UV.x);
	float g = groove * (0.62 + 0.62 * vn(vec2(x * 0.045 + seed, 3.0))) * (0.55 + 0.45 * lit) * (1.0 + 0.25 * surge);
	float inside = smoothstep(g, g - 1.8, abs(w));
	float lip = smoothstep(g + 7.0, g, abs(w)) * (1.0 - inside);
	float n = fbm(vec2(x * 0.026 - TIME * 0.55 + seed, v * 0.075));
	float n2 = fbm(vec2(x * 0.06 - TIME * 0.8, v * 0.14 + 5.0));
	float crust = smoothstep(0.50, 0.64, n2) * smoothstep(0.1, 1.0, abs(w) / g + 0.2);
	float heat = clamp(1.15 - abs(w) / g * 0.75 + (n - 0.5) * 1.3 + surge * 0.4 + spark_at(UV.x), 0.0, 1.0);
	vec3 lava = mix(vec3(0.70, 0.05, 0.01), vec3(1.0, 0.40, 0.04), smoothstep(0.15, 0.6, heat));
	lava = mix(lava, vec3(1.0, 0.93, 0.58), smoothstep(0.66, 1.0, heat));
	lava *= 1.0 - 0.6 * crust;
	vec3 cold = vec3(0.012, 0.008, 0.010) + vec3(0.07, 0.055, 0.055) * smoothstep(0.0, g, w);
	vec3 c = mix(cold, lava, lit);
	vec3 rim = vec3(0.34, 0.27, 0.26) * smoothstep(-2.0, 2.0, w) + vec3(0.05, 0.035, 0.035);
	rim += vec3(1.0, 0.30, 0.05) * lit * 0.8;
	COLOR = vec4(mix(rim, c, inside), max(inside, lip * 0.85));
}
