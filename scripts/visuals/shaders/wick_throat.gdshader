shader_type spatial;
render_mode cull_back;
// The Wickgulper's gullet (step 464, GDD 20): skin so thin you see into it. It is drawn solid (real transparency would lie on top of the Hush):
// each pixel looks along its own ray into the sac, and finds the ember it swallowed, and the bones lying over it.

uniform vec4 skin : source_color = vec4(0.50, 0.30, 0.33, 1.0);
uniform vec4 fire : source_color = vec4(1.0, 0.70, 0.36, 1.0);
uniform float power = 0.0;               // what burns in there: 0 empty, 1 a seed just gone down
uniform vec3 ember = vec3(0.47, -0.06, 0.12);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 at;

void vertex() {
	at = VERTEX;
}

// How near the ray from `o` along `d` passes to the bar a-b.
float bar(vec3 o, vec3 d, vec3 a, vec3 b) {
	vec3 u = b - a;
	vec3 w = a - o;
	float uu = dot(u, u);
	float ud = dot(u, d);
	float k = max(uu - ud * ud, 1e-5);
	float s = clamp((ud * dot(w, d) - dot(w, u)) / k, 0.0, 1.0);
	vec3 p = a + u * s;
	float t = max(dot(p - o, d), 0.0);
	return length(o + d * t - p);
}

float shade(float dist, float r) {
	return smoothstep(r * 0.7, r * 1.6, dist);
}

void fragment() {
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 d = normalize(at - cam);
	// The spine hides the middle, so the inside is the same on both flanks.
	vec3 from = vec3(abs(at.x), at.yz);
	d.x *= at.x < 0.0 ? -1.0 : 1.0;
	float t = max(dot(ember - from, d), 0.0);
	float miss = length(from + d * t - ember);
	// What is left of a fish: its spine and ribs, lying over the ember.
	float bones = 1.0;
	vec3 neck = vec3(0.40, 0.10, -0.34);
	vec3 tail = vec3(0.56, 0.06, 0.40);
	bones *= shade(bar(from, d, neck, tail), 0.02);
	for (int i = 0; i < 6; i++) {
		float k = (float(i) + 0.5) / 6.0;
		vec3 q = mix(neck, tail, k);
		float len = 0.20 * sin(k * 2.8 + 0.3);
		bones *= shade(bar(from, d, q, q + vec3(len, -0.05, 0.08)), 0.011);
		bones *= shade(bar(from, d, q, q + vec3(-len, -0.05, 0.08)), 0.011);
	}
	float n = texture(grain, at.zy * 1.7).r;
	float vein = smoothstep(0.05, 0.0, abs(texture(grain, at.zy * 0.8 + 0.3).r - 0.5));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 col = skin.rgb * (0.55 + 0.35 * n);
	col = mix(col * mix(0.35, 1.0, bones), skin.rgb * 1.25, rim * 0.7);
	col = mix(col, vec3(0.30, 0.10, 0.16), vein * 0.45);
	ALBEDO = col * (1.0 - 0.6 * clamp(power, 0.0, 1.0));      // lit from within, the skin itself goes dark
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
	float core = exp(-miss * miss * 60.0) * 6.0;
	float wash = exp(-miss * miss * 14.0) * 1.7;
	vec3 lit = fire.rgb * (core * mix(0.45, 1.0, bones) + wash * mix(0.05, 1.0, bones)) * power;
	EMISSION = lit * (1.0 - vein * 0.35) * (0.75 + 0.25 * n) + skin.rgb * 0.05;
}
