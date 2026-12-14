shader_type spatial;
// The Drowned Spire's hewn stone (the gate front): dark blue-grey rock with long vertical
// weathering streaks and fine cracks, no courses or bricks. A salt-bleached, wet band marks the old
// waterline at the foot, moss clings to the tops and to the upper reaches of the faces, and thin
// veins of aether run through the stone and glow (glow only on aether; docs/art 6).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 stone_color : source_color = vec3(0.3, 0.33, 0.38);
uniform vec3 moss_color : source_color = vec3(0.24, 0.36, 0.18);
uniform vec3 vein_color : source_color = vec3(0.3, 0.65, 1.0);
uniform float waterline = 2.4;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 an = abs(wnorm);
	bool top = an.y > 0.55;
	// Face-aligned coordinates: x across the face, y up it (xz when facing the sky).
	vec2 uv = top ? wpos.xz : (an.x > an.z ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y));
	// Long vertical streaks where water ran down, and broad tone patches.
	float streak = fbm(vec2(uv.x * 1.6, uv.y * 0.22) + 3.0);
	float patch = fbm(uv * 0.35 + 9.0);
	float grain = fbm(uv * 4.0);
	vec3 c = stone_color * (0.7 + 0.5 * streak) * (0.85 + 0.3 * patch) * (0.9 + 0.2 * grain);
	// Cracks: thin dark ridges.
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(fbm(uv * 1.1 + 21.0) - 0.5));
	c *= 1.0 - crack * 0.45;
	// The old waterline: bleached salt crust and wet dark stone below it.
	float wl = waterline + 0.5 * (fbm(vec2(uv.x * 0.9, 5.0)) - 0.5) * 2.0;
	float crust = smoothstep(wl + 0.9, wl, wpos.y) * smoothstep(wl - 1.4, wl - 0.2, wpos.y);
	c = mix(c, vec3(0.62, 0.62, 0.58) * (0.8 + 0.3 * grain), crust * 0.55);
	float wet = 1.0 - smoothstep(0.3, wl - 0.6, wpos.y);
	c = mix(c, c * vec3(0.5, 0.65, 0.62), wet * 0.6);
	// Moss on the tops and creeping down the upper faces.
	float moss = top ? 0.85 : smoothstep(9.0, 15.0, wpos.y + 2.0 * (patch - 0.5));
	moss *= smoothstep(0.4, 0.7, fbm(uv * 0.6 + 5.0) + (top ? 0.15 : 0.0));
	c = mix(c, moss_color * (0.6 + 0.5 * grain), moss * 0.8);
	ALBEDO = c;
	ROUGHNESS = mix(0.9, 0.55, wet * 0.6);
	// Aether veins: thin, branching, glowing; none on the tops.
	float v = 1.0 - smoothstep(0.0, 0.011, abs(fbm(uv * 0.8 + 41.0) - 0.5));
	v *= smoothstep(0.52, 0.66, fbm(uv * 0.18 + 13.0));   // only in a few seams of the stone
	float pulse = 0.8 + 0.2 * sin(TIME * 1.2 + uv.y * 0.5);
	EMISSION = vein_color * v * (top ? 0.0 : 1.0) * 1.3 * pulse * step(1.5, wpos.y);
}
