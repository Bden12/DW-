shader_type spatial;
// The camp's cloth (step 309): pennants on the street lines and long banners on the walls, pinned at
// the top edge and moving in the same gusts as the foliage. Instance colour = the cloth's colour
// (linear), INSTANCE_CUSTOM.x = phase, .y = emblem (0 none, 1 the camp's shard, 2 the Spire,
// 3 the Hollow, 4 the Crucible, 5 the Citadel, 6 the Lantern Deep).
#include "res://scripts/visuals/shaders/common.gdshaderinc"
render_mode cull_disabled;

uniform float sway = 0.2;
uniform float taper : hint_range(0.0, 1.0) = 0.0;   // 1 = cut to a point

varying vec3 wpos;
varying flat vec2 info;

void vertex() {
	info = INSTANCE_CUSTOM.xy;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = UV.y;
	float gust = 0.55 + 0.45 * sin(TIME * 0.7 + wpos.x * 0.05);
	float w = sin(TIME * 2.6 + info.x * 6.28 - d * 3.0 + UV.x * 1.6);
	VERTEX.z += (w * 0.6 + 0.5) * sway * gust * d;
	VERTEX.x += sin(TIME * 1.7 + info.x * 9.0 - d * 2.0) * sway * 0.2 * d;
	VERTEX.x *= 1.0 - taper * d * 0.96;
	NORMAL = normalize(NORMAL + vec3(0.0, 0.0, 0.0) + vec3(cos(TIME * 2.6 + info.x * 6.28 - d * 3.0 + UV.x * 1.6) * 0.35 * d, 0.0, 0.0));
}

void fragment() {
	vec3 c = COLOR.rgb * (0.9 + 0.14 * vnoise(UV * vec2(60.0, 90.0)));
	vec3 pale = vec3(0.78, 0.84, 0.88);
	vec2 e = min(UV, 1.0 - UV);
	if (taper < 0.5) {
		float hem = 1.0 - step(0.06, e.x);
		c = mix(c, pale * 0.7, hem * 0.8);
		if (info.y > 0.5) {
			vec2 q = (UV - vec2(0.5, 0.36)) * vec2(1.0, 2.6);
			float d;
			if (info.y < 1.5) {   // a shard: a tall diamond with its facet cut out
				float dia = abs(q.x) * 1.7 + abs(q.y) * 0.95;
				d = step(dia, 0.42) * step(0.035, abs(q.x - q.y * 0.16));
			} else if (info.y > 2.5) {
				float r = length(q);
				float a = atan(q.y, q.x);
				if (info.y < 3.5) {          // the Hollow: a toadstool
					d = step(length(q * vec2(0.8, 1.0) - vec2(0.0, 0.02)), 0.34) * step(q.y, 0.02);
					d = max(d, step(abs(q.x), 0.075 + 0.05 * q.y) * step(0.0, q.y) * step(q.y, 0.42));
					d *= step(0.07, length(q - vec2(-0.14, -0.12))) * step(0.055, length(q - vec2(0.12, -0.18)));
				} else if (info.y < 4.5) {   // the Crucible: a cog
					d = step(r, 0.29 + 0.07 * step(0.0, sin(a * 8.0))) * step(0.13, r);
				} else if (info.y < 5.5) {   // the Citadel: a star in its orbit
					d = step(abs(r - 0.36), 0.022);
					d = max(d, step(pow(abs(q.x), 0.5) + pow(abs(q.y), 0.5), 0.53));
					d = max(d, step(length(q - vec2(0.255, -0.255)), 0.07));
				} else {                     // the Lantern Deep: a hung lamp
					d = step(abs(q.x), 0.2) * step(abs(q.y), 0.24) * step(0.035, abs(abs(q.x) - 0.13));
					d = max(d, step(abs(q.x), 0.26) * step(abs(abs(q.y) - 0.27), 0.035));
					d = max(d, step(abs(length(q - vec2(0.0, -0.36)) - 0.09), 0.022));
				}
			} else {              // the Spire over three waves
				d = step(abs(q.x), 0.2 * clamp((q.y + 0.5) * 0.9, 0.0, 1.0)) * step(q.y, 0.25) * step(-0.5, q.y);
				float wave = abs(fract((q.y - 0.36 + sin(q.x * 14.0) * 0.035) / 0.15) - 0.5);
				d = max(d, step(wave, 0.17) * step(0.34, q.y) * step(q.y, 0.76) * step(abs(q.x), 0.34));
			}
			c = mix(c, pale, d * 0.9);
		}
	}
	ALBEDO = c;
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	BACKLIGHT = c * 0.35;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
