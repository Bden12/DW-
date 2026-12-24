shader_type spatial;
render_mode cull_back, shadows_disabled;
// The flame on the end of Cindrel's tail (step 483): painted colours that lick upwards. COLOR.r is how far up the flame (0 root, 1 tip).
uniform sampler2D paint : source_color, filter_linear_mipmap;
uniform float energy = 1.25;

void vertex() {
	float k = COLOR.r * COLOR.r;
	float t = TIME * 6.0;
	VERTEX.x += k * (0.045 * sin(t + VERTEX.y * 7.0) + 0.02 * sin(t * 2.3 + VERTEX.y * 13.0));
	VERTEX.z += k * 0.035 * sin(t * 0.8 + 1.7 + VERTEX.y * 9.0);
	VERTEX.y += k * 0.05 * sin(t * 1.4);
}

void fragment() {
	ALBEDO = vec3(0.02, 0.01, 0.005);
	ROUGHNESS = 0.8;
	EMISSION = texture(paint, UV).rgb * energy * (1.0 + 0.10 * sin(TIME * 11.0 + UV.y * 40.0));
}
