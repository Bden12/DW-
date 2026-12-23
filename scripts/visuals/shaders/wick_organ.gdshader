shader_type spatial;
render_mode cull_back;
// The Glimmerwick's lamp organ (step 402): light held inside living tissue. Hot and pale where you look straight in,
// deep amber at the rim, with a net of dark veins, light welling up through it, and a slow heartbeat.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 core_color : source_color = vec3(1.0, 0.80, 0.46);
uniform vec3 skin_color : source_color = vec3(1.0, 0.40, 0.08);
uniform float power = 1.0;          // the lamp: 0 out .. 1 burning .. 1.6 flared at a stop

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec2 q = vec2(atan(lpos.x, lpos.y - 0.2) * 1.6, lpos.z * 2.4);
	float vein = 1.0 - abs(2.0 * fbm(q * 1.5 + 4.0) - 1.0);
	float net = smoothstep(0.86, 0.97, vein);
	float well = fbm(q * 1.2 + vec2(0.0, -TIME * 0.22)) * 0.6 + fbm(q * 2.6 + vec2(TIME * 0.13, 0.0)) * 0.4;
	float beat = 1.0 + 0.07 * sin(TIME * 1.9) + 0.05 * sin(TIME * 3.8 + 0.6);
	vec3 c = mix(skin_color, core_color, smoothstep(0.35, 0.95, face * (0.65 + 0.7 * well)));
	c *= 1.0 - 0.62 * net;
	ALBEDO = mix(vec3(0.06, 0.055, 0.045), skin_color * 0.25, min(power, 1.0));   // out: grey, never red
	ROUGHNESS = 0.22;
	SPECULAR = 0.5;
	EMISSION = c * (0.55 + 1.5 * well * face + 0.35 * face) * beat * power * 1.25;
}
