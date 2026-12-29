shader_type spatial;
// Step 179 (docs/PLAN-vfx.md): one shader for the build-system effects (reactions first).
// Every effect has three phases (build-up, impact, dissipation): `reveal` grows a shape from its
// source along UV.x, `erode` eats it away through noise from the thin parts to the thick, and the
// colour runs from a near-white core to the effect's edge colour. All per instance, so a single
// material per mode serves every effect. Unshaded, no emission above 1: glow stays on aether.
// Modes: 0 RIBBON (UV.x along, UV.y across: slashes, bolts, ground rings), 1 SOLID (shards, slabs,
// shells: noise in object space, a bright rim facing the camera), 2 PUFF (a camera-facing soft
// disc: clouds, flashes).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform int mode = 0;
instance uniform vec4 core_color : source_color = vec4(1.0);
instance uniform vec4 edge_color : source_color = vec4(1.0, 0.6, 0.2, 1.0);
instance uniform float erode = 0.0;    // 0 whole .. 1 gone
instance uniform float reveal = 1.0;   // how far along UV.x it has grown (ribbons)
instance uniform float tail = 0.0;     // ribbons: the start is eaten up to here (a slash's tail)
instance uniform float seed = 0.0;
instance uniform float alpha = 1.0;
instance uniform float torn = 0.0;     // puffs, step 569: how far the noise tears the round edge (0 = a disc)

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
	if (mode == 2) {   // billboard, keeping the instance's scale
		float sx = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sx, INV_VIEW_MATRIX[1] * sx,
			INV_VIEW_MATRIX[2] * sx, MODEL_MATRIX[3]);
	}
}

void fragment() {
	float body;    // 1 in the thick middle of the shape, 0 at its thin edge
	float n;
	if (mode == 0) {
		body = 1.0 - abs(UV.y * 2.0 - 1.0);
		n = fbm(vec2(UV.x * 6.0 - TIME * 1.5, UV.y * 2.0) + seed * 13.0);
		float head = smoothstep(reveal, reveal - 0.06, UV.x);
		float back = smoothstep(tail - 0.12, tail, UV.x);
		body *= head * back;
	} else if (mode == 1) {
		n = fbm(lpos.xy * 3.5 + lpos.z * 2.1 + seed * 13.0);
		float facing = abs(dot(NORMAL, VIEW));
		body = mix(0.55, 1.0, facing);
	} else {
		body = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
		n = fbm(UV * 3.0 + vec2(TIME * 0.4, -TIME * 0.7) + seed * 13.0);
		body = clamp(body + (n - 0.5) * torn * step(0.001, body), 0.0, 1.0);
		body = smoothstep(0.0, 0.7, body);
	}
	// Erosion: the noise lifted by how thick the shape is here, cut by `erode` with a soft edge.
	float e = n * 0.6 + body * 0.55;
	float a = smoothstep(erode, erode + 0.12 + torn * 0.14, e) * step(0.001, body);   // torn puffs are soft-edged
	if (mode == 0 || mode == 2) {
		a *= smoothstep(0.0, 0.25, body);
	}
	float core = smoothstep(0.55, 0.95, body) * (1.0 - erode);
	vec4 col = mix(edge_color, core_color, core);
	ALBEDO = col.rgb;
	ALPHA = clamp(a * col.a * alpha, 0.0, 1.0);
}
