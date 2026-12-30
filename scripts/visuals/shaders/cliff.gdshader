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
	vec3 c = mix(rock, grass, flat_ground);
	// Down a chasm the light fails: darker and cooler the deeper it goes.
	float depth = smoothstep(-1.5, -11.0, wpos.y);
	c = mix(c, c * vec3(0.32, 0.36, 0.42), depth);
	float rk = relief_at(wpos.xz);
	if (rk > 0.0) {
		// Rock: a coarse, pitted face and a finer grain on it; the grass on top as on the meadow.
		vec3 coarse = grit_relief(side_uv, 0.22);
		vec3 fine_g = grit_relief(side_uv + 3.1, 0.8);
		vec3 gr = grass_relief(wpos.xz, smoothstep(0.42, 0.58, vnoise(wpos.xz * 0.8 + 5.0)));
		vec2 s2 = coarse.xy * 0.5 + fine_g.xy * 0.25;
		vec3 along = an.x > an.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
		vec3 bump_rock = along * s2.x + vec3(0.0, 1.0, 0.0) * s2.y;
		vec3 bump_grass = vec3(gr.x, 0.0, gr.y) * 0.5;
		vec3 wn = normalize(normalize(wnorm) + mix(bump_rock, bump_grass, flat_ground) * rk);
		NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
		c *= mix(1.0, mix(0.72 + 0.32 * coarse.z + 0.22 * fine_g.z, 0.74 + 0.5 * gr.z, flat_ground), rk);
	}
	c *= mix(1.0, cloud_shade(wpos.xz, TIME), clouds);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
