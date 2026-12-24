shader_type spatial;
// Step 534: quicksand (FloorHazard.Kind.SAND), in world space so neighbouring cells join. Wind ridges and grain that
// creep toward `sink`; wet hollows that open and close; once `swirl` is up the ridges wind into a whirlpool round it.
// Tinted by the dungeon's own grains. No red in it: the red rings on top are the warning.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.8, 0.7, 0.5);
uniform vec2 sink = vec2(0.0);
uniform float swirl : hint_range(0.0, 1.0) = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float ridges(vec2 p, float t) {
	float r = length(p) + 0.001;
	float a = atan(p.y, p.x);
	float warp = fbm(p * 0.45 + 7.0) * 2.6;
	float wind = sin((p.x * 0.75 + p.y * 0.35 + warp) * 5.2 + t * 0.35);
	// A three-armed spiral running inward.
	float arms = sin(a * 3.0 + log(r) * 6.0 + t * 2.6 + warp * 0.35);
	return mix(wind, arms, swirl * smoothstep(12.0, 5.0, r) * smoothstep(0.2, 1.4, r));
}

void fragment() {
	vec2 p = wpos.xz - sink;
	float t = TIME;
	float h = ridges(p, t);
	vec2 e = vec2(0.06, 0.0);
	vec2 slope = vec2(ridges(p + e.xy, t) - h, ridges(p + e.yx, t) - h) / e.x;
	float grain = hash12(floor(wpos.xz * 34.0));
	float broad = fbm(wpos.xz * 0.38 + vec2(t * 0.02, 0.0));
	// Hollows where it is wettest: dark, a little glossy, breathing slowly.
	float wet = smoothstep(0.52, 0.72, fbm(wpos.xz * 0.55 + vec2(3.0, t * 0.05)));
	float funnel = swirl * smoothstep(5.5, 1.0, length(p));
	vec3 c = tint * (0.62 + 0.3 * broad + 0.07 * h + 0.09 * (grain - 0.5));
	c *= 1.0 - 0.34 * wet - 0.25 * funnel;
	c *= 1.0 - 0.52 * swirl * smoothstep(12.0, 5.0, length(p)) * smoothstep(0.1, -0.9, h);   // the arms' troughs
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.5, wet);
	SPECULAR = 0.3;
	vec3 n = normalize(vec3(-slope.x * 0.07, 1.0, -slope.y * 0.07));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
