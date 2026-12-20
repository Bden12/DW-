shader_type spatial;
// The Skyreach cloud sea (step 299): soft white puffs, lit from the sun side, shaded cool underneath, with a
// slow drift of brightness over each puff. Scenery only: it never glows (glow is for aether).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 top_color : source_color = vec3(0.97, 0.96, 0.94);
uniform vec3 under_color : source_color = vec3(0.62, 0.68, 0.8);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float up = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	float drift = vnoise(wpos.xz * 0.12 + vec2(TIME * 0.015, 0.0));
	ALBEDO = mix(under_color, top_color, up) * (0.94 + 0.06 * drift);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
