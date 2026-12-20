shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
// The Skyreach aurora (step 299): a tall ribbon of green-teal fading to violet at the top, bright at the
// middle of its height, fading at the ends. Slow waves (about 0.05 Hz): never a flicker. It counts as aether,
// so it is the one sky thing that glows. Never red, never the safe blue.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 low_color : source_color = vec3(0.35, 0.95, 0.65);
uniform vec3 high_color : source_color = vec3(0.6, 0.45, 0.95);
uniform float energy = 0.55;
uniform float length_m = 40.0;
uniform float height_m = 14.0;

varying vec2 ribbon;

void vertex() {
	ribbon = vec2(VERTEX.x / length_m + 0.5, VERTEX.y / height_m);
}

void fragment() {
	float along = smoothstep(0.0, 0.15, ribbon.x) * (1.0 - smoothstep(0.85, 1.0, ribbon.x));
	float band = smoothstep(0.0, 0.18, ribbon.y) * (1.0 - smoothstep(0.55, 1.0, ribbon.y));
	float rays = 0.65 + 0.35 * vnoise(vec2(ribbon.x * 38.0 + TIME * 0.05, 3.0));
	float wave = 0.85 + 0.15 * sin(ribbon.x * 9.0 + TIME * 0.3);
	ALBEDO = mix(low_color, high_color, ribbon.y) * energy * along * band * rays * wave;
}
