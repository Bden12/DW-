shader_type spatial;
// GDD 21 E4: ambient life with no gameplay effect. One shader for every little thing that moves
// for show; all motion happens here from TIME, so scripts never touch an instance after setup.
// Per instance: origin = the anchor, scale = its size, INSTANCE_CUSTOM = (phase 0..1, extent, speed, 0).
//   0 gull        circles the anchor at radius `extent`, banking, gliding with bursts of wingbeats
//   1 dragonfly   hovers near the anchor, darting in hops of up to `extent`
//   2 fish shadow a dark shape just under the water's surface, swimming up and down a run `extent` long
//   3 drip        falls `extent` metres to the floor, then waits (a camera-facing streak)
//   4 ripple      the ring a drip leaves, spreading and fading (flat)
//   5 mote        a speck drifting up and about within `extent`, fading in and out (camera-facing)
// Meshes face +x, wings spread along z; flat ones lie in the xz plane, camera-facing ones in xy.
render_mode cull_disabled, depth_prepass_alpha, shadows_disabled;

uniform int kind = 0;
uniform vec4 color : source_color = vec4(1.0);
uniform float emit = 0.0;
uniform float soft = 0.0;   // 1 = a round speck with a soft edge instead of the whole quad (the camp's motes)

varying float fade;

float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void vertex() {
	vec4 cd = INSTANCE_CUSTOM;
	float ph = cd.x;
	float t = TIME * cd.z + ph * 100.0;
	vec3 anchor = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 v = VERTEX * s;
	vec3 off = vec3(0.0);
	float yaw = 0.0;
	bool facing = false;   // camera-facing: v is a view-space offset
	fade = 1.0;
	float cyc = 4.0 + 5.0 * h11(ph * 3.0);
	float f = fract((TIME + ph * 40.0) / cyc);
	if (kind == 0) {
		off = vec3(cos(t), sin(t * 0.7 + ph * 6.0) * 1.2, sin(t)) * vec3(cd.y, 1.0, cd.y);
		yaw = -t - 1.5708;
		float beat = sin(TIME * 7.0 * (0.7 + 0.3 * h11(ph)) + ph * 30.0);
		beat *= smoothstep(0.2, 0.9, sin(TIME * 0.35 + ph * 20.0) * 0.5 + 0.5);
		v.y += abs(v.z) * (0.25 + 0.5 * beat);
		float cb = cos(0.35), sb = sin(0.35);   // bank into the turn
		v = vec3(v.x, v.y * cb - v.z * sb, v.y * sb + v.z * cb);
	} else if (kind == 1) {
		float u = TIME * 0.6 + ph * 40.0;
		float k = floor(u);
		vec3 p0 = vec3(h11(k + ph) - 0.5, h11(k * 1.7 + ph) * 0.4, h11(k * 2.3 + ph) - 0.5) * 2.0 * cd.y;
		vec3 p1 = vec3(h11(k + 1.0 + ph) - 0.5, h11((k + 1.0) * 1.7 + ph) * 0.4, h11((k + 1.0) * 2.3 + ph) - 0.5) * 2.0 * cd.y;
		off = mix(p0, p1, smoothstep(0.75, 1.0, fract(u))) + vec3(0.0, sin(TIME * 9.0 + ph * 20.0) * 0.03, 0.0);
		vec3 d = p1 - p0;
		yaw = atan(-d.z, d.x);
		v.y += sin(TIME * 55.0 + ph * 10.0) * abs(v.z) * 0.6;
	} else if (kind == 2) {
		float u = sin(t * 0.25);
		off = vec3(u * cd.y, 0.0, sin(t * 0.6) * 0.5);
		yaw = cos(t * 0.25) >= 0.0 ? 0.0 : 3.14159;
		v.z += sin(VERTEX.x * 3.0 - TIME * 3.0) * 0.12 * s * smoothstep(0.0, 1.0, -VERTEX.x);   // tail wag
		fade = 0.4 + 0.6 * smoothstep(0.0, 0.25, 1.0 - abs(u));
	} else if (kind == 3) {
		float fall = clamp(f / 0.12, 0.0, 1.0);
		off = vec3(0.0, -cd.y * fall * fall, 0.0);
		fade = step(f, 0.12);
		v.y *= 1.0 + 3.0 * fall;
		facing = true;
	} else if (kind == 4) {
		float r = clamp((f - 0.12) / 0.2, 0.0, 1.0);
		v *= 0.2 + 1.6 * r;
		fade = (1.0 - r) * step(0.12, f) * step(f, 0.32);
	} else {
		float life = mod(TIME * cd.z * 0.15 + ph * 3.0, 3.0);
		float a = t * 0.35;
		off = vec3(sin(a * 1.3) * cd.y, life - 1.0, cos(a) * cd.y);
		fade = smoothstep(0.0, 0.5, life) * (1.0 - smoothstep(2.0, 3.0, life));
		facing = true;
	}
	if (facing) {
		v = (INV_VIEW_MATRIX * vec4(v.x, v.y, 0.0, 0.0)).xyz;
	} else {
		float cy = cos(yaw), sy = sin(yaw);
		v = vec3(v.x * cy + v.z * sy, v.y, -v.x * sy + v.z * cy);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(anchor + off + v, 1.0);
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	ALBEDO = color.rgb;
	EMISSION = color.rgb * emit * fade;
	ALPHA = color.a * fade * mix(1.0, smoothstep(0.5, 0.1, length(UV - 0.5)), soft);
	ROUGHNESS = 0.8;
}
