// Step 674: what every Ascendancy link shader is told (AscendancyMap). lit_a / lit_b: its two ends, 0 shut .. 1 owned.
// run: a point just spent races along the link (0..1, below 0: nothing running); flip: from the far end. surge: a flare of the whole link.
uniform float lit_a = 1.0;
uniform float lit_b = 1.0;
uniform float len = 200.0;
uniform float wide = 100.0;
uniform float seed = 0.0;
uniform float run = -1.0;
uniform float flip = 0.0;
uniform float surge = 0.0;
float lit_at(float x) {
	float a = lit_a, b = lit_b;
	if (run >= 0.0) {
		float k = mix(x, 1.0 - x, flip);
		return smoothstep(run + 0.03, run - 0.06, k);
	}
	return mix(a, b, smoothstep(0.15, 0.85, x));
}
float spark_at(float x) {
	if (run < 0.0) { return 0.0; }
	float k = mix(x, 1.0 - x, flip);
	return exp(-pow((k - run) * len / 26.0, 2.0));
}
