shader_type spatial;
// Step 565: fissures over a boss's own skin (a boss is cracked, not frozen): the edges between cells in the
// Step 569 also fills it (`fill_color`: charred by Conduct, green and swollen by `swell` for Blight Flare).
// world's space, lit from the point of impact outward. Drawn on a copy of each of its meshes, so the cracks sit
// on the real shape and move with it.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 impact = vec3(0.0);      // world
uniform float front = 0.0;            // metres the cracks have raced
uniform float fade = 1.0;
uniform float cell = 0.55;            // metres between cracks
uniform vec4 line_color : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.35, 0.68, 1.0, 1.0);
uniform vec4 fill_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);   // its alpha: how solid the skin is between the cracks
uniform float creep = 0.0;           // step 600: 1 = the fill spreads with the cracks (Frostbite), 0 = all of it at once
uniform float swell = 0.0;           // metres the skin stands off the body

varying vec3 wpos;

void vertex() {
	VERTEX += NORMAL * (0.012 + swell);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 hash3(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	// Jagged: the space is shaken a little before it is cut into cells.
	vec3 p = wpos / cell + (hash3(floor(wpos * 9.0)) - 0.5) * 0.09;
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 n = vec3(float(x), float(y), float(z));
				vec3 r = n + hash3(i + n) - f;
				float d = dot(r, r);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	float gap = sqrt(d2) - sqrt(d1);
	float away = distance(wpos, impact);
	float reached = 1.0 - smoothstep(front - 0.12, front, away);
	float thin = 1.0 - clamp(away / 4.0, 0.0, 0.7);   // widest where it was struck
	float line = 1.0 - smoothstep(0.03 * thin, 0.09 * thin + 0.01, gap);
	float glow_edge = 1.0 - smoothstep(0.05, 0.22 * thin + 0.05, gap);
	float crack_a = max(line, glow_edge * 0.35) * reached;
	vec3 crack = mix(edge_color.rgb, line_color.rgb, line);
	ALBEDO = fill_color.a > 0.0 ? mix(fill_color.rgb, crack, clamp(crack_a * 1.4, 0.0, 1.0)) : crack;
	ALPHA = clamp(max(crack_a, fill_color.a * mix(1.0, reached, creep)) * fade, 0.0, 1.0);
}
