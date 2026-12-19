shader_type spatial;
// The Crucible's floors (step 274), world space so every floor box lines up. style 0, the rooms: square
// vinyl lab tiles, grimy, some lifted off the dark screed, with water stains and rust. style 1, the
// corridors: steel deck plates with a grating channel. Kept low-contrast so red and blue telegraphs
// read on top (docs/art 6).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 tile_color : source_color = vec3(0.42, 0.46, 0.44);
uniform vec3 moss_color : source_color = vec3(0.2, 0.32, 0.16);
uniform vec3 rust_color : source_color = vec3(0.22, 0.165, 0.11);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.4;
uniform int style = 0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = wpos.xz;
	float grime = fbm(w * 0.33 + 3.0);
	float fine = fbm(w * 2.6);
	vec3 c;
	float rough;
	float metal = 0.0;
	float seam;
	if (style == 0) {
		vec2 p = w / 1.25;
		vec2 cell = floor(p);
		vec2 f = fract(p);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 1.25;
		seam = 1.0 - smoothstep(0.008, 0.03, e);
		float h = hash12(cell);
		c = tile_color * (0.93 + 0.1 * h);
		// A checker of two close greys: what makes it a laid lab floor at a glance.
		c *= mod(cell.x + cell.y, 2.0) < 0.5 ? 1.0 : 0.87;
		c *= mix(1.08, 0.66, smoothstep(0.3, 0.75, grime)) * (0.93 + 0.12 * fine);
		// Lifted tiles, in patches: the dark screed under them, ribbed by the glue comb.
		float gone = step(0.63, fbm(cell * 0.31 + 19.0) + (h - 0.5) * 0.22);
		float comb = 0.92 + 0.08 * vnoise(w * vec2(2.0, 9.0));
		vec3 screed = vec3(0.105, 0.11, 0.105) * comb * (0.8 + 0.5 * fine);
		float lip = gone * smoothstep(0.09, 0.0, e);
		c = mix(c, screed * (1.0 - 0.5 * lip), gone);
		// A crack across the odd tile.
		float crack = step(0.86, hash12(cell + 3.1)) * (1.0 - smoothstep(0.0, 0.018, abs(f.x - f.y * 0.7 - 0.15 + 0.12 * (vnoise(w * 5.0) - 0.5))));
		c *= 1.0 - crack * 0.45 * (1.0 - gone);
		c = mix(c, c * 0.5, seam * (1.0 - gone));
		rough = mix(mix(0.42, 0.8, smoothstep(0.3, 0.7, grime)), 0.95, gone);
	} else {
		vec2 p = w / 2.5;
		vec2 cell = floor(p);
		vec2 f = fract(p);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * 2.5;
		seam = 1.0 - smoothstep(0.015, 0.045, e);
		c = tile_color * (0.9 + 0.16 * hash12(cell)) * mix(1.05, 0.72, smoothstep(0.3, 0.75, grime));
		// Tread studs, worn away where the grime is.
		vec2 s = fract(w * 4.0 + vec2(0.0, 0.5 * step(0.5, fract(w.x * 2.0)))) - 0.5;
		c *= 1.0 + 0.1 * smoothstep(0.24, 0.12, length(s * vec2(1.0, 1.7))) * (1.0 - smoothstep(0.35, 0.7, grime));
		// Some plates are open gratings over a black channel.
		float grate = step(0.76, hash12(cell + 8.4)) * step(0.16, e);
		float bars = smoothstep(0.26, 0.36, abs(fract(w.x * 5.0) - 0.5)) ;
		bars = max(bars, smoothstep(0.42, 0.46, abs(fract(w.y * 1.6) - 0.5)));
		c = mix(c, mix(vec3(0.018, 0.022, 0.024), c * 0.8, bars), grate);
		// Bolts in the plates' corners.
		vec2 q = min(f, 1.0 - f) * 2.5 - 0.14;
		c *= 1.0 - 0.4 * smoothstep(0.045, 0.03, length(q));
		c = mix(c, c * 0.4, seam);
		rough = mix(0.5, 0.85, smoothstep(0.3, 0.7, grime));
		metal = 0.2;
	}
	// Rust and old water: ringed stains bled out from the seams.
	float st = fbm(w * 0.21 + 41.0);
	float stain = smoothstep(0.55, 0.72, st);
	float ring = stain * smoothstep(0.45, 0.7, fine);
	c = mix(c, c * vec3(0.8, 0.7, 0.6), stain * 0.5);
	c = mix(c, rust_color * (0.8 + 0.4 * fine), ring * 0.22 + seam * smoothstep(0.5, 0.75, st) * 0.5);
	// The wild coming back in: moss along the seams first, then in mats.
	float m = smoothstep(0.6, 0.78, fbm(w * 0.26 + 11.0)) * moss_amount;
	m = max(m * smoothstep(0.35, 0.6, fine + seam * 0.4), seam * smoothstep(0.48, 0.62, fbm(w * 0.26 + 11.0)) * moss_amount);
	c = mix(c, moss_color * (0.7 + 0.5 * fine), m);
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.95, m);
	METALLIC = metal * (1.0 - m);
	SPECULAR = 0.4;
}
