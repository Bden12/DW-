shader_type spatial;
// Deepglass (step 402): sea-glass crystal, the Deep's aether and its currency. Lit from within at the root, clear at
// the tip, a bright line on each edge. Green-teal: never the safe blue, never the Hush's violet.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 glass_color : source_color = vec3(0.10, 0.62, 0.46);
uniform vec3 glow_color : source_color = vec3(0.22, 1.0, 0.72);
uniform float energy = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float face = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - face, 2.5);
	float cloud = fbm(wpos.xz * 2.6 + wpos.y * 3.1);
	float flaw = smoothstep(0.80, 0.97, 1.0 - abs(2.0 * vnoise(vec2(wpos.x + wpos.z, wpos.y * 1.6) * 3.4) - 1.0));
	float breath = 0.85 + 0.15 * sin(TIME * 0.9 + wpos.x * 0.7 + wpos.z * 0.5);
	ALBEDO = glass_color * (0.35 + 0.5 * cloud);
	METALLIC = 0.0;
	ROUGHNESS = 0.08;
	SPECULAR = 0.75;
	// Facets differ in tone (each turns a little way from the next), so a clump reads as many crystals.
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float facet = hash12(floor(wn.xz * 5.0 + wn.y * 3.0) + 3.0);
	EMISSION = glow_color * (0.05 + 0.42 * facet * facet + 0.22 * cloud * cloud + 0.7 * fres + 0.3 * flaw) * breath * energy * 0.5;
}
