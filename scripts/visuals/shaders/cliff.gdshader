shader_type spatial;
// Outdoor rock and hillside (field areas), world space: grass wherever the ground is gentle,
// weathered rock on the steep faces with wavy horizontal strata, cracks and a darker damp foot,
// and a ragged grassy edge where the two meet. Works on the sculpted terrain mesh and on
// boulders alike (it only looks at the surface's slope and world position). Cloud shade drifts
// over it.
#include "res://scripts/visuals/shaders/common.gdshaderinc"
#include "res://scripts/visuals/shaders/relief.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.42, 0.39, 0.34);
uniform vec3 strata_color : source_color = vec3(0.33, 0.3, 0.27);
uniform vec3 grass_color : source_color = vec3(0.3, 0.42, 0.2);
uniform float clouds = 1.0;
// 0: natural rock. 1 (step 274, Aetherworks): poured concrete retaining walls on the steep faces.
uniform int style = 0;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnorm);
	vec2 side_uv = an.x > an.z ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y);
	float grain = fbm(side_uv * 1.7);
	// Rock: strata in wavy horizontal bands of two tones, vertical cracks, a damp foot.
	float band = wpos.y * 1.4 + fbm(wpos.xz * 0.12 + side_uv * vec2(0.2, 0.0)) * 2.4;
	float b = fract(band);
	float tone = hash12(vec2(floor(band), 3.0));
	vec3 rock = mix(rock_color, strata_color, step(0.55, tone)) * (0.8 + 0.32 * grain);
	rock *= 0.8 + 0.25 * smoothstep(0.0, 0.14, b) * smoothstep(1.0, 0.86, b);
	float crack = 1.0 - smoothstep(0.0, 0.04, abs(fract(side_uv.x * 0.42 + 0.3 * vnoise(side_uv * vec2(0.4, 0.8))) - 0.5));
	rock *= 1.0 - crack * 0.35 * step(0.5, vnoise(side_uv * 0.3 + 2.0));
	rock *= mix(0.62, 1.0, smoothstep(0.0, 1.2 + 0.4 * grain, wpos.y));
	if (style == 1) {
		// Lifts of shuttered concrete: form lines, tie holes, water stains from the top, weeds at the foot.
		vec2 q = fract(side_uv / vec2(2.5, 1.5));
		vec2 pc = floor(side_uv / vec2(2.5, 1.5));
		float e = min(min(q.x, 1.0 - q.x) * 2.5, min(q.y, 1.0 - q.y) * 1.5);
		rock = rock_color * (0.9 + 0.16 * hash12(pc)) * (0.82 + 0.3 * grain);
		rock *= mix(0.55, 1.0, smoothstep(0.015, 0.06, e));
		rock *= 1.0 - 0.5 * smoothstep(0.07, 0.045, length(abs(q - 0.5) * vec2(2.5, 1.5) - vec2(0.75, 0.4)));
		float run = smoothstep(0.5, 0.75, vnoise(vec2(side_uv.x * 1.9, side_uv.y * 0.12)));
		rock = mix(rock, strata_color * (0.7 + 0.5 * grain), run * 0.65);
		rock = mix(rock, vec3(0.2, 0.11, 0.06), smoothstep(0.7, 0.85, vnoise(vec2(side_uv.x * 2.7 + 9.0, side_uv.y * 0.2))) * 0.4);
		rock *= mix(0.62, 1.0, smoothstep(0.0, 1.2 + 0.4 * grain, wpos.y));
	}
	// Grass on the gentle ground, with a ragged edge and the odd bare patch.
	float g = fbm(wpos.xz * 0.35);
	vec3 grass = grass_color * (0.78 + 0.4 * g) * (0.92 + 0.16 * vnoise(wpos.xz * 4.0));
	grass = mix(grass, rock_color * 0.85, smoothstep(0.74, 0.86, fbm(wpos.xz * 0.5 + 9.0)) * 0.7);
	float flat_ground = smoothstep(0.62, 0.82, wnorm.y + (fbm(wpos.xz * 0.6) - 0.5) * 0.3);
	flat_ground *= COLOR.b;     // 0 where a piece is bare: its closed top, a chasm's rim
	vec3 c = mix(rock, grass, flat_ground);
	// Down a chasm the light fails: darker and cooler the deeper it goes.
	float depth = smoothstep(-1.5, -11.0, wpos.y);
	c = mix(c, c * vec3(0.32, 0.36, 0.42), depth);
	float rk = relief_at(wpos.xz);
	if (rk > 0.0) {
		// Rock: a coarse, pitted face and a finer grain on it; the grass on top as on the meadow.
		vec2 ruv = an.y > max(an.x, an.z) ? wpos.xz : side_uv;      // a ledge's top is laid from above, or it smears
		vec3 coarse = grit_relief(ruv, 0.22);
		vec3 fine_g = grit_relief(ruv + 3.1, 0.8);
		vec3 gr = grass_relief(wpos.xz, smoothstep(0.42, 0.58, vnoise(wpos.xz * 0.8 + 5.0)));
		vec2 s2 = coarse.xy * 0.55 + fine_g.xy * 0.35;
		vec3 along = an.x > an.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec3 bump_rock = an.y > max(an.x, an.z) ? vec3(s2.x, 0.0, s2.y) : along * s2.x + vec3(0.0, 1.0, 0.0) * s2.y;
		vec3 bump_grass = vec3(gr.x, 0.0, gr.y) * 0.5;
		vec3 wn = normalize(normalize(wnorm) + mix(bump_rock, bump_grass, flat_ground) * rk);
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		// Broken rock instead of drawn lines: soft beds of uneven thickness, big stains, water streaks from the lip, and the
		// light baked into the crag pieces (R: how open the spot is, G: 1 - worn edge; both 1 on plain terrain).
		float lay_y = wpos.y * 0.85 + fbm(wpos.xz * 0.07) * 2.2 + (fine_g.z - 0.5) * 0.35;
		float bed = mix(hash12(vec2(floor(lay_y), 3.0)), hash12(vec2(floor(lay_y) + 1.0, 3.0)), smoothstep(0.72, 0.95, fract(lay_y)));
		float stain = fbm(side_uv * 0.23 + 7.0);
		vec3 stone = mix(strata_color, rock_color * 1.06, smoothstep(0.2, 0.8, bed * 0.75 + stain * 0.25));
		stone *= 0.66 + 0.34 * coarse.z + 0.3 * fine_g.z;
		float streak = smoothstep(0.56, 0.8, vnoise(vec2(side_uv.x * 1.3, side_uv.y * 0.1 + 4.0)));
		stone *= 1.0 - streak * 0.22;
		stone = mix(stone, rock_color * vec3(2.04, 2.23, 1.97) * (0.7 + 0.5 * fine_g.z), smoothstep(0.6, 0.8, fbm(ruv * 1.9 + 19.0)) * 0.25);   // lichen
		float open_ = COLOR.r;
		stone *= mix(0.42, 1.0, open_);
		stone *= 1.0 + (1.0 - COLOR.g) * 0.4;
		// Moss where it can hold: ledges and damp joints, more of it low down.
		float hold = smoothstep(0.3, 0.6, wnorm.y) + (1.0 - open_) * 0.35 * smoothstep(5.0, 0.5, wpos.y);
		vec3 moss = grass_color * vec3(0.8, 0.88, 0.7) * (0.6 + 0.6 * gr.z);
		stone = mix(stone, moss, clamp(hold, 0.0, 1.0) * mix(0.15, 1.0, COLOR.b) * smoothstep(0.4, 0.58, fbm(wpos.xz * 0.8 + wpos.y * 0.5) + 0.12) * 0.75);
		stone *= mix(0.66, 1.0, smoothstep(0.0, 1.0 + 0.5 * coarse.z, wpos.y));
		stone = mix(stone, stone * vec3(0.32, 0.36, 0.42), depth);
		if (style == 1) {     // poured concrete keeps its own form lines: only grain, streaks and moss are added
			stone = rock * (0.72 + 0.34 * coarse.z + 0.22 * fine_g.z) * (1.0 - streak * 0.2);
			stone = mix(stone, moss, smoothstep(0.55, 0.72, fbm(vec2(side_uv.x * 0.7, side_uv.y * 0.35) + 13.0)) * smoothstep(5.0, 0.3, wpos.y) * 0.7);
		}
		vec3 turf = c * (0.74 + 0.5 * gr.z);
		c = mix(c, mix(stone, turf, flat_ground), rk);
	}
	c *= mix(1.0, cloud_shade(wpos.xz, TIME), clouds);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
