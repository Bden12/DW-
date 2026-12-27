// The camp Realm Portal's aether sheet (GDD 21 §2 C3; deepened in step 309): a disc of soft blue light
// (friendly) falling away inward. Three spiral layers at different depths shift against each other as
// you walk past, with sparks drawn in toward the middle. On a quad: the circle is cut out.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.35, 0.68, 1.0);
uniform vec3 heart : source_color = vec3(0.65, 0.88, 1.0);   // the bright middle (step 550: a newly open region recolours both)
uniform float energy = 1.0;

float arms(vec2 p, float t, float seed) {
	float r = length(p);
	float a = atan(p.y, p.x) + 2.6 * log(r + 0.12) - t;
	vec2 q = vec2(cos(a), sin(a));   // on the circle, so there is no seam
	return vnoise(q * 1.9 + vec2(r * 3.4 + t * 0.9, seed)) * 0.65 + vnoise(q * 4.3 + vec2(seed, r * 7.0 + t * 1.3)) * 0.35;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	vec3 v = normalize(VIEW);
	vec2 slide = vec2(dot(v, TANGENT), -dot(v, BINORMAL));
	float t = TIME;
	float a1 = smoothstep(0.42, 0.8, arms(p, t * 0.5, 1.0));
	float a2 = smoothstep(0.4, 0.8, arms(p * 1.12 - slide * 0.14, t * 0.34, 7.0));
	float a3 = smoothstep(0.35, 0.8, arms(p * 1.3 - slide * 0.32, t * 0.2, 13.0));
	float rim = smoothstep(0.72, 0.98, r);
	vec3 c = tint * vec3(0.1, 0.2, 0.36);
	c += tint * a3 * 0.32 + tint * a2 * 0.5 + mix(tint, vec3(0.8, 0.95, 1.0), 0.5) * a1 * 0.6;
	// The far side: a soft bright heart.
	c += heart * exp(-dot(p - slide * 0.25, p - slide * 0.25) * 9.0) * 0.8;
	// Sparks falling inward.
	float ang = atan(p.y, p.x) / 6.2831853 * 40.0;
	float lane = floor(ang);
	float fall = fract(r * 0.9 + t * (0.18 + 0.2 * hash12(vec2(lane, 2.0))) + hash12(vec2(lane, 5.0)));
	c += vec3(0.8, 0.95, 1.0) * smoothstep(0.95, 1.0, fall) * smoothstep(0.5, 0.1, abs(fract(ang) - 0.5)) * smoothstep(0.15, 0.5, r) * 0.9;
	c += tint * rim * rim * 1.5;
	ALBEDO = c * energy;
	ALPHA = clamp(0.8 + rim * 0.2, 0.0, 0.96);
}
