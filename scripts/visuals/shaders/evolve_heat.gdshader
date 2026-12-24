shader_type spatial;
// White heat over a body (step 502), as a material overlay: `heat` 0..1 climbs it from `lo` to `hi` (world metres) behind a
// ragged burning edge; at 1 only the bright outline of the body is left, which is what hides one form becoming another.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform float heat = 0.0;
uniform float lo = 0.0;
uniform float hi = 1.8;
uniform float power = 1.0;
uniform float swell = 0.0;         // metres the light stands off the body
uniform vec3 core : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 edge : source_color = vec3(1.0, 0.42, 0.06);

varying vec3 wp;

void vertex() {
	VERTEX += NORMAL * swell;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float h = clamp((wp.y - lo) / max(hi - lo, 0.01), 0.0, 1.0);
	float n = fbm(vec2(wp.x + wp.z * 0.7, wp.y) * 5.0 + vec2(0.0, -TIME * 1.4));
	float cover = heat * 1.45 - (h * 0.75 + n * 0.6);
	float a = smoothstep(0.0, 0.05, cover) * step(0.001, heat);
	float burn = 1.0 - smoothstep(0.0, 0.22, cover);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.25);
	vec3 col = mix(mix(vec3(1.0, 0.62, 0.24), core, smoothstep(0.3, 0.62, n)) * (0.42 + 0.62 * n), edge * mix(1.15, 2.2, burn), clamp(max(burn, rim * 1.15), 0.0, 1.0));
	ALBEDO = col * power;
	ALPHA = a;
}
