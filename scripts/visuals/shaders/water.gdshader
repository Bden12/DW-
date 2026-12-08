shader_type spatial;
// Dark standing water: deep teal, glossy, with slow drifting ripples (normals from scrolling noise).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.04, 0.14, 0.19);
uniform vec3 shallow_color : source_color = vec3(0.08, 0.26, 0.28);
uniform float ripple_scale = 0.35;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float height(vec2 p) {
	return fbm(p * ripple_scale + vec2(TIME * 0.05, TIME * 0.03))
		+ 0.5 * fbm(p * ripple_scale * 2.7 - vec2(TIME * 0.04, -TIME * 0.06));
}

void fragment() {
	vec2 p = wpos.xz;
	float e = 0.15;
	float h = height(p);
	vec3 n = normalize(vec3(height(p - vec2(e, 0.0)) - height(p + vec2(e, 0.0)), 0.6,
		height(p - vec2(0.0, e)) - height(p + vec2(0.0, e))));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(deep_color, shallow_color, smoothstep(0.4, 1.1, h));
	ROUGHNESS = 0.18;
	METALLIC = 0.1;
	SPECULAR = 0.45;
}
