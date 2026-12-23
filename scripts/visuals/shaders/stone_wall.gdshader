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
// 0: ashlar (as before). 1 (step 180, Blightroot Hollow): dug peat in strata bound by hanging root
// cords; the `vein` glow becomes the odd fungus speck on a root.
// 3 (step 427, the Sunken Belfry): small drowned brick between bands of green bronze, streaked where they weep.
// 4 (step 434, the Wether Barrow): drystone, long flat fieldstones laid dry in uneven courses, turf growing over the top.
// 5 (step 438, the Strike Floor): riveted iron panels to head height with a copper conduit along them, sooted firebrick above.
// 6 (step 445, the Nadir): tall honed panels of night stone, a graduated silver scale round the room at eye height, small stars above it.
uniform int style = 0;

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
	float cord = 0.0;
	if (style == 1) {
		// Peat in soft strata, then root cords hanging down the face, each a lit rounded rope.
		float strata = fbm(vec2(uv.x * 0.15, uv.y * 2.2 + fbm(uv * 0.4) * 1.5));
		c = stone_color * (0.75 + 0.45 * strata) * (0.9 + 0.2 * grain);
		float x = uv.x + (fbm(vec2(uv.x * 0.6, uv.y * 0.35)) - 0.5) * 1.4;
		float lane = fract(x / 0.85);
		float w = 0.12 + 0.18 * hash12(vec2(floor(x / 0.85), 3.0));
		float prof = 1.0 - abs(lane - 0.5) / w;
		cord = smoothstep(0.0, 0.25, prof) * step(0.35, hash12(vec2(floor(x / 0.85), 7.0)));
		cord *= top ? 0.0 : 1.0;
		vec3 rc = moss_color * vec3(0.55, 0.42, 0.4) + vec3(0.08, 0.06, 0.04);
		c = mix(c * (1.0 - 0.35 * smoothstep(-0.4, 0.0, prof) * (1.0 - cord)), rc * (0.6 + 0.6 * clamp(prof, 0.0, 1.0)), cord);
		block = 1.0;
	}
	if (style == 3) {
		vec2 bb = uv / vec2(0.62, 0.24);
		bb.x += step(1.0, mod(floor(bb.y), 2.0)) * 0.5;
		vec2 bf = fract(bb);
		block = top ? 1.0 : smoothstep(0.008, 0.022, min(min(bf.x, 1.0 - bf.x) * 0.62, min(bf.y, 1.0 - bf.y) * 0.24));
		cell = floor(bb);
		c = stone_color * (0.78 + 0.4 * hash12(cell)) * (0.8 + 0.4 * grain);
		vec3 br = vec3(0.3, 0.27, 0.17) * (0.7 + 0.6 * grain);
		br = mix(br, vec3(0.16, 0.33, 0.29), smoothstep(0.4, 0.6, fbm(uv * vec2(4.0, 1.5) + 9.0)));
		float weep = smoothstep(0.55, 0.75, fbm(vec2(uv.x * 5.0, uv.y * 0.35))) * (top ? 0.0 : 1.0);
		c = mix(c, vec3(0.12, 0.25, 0.22), weep * 0.45);
		float band = max(1.0 - smoothstep(0.1, 0.12, abs(uv.y - 0.72)), 1.0 - smoothstep(0.07, 0.09, abs(uv.y - 2.02))) * (top ? 0.0 : 1.0);
		float stud = smoothstep(0.055, 0.035, length(vec2(fract(uv.x * 1.6) / 1.6 - 0.31, uv.y - 0.72)));
		c = mix(c, br * (1.0 + 0.6 * stud), band);
		block = max(block, band);
	}
	if (style == 4) {
		vec2 db = uv;
		db.y += 0.05 * (fbm(vec2(uv.x * 0.7, 3.0)) - 0.5);
		float row = floor(db.y / 0.19);
		float len = 0.5 + 0.55 * hash12(vec2(row, 5.0));
		float x = db.x / len + hash12(vec2(row, 9.0)) * 7.0;
		vec2 dc = vec2(floor(x), row);
		float dx = min(fract(x), 1.0 - fract(x)) * len;
		float dy = min(fract(db.y / 0.19), 1.0 - fract(db.y / 0.19)) * 0.19;
		float thin = 0.012 + 0.018 * hash12(dc + 3.0);
		block = top ? 1.0 : smoothstep(thin * 0.4, thin + 0.012, min(dx, dy) + 0.012 * (grain - 0.5));
		cell = dc;
		c = stone_color * (0.7 + 0.5 * hash12(dc)) * (0.78 + 0.44 * grain);
		c = mix(c, c * vec3(1.08, 0.98, 0.82), hash12(dc + 21.0));
		// Pale lichen on the odd stone.
		c = mix(c, vec3(0.62, 0.62, 0.5), 0.5 * smoothstep(0.62, 0.74, fbm(uv * 2.6 + 40.0)));
	}
	float wet_share = 1.0;
	if (style == 5) {
		wet_share = 0.35;
		vec2 bb = uv / vec2(0.5, 0.2);
		bb.x += step(1.0, mod(floor(bb.y), 2.0)) * 0.5;
		vec2 bf = fract(bb);
		block = top ? 1.0 : smoothstep(0.006, 0.018, min(min(bf.x, 1.0 - bf.x) * 0.5, min(bf.y, 1.0 - bf.y) * 0.2));
		cell = floor(bb);
		c = stone_color * vec3(1.12, 0.92, 0.8) * (0.72 + 0.45 * hash12(cell)) * (0.75 + 0.5 * grain);
		c *= mix(0.55, 1.0, smoothstep(0.3, 0.62, fbm(vec2(uv.x * 0.8, uv.y * 0.3) + 4.0)));   // soot
		if (top) {
			c = vec3(0.13, 0.135, 0.145) * (0.8 + 0.4 * grain);
		} else if (uv.y < 1.72) {
			vec2 pf = vec2((fract(uv.x / 1.25) - 0.5) * 1.25, uv.y);
			float pe = min(0.625 - abs(pf.x), 1.72 - uv.y);
			vec3 iron = vec3(0.175, 0.18, 0.19) * (0.8 + 0.4 * hash12(vec2(floor(uv.x / 1.25), 2.0))) * (0.8 + 0.4 * grain);
			float rv = length(vec2(abs(pf.x) - 0.54, (fract(uv.y / 0.3) - 0.5) * 0.3));
			iron = mix(iron, iron * 1.8, 1.0 - smoothstep(0.022, 0.036, rv));
			iron = mix(iron, vec3(0.27, 0.13, 0.07) * (0.6 + 0.8 * grain), 0.7 * smoothstep(0.58, 0.78, fbm(uv * vec2(3.0, 0.8) + 12.0)));
			c = iron * mix(0.4, 1.0, smoothstep(0.008, 0.024, pe));
			float pipe = (uv.y - 1.2) / 0.085;
			if (abs(pipe) < 1.0) {
				float joint = step(0.46, abs(fract(uv.x / 2.5) - 0.5));
				c = mix(vec3(0.38, 0.245, 0.15), vec3(0.45, 0.36, 0.17), joint) * (0.45 + 0.75 * sqrt(1.0 - pipe * pipe)) * (0.85 + 0.3 * pipe);
			} else {
				c *= 1.0 - 0.45 * (1.0 - smoothstep(1.0, 1.7, -pipe)) * step(pipe, 0.0);
			}
			block = 1.0;
		}
	}
	if (style == 6) {
		wet_share = 0.0;
		float x = uv.x / 1.25;
		float pe = min(fract(x), 1.0 - fract(x)) * 1.25;
		cell = vec2(floor(x), 1.0);
		float veil = smoothstep(0.45, 0.75, fbm(uv * vec2(0.9, 0.6) + 7.0));
		c = stone_color * (0.8 + 0.3 * hash12(cell)) * (0.82 + 0.36 * grain);
		c = mix(c, c * vec3(0.98, 1.08, 1.26), veil * 0.5);
		block = top ? 1.0 : smoothstep(0.01, 0.028, pe);
		if (!top) {
			vec3 silver = moss_color * (0.75 + 0.5 * grain);
			float band = 1.0 - smoothstep(0.012, 0.02, abs(uv.y - 1.62));
			band = max(band, 1.0 - smoothstep(0.012, 0.02, abs(uv.y - 1.38)));
			float t = fract(uv.x * 8.0);
			float major = step(0.99, 1.0 - mod(floor(uv.x * 8.0), 10.0) * 0.1);
			float tick = (1.0 - smoothstep(0.07, 0.13, abs(t - 0.5))) * step(1.38, uv.y) * step(uv.y, mix(1.46, 1.62, major));
			band = max(band, tick);
			c = mix(c, silver, band);
			vec2 sg = floor(uv * 2.2);
			vec2 sp = fract(uv * 2.2) - 0.2 - 0.6 * vec2(hash12(sg + 3.0), hash12(sg + 8.0));
			float st = (1.0 - smoothstep(0.03, 0.075, length(sp))) * step(0.72, hash12(sg)) * step(1.7, uv.y);
			c = mix(c, vec3(0.7, 0.8, 0.95), st);
			block = max(block, band);
		}
	}
	// Wet, darker stone below the waterline, with a greenish tide stain.
	float wet = 1.0 - smoothstep(waterline - 0.1, waterline + 0.15 + 0.15 * grain, wpos.y);
	wet *= wet_share;
	c = mix(c, c * vec3(0.55, 0.68, 0.62), wet);
	// Moss over the top and creeping down the upper course.
	// Patchy on top (stone shows through), creeping a little way down the faces.
	float moss = top ? 0.75 : smoothstep(wall_top - 0.5, wall_top, wpos.y + 0.3 * fbm(uv * 1.3));
	moss *= smoothstep(0.45, 0.72, fbm(uv * 0.55 + 5.0) + (top ? 0.08 : 0.0));
	if (style == 4 && top) {
		moss = 1.0;   // turf
	}
	if (style == 5) {
		moss *= 0.5;   // rust, and less of it
	}
	if (style == 6) {
		moss = top ? 1.0 - smoothstep(0.02, 0.05, abs(min(fract(uv.x / 1.25), 1.0 - fract(uv.x / 1.25)) - 0.1)) : 0.0;   // a silver coping line
		moss *= 0.5;
	}
	c = mix(c, moss_color * (0.6 + 0.5 * grain), moss * 0.85);
	c = mix(c * 0.45, c, block);
	ALBEDO = c;
	ROUGHNESS = mix(0.45, 0.9, 1.0 - wet * 0.6);
	// Aether veins: a few blocks' mortar glows.
	float vein = step(1.0 - vein_share, hash12(cell + 17.0)) * (1.0 - block) * (top ? 0.0 : 1.0);
	if (style == 1) {   // fungus specks on the cords
		vec2 sp = uv * 4.0;
		vein = cord * step(1.0 - vein_share * 0.6, hash12(floor(sp))) * smoothstep(0.35, 0.15, length(fract(sp) - 0.5)) * 0.45;
	}
	if (style >= 4) {   // drystone, iron and night stone hold no aether
		vein = 0.0;
	}
	EMISSION = vein_color * vein * 1.6;
}
