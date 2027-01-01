shader_type canvas_item;
// Step 701: the engraved plate behind a passive or element tree (TreeMap, TreeLook). One height field per tree: its material's
// grain and a big motif cut into it, lit by one soft light from the upper left. Nothing here moves and nothing glows: a tree's plate
// receives light, the ascendancy's picture gives it off. What you own lights the plate round that branch's keystone (`lit`).
#include "asc_noise.gdshaderinc"
uniform int plate = 0;          // TreeLook "plate": 0 clay, 1 hide, 2 basalt, 3 gunmetal, 4 slate, 5 timber, 6 wet slate, 7 glaze, 8 obsidian, 9 sandstone
uniform vec3 ground = vec3(0.10, 0.09, 0.08);
uniform vec3 tint = vec3(1.0, 0.5, 0.1);
uniform vec2 room = vec2(930.0, 636.0);
uniform vec2 origin = vec2(560.0, 300.0);   // where the start stands, in pixels
uniform float unit = 316.0;                 // pixels to one tree unit
uniform float rail = 230.0;                 // the column of figures on the left: kept dark and quiet
uniform vec2 lamp[3];                       // each branch's keystone (an element tree: each tier), in tree units
uniform vec3 lit = vec3(0.0);
uniform float spread = 2.2;

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 q = p - a, d = b - a;
	return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0));
}
// A long cut from a to b, widest a third of the way, pointed at both ends.
float cut(vec2 p, vec2 a, vec2 b, float w) {
	vec2 q = p - a, d = b - a;
	float t = clamp(dot(q, d) / dot(d, d), 0.0, 1.0);
	return length(q - d * t) - w * pow(t, 0.45) * pow(1.0 - t, 0.8) * 1.9;
}
// A flame's leaf standing on `a`: a pointed oval whose tip leans.
float leaf(vec2 p, vec2 a, float h, float w, float lean) {
	vec2 q = p - a;
	float t = clamp(-q.y / h, 0.0, 1.0);
	q.x -= lean * h * t * t;
	float half_w = w * sqrt(max(t, 0.0)) * (1.0 - t) * 2.2;
	return max(abs(q.x) - half_w, max(q.y, -q.y - h)) * 0.8;
}
// The thunder emblem's own six corners (TreeLook.draw_mark), so plate and emblem are one shape.
float bolt(vec2 p) {
	const vec2 v[6] = {vec2(0.30, -1.0), vec2(-0.55, 0.14), vec2(-0.04, 0.14), vec2(-0.30, 1.0), vec2(0.55, -0.22), vec2(0.04, -0.22)};
	float d = dot(p - v[0], p - v[0]), s = 1.0;
	int j = 5;
	for (int i = 0; i < 6; i++) {
		vec2 e = v[j] - v[i], w = p - v[i];
		vec2 b = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
		d = min(d, dot(b, b));
		bool x = p.y >= v[i].y, y = p.y < v[j].y, z = e.x * w.y > e.y * w.x;
		if ((x && y && z) || (!x && !y && !z)) { s = -s; }
		j = i;
	}
	return s * sqrt(d);
}
float rim(float d, float w) { return abs(d) - w; }
float pressed(float d) { return smoothstep(0.0055, -0.0055, d); }

vec2 toward(int k) { float a = radians(-30.0 + 120.0 * float(k)); return vec2(cos(a), sin(a)); }

// x: height, y: how much of the motif is here.
vec2 relief(vec2 p) {
	float h = 0.0, d = 9.0;
	float r = length(p), a = atan(p.y, p.x);
	vec2 c = p - vec2(0.0, -0.62);   // the hollow of an element tree, where its motif stands
	if (plate == 0) {          // fired clay: a ring of hearth stones, a flame leaf toward each keystone
		h = fbm(p * 7.0) * 0.35 + fbm(p * 30.0) * 0.12;
		float n = 15.0, s = 6.28318 / n;
		float id = mod(floor(a / s), n);   // one number for the stone the angle's seam cuts through
		float la = (fract(a / s) - 0.5) * s;
		vec2 q = vec2(la * 0.60, r - 0.60 - 0.02 * sin(id * 2.4));
		d = length(max(abs(q) - vec2(0.072, 0.040), 0.0)) - 0.030;
		for (int k = 0; k < 3; k++) {
			vec2 u = toward(k);
			vec2 f = vec2(dot(p, vec2(-u.y, u.x)), -dot(p, u) + 0.0);
			d = min(d, rim(leaf(f, vec2(0.0, -0.66), 0.50, 0.17, 0.10), 0.012));
		}
	} else if (plate == 1) {   // blackened hide: three claw cuts toward each keystone
		h = fbm(p * vec2(9.0, 9.0)) * 0.5 + (1.0 - abs(vn(p * 26.0) * 2.0 - 1.0)) * 0.16;
		for (int k = 0; k < 3; k++) {
			vec2 u = toward(k), v = vec2(-u.y, u.x);
			for (int j = -1; j <= 1; j++) {
				float f = float(j);
				d = min(d, cut(p, u * (0.40 + 0.06 * abs(f)) + v * (0.15 * f - 0.10), u * (1.24 - 0.12 * abs(f)) + v * (0.15 * f + 0.14), 0.048));
			}
		}
	} else if (plate == 2) {   // basalt: three great slabs, parted toward each hub
		h = fbm(p * 5.0) * 0.45 + fbm(p * 24.0) * 0.22;
		float seam = 9.0;
		for (int k = 0; k < 3; k++) {
			vec2 u = -toward(k), v = vec2(-u.y, u.x);
			float along = dot(p, u), off = dot(p, v);
			float jag = (abs(fract(along * 3.1) - 0.5) - 0.25) * 0.16 + (vn(vec2(along * 9.0, float(k))) - 0.5) * 0.05;
			if (along > 0.0) { seam = min(seam, abs(off - jag * smoothstep(0.0, 0.2, along))); }
		}
		seam = min(seam, abs(r - 0.13));
		h -= 1.5 * smoothstep(0.065, 0.0, seam);
		h += 0.5 * smoothstep(0.22, 0.065, seam);
		return vec2(h, 0.0);   // the cracks carry the picture: a paler slab would look owned
	} else if (plate == 3) {   // gunmetal: range rings with ticks, a bearing to each keystone
		h = vn(vec2(p.x * 3.0, p.y * 240.0)) * 0.10 + fbm(p * 6.0) * 0.15;
		d = min(rim(r - 0.46, 0.006), min(rim(r - 0.77, 0.006), rim(r - 1.07, 0.010)));
		float s = 6.28318 / 72.0;
		float la = abs(fract(a / s + 0.5) - 0.5) * s * r;
		float big = step(abs(mod(floor(a / s + 0.5), 6.0)), 0.5);
		if (r > 1.07 - 0.035 - 0.04 * big && r < 1.07) { d = min(d, la - 0.004); }
		for (int k = 0; k < 3; k++) { d = min(d, seg(p, toward(k) * 0.16, toward(k) * 1.07) - 0.005); }
	} else if (plate == 4) {   // slate: an eye's two lids round the start, a still ring of script
		h = fbm(p * vec2(4.0, 14.0)) * 0.5 + fbm(p * 30.0) * 0.12;
		float up = length(p - vec2(0.0, 0.78)) - 1.36, down = length(p - vec2(0.0, -0.78)) - 1.36;
		d = rim(max(up, down), 0.014);
		d = min(d, rim(r - 0.50, 0.006));
		d = min(d, rim(r - 0.64, 0.006));
		float n = 34.0, s = 6.28318 / n;
		float id = floor(a / s);
		vec2 q = vec2((fract(a / s) - 0.5) * s * 0.57, r - 0.57);
		float x = (h21(vec2(id, 3.0)) - 0.5) * 0.03;
		d = min(d, seg(q, vec2(x, -0.038), vec2(-x, 0.038)) - 0.0055);
		d = min(d, seg(q, vec2(-0.022, (h21(vec2(id, 5.0)) - 0.5) * 0.06), vec2(0.022, (h21(vec2(id, 9.0)) - 0.5) * 0.06)) - 0.0055);
	} else if (plate == 5) {   // charred timber, upright grain: three flames, one in the other
		float w = p.x * 15.0 + fbm(p * vec2(3.0, 0.8)) * 3.0;
		h = abs(fract(w) - 0.5) * 0.45 + fbm(p * vec2(40.0, 5.0)) * 0.35;
		d = min(rim(leaf(c, vec2(0.0, 0.27), 0.58, 0.24, 0.05), 0.016), rim(leaf(c, vec2(0.0, 0.24), 0.40, 0.155, -0.06), 0.013));
		d = min(d, leaf(c, vec2(0.0, 0.21), 0.23, 0.085, 0.05));
	} else if (plate == 6) {   // wet slate, level ripples: one curling wave
		h = sin(p.y * 70.0 + fbm(p * vec2(2.5, 5.0)) * 8.0) * 0.10 + fbm(p * 8.0) * 0.25;
		vec2 q = c - vec2(0.05, -0.02);
		float ra = length(q), an = atan(q.y, q.x);
		for (int k = 0; k < 2; k++) {
			float turn = an + 6.28318 * float(k);
			d = min(d, max(abs(ra - (0.045 + 0.026 * (turn + 3.14159))) - 0.004 - 0.030 * ra, turn - 8.2));
		}
		d = min(d, seg(c, vec2(-0.30, 0.22 + 0.02 * sin(c.x * 20.0)), vec2(0.30, 0.22 + 0.02 * sin(c.x * 20.0))) - 0.012);
		d = min(d, seg(c, vec2(-0.22, 0.28 + 0.02 * sin(c.x * 20.0 + 1.5)), vec2(0.22, 0.28 + 0.02 * sin(c.x * 20.0 + 1.5))) - 0.009);
	} else if (plate == 7) {   // storm-grey glaze: a forked bolt down from the keystone
		h = fbm(p * 2.6) * 0.5 + smoothstep(0.05, 0.0, abs(vn(p * 9.0) - 0.5)) * 0.10;
		d = bolt(c / 0.34) * 0.34;
	} else if (plate == 8) {   // obsidian, flaked like a shell: two rows of fangs that close on each other
		vec2 g = floor(p * 2.3), f = fract(p * 2.3);
		float near = 9.0;
		for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) {
			vec2 o = vec2(float(i), float(j));
			near = min(near, length(o + vec2(h21(g + o), h21(g + o + 7.7)) - f));
		} }
		h = sin(near * 34.0) * 0.10 * smoothstep(0.9, 0.2, near) + near * 0.6;
		for (int k = 0; k < 9; k++) {
			bool top = k < 5;
			float t = top ? float(k) - 2.0 : float(k) - 6.5;
			float gum = 0.25 - 0.022 * t * t, tip = -0.03;   // each row reaches a little past the other's
			float y = top ? -c.y : c.y;
			float up = clamp((y - tip) / (gum - tip), 0.0, 1.0);
			d = min(d, max(abs(c.x - t * 0.125) - 0.056 * pow(up, 0.75), max(y - gum, tip - y)));
		}
	} else {                   // sandstone in level beds: steps, split under the keystone
		float y = p.y * 11.0 + fbm(p * vec2(2.0, 3.0)) * 1.2;
		h = smoothstep(0.0, 0.14, fract(y)) * 0.28 + h21(vec2(floor(y), 1.0)) * 0.2 + fbm(p * vec2(18.0, 40.0)) * 0.25;
		for (int k = 0; k < 4; k++) {
			float f = float(k);
			vec2 q = c - vec2(0.0, 0.25 - f * 0.145);
			float w = 0.33 - 0.07 * f;
			d = min(d, length(max(abs(q) - vec2(w, 0.050), 0.0)) - 0.008);
		}
		float jag = (abs(fract(c.y * 5.0) - 0.5) - 0.25) * 0.07;
		d = max(d, 0.016 - abs(c.x - jag) + 0.02 * c.y);
	}
	float m = pressed(d);
	return vec2(h - 1.1 * m, m);
}

void fragment() {
	vec2 px = UV * room;
	vec2 p = (px - origin) / unit;
	float e = 1.4 / unit;
	vec2 here = relief(p);
	float gx = relief(p + vec2(e, 0.0)).x - here.x;
	float gy = relief(p + vec2(0.0, e)).x - here.x;
	float slope = clamp((gx * 0.55 + gy * 0.83) * 1.9, -1.0, 1.0);   // the light stands at the upper left
	float face = 0.84 + 0.22 * (here.x + 1.1 * here.y);
	bool gouged = plate == 1 || plate == 7;   // a wound in the plate is dark inside, a polished figure is paler than it
	vec3 c = ground * 1.15 * face * mix(1.0, plate == 1 ? 0.35 : (gouged ? 0.50 : (plate == 9 ? 1.20 : 1.42)), here.y);
	c *= 1.0 + slope * (slope > 0.0 ? 1.15 : 0.62);
	// The soft light falls from the upper left and dies toward the far corner.
	vec2 v = (px - room * vec2(0.42, 0.28)) / room;
	c *= 1.12 - 0.75 * smoothstep(0.10, 0.85, length(v));
	// What you own lights its own part of the plate, strongest at the keystone.
	float on = 0.0;
	for (int k = 0; k < 3; k++) { vec2 q = p - lamp[k] * 0.82; on += lit[k] * exp(-dot(q, q) * spread); }
	c += (ground * 1.1 + tint * 0.075) * on * (0.55 + 0.55 * face + (gouged ? -0.5 : 0.5) * here.y + 0.8 * max(slope, 0.0));
	// The figures' column, and the frame: a groove round the edge.
	c *= mix(0.42, 1.0, smoothstep(rail - 14.0, rail + 34.0, px.x));
	vec2 b = min(px, room - px);
	float edge = min(b.x, b.y);
	c *= mix(0.35, 1.0, smoothstep(0.0, 26.0, edge));
	float groove = smoothstep(1.3, 0.0, abs(edge - 9.0));
	c = mix(c, ground * 2.6 + tint * 0.05, groove * 0.55);
	float corner = length(max(vec2(10.0) - b, 0.0));
	COLOR = vec4(c, smoothstep(10.0, 9.0, corner));
}
