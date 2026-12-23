shader_type spatial;
// The Nadir's floors (step 445): the observatory's night stone, blue-black and honed. Paths (style 0) are long slabs with a silver thread down each
// joint and a star let in here and there; rooms (style 1) are square flags with arcs of a great sky chart cut across them and constellations between.
// Low contrast, so red and blue read on top.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.2, 0.205, 0.28);
uniform vec3 silver_color : source_color = vec3(0.5, 0.54, 0.62);
uniform int style = 0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// The star of a 5 m chart cell, away from its edges.
vec2 star_of(vec2 cell) {
	return (cell + 0.2 + 0.6 * vec2(hash12(cell + 1.7), hash12(cell + 9.1))) * 5.0;
}

void fragment() {
	vec2 q = wpos.xz;
	float grain = fbm(q * 4.0);
	float broad = fbm(q * 0.3 + 11.0);
	vec2 size = style == 0 ? vec2(1.25, 2.5) : vec2(2.5);
	vec2 p = q / size;
	if (style == 0) {
		p.y += 0.5 * mod(floor(p.x), 2.0);
	}
	vec2 cell = floor(p);
	vec2 f = (0.5 - abs(fract(p) - 0.5)) * size;
	float edge = min(f.x, f.y);
	vec3 c = stone_color * (0.8 + 0.34 * hash12(cell)) * (0.84 + 0.3 * grain);
	// Cloudy veins in the stone, as if it held a sky.
	float veil = smoothstep(0.45, 0.75, fbm(q * 0.9 + vec2(broad * 3.0)));
	c = mix(c, c * vec3(0.98, 1.08, 1.26), veil * 0.55);
	c *= mix(0.45, 1.0, smoothstep(0.012, 0.035, edge));
	float inlay = 0.0;
	float star = 0.0;
	if (style == 0) {
		inlay = (1.0 - smoothstep(0.012, 0.022, abs(f.x - 0.09))) * 0.35;
		vec2 at = (cell + vec2(0.5, 0.5)) * size;
		at.y -= 0.5 * mod(cell.x, 2.0) * size.y;
		star = (1.0 - smoothstep(0.02, 0.05, length(q - at))) * step(0.8, hash12(cell + 4.0));
	} else {
		float r = length(q - vec2(4.0, 60.0));                             // the chart's great circles, seen from below
		inlay = (1.0 - smoothstep(0.03, 0.045, abs(fract(r / 10.0) - 0.5) * 10.0)) * 0.6;
		float tick = step(0.86, fract(atan(q.y - 60.0, q.x - 4.0) * 90.0)) * (1.0 - smoothstep(0.16, 0.18, abs((fract(r / 10.0) - 0.5) * 10.0 - 0.18)));
		inlay = max(inlay, tick * 0.45);
		vec2 g = floor(q / 5.0);
		vec2 here = star_of(g);
		star = 1.0 - smoothstep(0.035, 0.08, length(q - here));
		for (int i = 0; i < 4; i++) {
			vec2 n = i == 0 ? vec2(1.0, 0.0) : i == 1 ? vec2(-1.0, 0.0) : i == 2 ? vec2(0.0, 1.0) : vec2(0.0, -1.0);
			vec2 lo = min(g, g + n);
			float on = step(0.45, hash12(lo * 1.3 + (i < 2 ? 3.0 : 21.0)));
			inlay = max(inlay, on * 0.5 * (1.0 - smoothstep(0.014, 0.026, seg(q, here, star_of(g + n)))));
		}
	}
	c = mix(c, silver_color * (0.75 + 0.4 * grain), inlay);
	c = mix(c, vec3(0.6, 0.7, 0.85), star);
	ALBEDO = c;
	ROUGHNESS = mix(0.5, 0.36, inlay);
	METALLIC = 0.3 * inlay;
	SPECULAR = 0.4;
	EMISSION = vec3(0.45, 0.65, 0.9) * star * 0.7;
}
