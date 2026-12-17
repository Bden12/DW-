shader_type spatial;
// Blightroot Hollow's floor (step 180): packed peat under a net of roots, in world space, so every
// floor box lines up. No tile grid (the Spire's flagstones read as built stone; the Hollow is dug and
// grown). Layered bottom to top as a forest floor is: peat, then roots, then moss and wet hollows,
// then grit. Low contrast, so red and blue telegraphs read on top (docs/art 6).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 earth_color : source_color = vec3(0.24, 0.22, 0.17);
uniform vec3 moss_color : source_color = vec3(0.2, 0.28, 0.13);
uniform vec3 root_color : source_color = vec3(0.17, 0.13, 0.1);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.5;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// A thin root: 1 on the line where warped noise crosses `level`, with a rounded, lit profile.
float root_line(vec2 p, float scale, float level, float width, out float side) {
	vec2 q = p * scale;
	q += vec2(fbm(q * 0.7 + 3.0), fbm(q * 0.7 + 9.0)) * 1.6;
	float n = fbm(q);
	float w = 0.018 * width * (0.6 + 0.8 * vnoise(q * 1.3));   // roots swell and thin
	side = sign(n - level);
	return smoothstep(0.0, 0.45, 1.0 - abs(n - level) / w);
}

void fragment() {
	vec2 p = wpos.xz;
	float big = fbm(p * 0.12);
	float mid = fbm(p * 0.6 + 4.0);
	float fine = vnoise(p * 7.0);
	// Peat: dark and a little uneven, lighter where it is trodden and dry.
	vec3 c = earth_color * (0.82 + 0.3 * big) * (0.9 + 0.2 * mid) * (0.95 + 0.1 * fine);
	float trodden = smoothstep(0.55, 0.75, fbm(p * 0.2 + 30.0));
	c = mix(c, earth_color * vec3(1.12, 1.08, 1.0), trodden * 0.35);
	// Roots: two nets, thick ones far apart and thin ones between, each with a lit top edge.
	float s1;
	float s2;
	float thick = root_line(p, 0.22, 0.5, 1.6, s1);
	float thin = root_line(p + 17.0, 0.55, 0.52, 0.9, s2) * (1.0 - thick);
	float root = max(thick, thin * 0.8);
	vec3 rc = root_color * (0.85 + 0.35 * vnoise(p * vec2(9.0, 2.0)));
	c = mix(c * (1.0 - 0.25 * smoothstep(0.0, 0.6, root)), rc, root);   // a dark seam, then the root
	c += vec3(0.05, 0.04, 0.025) * thick * step(0.0, s1);              // the lit side of a thick root
	// Moss in the damp, out of the trodden middle.
	float moss = smoothstep(0.58, 0.78, fbm(p * 0.3 + 11.0)) * moss_amount * (1.0 - trodden * 0.7);
	c = mix(c, moss_color * (0.75 + 0.45 * mid), moss * 0.7 * (1.0 - root * 0.5));
	// Wet hollows: darker, glossy peat (they hold the drips).
	float damp = smoothstep(0.66, 0.74, fbm(p * 0.18 + 41.0));
	c = mix(c, c * 0.62, damp * (1.0 - root));
	// Grit: a few pale pebbles and seeds.
	vec2 g = floor(p * 3.0);
	float peb = step(0.996, hash12(g)) * smoothstep(0.32, 0.18, length(fract(p * 3.0) - 0.5));
	c = mix(c, vec3(0.26, 0.25, 0.22), peb * 0.6 * (1.0 - root));
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.35, damp * (1.0 - root)) - 0.15 * root;
	SPECULAR = 0.35;
}
