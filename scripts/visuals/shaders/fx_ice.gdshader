shader_type spatial;
// Step 565: see-through ice for Shatter: the block that locks round an enemy and the crystals at its foot.
// Clear where you look straight through it, bright at its edges and facets, so the enemy (and any red tell on
// the ground behind) still reads. Lit like the world; its own light stays under the glow threshold (glow is
// for aether only).
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.36, 0.64, 0.88, 1.0);
uniform vec4 rim_color : source_color = vec4(0.93, 0.98, 1.0, 1.0);
instance uniform float alpha = 0.3;

void fragment() {
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(deep_color.rgb, rim_color.rgb, edge);
	ROUGHNESS = 0.07;
	SPECULAR = 0.9;
	EMISSION = mix(deep_color.rgb, rim_color.rgb, edge) * (0.16 + 0.34 * edge);
	ALPHA = clamp(alpha + edge * 0.55, 0.0, 0.92) * step(0.01, alpha);
}
