shader_type canvas_item;
render_mode blend_add;
// What drifts in the air: embers, sparks or ash (AscendancyLook.motes).
#include "asc_noise.gdshaderinc"
uniform float amount = 0.12;
uniform vec2 drift = vec2(0.4, 1.0);
uniform vec3 tint = vec3(1.0, 0.5, 0.15);
uniform float soft = 0.12;
uniform float streak = 0.8;   // below 1: drawn out along the way it falls
uniform vec2 room = vec2(1600.0, 900.0);
void fragment() {
	vec3 c = vec3(0.0);
	for (int k = 0; k < 4; k++) {
		float s = 9.0 + float(k) * 7.0;
		vec2 p = UV * room / 900.0 * s;
		p += vec2(-drift.x, drift.y) * TIME * (0.5 + 0.2 * float(k)) + float(k) * 11.3;
		p.x += sin(p.y * 1.3 + float(k)) * 0.4;
		vec2 id = floor(p);
		float r = h21(id + float(k) * 3.7);
		if (r < amount) {
			vec2 o = vec2(h21(id + 1.3), h21(id + 7.7)) * 0.4 + 0.3;
			float d = length((fract(p) - o) * vec2(1.0, streak));
			float z = 0.03 + 0.05 * h21(id + 5.0);
			c += tint * (smoothstep(z, 0.0, d) * 1.3 + soft * smoothstep(0.28, 0.0, d)) * (0.4 + 0.6 * h21(id + 2.0));
		}
	}
	COLOR = vec4(c, 1.0);
}
