shader_type spatial;
render_mode cull_disabled;
// Grass tufts, reeds and leaves (field areas): vertex colour from the mesh, darker at the root,
// swaying in a slow gusting wind (the higher a vertex, the more it moves).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(1.0);
uniform float sway = 0.12;
uniform float up_normal : hint_range(0.0, 1.0) = 0.0;

varying vec3 wpos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float gust = 0.6 + 0.4 * sin(TIME * 0.7 + w.x * 0.05);
	float s = sin(TIME * 1.9 + w.x * 0.6 + w.z * 0.45) * sway * gust * h;
	VERTEX.x += s;
	VERTEX.z += s * 0.5;
	wpos = w;
}

void fragment() {
	// The instance colour (a theme tint) is converted to linear when it's set (FieldArea._flush);
	// the vertex colour is a plain shade (dark root, light tip).
	vec3 c = COLOR.rgb * tint;
	ALBEDO = c * cloud_shade(wpos.xz, TIME);
	ROUGHNESS = 0.85;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, up, up_normal));
	BACKLIGHT = c * 0.25;
}
