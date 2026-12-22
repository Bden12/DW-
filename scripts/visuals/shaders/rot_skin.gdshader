shader_type spatial;
// The Rotbloom's flesh (step 413, GDD 19): bruised hide mottled in its own space, dark veins, a wet sheen at the
// edges and a slow breath. Only `glow` lights it (its ember throat is a slot of its own). `wilt` 0..1 greys it as it dies.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 skin : source_color = vec3(0.2, 0.26, 0.1);
uniform vec3 pale : source_color = vec3(0.42, 0.42, 0.22);
uniform vec3 vein : source_color = vec3(0.24, 0.08, 0.2);
uniform vec3 glow : source_color = vec3(0.0, 0.0, 0.0);
uniform float glow_energy = 0.0;
uniform float scale = 1.0;
uniform float breath = 0.015;
uniform float wilt : hint_range(0.0, 1.0) = 0.0;
instance uniform float hit = 0.0;   // 1 for the frames after a blow

varying vec3 lpos;
varying vec3 lnorm;

void vertex() {
	lpos = VERTEX * scale;
	lnorm = NORMAL;
	VERTEX += NORMAL * breath * sin(TIME * 1.8 + VERTEX.y * 1.4 + VERTEX.x) * (1.0 - wilt);
}

float tri(vec3 p, vec3 w) {
	return fbm(p.zy) * w.x + fbm(p.xz) * w.y + fbm(p.xy) * w.z;
}

void fragment() {
	vec3 w = pow(abs(normalize(lnorm)), vec3(3.0));
	w /= w.x + w.y + w.z;
	float big = tri(lpos * 1.3, w);
	float fine = tri(lpos * 6.0 + 4.0, w);
	float web = 1.0 - smoothstep(0.0, 0.045, abs(tri(lpos * 1.9 + 11.0, w) - 0.5));
	vec3 c = mix(skin, pale, smoothstep(0.42, 0.72, big)) * (0.7 + 0.6 * fine);
	c = mix(c, vein, web * 0.75);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(0.75, 0.62, 0.62), wilt * 0.7);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	ALBEDO = mix(c + pale * rim * 0.25, vec3(1.0), hit * 0.7);
	ROUGHNESS = mix(0.42, 0.75, fine);
	SPECULAR = 0.45;
	EMISSION = glow * glow_energy * (0.55 + 0.45 * big) * (1.0 - web * 0.6);
}
