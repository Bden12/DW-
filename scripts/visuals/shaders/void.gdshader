shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The opening of a dungeon door (DungeonDoor): a swirling void that tunnels back into the
// rock. Mist streaks spiral slowly inward toward a black centre, motes drift down the tunnel,
// and the edges glow faintly where the void meets the stone frame. The colour is the door's
// own (aether blue into a dungeon, warm daylight on the way out).
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec4 glow_color : source_color = vec4(0.4, 0.72, 1.0, 1.0);
uniform vec4 depth_color : source_color = vec4(0.01, 0.012, 0.03, 1.0);
// Width / height of the opening, so the tunnel stays round.
uniform float aspect = 0.82;
uniform float intensity = 1.0;
// 0: a rectangle. Above 0: a pointed arch springing at this fraction of the height, its
// half-width one minus t^1.6 of the full width above that (the gate kit's ogive; the rest is cut away).
uniform float arch_spring = 0.0;

void fragment() {
	float t = TIME;
	float ax = abs(UV.x - 0.5) * 2.0;
	float yy = 1.0 - UV.y;
	float arch_w = 1.0;
	if (arch_spring > 0.0 && yy > arch_spring) {
		arch_w = 1.0 - pow(min((yy - arch_spring) / (1.0 - arch_spring), 1.0), 1.6);
		if (ax > arch_w) {
			discard;
		}
	}
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	float r = max(length(p), 0.001);
	float a = atan(p.y, p.x) / TAU + 0.5;   // 0..1 round the centre
	// Tunnel depth: far away near the centre, rushing inward over time.
	float depth = 0.22 / r - t * 0.32;
	float swirl = fract(a + t * 0.035 + depth * 0.11);
	float ang = swirl * TAU;
	// Mist: fbm sampled on a circle (no seam) and along the tunnel.
	vec2 q = vec2(cos(ang), sin(ang)) * 1.7 + vec2(depth * 1.3, depth * 0.4);
	float mist = fbm(q * 1.6 + vec2(0.0, t * 0.05));
	float streaks = pow(smoothstep(0.35, 0.95, mist), 2.2);
	// Black at the heart, mist toward the rim.
	float heart = smoothstep(0.05, 0.48, r);
	// Motes: sparse sparks on the tunnel grid, falling inward.
	vec2 g = vec2(swirl * 14.0, depth * 3.0);
	vec2 cell = floor(g);
	if (cell.x >= 14.0) { cell.x -= 14.0; }
	float h = hash12(cell + vec2(7.0, 3.0));
	vec2 f = fract(g) - 0.5;
	float mote = step(0.9, h) * smoothstep(0.22, 0.0, length(f)) * heart;
	// Edge glow where the void meets the frame.
	vec2 e = min(UV, 1.0 - UV);
	float edge = min((arch_w - ax) * 0.5 * aspect, arch_spring > 0.0 ? UV.y : e.y);
	float rim = 1.0 - smoothstep(0.0, 0.1, edge);
	float pulse = 0.85 + 0.15 * sin(t * 1.4);
	float light = (streaks * 0.6 * heart + mote * 1.4 + rim * 0.35) * pulse * intensity;
	vec3 col = mix(depth_color.rgb, glow_color.rgb * 0.08, heart * 0.5);
	ALBEDO = col + glow_color.rgb * light;
}
