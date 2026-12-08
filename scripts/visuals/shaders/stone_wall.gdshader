shader_type spatial;
// Dark ashlar blocks in world space: staggered courses, mortar, per-block tone, a darker
// waterline at the foot, moss on top, and the odd aether vein glowing in the mortar
// (docs/art 6: dark stone, moss on top edges, aether veins).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.33, 0.33, 0.36);
uniform vec3 moss_color : source_color = vec3(0.24, 0.36, 0.18);
uniform vec3 vein_color : source_color = vec3(0.3, 0.65, 1.0);
uniform float wall_top = 2.5;
uniform float waterline = 0.45;
uniform float vein_share : hint_range(0.0, 1.0) = 0.04;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnorm);
	bool top = an.y > 0.5;
	vec2 uv = top ? wpos.xz : (an.x > an.z ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y));
	vec2 b = uv / vec2(1.25, 0.5);
	b.x += step(1.0, mod(floor(b.y), 2.0)) * 0.5;
	vec2 cell = floor(b);
	vec2 f = fract(b);
	float ex = min(f.x, 1.0 - f.x) * 1.25;
	float ey = min(f.y, 1.0 - f.y) * 0.5;
	float block = smoothstep(0.012, 0.03, min(ex, ey));
	float tone = 0.8 + 0.35 * hash12(cell);
	float grain = fbm(uv * 3.0);
	vec3 c = stone_color * tone * (0.8 + 0.4 * grain);
	if (top) {
		block = 1.0;
	}
	// Wet, darker stone below the waterline, with a greenish tide stain.
	float wet = 1.0 - smoothstep(waterline - 0.1, waterline + 0.15 + 0.15 * grain, wpos.y);
	c = mix(c, c * vec3(0.55, 0.68, 0.62), wet);
	// Moss over the top and creeping down the upper course.
	// Patchy on top (stone shows through), creeping a little way down the faces.
	float moss = top ? 0.75 : smoothstep(wall_top - 0.5, wall_top, wpos.y + 0.3 * fbm(uv * 1.3));
	moss *= smoothstep(0.45, 0.72, fbm(uv * 0.55 + 5.0) + (top ? 0.08 : 0.0));
	c = mix(c, moss_color * (0.6 + 0.5 * grain), moss * 0.85);
	c = mix(c * 0.45, c, block);
	ALBEDO = c;
	ROUGHNESS = mix(0.45, 0.9, 1.0 - wet * 0.6);
	// Aether veins: a few blocks' mortar glows.
	float vein = step(1.0 - vein_share, hash12(cell + 17.0)) * (1.0 - block) * (top ? 0.0 : 1.0);
	EMISSION = vein_color * vein * 1.6;
}
