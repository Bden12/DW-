// Small value-noise helpers shared by the environment shaders.
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.13) * 0.28 + vnoise(p * 4.7) * 0.17;
}

// Slow cloud shadows drifting over outdoor ground (field areas): 1 = full sun, lower = shade.
float cloud_shade(vec2 xz, float t) {
	float n = fbm(xz * 0.018 + vec2(t * 0.012, t * 0.007));
	return mix(1.0, 0.72, smoothstep(0.5, 0.68, n));
}
