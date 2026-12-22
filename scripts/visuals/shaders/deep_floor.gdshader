shader_type spatial;
// The Lantern Deep's floor (step 402, GDD 20), in world space over a baked map of the segment (DeepRock.mask):
//   R how near the lampway (the beetles' road) is   G standing water   B how near a wall is
// Silt and flat bedrock, a causeway of worn slabs down the lampway, and black water with slow rings. Low contrast
// under the lamp, so red and blue marks read on top (docs/art 6).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform sampler2D mask : hint_default_black, filter_linear, repeat_disable;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);        // x, z, width, depth of the map (m)
uniform vec3 silt_color : source_color = vec3(0.25, 0.235, 0.225);
uniform vec3 rock_color : source_color = vec3(0.24, 0.255, 0.295);
uniform vec3 slab_color : source_color = vec3(0.33, 0.325, 0.325);
uniform vec3 water_color : source_color = vec3(0.010, 0.040, 0.046);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Nearest and second-nearest cell point: slabs and cracked bedrock. x: distance to the edge, y: the cell's own number.
vec2 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float h = hash12(i + g);
			vec2 o = g + 0.18 + 0.64 * vec2(h, hash12(i + g + 41.0)) - f;
			float d = dot(o, o);
			if (d < d1) { d2 = d1; d1 = d; id = h; } else if (d < d2) { d2 = d; }
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}

// Laid paving: courses of uneven stones, their sides worn crooked. x: metres in from the edge, y: the stone's number.
vec2 paving(vec2 p) {
	p += (vec2(vnoise(p * 1.1), vnoise(p * 1.1 + 19.0)) - 0.5) * 0.34 + (vec2(vnoise(p * 5.0), vnoise(p * 5.0 + 9.0)) - 0.5) * 0.07;
	float tall = 0.74;
	float row = floor(p.y / tall);
	float y = fract(p.y / tall) * tall;
	float wide = 0.85 + 0.55 * hash12(vec2(row, 7.0));
	float x = p.x / wide + hash12(vec2(row, 3.0));
	float col = floor(x);
	// Each joint sits a little off its mark.
	float l = 0.28 * (hash12(vec2(col, row)) - 0.5);
	float r = 1.0 + 0.28 * (hash12(vec2(col + 1.0, row)) - 0.5);
	float fx = fract(x);
	if (fx < l) { col -= 1.0; r = l; l = 0.28 * (hash12(vec2(col, row)) - 0.5) - 1.0; }
	else if (fx > r) { col += 1.0; l = r; r = 2.0 + 0.28 * (hash12(vec2(col + 1.0, row)) - 0.5); }
	vec2 d = vec2(min(fx - l, r - fx) * wide, min(y, tall - y));
	// Rounded corners.
	vec2 k = max(vec2(0.14) - d, 0.0);
	float e = min(min(d.x, d.y), 0.14 - length(k));
	return vec2(e, hash12(vec2(col, row) + 71.0));
}

float ground(vec2 p) {
	return fbm(p * 0.8) * 0.12 + vnoise(p * 5.0) * 0.018 + vnoise(p * 13.0) * 0.006;
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 m = texture(mask, (p - area.xy) / area.zw).rgb;
	float rough = fbm(p * 0.9 + 3.0);
	float grain = fbm(p * 4.3);
	// Bedrock showing through silt.
	vec2 rk = cells(p * 0.42 + vnoise(p * 0.5) * 0.5);
	float crack = smoothstep(0.0, 0.05, rk.x);
	vec3 bed = rock_color * (0.72 + 0.4 * rk.y) * (0.75 + 0.45 * grain) * (0.55 + 0.45 * crack);
	float silt = smoothstep(0.36, 0.62, fbm(p * 0.33 + 17.0) + 0.12 * (1.0 - crack));
	vec3 c = mix(bed, silt_color * (0.78 + 0.4 * grain), silt);
	// The lampway: laid slabs, hollowed by feet, broken away at the edges.
	float way = smoothstep(0.42, 0.56, m.r + (rough - 0.5) * 0.5);
	vec2 sl = paving(p);
	float keep = step(0.2, sl.y + m.r * 0.45 - 0.2) * way;
	float joint = smoothstep(0.012, 0.06, sl.x);
	float chip = smoothstep(0.62, 0.7, vnoise(p * 3.7 + sl.y * 30.0)) * smoothstep(0.2, 0.06, sl.x);
	joint *= 1.0 - 0.7 * chip;
	vec3 slab = slab_color * (0.72 + 0.42 * fract(sl.y * 7.3)) * (0.72 + 0.5 * grain);
	slab = mix(slab, slab * vec3(1.12, 0.98, 0.84), fract(sl.y * 13.7));
	slab *= 1.0 + 0.12 * smoothstep(0.75, 1.0, m.r);
	c = mix(c, mix(silt_color * 0.42, slab, joint), keep);
	float relief_h = ground(p) * (1.0 - keep * 0.7) + keep * joint * 0.05;
	// Slopes from the same heights (three taps).
	const float e = 0.05;
	vec2 slx = paving(p + vec2(e, 0.0));
	vec2 slz = paving(p + vec2(0.0, e));
	float hx = ground(p + vec2(e, 0.0)) * (1.0 - keep * 0.7) + keep * smoothstep(0.012, 0.06, slx.x) * 0.05;
	float hz = ground(p + vec2(0.0, e)) * (1.0 - keep * 0.7) + keep * smoothstep(0.012, 0.06, slz.x) * 0.05;
	vec3 n = normalize(vec3((relief_h - hx) / e, 1.4, (relief_h - hz) / e));
	// Every stone has settled its own way, so each takes the lamp a little differently.
	n = normalize(n + vec3(fract(sl.y * 5.1) - 0.5, 0.0, fract(sl.y * 9.7) - 0.5) * 0.22 * keep * joint);
	// Grit and grime gather at the wall's foot.
	c *= mix(1.0, 0.45, smoothstep(0.35, 1.0, m.b));
	float peb = step(0.955, hash12(floor(p * 5.0))) * smoothstep(0.34, 0.16, length(fract(p * 5.0) - 0.5)) * (1.0 - keep);
	c = mix(c, rock_color * 1.7, peb * 0.6);
	// Damp, then standing water.
	float level = m.g + (fbm(p * 0.7 + 50.0) - 0.5) * 0.34 - keep * 0.12;
	float damp = smoothstep(0.12, 0.42, level);
	float water = smoothstep(0.44, 0.5, level);
	c *= mix(1.0, 0.5, damp);
	vec3 sheen = vec3(0.0);
	float r = mix(0.9 - 0.1 * grain, 0.38, damp);
	if (water > 0.0) {
		vec2 q = p * 1.3;
		float t = TIME * 0.35;
		vec2 drift = vec2(vnoise(q + vec2(t, 0.0)) - vnoise(q + vec2(t + 0.3, 0.0)), vnoise(q + vec2(0.0, t)) - vnoise(q + vec2(0.0, t + 0.3)));
		// Drips: one ring at a time in each 3 m square.
		vec2 cell = floor(p / 3.0);
		float beat = TIME * 0.32 + hash12(cell) * 7.0;
		vec2 at = (cell + 0.25 + 0.5 * vec2(hash12(cell + floor(beat)), hash12(cell + floor(beat) + 9.0))) * 3.0;
		float d = length(p - at);
		float ring = sin((d - fract(beat) * 1.9) * 24.0) * smoothstep(0.22, 0.0, abs(d - fract(beat) * 1.9)) * (1.0 - fract(beat));
		vec3 wn = normalize(vec3(drift * 0.35 + (p - at) / max(d, 0.05) * ring * 0.3, 1.0).xzy);
		n = normalize(mix(n, wn, water));
		// Shallow at the rim, where the bed shows green through it; black where it goes down.
		float depth = smoothstep(0.46, 0.85, level);
		vec3 bedc = c * vec3(0.45, 0.95, 0.88) * mix(0.95, 0.05, depth);
		c = mix(c, water_color + bedc, water);
		// The wet roof, mirrored: a dim shimmer that the rings break up.
		vec2 rq = p * 0.45 + wn.xz * 1.6;
		float roof = smoothstep(0.5, 0.8, fbm(rq + vec2(0.0, 7.0)));
		sheen = vec3(0.10, 0.22, 0.24) * roof * 0.16 * water + vec3(0.3, 0.55, 0.52) * 0.10 * water * max(ring, 0.0);
		r = mix(r, 0.09, water);
	}
	// A pale tide line where the water has stood higher.
	c = mix(c, vec3(0.36, 0.35, 0.31), 0.18 * smoothstep(0.03, 0.0, abs(level - 0.4)) * (1.0 - water) * grain);
	ALBEDO = c;
	EMISSION = sheen;
	ROUGHNESS = r;
	SPECULAR = mix(0.32, 0.65, max(damp * 0.6, water));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
