shader_type spatial;
// Alloy deck and wall plating for the Frontier Camp (art README 6, Camp): square panels in world
// space (so every box lines up), dark seams with a slight bevel, two alloy tones, a faint brushed
// grain and wear, and aether conduits: some seams carry a thin glowing line with a slow pulse
// running along it. Floors use the top face; walls the side faces. Kept low-contrast so red and
// blue telegraphs read on top.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 alloy_color : source_color = vec3(0.6, 0.64, 0.68);
uniform vec3 alloy_dark : source_color = vec3(0.38, 0.42, 0.48);
uniform vec3 glow_color : source_color = vec3(0.3, 0.75, 1.0);
uniform float panel_size = 2.0;
// Share of panels whose seams carry a conduit, and how bright it glows.
uniform float glow_share : hint_range(0.0, 1.0) = 0.12;
uniform float glow_energy = 2.4;
// Share of panels in the darker tone.
uniform float dark_share : hint_range(0.0, 1.0) = 0.3;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Top faces: the ground plan; side faces: along the wall and up.
	vec2 uv = abs(wnorm.y) > 0.5 ? wpos.xz : vec2(abs(wnorm.x) > 0.5 ? wpos.z : wpos.x, wpos.y);
	vec2 p = uv / panel_size;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * panel_size;   // metres to the seam
	float seam = 1.0 - smoothstep(0.02, 0.04, e);
	float bevel = smoothstep(0.04, 0.12, e);
	float h = hash12(cell);
	vec3 c = mix(alloy_color, alloy_dark, step(1.0 - dark_share, h));
	c *= 0.95 + 0.08 * hash12(cell + 7.3);
	// Brushed grain along the panel, and a little wear.
	float grain = vnoise(vec2(uv.x * 0.6, uv.y * 38.0));
	c *= 0.96 + 0.06 * grain;
	c *= 1.0 - 0.07 * smoothstep(0.55, 0.85, fbm(uv * 0.35 + 5.0));
	// A small inset on some panels (a hatch or vent).
	float inset = step(0.82, hash12(cell + 2.7));
	vec2 q = abs(f - 0.5) * panel_size;
	float hatch = inset * (1.0 - smoothstep(0.0, 0.02, abs(max(q.x, q.y) - panel_size * 0.24)));
	c *= 1.0 - hatch * 0.3;
	c *= 0.9 + 0.1 * bevel;
	c = mix(c, c * 0.42, seam);
	ALBEDO = c;
	ROUGHNESS = mix(0.5, 0.32, bevel) + 0.08 * grain;
	METALLIC = 0.15;
	SPECULAR = 0.6;
	// Conduits: a lit seam round a few panels, with a slow pulse running along it.
	float lit = step(h, glow_share);
	float line = (1.0 - smoothstep(0.004, 0.014, e)) * lit;
	float pulse = 0.65 + 0.35 * sin(TIME * 1.6 - (uv.x + uv.y) * 0.45);
	EMISSION = glow_color * line * pulse * glow_energy;
}
