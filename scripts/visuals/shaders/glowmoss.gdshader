shader_type spatial;
// Glowmoss (step 402, GDD 20): the beetle's lamp fuel. A dark, furry cushion with light in its tips, brighter toward
// the top of each tuft, breathing slowly. Yellow-green: a find, never the safe blue.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 moss_color : source_color = vec3(0.62, 0.86, 0.34);
uniform float energy = 1.0;

varying vec3 wpos;
varying float up;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	float tuft = vnoise(wpos.xz * 19.0 + wpos.y * 11.0);
	float fine = vnoise(wpos.xz * 47.0 + wpos.y * 31.0);
	float tip = smoothstep(0.45, 0.95, tuft * 0.7 + fine * 0.3 + 0.12 * up);
	float high = smoothstep(0.1, 0.62, wpos.y);
	float breath = 0.75 + 0.25 * sin(TIME * 0.8 + wpos.x * 1.3 + wpos.z);
	ALBEDO = moss_color * mix(0.10, 0.42, tuft) * vec3(0.75, 0.9, 0.7);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	EMISSION = moss_color * (0.03 + 0.55 * tip * (0.35 + 0.65 * high) + 1.1 * smoothstep(0.42, 0.6, wpos.y)) * breath * energy;
}
