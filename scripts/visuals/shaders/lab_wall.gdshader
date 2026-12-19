shader_type spatial;
// The Crucible's walls (step 274), world space: enamelled panels in steel seams over a dark kick plate,
// a worn stripe at hand height, rust run down from the cap and the joints, moss on the top edge, and
// panels torn off to show the studs and cable runs behind. style 1 is poured concrete with form lines
// and tie holes (the cap and trim). Nothing glows: the light is the lamps' (LabKit).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 panel_color : source_color = vec3(0.5, 0.54, 0.51);
uniform vec3 base_color : source_color = vec3(0.16, 0.18, 0.18);
uniform vec3 stripe_color : source_color = vec3(0.16, 0.34, 0.31);
uniform vec3 moss_color : source_color = vec3(0.2, 0.32, 0.16);
uniform vec3 rust_color : source_color = vec3(0.33, 0.19, 0.11);
uniform float wall_top = 2.5;
uniform float torn_share : hint_range(0.0, 1.0) = 0.14;
uniform int style = 0;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnorm);
	bool top = an.y > 0.5;
	vec2 uv = top ? wpos.xz : (an.x > an.z ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y));
	float fine = fbm(uv * 3.0);
	float grime = fbm(uv * vec2(0.5, 0.35) + 7.0);
	vec3 c;
	float rough = 0.6;
	float metal = 0.0;
	if (style == 1 || top) {
		c = base_color * (0.8 + 0.4 * fine) * (0.85 + 0.3 * grime);
		vec2 q = fract(uv / vec2(2.5, 1.25));
		float e = min(min(q.x, 1.0 - q.x) * 2.5, min(q.y, 1.0 - q.y) * 1.25);
		c *= mix(0.6, 1.0, smoothstep(0.01, 0.035, e));
		vec2 hole = abs(q - 0.5) * vec2(2.5, 1.25) - vec2(0.8, 0.3);
		c *= 1.0 - 0.5 * smoothstep(0.05, 0.03, length(hole));
		rough = 0.9;
	} else {
		float px = uv.x / 1.25;
		float row = step(1.35, uv.y);
		vec2 cell = vec2(floor(px), row);
		float fx = fract(px);
		float ex = min(fx, 1.0 - fx) * 1.25;
		float ey = min(abs(uv.y - 1.35), min(abs(uv.y - 0.42), abs(uv.y - wall_top)));
		float e = min(ex, ey);
		float h = hash12(cell + 2.0);
		c = panel_color * (0.9 + 0.14 * h) * mix(1.05, 0.7, smoothstep(0.35, 0.8, grime)) * (0.94 + 0.1 * fine);
		// The wing's stripe, flaked away in places.
		float stripe = smoothstep(0.02, 0.0, abs(uv.y - 1.62) - 0.1) * step(0.42, fbm(uv * vec2(1.6, 4.0) + 31.0));
		c = mix(c, stripe_color * (0.85 + 0.3 * fine), stripe * 0.85);
		// Paint flaked to bare metal.
		float flake = smoothstep(0.64, 0.68, fbm(uv * 1.5 + 13.0));
		c = mix(c, vec3(0.2, 0.19, 0.18) * (0.8 + 0.4 * fine), flake * 0.8);
		// Seams and rivets.
		c *= mix(0.4, 1.0, smoothstep(0.008, 0.03, e));
		vec2 rv = vec2(ex - 0.08, fract(uv.y * 3.2) - 0.5);
		c *= 1.0 - 0.35 * smoothstep(0.03, 0.018, length(rv * vec2(1.0, 0.31)));
		// Torn-off panels: a black cavity with studs and three cables sagging across it.
		float torn = step(1.0 - torn_share, hash12(cell + 23.0)) * step(0.42, uv.y);
		float edge = 0.05 + 0.07 * vnoise(uv * 6.0);
		float hole = torn * smoothstep(edge, edge + 0.02, e);
		vec3 cav = vec3(0.022, 0.026, 0.028);
		cav = mix(cav, vec3(0.11, 0.115, 0.11), smoothstep(0.05, 0.035, abs(fract(px * 2.0) - 0.5)));
		for (int k = 0; k < 3; k++) {
			float sag = (row > 0.5 ? 1.75 : 0.75) + 0.2 * float(k) - 0.16 * sin(fx * 3.14159) * (1.0 + hash12(cell + float(k)));
			float cab = smoothstep(0.03, 0.012, abs(uv.y - sag));
			vec3 cc = k == 0 ? vec3(0.28, 0.2, 0.08) : (k == 1 ? vec3(0.09, 0.16, 0.14) : vec3(0.13));
			cav = mix(cav, cc, cab);
		}
		c = mix(c, cav, hole);
		// The kick plate.
		if (uv.y < 0.42) {
			c = base_color * (0.75 + 0.4 * fine);
			c *= mix(0.5, 1.0, smoothstep(0.0, 0.02, abs(uv.y - 0.42)));
			metal = 0.25;
		}
		// Rust and damp running down from the cap and the middle joint.
		float lane = vnoise(vec2(uv.x * 3.4, 2.0)) * 0.7 + vnoise(vec2(uv.x * 9.0, 5.0)) * 0.3;
		float from_top = (wall_top - uv.y) / wall_top;
		float run = smoothstep(0.56, 0.78, lane) * (1.0 - smoothstep(0.2, 0.95, from_top + 0.35 * vnoise(uv * vec2(6.0, 1.0))));
		c = mix(c, rust_color * (0.7 + 0.6 * fine), run * 0.7 * (1.0 - hole));
		rough = mix(0.5, 0.88, max(flake, run));
		// The damp foot.
		c *= mix(0.6, 1.0, smoothstep(0.0, 0.7, uv.y + 0.25 * (fine - 0.5)));
	}
	float moss = top ? 0.7 : smoothstep(wall_top - 0.45, wall_top, wpos.y + 0.3 * fbm(uv * 1.3)) * 0.8;
	moss *= smoothstep(0.52, 0.74, fbm(uv * 0.5 + 5.0));
	c = mix(c, moss_color * (0.6 + 0.5 * fine), moss * 0.85);
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.95, moss);
	METALLIC = metal;
	SPECULAR = 0.4;
}
