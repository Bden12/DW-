shader_type spatial;
// Worn flagstones laid in staggered rows, in world space (so every floor box lines up), with
// darker grout, per-stone tone, moss patches and wet, glossy grout. Kept low-contrast so red and
// blue telegraphs read on top (docs/art 6).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.30, 0.36, 0.31);
uniform vec3 moss_color : source_color = vec3(0.2, 0.32, 0.16);
uniform float stone_size = 2.5;
uniform float moss_amount : hint_range(0.0, 1.0) = 0.5;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz / stone_size;
	p.x += step(1.0, mod(floor(p.y), 2.0)) * 0.5;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float stone = smoothstep(0.015, 0.045, edge);
	float tone = 0.9 + 0.16 * hash12(cell);
	float grain = fbm(wpos.xz * 1.9);
	vec3 c = stone_color * tone * (0.88 + 0.24 * grain);
	// Cracks: a thin dark line through some stones.
	float crack = step(0.82, hash12(cell + 3.1)) * (1.0 - smoothstep(0.0, 0.02, abs(f.x - f.y * 0.7 - 0.15)));
	c *= 1.0 - crack * 0.3;
	float moss = smoothstep(0.58, 0.8, fbm(wpos.xz * 0.28 + 11.0)) * moss_amount;
	moss = max(moss, (1.0 - stone) * moss_amount * 0.5);
	c = mix(c, moss_color * (0.8 + 0.4 * grain), moss * 0.65);
	c = mix(c * 0.72, c, stone);
	ALBEDO = c;
	// Grout and low spots hold water: glossier.
	ROUGHNESS = mix(0.35, 0.92, stone) - 0.2 * step(0.7, fbm(wpos.xz * 0.5 + 4.0));
	SPECULAR = 0.35;
}
