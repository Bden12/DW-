shader_type spatial;
// The Aetherworks Grounds' ground (step 274), world space: a campus gone to seed. Concrete paving in
// 2.5 m slabs, cracked, stained and heaving, with weeds in the joints; a tarmac service road with worn
// edge lines where FieldArea's `field_mask` has the track (R); rank grass where `pave_mask` says the wild
// has won. Water is cut away exactly as in ground.gdshader (B). Low contrast, so telegraphs read on top.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 grass_color : source_color = vec3(0.2, 0.26, 0.17);
uniform vec3 dry_color : source_color = vec3(0.27, 0.28, 0.21);
uniform vec3 earth_color : source_color = vec3(0.21, 0.21, 0.18);
uniform vec3 slab_color : source_color = vec3(0.37, 0.385, 0.365);
uniform vec3 road_color : source_color = vec3(0.17, 0.18, 0.18);
uniform vec3 line_color : source_color = vec3(0.55, 0.5, 0.36);
uniform sampler2D field_mask : filter_linear, repeat_disable;
uniform sampler2D pave_mask : filter_linear, repeat_disable;
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float mid = fbm(p * 0.45 + 4.0);
	float fine = vnoise(p * 6.0);
	vec2 muv = (p - mask_rect.xy) / mask_rect.zw;
	vec2 warp = vec2(fbm(p * 0.35), fbm(p * 0.35 + 7.0)) - 0.5;
	vec4 m = texture(field_mask, muv + warp * 0.5 / mask_rect.zw);
	float water = texture(field_mask, muv + warp * 1.6 / mask_rect.zw).b;
	if (water + (fbm(p * 0.5 + 3.0) - 0.5) * 0.25 > 0.5) {
		discard;
	}
	// The wild: grass, dry patches, bare earth.
	vec3 grass = mix(grass_color, dry_color, smoothstep(0.4, 0.75, fbm(p * 0.13)) * 0.8) * (0.84 + 0.26 * mid + 0.08 * fine);
	grass = mix(grass, earth_color * (0.85 + 0.25 * mid), smoothstep(0.62, 0.78, fbm(p * 0.3 + 11.0)) * 0.7);
	// Paving: slabs with their own tone and tilt, stained, dark joints.
	vec2 s = p / 2.5;
	vec2 cell = floor(s);
	vec2 f = fract(s);
	float h = hash12(cell);
	float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 2.5;
	vec3 slab = slab_color * (0.86 + 0.2 * h) * (0.88 + 0.22 * mid) * (0.96 + 0.06 * fine);
	slab *= 1.0 + 0.07 * ((f.x - 0.5) * (hash12(cell + 5.0) - 0.5) + (f.y - 0.5) * (hash12(cell + 9.0) - 0.5)) * 4.0;
	slab = mix(slab, slab * vec3(0.66, 0.64, 0.6), smoothstep(0.55, 0.7, fbm(p * 0.24 + 33.0)) * 0.7);
	// Cracks: the zero line of a warped noise, on some slabs.
	float ca = hash12(cell + 6.2) * 6.283;   // one jagged line across the slab, at its own angle
	vec2 cd = vec2(cos(ca), sin(ca));
	float cl = dot(f - 0.5, cd) * 2.5 + (vnoise(p * 1.7 + h * 9.0) - 0.5) * 0.9 + (vnoise(p * 6.0) - 0.5) * 0.16;
	float crack = (1.0 - smoothstep(0.008, 0.028, abs(cl))) * step(0.66, hash12(cell + 3.1));
	float joint = 1.0 - smoothstep(0.02, 0.06, e);
	slab *= 1.0 - 0.55 * max(crack, joint);
	// Where the paving has given way: whole slabs first, with a ragged edge.
	float pave = texture(pave_mask, (cell * 2.5 + 1.25 - mask_rect.xy) / mask_rect.zw).r;
	pave = mix(pave, texture(pave_mask, muv).r, 0.65);   // mostly the ground's own outline, a little the slab's
	float keep = smoothstep(0.43, 0.49, pave + (h - 0.5) * 0.1 + (fbm(p * 0.9) - 0.5) * 0.42 - (1.0 - smoothstep(0.0, 0.3, e)) * 0.05);
	// Weeds in the joints and cracks, thickest near the broken edge.
	float weed = max(joint, crack) * smoothstep(0.42, 0.6, fbm(p * 0.5 + 60.0)) * 0.9;
	weed = max(weed, smoothstep(0.72, 0.8, fbm(p * 0.8 + 71.0)) * 0.7);
	slab = mix(slab, grass_color * (0.8 + 0.3 * fine), weed);
	vec3 c = mix(grass, slab, keep);
	// The broken edge throws a thin shadow on the soil.
	c *= 1.0 - 0.3 * keep * (1.0 - keep) * 4.0;
	// The road: patched tarmac, worn lines down both edges.
	float r = m.r + (fbm(p * 0.9 + 2.0) - 0.5) * 0.12;
	float road = smoothstep(0.2, 0.27, r);
	vec3 tar = road_color * (0.85 + 0.3 * mid) * (0.9 + 0.2 * vnoise(p * 14.0));
	tar = mix(tar, road_color * 0.68, step(0.8, hash12(floor(p / vec2(3.1, 2.3)))) * 0.8);
	tar *= 1.0 - 0.5 * (1.0 - smoothstep(0.002, 0.007, abs(vnoise(p * 0.22 + 9.0) + (vnoise(p * 2.3) - 0.5) * 0.12 - 0.5)));
	float line = smoothstep(0.46, 0.49, m.r) * (1.0 - smoothstep(0.55, 0.58, m.r)) * step(0.47, fbm(p * 1.9 + 15.0));
	tar = mix(tar, line_color, line * 0.75);
	tar = mix(tar, grass_color * (0.8 + 0.3 * fine), smoothstep(0.7, 0.78, fbm(p * 0.75 + 21.0)) * 0.75);
	c = mix(c, tar, road);
	// Basin edges: damp, dark concrete.
	c *= 1.0 - 0.4 * smoothstep(0.35, 0.9, m.g);
	ALBEDO = c * cloud_shade(p, TIME);
	ROUGHNESS = mix(0.95, 0.82, max(keep, road));
}
