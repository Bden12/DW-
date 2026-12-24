shader_type spatial;
// The boulders that close over the fox (step 502): rough basalt, split by seams that glow with `glow`.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 rock : source_color = vec3(0.13, 0.115, 0.115);
uniform vec3 hot : source_color = vec3(1.0, 0.4, 0.06);
instance uniform float glow = 0.0;
instance uniform float seed = 0.0;

varying vec3 lp;
varying vec3 ln;

void vertex() {
	lp = VERTEX;
	ln = NORMAL;
}

void fragment() {
	vec3 w = pow(abs(ln), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 q = lp * 2.2 + seed * 7.0;
	float n = fbm(q.zy * 2.0) * w.x + fbm(q.xz * 2.0) * w.y + fbm(q.xy * 2.0) * w.z;
	float v = fbm(q.zy + 3.0) * w.x + fbm(q.xz + 3.0) * w.y + fbm(q.xy + 3.0) * w.z;
	float seam = 1.0 - smoothstep(0.0, 0.05, abs(v - 0.5));
	ALBEDO = rock * (0.45 + 1.0 * n) * (1.0 - 0.7 * seam);
	ROUGHNESS = 0.88;
	SPECULAR = 0.3;
	EMISSION = mix(hot, vec3(1.0, 0.85, 0.5), seam * 0.5) * (pow(seam, 2.0) * 3.2 + 0.03) * glow;
}
