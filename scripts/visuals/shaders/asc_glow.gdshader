shader_type canvas_item;
render_mode blend_add;
// The light a lit link throws on what is behind it.
#include "asc_noise.gdshaderinc"
#include "asc_link.gdshaderinc"
uniform vec3 tint : source_color = vec3(1.0, 0.3, 0.05);
uniform float gain = 0.5;
void fragment() {
	float v = abs(UV.y - 0.5) * 2.0;
	COLOR = vec4(tint * pow(max(1.0 - v, 0.0), 2.4) * gain * (1.0 + surge) * lit_at(UV.x) * smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x), 1.0);
}
