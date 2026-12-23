shader_type spatial;
// Milky quartz (step 422, the Crystal Galleries): almost no light of its own. It waits for the beetle's lamp, then its
// facets flare one by one and the light carries on through it. White to smoke: never blue, violet or deepglass green.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 milk : source_color = vec3(0.78, 0.755, 0.735);
uniform vec3 smoke : source_color = vec3(0.30, 0.265, 0.26);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float facet = hash12(floor(wn.xz * 6.0 + wn.y * 4.0) + 3.0);
	float cloud = fbm(vec2(wpos.x + wpos.z * 0.7, wpos.y * 0.6) * 1.7);
	float flaw = smoothstep(0.86, 0.98, 1.0 - abs(2.0 * vnoise(vec2(wpos.x - wpos.z, wpos.y * 1.3) * 3.1) - 1.0));
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	// Smoky at the root, clear milk toward the tip.
	vec3 c = mix(smoke, milk, smoothstep(0.0, 1.5, wpos.y + cloud * 0.9)) * (0.55 + 0.5 * facet) * (0.75 + 0.45 * cloud);
	c = mix(c, milk * 1.15, flaw * 0.6);
	ALBEDO = c;
	ROUGHNESS = 0.10 + 0.22 * cloud;
	SPECULAR = 0.75;
	BACKLIGHT = milk * vec3(1.0, 0.93, 0.84) * (0.35 + 0.35 * facet);
	RIM = 0.35;
	RIM_TINT = 0.3;
	EMISSION = milk * (0.004 + 0.018 * fres + 0.008 * flaw);
}
