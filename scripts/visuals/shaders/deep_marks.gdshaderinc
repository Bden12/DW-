// What the Deep's biomes write into rock and floor (step 422). Needs common.gdshaderinc first.

// Quartz veins: near-straight splits running one way through the stone, pinched off and picked up again.
float veins(vec2 p, float turn, float gap, float wide) {
	vec2 q = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	float x = q.x / gap + 0.22 * vnoise(q * 0.7 + turn * 9.0) + 0.05 * vnoise(q * 3.1);
	float i = floor(x);
	float body = smoothstep(0.50, 0.72, vnoise(vec2(q.y * 0.55 + i * 13.7, i * 5.3 + turn)));
	float w = wide * body * (0.5 + 0.8 * vnoise(vec2(q.y * 2.3, i * 7.0)));
	return body * smoothstep(w, w * 0.45, abs(fract(x) - 0.5) * gap);
}

// A coiled shell cut through. Somewhere in this 2.3 m square, `share` of the time: x how much bone, y its relief.
vec2 shell(vec2 p, float share) {
	vec2 cell = floor(p / 2.3);
	float h = hash12(cell + 17.0);
	if (h > share) return vec2(0.0);
	vec2 at = (cell + 0.32 + 0.36 * vec2(hash12(cell + 5.0), hash12(cell + 9.0))) * 2.3;
	float big = mix(0.28, 0.72, fract(h * 31.7));
	vec2 d = p - at;
	float r = length(d) / big;
	if (r > 1.05) return vec2(0.0);
	float a = atan(d.y, d.x) * (fract(h * 57.0) > 0.5 ? 1.0 : -1.0) + h * 40.0;
	float coil = fract(log(max(r, 0.03)) / 0.62 - a / TAU);
	float wall = smoothstep(0.0, 0.16, coil) * smoothstep(1.0, 0.86, coil);
	float ribs = 0.72 + 0.28 * smoothstep(-0.3, 0.6, sin(a * 15.0 + coil * 1.5));
	float worn = smoothstep(0.24, 0.5, vnoise(p * 2.1 + 40.0));
	return vec2(smoothstep(1.05, 0.96, r) * worn, wall * ribs);
}
