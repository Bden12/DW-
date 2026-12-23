shader_type spatial;
// The wards' fire and charges (step 413): a pale heart with the ward's own colour at its edges, licking upward.
// The Rotbloom's throat and the heart's core use it too, in ember orange. Shaded by hand, so it keeps its shape in full sun instead of bleaching to a white blob.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.6, 0.85, 1.0);
uniform float energy = 1.0;
uniform float whiten = 0.25;   // how far its heart goes to white (an ember stays orange)
uniform float lick = 1.0;   // 0 for a still charge (a Spark Coil's ball)

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
	float sway = sin(TIME * 7.0 + VERTEX.y * 5.0) * 0.035 + sin(TIME * 11.0 + VERTEX.y * 9.0) * 0.015;
	VERTEX.x += sway * lick;
	VERTEX.z += sway * 0.6 * lick;
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float n = fbm(vec2(lpos.x * 4.0 + lpos.z * 3.0, lpos.y * 2.5 - TIME * 1.6));
	float hot = smoothstep(0.35, 1.0, face * 0.8 + n * 0.4);
	vec3 deep = tint * tint * tint * vec3(0.35, 0.55, 1.0);
	ALBEDO = vec3(0.0);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = mix(deep * 1.1, mix(tint, vec3(1.0), whiten) * 1.35, hot) * energy;
}
