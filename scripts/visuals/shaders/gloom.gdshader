shader_type spatial;
// The Gloam Matriarch's gloom (step 577, GloomPool): every pool and the strands that join them, drawn as one sheet, so pools that
// touch are one shape and nothing is built when one appears. It is the toxic pool's sludge (hazard_surface.gdshader, kind 3) with a
// living edge: a pale violet-green lip that creeps. What is drawn is never less than what hurts (a wobble only ever adds).
// `pools`: x, z, radius, fire (0 cold, up to 1 catching). `strands`: from, to. `warn`: the red line while you have just waded in.
// In the transparent pass, first of all in it and leaving no depth: her red circles are drawn over it, never under.
render_mode cull_back, depth_draw_never, blend_mix;

const int MOST = 12;
uniform int pool_count = 0;
uniform int strand_count = 0;
uniform vec4 pools[12];
uniform vec4 strands[12];
uniform float strand_fire[12];
uniform float strand_half = 0.5;
uniform vec4 area = vec4(0.0, 0.0, 1.0, 1.0);   // the box that holds them all: middle, half size
uniform float warn = 0.0;
uniform vec4 danger : source_color = vec4(1.0, 0.08, 0.05, 1.0);

varying vec2 p;
varying vec2 wp;

void vertex() {
	VERTEX.xz = area.xy + VERTEX.xz * area.zw;
	p = VERTEX.xz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float hash(vec2 q) {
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

float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

void fragment() {
	float sd = 1e3;      // to the edge of the web, < 0 inside
	float near = 1e3;
	float fire = 0.0;    // of whichever piece is nearest
	for (int i = 0; i < pool_count; i++) {
		float d = length(p - pools[i].xy) - pools[i].z;
		sd = smin(sd, d, 0.9);
		if (d < near) { near = d; fire = pools[i].w; }
	}
	for (int i = 0; i < strand_count; i++) {
		vec2 ab = strands[i].zw - strands[i].xy;
		vec2 ap = p - strands[i].xy;
		float along = clamp(dot(ap, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
		float d = length(ap - ab * along) - strand_half;
		sd = smin(sd, d, 0.9);
		if (d < near) { near = d; fire = strand_fire[i]; }
	}
	if (sd > 1.1) {
		discard;
	}
	float t = TIME;
	float shore = sd - (0.05 + 0.45 * fbm(wp * 0.9 + vec2(t * 0.05, 0.0)));   // < 0 in the liquid
	float bank = 0.14 + 0.3 * fbm(wp * 1.6 + 3.0);
	if (shore > bank) {
		discard;
	}
	float liquid = step(shore, 0.0);
	float n = fbm(wp * 0.9 + vec2(t * 0.06, -t * 0.05));
	vec3 col = mix(vec3(0.004, 0.005, 0.006), vec3(0.014, 0.02, 0.012), n);
	float sheen = 1.0 - smoothstep(0.0, 0.06, abs(fbm(wp * 0.6 + 5.0 + t * 0.02) - 0.55));
	col = mix(col, vec3(0.06, 0.025, 0.085), sheen * 0.5);
	// Bubbles: domes swelling and popping, one to a 0.7 m cell.
	vec2 c = wp / 0.7;
	vec2 id = floor(c);
	float h = hash(id);
	float bt = fract(t * (0.35 + 0.8 * warn) + h);
	float r = 0.06 + 0.22 * bt;
	float q = length(fract(c) - (vec2(hash(id + 1.7), hash(id + 4.3)) * 0.6 + 0.2));
	float bub = step(0.8 - 0.25 * warn, h) * (1.0 - smoothstep(r - 0.04, r, q)) * step(shore, -0.2);
	vec3 em = vec3(0.5, 0.85, 0.3) * bub * (smoothstep(r - 0.1, r - 0.02, q) * 0.8 + 0.12) * (1.0 - bt * 0.5);
	// The lip: a band of pale light just inside the edge, crawling outward.
	float lip = smoothstep(-0.55, -0.05, shore) * liquid;
	float crawl = vnoise(wp * 2.4 + vec2(t * 0.35, -t * 0.25));
	em += mix(vec3(0.32, 0.15, 0.5), vec3(0.3, 0.55, 0.2), crawl) * lip * (0.35 + 0.65 * crawl) * 0.75;
	vec3 mud = mix(vec3(0.03, 0.022, 0.03), vec3(0.08, 0.068, 0.05), clamp(shore / bank, 0.0, 1.0)) * (0.8 + 0.4 * n);
	col = mix(mud, col, liquid);
	// Fire: it catches in patches that run together, under a skin of flame.
	float flames = fbm(wp * 2.3 + vec2(0.0, -t * 1.6));
	float lit = smoothstep(0.0, 0.18, pow(fire, 1.5) * 0.75 - fbm(wp * 1.4) * (1.0 - step(0.999, fire))) * step(0.001, fire);
	col = mix(col, vec3(0.02, 0.008, 0.004), lit);
	em = mix(em, mix(vec3(0.9, 0.16, 0.02), vec3(1.5, 0.8, 0.2), smoothstep(0.4, 0.7, flames)) * (0.5 + 0.9 * flames), lit);
	float outline = (1.0 - smoothstep(0.0, 0.08, abs(sd + 0.04))) * warn * (1.0 - lit);
	em = mix(em, danger.rgb * 1.5, clamp(outline, 0.0, 1.0));
	vec2 nrm = vec2(vnoise(wp * 6.0 + t * 0.4) - 0.5, vnoise(wp * 6.0 + 9.0 - t * 0.4) - 0.5) * (0.14 + 0.4 * warn) * liquid + vec2(bub, -bub) * 0.25;
	ALBEDO = col;
	METALLIC = 0.0;
	ROUGHNESS = mix(mix(0.3, 0.85, clamp(shore / bank, 0.0, 1.0)), 0.07, liquid);
	NORMAL_MAP = vec3(0.5 + nrm.x, 0.5 - nrm.y, 1.0);
	EMISSION = em;
	ALPHA = 1.0;
}
