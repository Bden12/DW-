shader_type spatial;
// Outdoor rock cliffs (field areas), world space: horizontal strata on the faces with per-band
// tone and cracks, a grassy cap on top that spills a little way down the face, a darker damp
// foot, and drifting cloud shade. Triplanar, so the jittered cliff blocks never show seams.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.42, 0.39, 0.34);
uniform vec3 strata_color : source_color = vec3(0.33, 0.3, 0.27);
uniform vec3 grass_color : source_color = vec3(0.3, 0.42, 0.2);
uniform float clouds = 1.0;

varying vec3 wpos;
varying vec3 wnorm;
varying float top_y;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// The block's top in world space (unit boxes are -0.5..0.5).
	top_y = (MODEL_MATRIX * vec4(0.0, 0.5, 0.0, 1.0)).y;
}

void fragment() {
	vec3 an = abs(wnorm);
	bool top = an.y > 0.6;
	vec2 uv = top ? wpos.xz : (an.x > an.z ? vec2(wpos.z, wpos.y) : vec2(wpos.x, wpos.y));
	float grain = fbm(uv * 1.7);
	vec3 c;
	if (top) {
		float g = fbm(wpos.xz * 0.35);
		c = grass_color * (0.75 + 0.45 * g) * (0.9 + 0.2 * grain);
		c = mix(c, rock_color * 0.9, smoothstep(0.72, 0.85, fbm(wpos.xz * 0.6 + 9.0)));
	} else {
		// Strata: wavy horizontal bands of two rock tones.
		float band = wpos.y * 1.6 + fbm(uv * vec2(0.25, 0.6)) * 2.2;
		float b = fract(band);
		float tone = hash12(vec2(floor(band), 3.0));
		c = mix(rock_color, strata_color, step(0.55, tone)) * (0.82 + 0.3 * grain);
		c *= 0.8 + 0.25 * smoothstep(0.0, 0.12, b) * smoothstep(1.0, 0.88, b);
		// Vertical cracks.
		float crack = 1.0 - smoothstep(0.0, 0.035, abs(fract(uv.x * 0.42 + 0.3 * vnoise(uv * vec2(0.4, 0.8))) - 0.5));
		c *= 1.0 - crack * 0.35 * step(0.5, vnoise(uv * 0.3 + 2.0));
		// Grass and moss spilling over the lip.
		float lip = smoothstep(top_y - 0.9 - 0.6 * fbm(uv * 0.9), top_y - 0.1, wpos.y);
		c = mix(c, grass_color * (0.65 + 0.4 * grain), lip * 0.9);
		// A damp, darker foot.
		c *= mix(0.62, 1.0, smoothstep(0.0, 1.1 + 0.4 * grain, wpos.y));
	}
	c *= mix(1.0, cloud_shade(wpos.xz, TIME), clouds);
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
