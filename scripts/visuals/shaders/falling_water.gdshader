shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// A sheet of water running off an edge (step 567): streaks sliding down, thinning at the sides, white where it
// breaks at the foot. `flow` 0..1 is how far down it has got (it pours out, it does not fade in).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 deep_color : source_color = vec3(0.16, 0.42, 0.5);
uniform vec3 foam_color : source_color = vec3(0.8, 0.93, 0.97);
uniform float flow : hint_range(0.0, 1.0) = 0.0;
uniform vec2 size = vec2(2.0, 4.0);

void fragment() {
	vec2 p = vec2(UV.x * size.x, UV.y * size.y);
	float streak = vnoise(vec2(p.x * 7.0, p.y * 0.8 - TIME * 3.4)) * 0.6 + vnoise(vec2(p.x * 17.0, p.y * 1.7 - TIME * 5.0)) * 0.4;
	float foot = smoothstep(0.75, 1.0, UV.y);
	float side = smoothstep(0.0, 0.14, UV.x + (streak - 0.5) * 0.1) * smoothstep(0.0, 0.14, 1.0 - UV.x + (streak - 0.5) * 0.1);
	float front = 1.0 - smoothstep(flow - 0.06, flow, UV.y + (streak - 0.5) * 0.12 * (1.0 - flow));
	float white = clamp(smoothstep(0.5, 0.85, streak) + foot * 0.6, 0.0, 1.0);
	ALBEDO = mix(deep_color, foam_color, white);
	EMISSION = deep_color * 0.18;
	ROUGHNESS = 0.25;
	ALPHA = side * front * mix(0.62, 0.92, white) * step(0.01, flow);
}
