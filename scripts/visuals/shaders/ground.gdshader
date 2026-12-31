shader_type spatial;
// Outdoor ground (field areas), world space: patchy meadow grass with dry patches and bare earth,
// a worn dirt track and sandy banks by the water. Where the track and sand go comes from
// `field_mask` (R: track, G: near water, B: the water, where the ground is cut away), painted by
// FieldArea at 1 px per metre over `mask_rect` (x, z, width, depth), so the track and shores curve
// smoothly instead of following the 5 m grid; noise breaks up their edges. Low contrast, so red and blue telegraphs read on top
// (docs/art 6). Cloud shade drifts over it.
#include "res://scripts/visuals/shaders/common.gdshaderinc"
#include "res://scripts/visuals/shaders/relief.gdshaderinc"

uniform vec3 grass_color : source_color = vec3(0.3, 0.43, 0.2);
uniform vec3 dry_color : source_color = vec3(0.5, 0.5, 0.28);
uniform vec3 earth_color : source_color = vec3(0.42, 0.35, 0.25);
uniform vec3 sand_color : source_color = vec3(0.6, 0.55, 0.42);
uniform sampler2D field_mask : filter_linear, repeat_disable;
uniform vec4 mask_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float use_mask = 1.0;
uniform float path_amount : hint_range(0.0, 1.0) = 0.0;
// Step 180, swamps (Gloamfen): 0 draws exactly the old ground. 1: the shore is black wet mud, glossy
// at the water; puddles stand in hollows of the meadow and in the track's ruts; the peat shows more.
uniform float wet : hint_range(0.0, 1.0) = 0.0;
// The small stones on bare earth (0: none, the crater of Firstlight Dell).
const vec3 rgb_stone_dark = vec3(0.17, 0.15, 0.13);
const vec3 rgb_stone_light = vec3(0.42, 0.39, 0.34);
// Step 640: how bright the relief's stones are (a dark fen's are dark).
uniform float stone_tone = 1.0;
// Step 656, the Skyreach: 1 lays the relief's track as fitted flagstones with gold dust in some joints, not trodden earth.
uniform float flags : hint_range(0.0, 1.0) = 0.0;
const vec3 gold_dust = vec3(0.62, 0.42, 0.14);
uniform float pebbles : hint_range(0.0, 1.0) = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float big = fbm(p * 0.09);
	float mid = fbm(p * 0.45 + 4.0);
	float fine = vnoise(p * 6.0);
	vec3 grass = mix(grass_color, dry_color, smoothstep(0.45, 0.8, big) * 0.6);
	// Lush patches (lighter, bluer-green) and thinner worn ones, so the meadow isn't one green.
	float lush = smoothstep(0.5, 0.75, fbm(p * 0.17 + 21.0));
	grass = mix(grass, grass_color * vec3(0.86, 1.1, 0.92) * 1.06, lush * 0.55);
	float clover = smoothstep(0.62, 0.7, fbm(p * 1.3 + 31.0)) * (1.0 - lush);
	grass = mix(grass, grass_color * vec3(1.05, 1.08, 0.78), clover * 0.35);
	grass *= 0.86 + 0.24 * mid + 0.08 * fine;
	// Fine mottling: short streaks along one way, like blades laid by the wind.
	grass *= 0.95 + 0.1 * vnoise(p * vec2(5.0, 11.0) + 3.0);
	float bare = smoothstep(0.7, 0.82, fbm(p * 0.3 + 11.0));
	if (flags > 0.0) {     // star-dust lies in drifts with a grainy edge, not in soft blobs
		bare = smoothstep(0.73, 0.79, fbm(p * 0.3 + 11.0) + (fine - 0.5) * 0.1 + (mid - 0.5) * 0.16);
	}
	vec3 c = mix(grass, earth_color * (0.88 + 0.2 * mid), bare * 0.6);
	vec2 warp = vec2(fbm(p * 0.35), fbm(p * 0.35 + 7.0)) - 0.5;
	vec2 muv = (p + warp * 1.6 - mask_rect.xy) / mask_rect.zw;
	vec4 m = use_mask > 0.5 ? texture(field_mask, muv) : vec4(path_amount, 0.0, 0.0, 0.0);
	// Open water (B): cut the ground away so the water below shows, along a wavy shore.
	if (m.b + (fbm(p * 0.5 + 3.0) - 0.5) * 0.25 > 0.5) {
		discard;
	}
	// Sand along the water.
	float sand = smoothstep(0.35, 0.6, m.g + (fbm(p * 0.7) - 0.5) * 0.35);
	vec3 sand_c = sand_color * (0.88 + 0.22 * mid) * (0.95 + 0.08 * fine);
	// Wet sand darkens toward the water, with faint ripples along the shore.
	sand_c *= 1.0 - smoothstep(0.55, 0.95, m.g) * 0.14;
	sand_c *= 0.97 + 0.05 * sin((m.g + fbm(p * 0.8) * 0.3) * 38.0);
	c = mix(c, sand_c, sand);
	// The track: earth with faint ruts, edges broken up by grass.
	vec3 dirt = earth_color * (0.86 + 0.26 * mid) * (0.94 + 0.1 * fine);
	float rk = relief_at(p);   // step 628: 0 draws exactly the old ground
	dirt *= 1.0 - smoothstep(0.45, 0.52, vnoise(p * vec2(1.4, 0.3))) * 0.08 * (1.0 - rk);
	float track = smoothstep(0.42, 0.62, m.r + (fbm(p * 0.9 + 2.0) - 0.5) * 0.3);
	// Worn edge: a darker, trampled lip and bits of grass crowding in along the track's sides.
	float lip = smoothstep(0.3, 0.45, m.r) * (1.0 - smoothstep(0.5, 0.7, m.r));
	c = mix(c, c * vec3(0.88, 0.86, 0.8), lip * 0.5);
	c = mix(c, dirt, track);
	// Cracked, drier dirt in the centre of the track, mud-dark patches where it's wet.
	c *= 1.0 - smoothstep(0.55, 0.8, fbm(p * 0.7 + 41.0)) * track * 0.1;
	// A few small stones on the track and the sand.
	vec2 g = floor(p * 2.2);
	float peb = step(0.975, hash12(g)) * smoothstep(0.3, 0.18, length(fract(p * 2.2) - 0.5)) * max(track, sand * 0.6) * pebbles * (1.0 - rk);
	c = mix(c, vec3(0.5, 0.48, 0.45) * (0.8 + 0.3 * hash12(g + 1.0)), peb * 0.7);
	float rough = 0.95;
	float still = 0.0;     // standing water: flat and glossy, whatever the ground round it is like
	if (wet > 0.0) {
		// Mud along the water: darker and glossier the nearer it gets.
		float near = smoothstep(0.25, 0.85, m.g + (fbm(p * 0.6 + 17.0) - 0.5) * 0.3);
		vec3 mud = earth_color * vec3(0.5, 0.48, 0.42) * (0.85 + 0.3 * mid);
		c = mix(c, mud, near * wet);
		rough = mix(rough, 0.3, near * near * wet);
		// Peat breaks through the grass in more places.
		float peat = smoothstep(0.6, 0.72, fbm(p * 0.21 + 63.0)) * (1.0 - track);
		c = mix(c, earth_color * vec3(0.72, 0.68, 0.6) * (0.85 + 0.3 * fine), peat * 0.55 * wet);
		// Standing water: puddles in the meadow's hollows, each
		// in a ring of dark mud; the water itself is near black so the sky's light makes it shine.
		float hollow = fbm(p * 0.19 + 51.0) + (vnoise(p * 1.7) - 0.5) * 0.02;
		float pool = smoothstep(0.735, 0.745, hollow);
		float ring = smoothstep(0.7, 0.735, hollow) * (1.0 - pool);
		// The track is trodden mud: darker and a little glossy, more so in its low spots.
		float tread = track * smoothstep(0.45, 0.7, fbm(p * 0.5 + 23.0));
		c = mix(c, c * 0.72, tread * wet);
		rough = mix(rough, 0.55, tread * wet);
		float lip = max(smoothstep(0.735, 0.745, hollow) * (1.0 - smoothstep(0.745, 0.76, hollow)), 0.0);
		c = mix(c, mud * 0.8, ring * wet);
		c = mix(c, vec3(0.04, 0.045, 0.03) + lip * 0.03, pool * wet);   // murky, like the fen's shallows; a faint meniscus
		rough = mix(rough, 0.45, ring * wet);
		rough = mix(rough, 0.2, pool * wet);
		still = pool * wet;
	}
	rk *= 1.0 - still;
	if (rk > 0.0) {
		vec3 gr = grass_relief(p, smoothstep(0.42, 0.58, vnoise(p * 0.8 + 5.0)));
		vec3 gt = grit_relief(p, 0.45);
		float soil = max(max(track, sand), bare * 0.6);
		// Two wheel ruts follow the track itself: the mask's alpha is the distance from its middle (4 m = 1).
		float mid_d = m.a * 4.0;
		vec2 fp = p + (vec2(vnoise(p * 1.1), vnoise(p * 1.1 + 31.0)) - 0.5) * 0.3;
		float frow = floor(fp.y / 0.85);
		vec2 fq = vec2(fp.x / 1.25 + hash12(vec2(frow, 7.0)), fp.y / 0.85);
		vec2 fcell = floor(fq);
		vec2 fd = (fract(fq) - 0.5) * vec2(1.25, 0.85);
		vec2 fe = vec2(0.625, 0.425) - abs(fd);      // metres to the flagstone's sides
		float flag = flags * track;
		float joint = (1.0 - smoothstep(0.025, 0.07, min(fe.x, fe.y))) * flag;
		float rut = (1.0 - flags) * (1.0 - smoothstep(0.12, 0.36, abs(mid_d - 0.8 - (mid - 0.5) * 0.3))) * track * smoothstep(0.25, 0.55, big + 0.1);
		// Stones of many sizes and tones, half sunk: one to a cell at most, thinner in the wheel ruts.
		vec2 sg = floor(p * 1.7);
		float pick = hash12(sg + 40.0);
		vec2 so = (vec2(hash12(sg + 3.0), hash12(sg + 9.0)) - 0.5) * 0.5;
		vec2 sd = (fract(p * 1.7) - 0.5 - so) * vec2(1.0, 0.75 + 0.5 * pick);
		float sr = mix(0.05, 0.19, pow(hash12(sg + 17.0), 2.5)) * (0.85 + 0.3 * gt.z);
		float stone = step(0.74, pick) * smoothstep(sr, sr * 0.7, length(sd)) * max(track * (1.0 - flags), sand * 0.5) * (1.0 - rut);
		vec3 lit = c * mix(0.66 + 0.66 * gr.z, 0.8 + 0.38 * gt.z, soil);
		lit *= 1.0 - rut * 0.16;
		lit *= mix(1.0, 0.8 + 0.3 * hash12(fcell + 3.0), flag);
		lit = mix(lit, mix(lit * 0.42, gold_dust, step(0.7, hash12(floor(p * 0.55) + 11.0)) * 0.8), joint);
		lit = mix(lit, mix(rgb_stone_dark, rgb_stone_light, hash12(sg + 1.0)) * stone_tone * (0.8 + 0.4 * gt.z), stone * 0.85);
		// The water's edge: sand darkens and shines as it gets wet, to near the water's own tone at the cut, with a broken
		// line of foam that breathes slowly a little way up the sand.
		float shore = m.b + (fbm(p * 0.5 + 3.0) - 0.5) * 0.25;      // the water starts at 0.5
		float wetness = smoothstep(0.2, 0.46, shore) * (1.0 - wet);      // a swamp's own mud and gloss are already there
		lit = mix(lit, lit * vec3(0.5, 0.56, 0.56), wetness * 0.85);
		float swash = 0.33 + 0.035 * sin(TIME * 0.7 + p.x * 0.35 + p.y * 0.2);
		float foam = smoothstep(0.045, 0.0, abs(shore - swash)) * smoothstep(0.42, 0.62, gt.z + 0.12 * vnoise(p * 3.0));
		lit = mix(lit, vec3(0.62, 0.66, 0.62), foam * 0.55 * (1.0 - wet));
		c = mix(c, lit, rk);
		vec2 slope = mix(gr.xy * 0.6, gt.xy * 0.42, soil);
		slope += normalize(sd + 0.0001) * stone * smoothstep(0.3, 1.0, length(sd) / sr) * 0.6;
		slope += sign(fd) * smoothstep(0.13, 0.03, vec2(fe.x, fe.y)) * 0.55 * flag * (1.0 - joint);
		slope += (vec2(hash12(fcell + 5.0), hash12(fcell + 9.0)) - 0.5) * 0.16 * flag;
		vec3 up = normalize(vec3(slope.x * rk, 1.0, slope.y * rk));
		NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
		rough = mix(rough, mix(0.82 + 0.15 * gt.z, 0.4, wetness), rk * smoothstep(0.5, 0.95, rough));
		rough = clamp(rough + (gt.z - 0.5) * 0.25 * wet * rk, 0.05, 1.0);
	}
	ALBEDO = c * cloud_shade(p, TIME);
	ROUGHNESS = rough;
}
