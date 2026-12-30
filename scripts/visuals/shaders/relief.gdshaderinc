// Step 628 (PLAN-environments EN1): surface relief for outdoor ground and rock, the way the painted enemies get theirs
// (ModelLibrary.rough_skin): small seamless noise tiles the game makes for itself, no texture files.
// `relief_rect` (x, z, width, depth) is where it shows, fading over 5 m outside; a zero rect (the default) draws the old look.
uniform vec4 relief_rect = vec4(0.0);
uniform sampler2D blade_bump : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blade_tone : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_bump : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_tone : filter_linear_mipmap_anisotropic, repeat_enable;

float relief_at(vec2 p) {
	if (relief_rect.z <= 0.0) {
		return 0.0;
	}
	vec2 far = max(relief_rect.xy - p, p - relief_rect.xy - relief_rect.zw);
	return 1.0 - smoothstep(0.0, 5.0, length(max(far, vec2(0.0))));
}

// Short grass: streaks lying two ways, so no one direction shows. xy: slope, z: tone (about 0..1).
vec3 grass_relief(vec2 p, float lay) {
	vec2 a = vec2(p.x * 0.95 + p.y * 0.3, p.y * 0.95 - p.x * 0.3) * vec2(1.05, 0.36);
	vec2 b = vec2(p.x * 0.6 - p.y * 0.8, p.y * 0.6 + p.x * 0.8) * vec2(0.95, 0.33) + 0.37;
	vec3 n = mix(texture(blade_bump, a).xyz, texture(blade_bump, b).xyz, lay) * 2.0 - 1.0;
	return vec3(n.xy, mix(texture(blade_tone, a).r, texture(blade_tone, b).r, lay));
}

// Trodden earth, sand and rock grain. xy: slope, z: tone.
vec3 grit_relief(vec2 p, float tiles) {
	return vec3(texture(grit_bump, p * tiles).xy * 2.0 - 1.0, texture(grit_tone, p * tiles * 0.43 + 0.2).r);
}
