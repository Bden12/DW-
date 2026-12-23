shader_type spatial;
// Old bell bronze (step 427, the Knellborn's floors): warm metal where it is rubbed, green patina in the hollows and in streaks
// below them, and a band of aether round the waist that `glow` lights while the bell sounds.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 bronze : source_color = vec3(0.42, 0.3, 0.16);
uniform vec3 patina : source_color = vec3(0.2, 0.38, 0.33);
uniform vec3 aether : source_color = vec3(0.35, 0.8, 1.0);
uniform float glow = 0.0;
uniform float shade = 1.0;

varying vec3 opos;
varying vec3 onorm;

void vertex() {
	opos = VERTEX;
	onorm = NORMAL;
}

void fragment() {
	// A flat top (a float) takes its patina from above; round a waist it runs in streaks.
	vec2 uv = onorm.y > 0.8 ? opos.xz * 1.3 : vec2(atan(opos.z, opos.x) * 1.6 + opos.x * 0.3, opos.y);
	float n = fbm(uv * vec2(3.0, 2.2) + opos.xz);
	float streak = onorm.y > 0.8 ? fbm(uv * 2.6 + 4.0) : fbm(vec2(uv.x * 7.0, uv.y * 0.6));
	float p = smoothstep(0.38, 0.62, n * 0.6 + streak * 0.5);
	vec3 c = mix(bronze, patina, p * 0.85) * (0.75 + 0.5 * fbm(uv * 9.0)) * shade;
	float band = smoothstep(0.035, 0.02, abs(opos.y - 0.27)) + smoothstep(0.02, 0.008, abs(opos.y - 1.07));
	c = mix(c, bronze * 1.25 * shade, clamp(band, 0.0, 1.0) * 0.7);
	ALBEDO = c;
	METALLIC = mix(0.75, 0.15, p);
	ROUGHNESS = mix(0.38, 0.85, p);
	float mark = smoothstep(0.03, 0.012, abs(opos.y - 0.66 - 0.06 * sin(uv.x * 9.0)));
	EMISSION = aether * glow * (mark + 0.12 * (1.0 - p));
}
