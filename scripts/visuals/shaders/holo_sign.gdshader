// A holo sign (GDD 21 §2 C2; rebuilt in step 317). Three layers with real depth between them, found by
// following the view ray: a dark panel with a fine grid and a glow rising from the emitter at its foot,
// the name's own light on that panel, and the name (drawn once into a texture) floating in front.
// Unshaded and lit by itself, so it reads at night and in shade alike; the name itself stays steady.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D face : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(0.45, 0.9, 1.0);
uniform vec2 size = vec2(2.6, 1.2);   // metres
uniform float backing : hint_range(0.0, 1.0) = 0.9;
uniform float seed = 0.0;
uniform float lit : hint_range(0.0, 1.0) = 0.0;   // 1 while someone stands at it
uniform float asleep : hint_range(0.0, 1.0) = 0.0;   // 1 on a device that has not woken: the light is out of it

const float BEHIND = 0.07;   // how far the panel lies behind the name (m)

float inside(vec2 uv) {
	vec2 s = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return s.x * s.y;
}

float ink(vec2 uv) {
	return texture(face, uv).a * inside(uv);
}

void fragment() {
	float t = TIME + seed * 7.3;
	vec3 v = vec3(dot(VIEW, TANGENT), dot(VIEW, BINORMAL), abs(dot(VIEW, NORMAL)));
	vec2 slip = vec2(-v.x, v.y) / max(v.z, 0.35) * BEHIND / size;
	vec2 back = UV + slip;

	// The panel: a grid of 10 cm cells, light rising from its foot, one slow band passing up it.
	vec2 m = back * size;
	vec2 g = abs(fract(m * 10.0) - 0.5);
	float grid = smoothstep(0.43, 0.49, max(g.x, g.y));
	float foot = pow(clamp(back.y, 0.0, 1.0), 3.0);
	float band = smoothstep(0.1, 0.0, abs(fract(back.y + t * 0.09) - 0.5) - 0.02);
	vec3 col = vec3(0.012, 0.025, 0.045) + tint * (0.05 + grid * 0.05 + foot * 0.16 + band * 0.04) * (1.0 + lit * 0.8);

	// The name's light on the panel behind it.
	float halo = 0.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		halo += ink(back + vec2(cos(a), sin(a)) * 0.045 / size);
	}
	col += tint * halo / 8.0 * (0.28 + 0.2 * lit);

	// Corner brackets and a thin edge.
	vec2 e = min(UV, 1.0 - UV) * size;
	float edge = 1.0 - smoothstep(0.008, 0.02, min(e.x, e.y));
	float near = min(e.x, e.y);
	float corner = step(0.045, near) * step(near, 0.07) * step(max(e.x, e.y), 0.22);
	col = mix(col, tint * (1.0 + 0.5 * lit), max(edge * 0.6, corner * 0.85));

	vec4 f = texture(face, UV);
	float scan = 0.95 + 0.05 * sin(UV.y * size.y * 150.0 - t * 2.0);
	col = mix(col, f.rgb * scan * (1.1 + 0.2 * lit), f.a);
	col = mix(col, vec3(dot(col, vec3(0.3, 0.6, 0.1))) * vec3(0.26, 0.29, 0.34), asleep);
	ALBEDO = col;
	ALPHA = max(max(backing, f.a), max(edge, corner) * 0.9);
}
