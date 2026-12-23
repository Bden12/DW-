shader_type spatial;
// The Strike Floor's decks (step 438): blackened iron. Paths (style 0) are checkerplate, trodden bright down the middle of the wear; rooms (style 1)
// are riveted plates two and a half metres wide, stained by heat, with a copper bus-bar let into every fourth seam. Low contrast, so red and
// blue read on top.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 iron_color : source_color = vec3(0.26, 0.262, 0.268);
uniform vec3 rust_color : source_color = vec3(0.3, 0.15, 0.08);
uniform int style = 0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// One raised lozenge a cell, turned the other way in every second one.
float lozenge(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p) - 0.5;
	float s = mod(i.x + i.y, 2.0) < 0.5 ? 1.0 : -1.0;
	vec2 r = vec2(f.x + s * f.y, f.y - s * f.x) * 0.7071;
	return 1.0 - smoothstep(0.8, 1.05, length(r / vec2(0.44, 0.13)));
}

void fragment() {
	vec2 q = wpos.xz;
	float grain = fbm(q * 5.0);
	float broad = fbm(q * 0.35 + 3.0);
	vec3 c = iron_color * (0.82 + 0.3 * grain);
	float rough = 0.62;
	float metal = 0.25;
	if (style == 0) {
		float z = lozenge(q / 0.2);
		float worn = smoothstep(0.4, 0.65, broad);
		c = mix(c * 0.8, c * mix(1.12, 1.45, worn), z);
		vec2 s = abs(fract(q / 2.5) - 0.5) * 2.5;
		c *= 1.0 - 0.5 * smoothstep(1.215, 1.24, max(s.x, s.y));
	} else {
		vec2 p = q / 2.5;
		vec2 cell = floor(p);
		vec2 f = (fract(p) - 0.5) * 2.5;
		vec2 a = abs(f);
		float edge = 1.25 - max(a.x, a.y);
		c *= 0.86 + 0.26 * hash12(cell);
		// Heat has blued some plates and browned others.
		float stain = smoothstep(0.35, 0.75, fbm(q * 0.6 + cell * 3.1));
		c = mix(c, c * (hash12(cell + 5.0) > 0.5 ? vec3(0.86, 0.95, 1.16) : vec3(1.16, 0.98, 0.8)), stain * 0.8);
		c = mix(c, c * 1.12, smoothstep(0.02, 0.05, edge) * (1.0 - smoothstep(0.05, 0.09, edge)));
		// Rivets: six along every edge.
		vec2 along = a.x > a.y ? f.yx : f;
		float rv = length(vec2(fract(along.x / 0.4 + 0.5) * 0.4 - 0.2, edge - 0.16));
		c = mix(c, iron_color * 1.75, (1.0 - smoothstep(0.03, 0.045, rv)) * step(max(abs(along.x), 0.0), 1.12));
		c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.02, abs(rv - 0.055)));
		c *= mix(0.42, 1.0, smoothstep(0.012, 0.03, edge));
		// The bus-bar in every fourth seam.
		float bus = abs(fract(q.x / 10.0 + 0.5) - 0.5) * 10.0;
		float bar = 1.0 - smoothstep(0.07, 0.085, bus);
		c = mix(c * (1.0 - 0.4 * (1.0 - smoothstep(0.085, 0.12, bus))), vec3(0.34, 0.225, 0.135) * (0.8 + 0.4 * grain), bar);
		rough = mix(0.58, 0.45, bar);
		metal = 0.3;
	}
	// Rust where the damp gets in, and a film of oil.
	float rust = smoothstep(0.6, 0.78, fbm(q * 1.1 + 20.0)) * 0.42;
	c = mix(c, rust_color * (0.6 + 0.7 * grain), rust);
	float oil = smoothstep(0.66, 0.72, fbm(q * 0.5 + 60.0));
	c *= 1.0 - 0.35 * oil;
	ALBEDO = c;
	ROUGHNESS = mix(mix(rough, 0.95, rust), 0.3, oil * 0.7);
	METALLIC = metal * (1.0 - rust);
	SPECULAR = 0.35;
}
