shader_type spatial;
// Aetherworks props (step 274): a flat colour worn in world space: grime pooling low, paint flaked to rust,
// streaks down upright faces. One shader for enamel, steel, concrete and rust (LabKit.worn).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.46, 0.53, 0.49);
uniform vec3 rust_color : source_color = vec3(0.33, 0.19, 0.11);
uniform float rust : hint_range(0.0, 1.0) = 0.5;
uniform float rough = 0.6;
uniform float metal = 0.0;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnorm);
	bool top = an.y > 0.6;
	vec2 uv = top ? wpos.xz : (an.x > an.z ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y));
	float fine = fbm(uv * 3.5 + wpos.y);
	float big = fbm(uv * 0.8 + 3.0);
	vec3 c = base_color * mix(1.08, 0.72, smoothstep(0.35, 0.8, big)) * (0.9 + 0.2 * fine);
	float flake = smoothstep(0.62, 0.68, fbm(uv * 1.7 + 13.0)) * rust;
	float run = top ? 0.0 : smoothstep(0.6, 0.8, vnoise(vec2(uv.x * 4.2, uv.y * 0.3 + 7.0))) * rust * 0.7;
	float w = max(flake, run);
	c = mix(c, rust_color * (0.7 + 0.6 * fine), w * 0.85);
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.95, w);
	METALLIC = metal * (1.0 - w);
	SPECULAR = 0.4;
}
