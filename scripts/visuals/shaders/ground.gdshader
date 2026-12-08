shader_type spatial;
// Outdoor ground (field areas), world space: patchy meadow grass with dry patches and bare earth,
// a worn dirt track and sandy banks by the water. Where the track and sand go comes from
// `field_mask` (R: track, G: near water, B: the water, where the ground is cut away), painted by
// FieldArea at 1 px per metre over `mask_rect` (x, z, width, depth), so the track and shores curve
// smoothly instead of following the 5 m grid; noise breaks up their edges. Low contrast, so red and blue telegraphs read on top
// (docs/art 6). Cloud shade drifts over it.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 grass_color : source_color = vec3(0.3, 0.43, 0.2);
uniform vec3 dry_color : source_color = vec3(0.5, 0.5, 0.28);
uniform vec3 earth_color : source_color = vec3(0.42, 0.35, 0.25);
uniform vec3 sand_color : source_color = vec3(0.6, 0.55, 0.42);
uniform sampler2D field_mask : filter_linear, repeat_disable;
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float use_mask = 1.0;
uniform float path_amount : hint_range(0.0, 1.0) = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float big = fbm(p * 0.09);
	float mid = fbm(p * 0.45 + 4.0);
	float fine = vnoise(p * 6.0);
	vec3 grass = mix(grass_color, dry_color, smoothstep(0.45, 0.8, big) * 0.6);
	grass *= 0.86 + 0.24 * mid + 0.08 * fine;
	float bare = smoothstep(0.7, 0.82, fbm(p * 0.3 + 11.0));
	vec3 c = mix(grass, earth_color * (0.88 + 0.2 * mid), bare * 0.6);
	vec2 warp = vec2(fbm(p * 0.35), fbm(p * 0.35 + 7.0)) - 0.5;
	vec2 muv = (p + warp * 1.6 - mask_rect.xy) / mask_rect.zw;
	vec4 m = use_mask > 0.5 ? texture(field_mask, muv) : vec4(path_amount, 0.0, 0.0, 0.0);
	// Open water (B): cut the ground away so the water below shows, along a wavy shore.
	if (m.b + (fbm(p * 0.5 + 3.0) - 0.5) * 0.25 > 0.5) {
		discard;
	}
	// Sand along the water.
	float sand = smoothstep(0.35, 0.6, m.g + (fbm(p * 0.7) - 0.5) * 0.35);
	c = mix(c, sand_color * (0.88 + 0.22 * mid) * (0.95 + 0.08 * fine), sand);
	// The track: earth with faint ruts, edges broken up by grass.
	vec3 dirt = earth_color * (0.86 + 0.26 * mid) * (0.94 + 0.1 * fine);
	dirt *= 1.0 - smoothstep(0.45, 0.52, vnoise(p * vec2(1.4, 0.3))) * 0.08;
	float track = smoothstep(0.42, 0.62, m.r + (fbm(p * 0.9 + 2.0) - 0.5) * 0.3);
	c = mix(c, dirt, track);
	// A few small stones on the track.
	vec2 g = floor(p * 2.2);
	float peb = step(0.985, hash12(g)) * smoothstep(0.3, 0.18, length(fract(p * 2.2) - 0.5)) * track;
	c = mix(c, vec3(0.5, 0.48, 0.45) * (0.8 + 0.3 * hash12(g + 1.0)), peb * 0.7);
	ALBEDO = c * cloud_shade(p, TIME);
	ROUGHNESS = 0.95;
}
