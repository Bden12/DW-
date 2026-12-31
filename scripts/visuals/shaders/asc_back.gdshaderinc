// Step 674: what every Ascendancy backdrop is told. power: 0..1, how much of the six points is spent; arms: each arm's share, top to bottom;
// cap: the capstone is yours. room: the window in canvas pixels, so the picture keeps its shape on any screen.
uniform float power = 0.0;
uniform vec3 arms = vec3(0.0);
uniform float cap = 0.0;
uniform vec2 room = vec2(1600.0, 900.0);
vec2 place(vec2 uv) { return ((uv - 0.5) * room + vec2(800.0, 450.0)) / 900.0; }
float arm_light(vec2 p) {
	float x = exp(-pow(p.x - 0.86, 2.0) * 3.2);
	return x * (arms.x * exp(-pow(p.y - 0.18, 2.0) * 22.0) + arms.y * exp(-pow(p.y - 0.48, 2.0) * 26.0) + arms.z * exp(-pow(p.y - 0.78, 2.0) * 22.0));
}
float shade(vec2 uv) { return 1.0 - 0.6 * smoothstep(0.35, 0.95, length((uv - 0.5) * vec2(1.0, 1.15)) * 1.2); }
