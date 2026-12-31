shader_type canvas_item;
render_mode blend_add;
uniform vec4 tint = vec4(1.0, 0.5, 0.1, 1.0);
uniform float p = 2.6;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	COLOR = vec4(tint.rgb * tint.a * pow(max(1.0 - d, 0.0), p), 1.0);
}
