shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
// A hidden enemy's eye in the Hush (step 451, DarkEyes): a billboard pulled towards the camera so the head it sits on never cuts it,
// and faded out as that head turns away.

uniform vec4 color : source_color = vec4(1.0);
uniform float power = 0.0;
uniform vec3 look = vec3(0.0, 0.0, -1.0);   // the way the eye faces, in its mesh's space
const float PULL = 0.6;

varying float faces;

void vertex() {
	vec4 at = VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec3 to_cam = normalize(-at.xyz);
	vec3 out_dir = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(look, 0.0)).xyz);
	faces = smoothstep(-0.5, 0.05, dot(out_dir, to_cam));
	at.xyz += to_cam * PULL;
	at.xy += VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	VERTEX = at.xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.42, 0.2, d);
	float halo = pow(max(1.0 - d, 0.0), 2.0) * 0.45;
	ALBEDO = mix(color.rgb, vec3(1.0), core * 0.35) * (core * 1.7 + halo);
	ALPHA = clamp(core + halo, 0.0, 1.0) * power * faces;
}
