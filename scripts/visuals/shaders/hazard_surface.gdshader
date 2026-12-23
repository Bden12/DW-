shader_type spatial;
// The lit floor surfaces of the hazards (GDD 14 "How hazards look and sound"). One shader, three
// looks picked by `kind`; they stay in the opaque pipeline (alpha scissor for the cut-out edges)
// so SSAO and the approved lighting work on them as on the rest of the floor.
//  0 GRATE (shock panel): a flush iron lattice under a thin water film. `warn` (0-1) lights the
//    border and the slots red from the edges inward; `flicker` (0-1) blinks it; `live` (0/1)
//    holds the red border and lights the water storm-yellow.
//  1 POOL (geyser vent): a dark round pool. `warn` makes it bubble and churn; `live` foams it.
//  2 MIRE: glossy peat water with scum and slow gas bubbles, an uneven edge, and ripples from
//    `ripples` (local x, z, age in seconds, strength).
//  3 TOXIC (toxic pool): sludge in green-violet with glowing bubbles that never stop. `warn` froths
//    it up and draws a thin red outline at the lip; `live` (0/1) keeps it boiling with a violet sheen.
// `off` (0-1, every kind): the hazard is switched off: darker, duller, no glow, no bubbles.
// Local XZ comes from the mesh (a plane centred on the hazard); `size` is its half extents.
render_mode cull_back, depth_draw_opaque;

uniform int kind = 0;
uniform vec2 size = vec2(2.5, 2.5);
uniform float warn = 0.0;
uniform float flicker = 1.0;
uniform float live = 0.0;
uniform vec4 danger : source_color = vec4(1.0, 0.08, 0.05, 1.0);
uniform vec4 storm : source_color = vec4(1.0, 0.92, 0.3, 1.0);
uniform vec4 ripples[4];
uniform float off = 0.0;
// GRATE: 1 = a bed of charged quartz instead of the iron lattice (the Lantern Deep, step 422). Same warning, same live look.
uniform float quartz = 0.0;
// MIRE: 1 = an oval pool (step 422).
uniform float oval = 0.0;
// TOXIC: sides that join a neighbouring pool (-x, +x, -z, +z: 1 = joined), so a run reads as one pond.
uniform vec4 join = vec4(0.0);
// TOXIC: 0 at the surface, more for a deeper stage of the Hollow's vat (darker sludge, fewer bubbles).
uniform float deep = 0.0;

varying vec2 p;
varying vec2 wp;

void vertex() {
	p = VERTEX.xz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 q) {
	// Not the usual fract(sin()): on some cards neighbouring calls round differently and the noise breaks into squares (step 422).
	vec3 k = fract(vec3(q.xyx) * 0.1031);
	k += dot(k, k.yzx + 33.33);
	return fract((k.x + k.y) * k.z);
}

float vnoise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 q) {
	return 0.55 * vnoise(q) + 0.3 * vnoise(q * 2.1 + 3.1) + 0.15 * vnoise(q * 4.3 + 7.7);
}

void quartz_bed(float t, out vec3 alb, out float met, out float rough, out vec3 nmap, out vec3 em, out float alpha) {
	vec2 d = size - abs(p);
	float edge = min(d.x, d.y);
	float ragged = 0.22 * vnoise(wp * 3.1) + 0.10 * vnoise(wp * 8.0);
	// Prisms seen end on, packed together: nearest and second-nearest middles.
	vec2 q = wp / 0.46;
	vec2 i = floor(q);
	vec2 f = fract(q);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = g + 0.5 + 0.38 * (vec2(hash(i + g), hash(i + g + 19.0)) * 2.0 - 1.0) - f;
			float k = max(abs(o.x) * 0.87 + abs(o.y) * 0.5, abs(o.y));      // six-sided
			if (k < d1) { d2 = d1; d1 = k; id = hash(i + g + 7.0); } else if (k < d2) { d2 = k; }
		}
	}
	float gap = 1.0 - smoothstep(0.03, 0.10, d2 - d1);
	float rim = 1.0 - smoothstep(ragged + 0.07, ragged + 0.13, edge);
	met = 0.0;
	alb = mix(vec3(0.42, 0.41, 0.42) * (0.45 + 0.75 * id), vec3(0.02, 0.022, 0.03), gap);
	rough = mix(0.12 + 0.2 * id, 0.9, gap);
	nmap = vec3(0.5 + 0.3 * (fract(id * 17.0) - 0.5), 0.5 + 0.3 * (fract(id * 31.0) - 0.5), 1.0);
	float lit = step(0.001, warn + live);
	float reach = warn * max(size.x, size.y) * 1.15;
	float creep = gap * (1.0 - smoothstep(reach - 0.3, reach, edge)) * step(0.001, warn);
	alb = mix(alb, vec3(0.03, 0.0, 0.0), rim * lit);
	em = danger.rgb * (rim * lit * 0.9 + creep * 0.5 * (1.0 - live)) * mix(flicker, 1.0, live);
	em += storm.rgb * live * (1.0 - rim) * (0.10 * gap + 0.20 * step(0.62, fract(id + floor(t * 9.0) * 0.37)) * (1.0 - gap));
	alpha = step(ragged, edge);
}

void grate(float t, out vec3 alb, out float met, out float rough, out vec3 nmap, out vec3 em, out float alpha) {
	em = vec3(0.0);
	nmap = vec3(0.5, 0.5, 1.0);
	met = 0.0;
	vec2 d = size - abs(p);
	float edge = min(d.x, d.y);                       // metres in from the border
	float frame = 1.0 - smoothstep(0.16, 0.2, edge);  // the iron frame round the panel
	vec2 cell = p / 0.5;
	vec2 g = abs(fract(cell) - 0.5);                  // 0 in a slot's middle, 0.5 on a bar
	float bar = smoothstep(0.32, 0.36, max(g.x, g.y));
	float slot = (1.0 - bar) * (1.0 - frame);
	float n = fbm(p * 3.0);
	vec3 iron = vec3(0.16, 0.15, 0.14) * (0.8 + 0.4 * n);
	vec3 gap = vec3(0.02, 0.035, 0.04);               // dark water below the lattice
	vec3 col = mix(iron, gap, slot);
	col = mix(col, vec3(0.2, 0.19, 0.17) * (0.85 + 0.3 * n), frame);
	// Rivets on the frame every 0.6 m.
	float along = (d.x < d.y) ? p.y : p.x;
	float rivet = frame * (1.0 - smoothstep(0.03, 0.05, length(vec2(fract(along / 0.6) - 0.5, (edge - 0.09) / 0.6) * vec2(0.6, 0.6))));
	col += rivet * 0.08;
	alb = col;
	met = mix(0.75, 0.1, slot);
	rough = mix(0.45, 0.08, slot) - 0.05 * frame;   // the water film shines in the slots
	// A little relief: bars stand up from the slots.
	vec2 gr = sign(fract(cell) - 0.5) * smoothstep(0.28, 0.36, max(g.x, g.y));
	nmap = vec3(0.5 + 0.18 * gr.x * (1.0 - frame), 0.5 - 0.18 * gr.y * (1.0 - frame), 1.0);
	// Warning: the border, then the slots from the edges inward, all blinking.
	float reach = warn * max(size.x, size.y) * 1.15;
	float lit_slot = slot * (1.0 - smoothstep(reach - 0.3, reach, edge)) * step(0.001, warn);
	float border = frame * step(0.001, warn + live);
	alb = mix(alb, vec3(0.03, 0.0, 0.0), border);   // a lit border reads pure red, not pink
	em = danger.rgb * (border * 0.9 + lit_slot * 0.3 * (1.0 - live)) * mix(flicker, 1.0, live);
	// Live: the water in the slots lit storm-yellow, wavering.
	em += storm.rgb * slot * live * (0.03 + 0.12 * step(0.6, vnoise(p * 3.0 + t * 11.0)));
	alpha = 1.0;
	
}

void pool(float t, out vec3 alb, out float met, out float rough, out vec3 nmap, out vec3 em, out float alpha) {
	em = vec3(0.0);
	nmap = vec3(0.5, 0.5, 1.0);
	met = 0.0;
	float r = length(p);
	float R = size.x;
	float churn = clamp(warn + live, 0.0, 1.0);
	// Bubbles: rings popping in random cells, faster and bigger as it warns.
	vec2 c = p / 0.22;
	vec2 id = floor(c);
	float h = hash(id);
	float bt = fract(t * (0.4 + 2.5 * churn) + h);
	float ring = 1.0 - smoothstep(0.0, 0.08, abs(length(fract(c) - 0.5) - 0.4 * bt));
	ring *= step(1.0 - (0.15 + 0.7 * churn), h) * (1.0 - bt);
	float swirl = fbm(p * 2.5 + vec2(t * (0.2 + 1.5 * churn), -t * 0.3));
	vec3 water = mix(vec3(0.02, 0.05, 0.06), vec3(0.06, 0.12, 0.13), swirl);
	vec3 foam = vec3(0.75, 0.82, 0.84);
	alb = mix(water, foam, clamp(ring * 0.8 + live * 0.7 * smoothstep(0.4, 0.7, swirl), 0.0, 1.0));
	rough = mix(0.05, 0.4, ring + live);
	met = 0.0;
	alpha = 1.0 - smoothstep(R - 0.03, R, r);
	
}

void mire(float t, out vec3 alb, out float met, out float rough, out vec3 nmap, out vec3 em, out float alpha) {
	em = vec3(0.0);
	nmap = vec3(0.5, 0.5, 1.0);
	met = 0.0;
	vec2 d = size - abs(p);
	float in_from = mix(min(d.x, d.y), (1.0 - length(p / size)) * min(size.x, size.y), oval);
	float edge = in_from + (fbm(p * 0.9) - 0.5) * 0.9;   // an uneven outline
	float n = fbm(p * 1.3 + vec2(t * 0.03, 0.0));
	float scum = smoothstep(0.55, 0.7, fbm(p * 0.8 + 11.0));
	vec3 peat = mix(vec3(0.05, 0.04, 0.025), vec3(0.09, 0.075, 0.045), n);
	vec3 col = mix(peat, vec3(0.2, 0.21, 0.09), scum);
	// Mud at the lip.
	float lip = 1.0 - smoothstep(0.0, 0.45, edge);
	col = mix(col, vec3(0.13, 0.1, 0.07), lip * 0.8);
	float rgh = mix(0.06, 0.85, max(scum, lip * 0.7));
	// Slow gas bubbles.
	vec2 c = p / 0.6;
	vec2 id = floor(c);
	float h = hash(id);
	float bt = fract(t * 0.18 + h);
	float bub = step(0.82, h) * (1.0 - smoothstep(0.0, 0.05, abs(length(fract(c) - 0.5) - 0.3 * bt))) * (1.0 - bt) * (1.0 - scum);
	// Ripples from whoever wades in.
	vec2 nrm = vec2(0.0);
	float shine = 0.0;
	for (int i = 0; i < 4; i++) {
		vec4 rp = ripples[i];
		if (rp.w <= 0.0) continue;
		vec2 v = p - rp.xy;
		float dist = length(v);
		float front = rp.z * 1.4;
		float wave = sin((dist - front) * 14.0) * exp(-abs(dist - front) * 4.0) * exp(-rp.z * 1.6) * rp.w;
		nrm += normalize(v + 1e-4) * wave;
		shine += max(wave, 0.0);
	}
	col += vec3(0.08, 0.08, 0.06) * (bub + shine * 0.6);
	alb = col * 0.5;   // these tones were picked by eye as sRGB: halve them to sit near linear
	rough = rgh;
	met = 0.0;
	nmap = vec3(0.5 + nrm.x * 0.35 + (n - 0.5) * 0.1, 0.5 - nrm.y * 0.35, 1.0);
	alpha = smoothstep(0.0, 0.05, edge);
	
}

void toxic(float t, out vec3 alb, out float met, out float rough, out vec3 nmap, out vec3 em, out float alpha) {
	// Step 180: a sunken pond, not a square sticker. The liquid fills the hurt rect (never less:
	// a rounded box grown outward by 0.1-0.4 m of wobble), and a wet mud bank rings it; sides that
	// `join` a neighbouring pool run on to the plane's edge (noise in world space, so they match).
	met = 0.0;
	vec2 lo = -size - vec2(join.x, join.z) * 2.5;   // past the plane's edge: no bank on a joined side
	vec2 hi = size + vec2(join.y, join.w) * 2.5;
	vec2 q = abs(p - (lo + hi) * 0.5) - (hi - lo) * 0.5;
	float sd = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);    // < 0 inside the hurt rect
	float wob = 0.1 + 0.6 * fbm(wp * 0.45);
	float shore = sd - wob;                                       // < 0 in the liquid
	if (dot(join, vec4(1.0)) < 0.5) {
		// A lone pool is a rounded pond: a squircle (n = 3) scaled to just hold the rect's corners
		// (2^(1/3) = 1.26), so it bulges past the middle of each side and still covers every corner.
		vec2 u = abs(p) / (size * 1.26);
		float sq = pow(pow(u.x, 3.0) + pow(u.y, 3.0), 1.0 / 3.0);
		shore = (sq - 1.0) * min(size.x, size.y) * 1.26 - wob * 0.5;
	}
	float bank = 0.2 + 0.35 * fbm(wp * 1.3 + 3.0);               // mud past the shore
	float n = fbm(wp * 0.9 + vec2(t * 0.04, -t * 0.03));
	vec3 sludge = mix(vec3(0.004, 0.007, 0.004), vec3(0.012, 0.024, 0.008), n) * (1.0 - 0.3 * deep);
	// Scum gathers at the shore; a thin oily sheen drifts on the open middle.
	float scum = (1.0 - smoothstep(0.0, 0.45, -shore)) * smoothstep(0.35, 0.6, fbm(wp * 2.2 + 9.0));
	float sheen = 1.0 - smoothstep(0.0, 0.05, abs(fbm(wp * 0.6 + 5.0 + t * 0.015) - 0.55));
	vec3 col = mix(sludge, vec3(0.05, 0.022, 0.065), sheen * 0.3);
	col = mix(col, vec3(0.07, 0.09, 0.02), scum * 0.85);
	// Bubbles: filled domes, one per 0.7 m cell at a jittered spot, swelling then popping.
	float speed = 0.3 + 0.8 * warn + 0.5 * live;
	float crowd = 0.84 - 0.3 * max(warn, live);
	vec2 c = wp / 0.7;
	vec2 id = floor(c);
	float h = hash(id);
	vec2 at = vec2(hash(id + 1.7), hash(id + 4.3)) * 0.6 + 0.2;
	float bt = fract(t * speed + h);
	float r = 0.06 + 0.22 * bt;
	float bub = step(crowd, h) * (1.0 - smoothstep(r - 0.04, r, length(fract(c) - at))) * step(shore, -0.15);
	float rim = bub * smoothstep(r - 0.1, r - 0.02, length(fract(c) - at));
	col = mix(col, vec3(0.05, 0.08, 0.02), bub * 0.6);
	em = vec3(0.5, 0.85, 0.3) * (rim * 0.8 + bub * 0.12) * (1.0 - bt * 0.5);   // under the glow threshold (1.4)
	em += vec3(0.008, 0.018, 0.004) * n * (1.0 - scum) * step(shore, 0.0);    // a faint sickly depth glow
	em += vec3(0.3, 0.16, 0.45) * live * sheen * 0.2;
	// The bank: wet black-brown mud, glossy at the water, drier outward.
	float out_k = clamp(shore / bank, 0.0, 1.0);
	vec3 mud = mix(vec3(0.03, 0.025, 0.015), vec3(0.09, 0.075, 0.045), out_k) * (0.8 + 0.4 * fbm(wp * 3.0));
	float liquid = step(shore, 0.0);
	col = mix(mud, col, liquid);
	// The warning: a thin red line on the hurt rect's own edge, with the froth above.
	float outline = (1.0 - smoothstep(0.0, 0.07, abs(sd + 0.04))) * warn;
	em = mix(em, danger.rgb * 1.5, clamp(outline, 0.0, 1.0));
	alb = col;
	rough = mix(mix(0.04, 0.5, scum), mix(0.3, 0.85, out_k), 1.0 - liquid);
	vec2 nrm = vec2(vnoise(wp * 6.0 + t * 0.4) - 0.5, vnoise(wp * 6.0 + 9.0 - t * 0.4) - 0.5) * (0.12 + 0.5 * warn + 0.3 * live) * liquid;
	nrm += vec2(bub, -bub) * 0.25;
	nmap = vec3(0.5 + nrm.x, 0.5 - nrm.y, 1.0);
	alpha = 1.0 - step(bank, shore);
}

void fragment() {
	vec3 alb, nmap, em;
	float met, rough, alpha;
	if (kind == 0) {
		if (quartz > 0.5) {
			quartz_bed(TIME, alb, met, rough, nmap, em, alpha);
		} else {
			grate(TIME, alb, met, rough, nmap, em, alpha);
		}
	} else if (kind == 1) {
		pool(TIME, alb, met, rough, nmap, em, alpha);
	} else if (kind == 3) {
		toxic(TIME, alb, met, rough, nmap, em, alpha);
	} else {
		mire(TIME, alb, met, rough, nmap, em, alpha);
	}
	// Switched off: drained and dull.
	alb = mix(alb, vec3(dot(alb, vec3(0.33))) * 0.55, off);
	em *= 1.0 - off;
	ALBEDO = alb;
	METALLIC = met;
	ROUGHNESS = clamp(rough, 0.0, 1.0);
	NORMAL_MAP = nmap;
	EMISSION = em;
	ALPHA = alpha;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
