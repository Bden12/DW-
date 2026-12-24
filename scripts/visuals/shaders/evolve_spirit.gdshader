shader_type spatial;
// A form that is not there yet (step 502): a body of flame, or with `solid` 1 a black giant with only its edge burning.
// Drawn solid and eaten away by noise (`alpha` 1 whole .. 0 gone), never see-through: a clear body shows every seam inside it.
render_mode unshaded, cull_back, shadows_disabled, fog_disabled;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0, 0.45, 0.08);
uniform vec3 inside : source_color = vec3(0.006, 0.004, 0.006);
uniform float solid = 0.0;
uniform float power = 1.0;
uniform float alpha = 1.0;
uniform float rim_size = 2.0;
uniform float flow = 1.6;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = vec2(wp.x + wp.z * 0.8, wp.y * 0.7 - TIME * flow) * 2.6;
	float n = fbm(q + fbm(q * 1.7) * 0.8);
	if (n * 0.9 + 0.08 > alpha * 1.1) {
		discard;
	}
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_size);
	float tongues = smoothstep(0.42, 0.72, n);
	vec3 deep = color * vec3(0.55, 0.28, 0.2);
	vec3 flame = mix(deep, color * 1.5, tongues) + vec3(1.0, 0.62, 0.25) * rim * 1.5;
	vec3 edge = inside + color * rim * 1.9 * (0.7 + 0.6 * n) + vec3(1.0, 0.8, 0.5) * pow(rim, 3.0);
	ALBEDO = mix(flame, edge, solid) * mix(1.0, power, solid);
}
