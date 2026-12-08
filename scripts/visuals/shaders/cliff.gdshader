shader_type spatial;
// Outdoor rock and hillside (field areas), world space: grass wherever the ground is gentle,
// weathered rock on the steep faces with wavy horizontal strata, cracks and a darker damp foot,
// and a ragged grassy edge where the two meet. Works on the sculpted terrain mesh and on
// boulders alike (it only looks at the surface's slope and world position). Cloud shade drifts
// over it.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.42, 0.39, 0.34);
uniform vec3 strata_color : source_color = vec3(0.33, 0.3, 0.27);
uniform vec3 grass_color : source_color = vec3(0.3, 0.42, 0.2);
uniform float clouds = 1.0;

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
	// Grass on the gentle ground, with a ragged edge and the odd bare patch.
	float g = fbm(wpos.xz * 0.35);
	vec3 grass = grass_color * (0.78 + 0.4 * g) * (0.92 + 0.16 * vnoise(wpos.xz * 4.0));
	grass = mix(grass, rock_color * 0.85, smoothstep(0.74, 0.86, fbm(wpos.xz * 0.5 + 9.0)) * 0.7);
	float flat_ground = smoothstep(0.62, 0.82, wnorm.y + (fbm(wpos.xz * 0.6) - 0.5) * 0.3);
	vec3 c = mix(rock, grass, flat_ground);
	// Down a chasm the light fails: darker and cooler the deeper it goes.
	float depth = smoothstep(-1.5, -11.0, wpos.y);
	c = mix(c, c * vec3(0.32, 0.36, 0.42), depth);
	c *= mix(1.0, cloud_shade(wpos.xz, TIME), clouds);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
