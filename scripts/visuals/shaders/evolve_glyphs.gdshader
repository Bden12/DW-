shader_type spatial;
// A ring of burning script that hangs in the air (step 541, the Wick): a quad 2 across; the ring's middle line lies at `RING` of its half size.
// Every letter is a few strokes between the points of a small grid, so no two are the same and none is a real one. The ring is written from the
// bottom, up the left side (seen from +Z) and round; its last share (`gap`) is never written: Ashveil's broken halo.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

const float RING = 0.8;

uniform vec3 color : source_color = vec3(1.0, 0.5, 0.12);
uniform float drawn = 0.0;        // 0..1 of the whole ring
uniform float gap = 0.13;
uniform float power = 1.0;
uniform float letters = 24.0;
uniform float tall = 0.1;         // half the height of a letter
uniform float seed = 0.0;

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.0001), 0.0, 1.0));
}

vec2 node(float n) {
	float k = floor(n * 9.0);
	return vec2(mod(k, 3.0) - 1.0, floor(k / 3.0) - 1.0) * vec2(0.62, 0.8);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	float a = fract(atan(-p.x, -p.y) / TAU);
	float upto = min(drawn, 1.0 - gap);
	float k = a * letters;
	float cell = floor(k);
	float wide = TAU * RING / letters * 0.5;                    // half a cell, in the quad's units
	vec2 q = vec2((fract(k) - 0.5) * 2.0 * wide / tall, (r - RING) / tall);
	float d = 9.0;
	vec2 from = node(hash12(vec2(cell, 1.0 + seed)));
	for (int i = 0; i < 4; i++) {
		vec2 to = node(hash12(vec2(cell + 13.0 * float(i), 5.0 + seed)));
		d = min(d, seg(q, from, to));
		from = to;
	}
	float ink = (1.0 - smoothstep(0.10, 0.17, d)) + 0.35 * exp(-d * 5.0);
	float lines = 1.0 - smoothstep(0.05, 0.11, abs(abs(q.y) - 1.45));
	float glow = exp(-abs(q.y) * 1.1) * 0.10;
	float on = 1.0 - smoothstep(upto - 0.012, upto, a);
	float fresh = exp(-max(upto - a, 0.0) * 14.0) * step(drawn, 0.999 - gap);   // the newest letters are white-hot
	float burn = 0.75 + 0.5 * fbm(p * 5.0 - vec2(0.0, TIME * 1.3));
	vec3 col = mix(color, vec3(1.0, 0.88, 0.62), clamp(ink * 0.35 + fresh * 0.6, 0.0, 1.0));
	ALBEDO = col * (ink * (1.7 + 2.6 * fresh) + lines * 0.9 + glow) * burn * on * power;
	ALPHA = clamp(1.0 - smoothstep(0.97, 1.0, r), 0.0, 1.0);
}
