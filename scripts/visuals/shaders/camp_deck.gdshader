shader_type spatial;
// The Frontier Camp's deck (step 309; art README 6, Camp). One slab, laid out by district in camp
// space, so the plan reads from the game's high camera without a single extra mesh:
//   plaza     pale ceramic plates in rings round the Realm Portal
//   walkways  dark alloy runners (the spine and the cross street)
//   Market    warm composite planks        Services  graphite tread plate
//   the rest  alloy plates of mixed sizes
// The aether spring the camp is built on (GDD 01) runs under glass: a ring round the portal and a
// pair of runnels along each walkway. It is drawn with parallax (walls, bed, water), so it looks
// half a metre deep while the deck stays flat to walk on. Light runs outward from the portal along
// the walkway edges. Tones stay close so telegraphs read; the only glow is aether blue.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec2 origin = vec2(0.0, 1000.0);
uniform vec3 alloy : source_color = vec3(0.47, 0.51, 0.56);
uniform vec3 ceramic : source_color = vec3(0.62, 0.63, 0.62);
uniform vec3 runner : source_color = vec3(0.3, 0.34, 0.4);
uniform vec3 plank : source_color = vec3(0.41, 0.35, 0.29);
uniform vec3 tread : source_color = vec3(0.33, 0.36, 0.41);
uniform vec3 glow_color : source_color = vec3(0.3, 0.75, 1.0);
uniform vec3 deep_color : source_color = vec3(0.01, 0.07, 0.14);

const float PLAZA = 10.2;       // radius of the ring paving
const float RING = 7.75;        // the spring's ring: middle radius
const float DEEP = 0.75;       // how deep the channels look
const float WATER = 0.28;       // the water's surface below the glass

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float box(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Metres to the spring's edge (negative inside). Mirrored in x and z.
float spring(vec2 p) {
	vec2 q = abs(p);
	float ring = abs(length(p) - RING) - 0.62;
	ring = max(ring, 2.35 - min(q.x, q.y));   // the walkways bridge it
	float spine = box(q, vec2(2.75, 10.9), vec2(0.3, 2.3));
	float cross_ = box(q, vec2(11.2, 2.75), vec2(2.6, 0.3));
	return min(ring, min(spine, cross_));
}

// Plates: x = metres to the nearest seam, y = a random number for the plate.
vec2 plates(vec2 p, vec2 size, float stagger) {
	float row = floor(p.y / size.y);
	float x = p.x / size.x + stagger * hash12(vec2(row, 3.1));
	vec2 id = vec2(floor(x), row);
	vec2 f = vec2(fract(x), fract(p.y / size.y));
	vec2 e = min(f, 1.0 - f) * size;
	return vec2(min(e.x, e.y), hash12(id + 1.7));
}

vec2 ring_plates(vec2 p) {
	float r = length(p);
	float w = 1.28;
	float k = floor(r / w);
	float n = max(8.0, floor((k + 0.5) * 4.0 / 2.0) * 2.0);
	float a = atan(p.y, p.x) / 6.2831853 * n + 0.5 * mod(k, 2.0);
	float f = fract(a);
	float er = min(fract(r / w), 1.0 - fract(r / w)) * w;
	float ea = min(f, 1.0 - f) * 6.2831853 * r / n;
	return vec2(min(er, ea), hash12(vec2(mod(floor(a), n), k)));
}

float caustic(vec2 p, float t) {
	float a = vnoise(p * 1.7 + vec2(t * 0.35, t * 0.2));
	float b = vnoise(p * 2.3 - vec2(t * 0.25, -t * 0.3) + 9.0);
	return pow(1.0 - abs(a - b), 9.0);
}

void fragment() {
	vec2 p = wpos.xz - origin;
	vec2 q = abs(p);
	float px = max(length(fwidth(p)), 0.002);
	float r = length(p);

	// --- which district ---
	float d_spine = max(q.x - 2.0, q.y - 18.0);
	float d_cross = max(q.y - 2.0, q.x - 15.0);
	float d_walk = min(d_spine, d_cross);
	float d_street = box(vec2(q.x, p.y), vec2(18.0, -0.5), vec2(3.0, 12.0));
	float d_plaza = r - PLAZA;

	vec2 pl = plates(p, vec2(3.2, 1.6), 1.0);
	float big = step(0.5, hash12(floor(p / vec2(6.4, 3.2)) + 4.4));
	vec2 pl2 = plates(p + 0.8, vec2(1.6, 1.6), 0.0);
	pl = mix(pl2, pl, big);
	// The 6.4 x 3.2 m fields the two sizes are laid in have a seam of their own, so no plate ends in the open.
	vec2 fe = fract(p / vec2(6.4, 3.2));
	fe = min(fe, 1.0 - fe) * vec2(6.4, 3.2);
	pl.x = min(pl.x, min(fe.x, fe.y));
	vec3 base = alloy * (0.9 + 0.2 * pl.y);
	float rough = 0.46;
	float seam_w = 0.018;
	float relief = 0.0;
	if (d_plaza < 0.0) {
		pl = ring_plates(p);
		base = mix(ceramic, alloy * 1.08, step(0.72, pl.y)) * (0.93 + 0.12 * pl.y);
		rough = 0.4;
	}
	if (d_street < 0.0) {
		if (p.x < 0.0) {
			// Planks across the street, each its own tone, with grain along it.
			pl = plates(p, vec2(3.0, 0.42), 1.0);
			float grain = vnoise(vec2(p.x * 1.3 + pl.y * 40.0, p.y * 26.0));
			base = plank * (0.78 + 0.36 * pl.y) * (0.88 + 0.2 * grain);
			rough = 0.72;
			seam_w = 0.014;
		} else {
			pl = plates(p, vec2(2.0, 2.0), 0.0);
			// Raised tread: short bars in alternating directions.
			vec2 g = p * 4.0;
			vec2 c = floor(g);
			vec2 f = fract(g) - 0.5;
			f = mod(c.x + c.y, 2.0) < 0.5 ? f : f.yx;
			relief = 1.0 - smoothstep(0.0, 0.12, box(f, vec2(0.0), vec2(0.3, 0.05)));
			relief *= 1.0 - smoothstep(0.02, 0.07, px);
			base = tread * (0.92 + 0.14 * pl.y) * (1.0 + 0.3 * relief);
			rough = 0.5;
		}
	}
	if (d_walk < 0.0 && r > 5.0) {
		vec2 w = d_spine < d_cross ? p.yx : p;   // long side along the walk
		pl = plates(w, vec2(2.4, 1.0), 0.0);
		base = runner * (0.92 + 0.16 * pl.y);
		rough = 0.42;
	}

	// --- plate seams, worn edges, grime and scuffs ---
	float aa = px * 0.8;
	float seam = 1.0 - smoothstep(seam_w, seam_w + 0.012 + aa, pl.x);
	float lip = (1.0 - smoothstep(0.03, 0.09 + aa, pl.x)) * (1.0 - seam);
	float wear = fbm(p * 0.55 + 3.0);
	float fine = vnoise(p * 9.0);
	base *= 0.9 + 0.2 * wear;
	base = mix(base, base * 1.22, lip * smoothstep(0.35, 0.7, vnoise(p * 2.6)) * 0.7);   // bright worn rims
	float grime = smoothstep(0.52, 0.8, fbm(p * 0.9 + 11.0));
	base = mix(base, base * vec3(0.72, 0.7, 0.66), grime * 0.55);
	// Grime gathers along the walls.
	float wall = min(28.0 - q.x, 20.0 - q.y);
	base *= mix(0.72, 1.0, smoothstep(0.0, 2.2, wall + wear * 0.8));
	base = mix(base, base * 0.4, seam * (1.0 - smoothstep(0.04, 0.16, px) * 0.6));
	rough = clamp(rough + 0.14 * fine - 0.1 * wear + grime * 0.2, 0.15, 0.95);

	// --- inlays: borders between districts, and light running out from the portal ---
	float border = min(abs(d_walk + 0.1), abs(d_street + 0.12));
	if (d_plaza < 0.0) {
		border = abs(d_walk + 0.1);
	}
	if (r < 5.2) {
		border = 10.0;
	}
	float plaza_rim = abs(d_plaza + 0.14);
	plaza_rim = d_walk < 0.0 ? 10.0 : plaza_rim;
	float strip = 1.0 - smoothstep(0.07, 0.08 + aa, min(border, plaza_rim));
	base = mix(base, vec3(0.12, 0.14, 0.17), strip);
	float line = 1.0 - smoothstep(0.016, 0.024 + aa, min(border, plaza_rim));
	float dist = max(q.x, q.y);
	float run = pow(0.5 + 0.5 * sin(dist * 0.7 - TIME * 1.9), 10.0);
	vec3 glow = glow_color * line * (0.55 + 2.6 * run);

	// --- the spring under glass ---
	float s = spring(p);
	vec3 n = vec3(0.0, 1.0, 0.0);
	float spec = 0.55;
	float metal = 0.18;
	if (s < 0.14) {
		float frame = smoothstep(-0.02 - aa, 0.0, s);
		vec3 dir = normalize((INV_VIEW_MATRIX * vec4(normalize(VERTEX), 0.0)).xyz);
		vec2 slope = dir.xz / max(-dir.y, 0.25);
		vec2 pw = p + slope * WATER;
		vec2 pb = p + slope * DEEP;
		float sw = spring(pw);
		float sb = spring(pb);
		// The flow: round the ring, outward along the runnels.
		float t = TIME;
		float turn = t * 0.045;
		vec2 fl = r < 9.2 ? mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * pw
			: pw - (q.x > q.y ? vec2(sign(p.x), 0.0) : vec2(0.0, sign(p.y))) * t * 0.35;
		float c1 = caustic(fl * 1.1, t);
		float c2 = caustic(fl * 0.5 + 5.0, t * 0.6);
		float stones = fbm(pb * 2.4);
		vec3 bed = mix(deep_color, glow_color * 0.28, smoothstep(0.35, 0.75, stones));
		bed *= mix(0.45, 1.0, smoothstep(0.0, -0.35, sb));
		vec3 lightw = glow_color * (0.16 + 0.75 * c1 + 0.5 * c2) * smoothstep(0.02, -0.3, sw);
		vec3 side = mix(vec3(0.07, 0.1, 0.13), glow_color * 0.35, 0.35 * c2);
		vec3 col = sb > 0.0 ? side : bed;
		vec3 em = sw > 0.0 ? side * 0.15 : lightw * 1.25 + bed * 0.35;
		// Glass panes: thin dark ribs.
		float along = r < 9.2 && q.x > 2.3 && q.y > 2.3 ? atan(p.y, p.x) * RING : (q.x > q.y ? p.x : p.y);
		float rib_f = abs(fract(along / 1.35) - 0.5) * 1.35;
		float rib = smoothstep(0.64 - aa, 0.655, rib_f);
		col = mix(col, vec3(0.14, 0.16, 0.2), rib);
		em *= 1.0 - rib;
		float rim = 1.0 - smoothstep(0.012, 0.02 + aa, abs(s - 0.035));
		vec3 rim_col = vec3(0.16, 0.18, 0.22);
		base = mix(col, rim_col, frame);
		glow = mix(em, glow_color * rim * 1.1, frame);
		rough = mix(0.06, 0.4, frame);
		spec = mix(0.7, 0.5, frame);
		metal = 0.0;
		n = normalize(vec3((vnoise(fl * 3.0) - 0.5) * 0.06 * (1.0 - frame), 1.0, (vnoise(fl * 3.0 + 7.0) - 0.5) * 0.06 * (1.0 - frame)));
	} else {
		// Plates sit a hair out of true, so each catches the light its own way.
		n = normalize(vec3((pl.y - 0.5) * 0.035, 1.0, (fract(pl.y * 7.3) - 0.5) * 0.035));
		// The spring's light on the deck beside it.
		glow += glow_color * 0.05 * exp(-s * 2.2);
	}
	ALBEDO = base * mix(1.0, cloud_shade(wpos.xz, TIME), 0.6);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = spec;
	EMISSION = glow;
}
