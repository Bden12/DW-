shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A siege lane (step 414, GDD 19): roots braided along the ground with a red glow running down them to the Wardheart.
// UV.x is metres along the lane, UV.y -1..1 across it. `energy` is the lane's pulse (GateSiege._animate_lanes).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 lane_color : source_color = vec3(1.0, 0.25, 0.12);
uniform vec3 root_color : source_color = vec3(0.13, 0.085, 0.06);
uniform float energy = 0.15;
uniform float cables = 0.0;   // 1: region 3's lane, three conduits in a clamped tray instead of roots

void fragment() {
	float s = UV.x;
	float v = UV.y;
	float wob = vnoise(vec2(s * 0.7, 3.0)) - 0.5;
	float cover = 0.0;
	float body = 0.0;
	float line = 0.0;
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float c = mix(0.42 * sin(s * 1.25 + fk * 2.094 + wob * 2.0), (fk - 1.0) * 0.46 + wob * 0.12, cables);
		float w = mix(0.2 + 0.1 * vnoise(vec2(s * 1.6, fk * 9.0)), 0.17, cables);
		float d = abs(v - c) / w;
		cover = max(cover, smoothstep(1.0, 0.8, d));
		body = max(body, (1.0 - d * d) * (0.75 + 0.25 * cos(s * 1.25 + fk * 2.094)));
		line = max(line, smoothstep(0.34, 0.0, d) * step(0.3, body));
	}
	float bed = smoothstep(0.95, 0.35, abs(v) + 0.25 * (fbm(vec2(s * 1.5, v * 2.0)) - 0.4));
	float clamp_at = cables * smoothstep(0.14, 0.1, abs(fract(s / 2.5) - 0.5) * 2.5) * step(abs(v), 0.8);
	cover = max(cover, clamp_at);
	line *= 1.0 - clamp_at;
	float run = 0.55 + 0.45 * smoothstep(0.55, 1.0, sin(s * 0.8 - TIME * 3.2) * 0.5 + 0.5);
	ALBEDO = mix(root_color * 0.45, root_color * (0.5 + 0.9 * max(body, 0.0)) * (0.8 + 0.4 * fbm(vec2(s * 5.0, v * 4.0))), cover);
	ROUGHNESS = 0.85;
	EMISSION = lane_color * energy * (line * 1.9 * run + bed * 0.85);
	ALPHA = max(cover, bed * 0.75);
}
