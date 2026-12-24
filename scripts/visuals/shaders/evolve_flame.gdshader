shader_type spatial;
// One tongue of fire of the evolution films (step 502): a billboard on a particle, torn by rising noise and burned away as the
// particle ages (INSTANCE_CUSTOM.y runs 0..1 over its life). White-hot at the root, orange, then gone: no soft blobs.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform float bright = 1.0;

varying flat float age;
varying flat float seed;

void vertex() {
	age = INSTANCE_CUSTOM.y;
	seed = fract(sin(float(INSTANCE_ID) * 12.9898) * 43758.5453);
	float sx = length(MODEL_MATRIX[0].xyz);
	vec3 up = normalize(mix(INV_VIEW_MATRIX[1].xyz, vec3(0.0, 1.0, 0.0), 0.6));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * sx, 0.0), vec4(up * sx, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * sx, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);           // y 0 at the root, 1 at the tip
	float n = fbm(vec2(p.x * 3.2 + seed * 31.0, p.y * 1.9 - age * 2.2 + seed * 17.0));
	float n2 = fbm(vec2(p.x * 7.0 - seed * 11.0, p.y * 4.5 - age * 5.0));
	p.x += (n - 0.5) * 0.38 * p.y;                   // it bends more toward the tip
	float half_w = 0.30 * sqrt(max(p.y, 0.0)) * pow(max(1.0 - p.y, 0.0), 0.75) * 1.9;
	float body = 1.0 - smoothstep(half_w * 0.25, half_w + 0.02, abs(p.x));
	float torn = body * (0.55 + 0.9 * n) - n2 * 0.34 * (0.4 + p.y) - age * age * 0.95;
	float a = smoothstep(0.12, 0.42, torn) * smoothstep(0.0, 0.10, age);
	float heat = clamp(torn * 1.25 - p.y * 0.35, 0.0, 1.0);
	vec3 col = mix(vec3(0.75, 0.10, 0.01), vec3(1.0, 0.36, 0.04), smoothstep(0.0, 0.45, heat));
	col = mix(col, vec3(1.0, 0.78, 0.36) * 1.3, smoothstep(0.45, 0.95, heat));
	ALBEDO = col * bright;
	ALPHA = a * 0.62;
}
