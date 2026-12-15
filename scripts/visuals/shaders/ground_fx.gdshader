shader_type spatial;
// Everything drawn flat on the ground for gameplay (GDD 14 "How hazards look and sound"):
// attack telegraphs, enemy fields, hazard rings and wet stains. One shader so they all match.
// The shape is worked out from the mesh's local XZ (so a plane, or a disc lifted onto uneven
// ground, both work): 0 circle (radius = size.x), 1 rectangle (half extents = size), 2 line
// (starts at the origin, runs along -Z for size.y, half width size.x), 3 wedge (radius size.x,
// half angle = angle).
// Modes: 0 FILL: a fill grows from the centre (a line: from its start) to the rim with a bright
// leading edge; the hit lands when it touches (enemy attacks). 1 CLOSING: a ring closes from the
// rim to the centre (hazard warnings). 2 CRAWL: a steady rim with slow crawling dashes over a
// drifting fill (enemy fields, live clouds). 3 STAIN: a soft dark edge-blurred patch, no rim.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int shape = 0;
uniform int mode = 0;
uniform vec2 size = vec2(2.0, 2.0);
uniform float angle = 0.785;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rim_color : source_color = vec4(1.0, 0.08, 0.05, 1.0);
uniform vec4 fill_color : source_color = vec4(1.0, 0.08, 0.05, 0.3);
uniform float rim_width = 0.12;
uniform float fade = 1.0;
uniform float noise_amount = 0.0;
uniform float noise_scale = 1.2;
uniform float speed = 1.0;
// Telegraph layers (AttackTelegraph): -1 draws everything; 0 only the fill (the copy that writes
// depth, so overlapping fills show once at one fill's strength); 1 only the bright front and the
// rim (above the fills, so every telegraph keeps its own outline). `flash` brightens the rim in
// the last moments before the hit lands.
uniform int layer = -1;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// 1 when a Colorblind mode is on: diagonal stripes through the fill, a shape cue beside the colour.
uniform float stripes : hint_range(0.0, 1.0) = 0.0;

varying vec2 local_xz;

float stripe_gain(vec2 p) {
	return mix(1.0, 0.45 + 0.75 * step(0.5, fract((p.x + p.y) * 1.3)), stripes);
}

void vertex() {
	local_xz = VERTEX.xz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// edge: distance in metres inside the edge (< 0 outside). along: 0 at the centre or start, 1 at
// the rim or the far end. arc: a coordinate along the rim, in metres, for dashes.
void shape_of(vec2 p, out float edge, out float along, out float arc) {
	if (shape == 1) {
		vec2 d = size - abs(p);
		edge = min(d.x, d.y);
		along = max(abs(p.x) / size.x, abs(p.y) / size.y);
		arc = (abs(p.x) / size.x > abs(p.y) / size.y) ? p.y : p.x;
	} else if (shape == 2) {
		float z = -p.y;
		edge = min(size.x - abs(p.x), min(z, size.y - z));
		along = z / size.y;
		arc = z;
	} else {
		float r = length(p);
		edge = size.x - r;
		along = r / size.x;
		float a = atan(p.x, -p.y);
		arc = a * size.x;
		if (shape == 3) {
			edge = min(edge, (angle - abs(a)) * max(r, 0.3));
		}
	}
}

void fragment() {
	float edge, along, arc;
	shape_of(local_xz, edge, along, arc);
	float aa = fwidth(edge) + 0.01;
	float inside = smoothstep(-aa, aa, edge);
	float rim = inside * (1.0 - smoothstep(rim_width - aa, rim_width + aa, edge));
	vec4 c = vec4(0.0);
	float n = noise_amount > 0.0 ? vnoise(local_xz * noise_scale + vec2(TIME * 0.15 * speed, TIME * 0.1 * speed)) : 0.5;

	if (mode == 0) {
		// Faint base, a fill up to `progress`, a bright band at its front, a held rim.
		float filled = 1.0 - smoothstep(progress - 0.01, progress + 0.01, along);
		float front = filled * smoothstep(progress - 0.06, progress, along);
		float pulse = flash * (0.65 + 0.35 * sin(TIME * 38.0));
		float rim_w = rim_width * (1.0 + 0.7 * flash);
		float rim2 = inside * (1.0 - smoothstep(rim_w - aa, rim_w + aa, edge));
		vec4 rc = vec4(mix(rim_color.rgb, vec3(1.0, 0.92, 0.8), pulse * 0.75), rim_color.a);
		if (layer != 1) {
			float sg = stripe_gain(local_xz);
			c = vec4(fill_color.rgb, fill_color.a * 0.45 * sg) * inside;
			c = mix(c, vec4(fill_color.rgb, fill_color.a * 1.6 * sg), filled * inside);
		}
		if (layer != 0) {
			c = mix(c, vec4(rim_color.rgb * 1.15, 0.85), front * inside);
			c = mix(c, rc, rim2);
		}
		if (layer >= 0 && c.a < 0.02) {
			discard;
		}
	} else if (mode == 1) {
		// A held rim at the reach, a ring closing inward, ticks on the rim.
		float r = 1.0 - progress;
		float band = rim_width / max(size.x, 0.1);
		float ring = inside * (1.0 - smoothstep(0.0, band, abs(along - r)));
		float ticks = step(0.5, fract(arc / 0.6)) * rim;
		c = vec4(fill_color.rgb, fill_color.a * smoothstep(r, 1.0, along) * stripe_gain(local_xz)) * inside;
		c = mix(c, vec4(rim_color.rgb, rim_color.a), max(ring, rim * (0.55 + 0.45 * ticks)));
	} else if (mode == 2) {
		float dash = 0.6 + 0.4 * step(0.5, fract((arc - TIME * 0.4 * speed) / 0.8));
		float f = fill_color.a * mix(1.0, 0.55 + 0.9 * n, clamp(noise_amount, 0.0, 1.0));
		c = vec4(fill_color.rgb * (0.85 + 0.3 * n), f) * inside;
		c = mix(c, vec4(rim_color.rgb, rim_color.a * dash), rim);
	} else {
		float soft = smoothstep(0.0, max(rim_width, 0.05), edge + (n - 0.5) * noise_amount);
		c = vec4(fill_color.rgb, fill_color.a * soft);
	}
	ALBEDO = c.rgb;
	ALPHA = clamp(c.a * fade, 0.0, 1.0);
}
