shader_type canvas_item;
#include "asc_noise.gdshaderinc"
#include "asc_back.gdshaderinc"
// Flarelock: a battery's night. Cold smoke over a burning horizon, flares hanging where its shots have gone.
float burst(vec2 p, vec2 at, float s) {
	vec2 d = p - at;
	float r = length(d);
	float ray = pow(abs(cos(atan(d.y, d.x) * 4.0)), 26.0);
	return exp(-r * r * 90.0 / s) * 0.9 + ray * exp(-r * 9.0 / s) * 0.35 + exp(-r * 4.6 / s) * 0.22;
}
void fragment() {
	vec2 p = place(UV);
	float sm = fbm(p * vec2(1.7, 2.6) + vec2(-TIME * 0.03, 0.0) + fbm(p * 2.4 + 4.0) * 1.2);
	vec3 c = mix(vec3(0.010, 0.026, 0.040), vec3(0.030, 0.070, 0.082), smoothstep(0.0, 0.8, p.y));
	c += vec3(0.05, 0.10, 0.115) * sm * sm * 1.3;
	float hor = exp(-pow((p.y - 0.93) * 4.2, 2.0));
	c += vec3(0.62, 0.20, 0.05) * hor * (0.35 + 0.65 * power) * (0.4 + 0.9 * sm);
	float hill = 0.90 + 0.05 * fbm(vec2(p.x * 3.0, 1.0)) - 0.035 * step(0.62, h21(vec2(floor(p.x * 22.0), 3.0))) * h21(vec2(floor(p.x * 22.0), 8.0));
	c = mix(c, vec3(0.012, 0.014, 0.018), smoothstep(hill, hill + 0.006, p.y) * 0.9);
	float flick = 0.88 + 0.12 * vn(vec2(TIME * 7.0, 1.0));
	vec3 fl = vec3(1.0, 0.50, 0.20);
	c += fl * burst(p, vec2(0.80, 0.05 + 0.006 * sin(TIME * 0.7)), 0.8) * arms.x * flick;
	c += fl * burst(p, vec2(1.00, 0.33 + 0.006 * sin(TIME * 0.6 + 1.0)), 0.6) * arms.y * flick * 0.8;
	c += fl * burst(p, vec2(0.90, 0.68 + 0.006 * sin(TIME * 0.5 + 2.0)), 0.7) * arms.z * flick * 0.8;
	c += vec3(0.50, 0.20, 0.07) * arm_light(p) * (0.15 + sm * sm);
	vec2 e = p - vec2(1.23, 0.49);
	c += vec3(1.0, 0.55, 0.22) * cap * (exp(-dot(e, e) * 6.0) * 0.55 + 0.05) * flick;
	COLOR = vec4(c * shade(UV), 1.0);
}
