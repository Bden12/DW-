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

varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

float hash(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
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
	float edge = min(d.x, d.y) + (fbm(p * 0.9) - 0.5) * 0.9;   // an uneven outline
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
	met = 0.0;
	vec2 d = size - abs(p);
	float edge = min(d.x, d.y) + (fbm(p * 0.9) - 0.5) * 0.9;
	float n = fbm(p * 1.4 + vec2(t * 0.05, -t * 0.03));
	float film = smoothstep(0.5, 0.7, fbm(p * 0.9 + 5.0 + t * 0.02));   // an oily skin
	vec3 sludge = mix(vec3(0.02, 0.11, 0.05), vec3(0.06, 0.28, 0.12), n);
	vec3 col = mix(sludge, vec3(0.24, 0.1, 0.42), film * 0.8);          // violet in the skin
	float lip = 1.0 - smoothstep(0.0, 0.45, edge);
	col = mix(col, vec3(0.05, 0.1, 0.06), lip * 0.5);
	// Bubbles rise, swell and pop; warn and live make more of them, faster.
	float speed = 0.35 + 0.8 * warn + 0.5 * live;
	float crowd = 0.78 - 0.25 * max(warn, live);
	vec2 c = p / 0.5;
	vec2 id = floor(c);
	float h = hash(id);
	float bt = fract(t * speed + h);
	float ring = 1.0 - smoothstep(0.0, 0.06, abs(length(fract(c) - 0.5) - 0.32 * bt));
	float bub = step(crowd, h) * ring * (1.0 - bt);
	vec3 glow = vec3(0.5, 0.82, 0.42);
	em = glow * bub * 0.9 * (1.0 - off);                                // below the glow threshold (1.4)
	em += vec3(0.35, 0.2, 0.55) * live * film * 0.5 * (1.0 - off);
	// The red outline at the lip while it is warning (a thin line: the hazard's own outline).
	float outline = (1.0 - smoothstep(0.0, 0.06, abs(edge - 0.18))) * warn;
	em = mix(em, danger.rgb * 1.5, clamp(outline, 0.0, 1.0));
	col += vec3(0.05, 0.08, 0.04) * bub;
	alb = col * 0.5;
	rough = mix(0.05, 0.8, lip);
	vec2 nrm = vec2(vnoise(p * 6.0 + t * 0.4) - 0.5, vnoise(p * 6.0 + 9.0 - t * 0.4) - 0.5) * (0.2 + 0.5 * warn + 0.3 * live);
	nmap = vec3(0.5 + nrm.x, 0.5 - nrm.y, 1.0);
	alpha = smoothstep(0.0, 0.05, edge);
}

void fragment() {
	vec3 alb, nmap, em;
	float met, rough, alpha;
	if (kind == 0) {
		grate(TIME, alb, met, rough, nmap, em, alpha);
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
