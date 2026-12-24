shader_type spatial;
// The thread of smoke over a candle that was blown out (step 541, the Wick), and the flame that runs down it again. An upright quad, `size` metres,
// its foot at the mesh's origin, turned to the camera. `clock` is the film's own time: EvolutionWick.drift() is the same curve, for the spark.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec2 size = vec2(3.0, 7.0);
uniform float clock = 0.0;
uniform float top = 0.0;          // metres: how high the smoke has come
uniform float burn = 100.0;       // metres: the flame's height on the thread; what is above it has burned away
uniform vec3 smoke : source_color = vec3(0.42, 0.45, 0.55);

void vertex() {
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 at = MODEL_MATRIX[3].xyz + side * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

float drift(float y) {
	return sin(y * 1.3 - clock * 0.9) * 0.05 * y + sin(y * 2.9 - clock * 1.7) * 0.018 * y;
}

void fragment() {
	float y = (1.0 - UV.y) * size.y;
	float x = (UV.x - 0.5) * size.x - drift(y);
	float open = 0.018 + 0.030 * y;                              // it widens as it climbs
	float turn = y * 2.6 - clock * 1.6;
	float n = fbm(vec2(x * 3.0 + 4.0, y * 1.1 - clock * 0.8));
	x += (n - 0.5) * 0.22 * smoothstep(0.8, 5.0, y);
	float w = 0.010 + 0.011 * y;
	float a = exp(-pow(abs(x - sin(turn) * open) / w, 2.0)) * (0.75 + 0.25 * cos(turn));
	a += exp(-pow(abs(x + sin(turn) * open) / w, 2.0)) * (0.75 - 0.25 * cos(turn));
	a += exp(-pow(abs(x) / (open * 1.6 + w), 2.0)) * 0.28;      // the veil between the two strands
	a *= 1.0 / (1.0 + 0.22 * y) * (0.6 + 0.7 * n);
	a *= 1.0 - smoothstep(top - 1.6, top, y);
	float over = y - burn;                                       // above 0: burned already
	float lit = step(burn, 50.0);
	float fire = exp(-pow(abs(over) / 0.34, 2.0)) * lit;
	float body = (1.0 - smoothstep(0.0, 0.10, over)) * a;
	float tongue = exp(-pow(abs(x) / (0.05 + 0.10 * fbm(vec2(x * 8.0, y * 5.0 - clock * 9.0))), 2.0)) * fire;
	vec3 col = smoke * (0.35 + 0.45 * a) + vec3(1.0, 0.42, 0.1) * exp(-abs(over) * 1.3) * lit * 0.8;
	ALBEDO = mix(col, vec3(1.0, 0.62, 0.22) * 3.0, clamp(tongue * 1.4, 0.0, 1.0));
	ALPHA = clamp(max(body * 0.8, tongue), 0.0, 1.0);
}
