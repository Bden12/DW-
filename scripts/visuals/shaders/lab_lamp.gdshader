shader_type spatial;
// The station's failing lamps and screens (step 274): each lamp (by where it stands) is steady, dead, or
// dips now and then. The dips are slow and shallow (under 1 a second): never a strobe.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 lamp_color : source_color = vec3(0.62, 0.9, 0.84);
uniform float energy = 1.8;
uniform float dead_share : hint_range(0.0, 1.0) = 0.35;

varying flat vec2 spot;

void vertex() {
	spot = floor(MODEL_MATRIX[3].xz * 2.0);
}

void fragment() {
	float h = hash12(spot + 4.0);
	float dip = smoothstep(0.62, 0.8, vnoise(vec2(TIME * 0.8 + h * 90.0, h * 31.0)));
	float on = step(dead_share, h) * mix(1.0, 0.25, dip * step(h, dead_share + 0.4));
	ALBEDO = mix(vec3(0.16, 0.18, 0.17), lamp_color * 0.6, on);
	EMISSION = lamp_color * energy * on;
	ROUGHNESS = 0.35;
}
