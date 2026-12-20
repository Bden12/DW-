shader_type spatial;
// People (step 301, tools/blender/people_kit.py): the whole look is baked per vertex, so every person
// shares this one material. COLOR.rgb = sRGB colour with its painted shading, COLOR.a = glow,
// UV = (roughness, metallic).

uniform float glow_energy = 1.7;
uniform float rim_amount = 0.22;

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 lin = mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
	ALBEDO = lin;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	RIM = rim_amount * (1.0 - UV.y);
	RIM_TINT = 0.6;
	EMISSION = lin * COLOR.a * glow_energy * (1.0 + 0.18 * sin(TIME * 2.1));
}
