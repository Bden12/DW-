shader_type spatial;
// Step 419 (docs/PLAN-top-tier.md row T7): a second pass over a held weapon's steel (ModelLibrary.dress_layers).
// `veins`: Ascended, cracked-crystal lines in the power's colour, breathing slowly.
// `forged`: Aetherforged, a faint gold wash, a brighter rim, and a gleam running from grip to tip every few seconds.
// `lantern`: Deep gear (step 676), soot-dark steel with lamplight banked in pockets along it, flickering like a wick.
// `prime`: a Prime weapon (step 730), bands of aether inlaid across the steel from the tip down (every family has steel there): one, and one more for each effect it has learned; at +10
// (2.0) its rim lights too. `ready`: its next blow carries the effect, so the whole weapon shines and a gleam runs along it fast.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 vein_color : source_color = vec4(1.0);
uniform float veins = 0.0;
uniform float forged = 0.0;
uniform vec4 forged_color : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float lantern = 0.0;
uniform vec4 lantern_color : source_color = vec4(1.0, 0.62, 0.24, 1.0);
uniform float cells = 9.0;     // cracks per metre of blade
uniform vec3 axis = vec3(0.0, 0.0, -1.0);   // grip to tip (a fist weapon reaches along -y)
uniform float reach = 1.2;     // metres from grip to tip

uniform float prime = 0.0;
uniform float ready = 0.0;
uniform float bands = 1.0;
uniform float steel_from = 0.2;
uniform float steel_to = 1.2;
uniform vec4 prime_color : source_color = vec4(0.45, 0.9, 1.0, 1.0);

varying vec3 at;

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

// Distance to the nearest wall between two cells: 0 on a crack.
float crack(vec3 x) {
	vec3 n = floor(x);
	vec3 f = fract(x);
	float a = 9.0;
	float b = 9.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			for (int k = -1; k <= 1; k++) {
				vec3 g = vec3(float(i), float(j), float(k));
				float d = length(g + hash3(n + g) - f);
				if (d < a) {
					b = a;
					a = d;
				} else if (d < b) {
					b = d;
				}
			}
		}
	}
	return b - a;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 col = vec3(0.0);
	float alpha = 0.0;
	if (lantern > 0.0) {
		float run = dot(at, axis) / reach;
		float pocket = pow(0.5 + 0.5 * sin(run * 25.0), 6.0) * smoothstep(0.12, 0.25, run);
		float flicker = 0.85 + 0.1 * sin(TIME * 5.3 + run * 9.0) + 0.05 * sin(TIME * 13.0);
		float glow = pocket * flicker * lantern;
		col = mix(vec3(0.03, 0.035, 0.05), lantern_color.rgb * 1.5, glow);
		alpha = max(0.5 * lantern, glow * 0.95);
	}
	if (veins > 0.0) {
		float d = crack(at * cells);
		float w = fwidth(d);
		float line = 1.0 - smoothstep(0.05, 0.05 + max(w, 0.04), d);
		float halo = (1.0 - smoothstep(0.0, 0.34, d)) * 0.35;
		float breath = 0.82 + 0.18 * sin(TIME * 1.7 + dot(at, axis) * 5.0);
		float v = clamp((line + halo) * breath * veins, 0.0, 1.0);
		vec3 vcol = mix(vein_color.rgb, vec3(1.0), line * 0.12) * (1.0 + line * 0.7);
		col = alpha > 0.0 ? mix(col, vcol, v) : vcol;
		alpha = max(alpha, v);
	}
	if (forged > 0.0) {
		float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0) * 0.75;
		float along = dot(at, axis) / reach;
		float gleam = 1.0 - smoothstep(0.0, 0.13, abs(along - (fract(TIME / 3.2) * 2.2 - 0.4)));
		float f = clamp((0.24 + rim + gleam * 0.7) * forged, 0.0, 1.0);
		col = mix(col, forged_color.rgb * (1.0 + gleam * 0.8), f);
		alpha = max(alpha, f);
	}
	if (prime > 0.0) {
		float run = (dot(at, axis) - steel_from) / max(steel_to - steel_from, 0.01);
		float soft = max(fwidth(run), 0.008);
		float line = 0.0;
		for (int i = 0; i < 4; i++) {
			if (float(i) < bands) {
				line = max(line, 1.0 - smoothstep(0.016, 0.016 + soft, abs(run - 0.85 + float(i) * 0.13)));
			}
		}
		float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		float gleam = 1.0 - smoothstep(0.0, 0.22, abs(run - (fract(TIME / 0.55) * 1.6 - 0.3)));
		float p = max(line * 0.95, edge * (prime > 1.5 ? 0.9 : 0.4));
		p = max(p, ready * clamp(0.58 + edge * 0.5 + gleam * 0.6, 0.0, 1.0));
		col = mix(col, prime_color.rgb * (1.0 + 0.6 * line + ready * (0.5 + gleam)), p);
		alpha = max(alpha, p);
	}
	ALBEDO = col;
	ALPHA = alpha;
}
