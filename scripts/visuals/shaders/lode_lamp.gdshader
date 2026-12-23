shader_type spatial;
render_mode cull_back;
// The great lamps the Lode Warden swallowed (step 428): old glass, a flame still burning in each. Pale where you look
// straight in, deep amber at the rim, sooted, never still. `power`: 0 broken and out .. 1 burning .. 2 the only light left.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 core_color : source_color = vec3(1.0, 0.80, 0.46);
uniform vec3 rim_color : source_color = vec3(1.0, 0.42, 0.08);
uniform float power = 1.0;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float flame = fbm(vec2((lpos.x + lpos.z) * 7.0, lpos.y * 5.0 - TIME * 0.9));
	float beat = 0.92 + 0.1 * sin(TIME * 2.3 + lpos.x * 9.0) + 0.05 * sin(TIME * 7.1 + lpos.z * 11.0);
	float soot = smoothstep(0.5, 0.8, fbm(lpos.xz * 11.0 + lpos.y * 6.0)) * 0.45;
	vec3 c = mix(rim_color, core_color, smoothstep(0.45, 0.98, face * (0.8 + 0.4 * flame)));
	float on = min(power, 1.0);
	ALBEDO = mix(vec3(0.05, 0.045, 0.04), rim_color * 0.2, on);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	EMISSION = c * (0.7 + 1.1 * face * face) * (1.0 - soot) * beat * power;
}
