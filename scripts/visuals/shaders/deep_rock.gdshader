shader_type spatial;
// The Lantern Deep's rock (step 402, GDD 20): one skin of wet, banded stone over the whole mine (DeepRock's mesh)
// and the loose rock of the kit. World space, so every piece lines up. Built to be lit by one moving lamp: broad
// matte planes, bright wet streaks and damp ledges that catch it, salt grains that glint as it passes.
#include "res://scripts/visuals/shaders/common.gdshaderinc"
#include "res://scripts/visuals/shaders/deep_marks.gdshaderinc"

uniform vec3 rock_color : source_color = vec3(0.225, 0.25, 0.305);
uniform vec3 band_color : source_color = vec3(0.31, 0.225, 0.175);    // rust-brown ore beds
uniform vec3 pale_color : source_color = vec3(0.42, 0.42, 0.40);    // salt crust on ledges
uniform vec3 seam_color : source_color = vec3(0.16, 0.78, 0.6);     // deepglass threads
uniform float wetness : hint_range(0.0, 1.0) = 0.6;
uniform float seam_share : hint_range(0.0, 1.0) = 0.25;
uniform float bump = 1.0;
// The biomes (step 422, DeepBiome); at 0 the stone is the Flooded Workings' own.
uniform float quartz : hint_range(0.0, 1.0) = 0.0;     // milky veins and glinting grains
uniform float strata : hint_range(0.0, 1.0) = 0.0;     // heavy, even beds
uniform float fossils : hint_range(0.0, 1.0) = 0.0;    // coiled shells bedded in the faces
uniform vec3 quartz_color : source_color = vec3(0.72, 0.70, 0.68);
uniform float basalt : hint_range(0.0, 1.0) = 0.0;     // cooled in columns: smooth faces cut across by joints, ash on every top (step 446)
uniform vec3 ash_color : source_color = vec3(0.47, 0.455, 0.43);
uniform vec3 sulphur_color : source_color = vec3(0.40, 0.365, 0.205);
uniform vec3 fossil_color : source_color = vec3(0.70, 0.62, 0.48);

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// The relief a plane shows: chiselled facets, fractures and grain. Height in metres, roughly.
float relief(vec2 p) {
	float a = 1.0 - abs(2.0 * vnoise(p * 0.9) - 1.0);
	float b = 1.0 - abs(2.0 * vnoise(p * 2.3 + 7.0) - 1.0);
	return a * 0.11 + b * 0.05 + vnoise(p * 7.0) * 0.018 + vnoise(p * 17.0) * 0.006;
}

vec2 slope(vec2 p) {
	const float e = 0.04;
	float h = relief(p);
	return vec2(relief(p + vec2(e, 0.0)) - h, relief(p + vec2(0.0, e)) - h) / e;
}

void fragment() {
	vec3 n = normalize(wnorm);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	// Bend the normal by the relief of each plane it faces.
	vec2 sx = slope(wpos.zy);
	vec2 sy = slope(wpos.xz);
	vec2 sz = slope(wpos.xy);
	vec3 g = vec3(0.0, sx.y, sx.x) * w.x + vec3(sy.x, 0.0, sy.y) * w.y + vec3(sz.x, sz.y, 0.0) * w.z;
	vec3 nn = normalize(n - g * bump);
	float up = clamp(nn.y, 0.0, 1.0);
	float side = 1.0 - smoothstep(0.35, 0.75, n.y);

	vec2 fuv = abs(n.x) > abs(n.z) ? wpos.zy : wpos.xy;
	float big = fbm(wpos.xz * 0.16 + wpos.y * 0.2);
	float grain = fbm(mix(wpos.xz, fuv, side) * 3.1);
	// Beds: tilted, uneven layers of darker and rustier stone.
	float bed = wpos.y * 1.5 + (wpos.x * 0.10 + wpos.z * 0.06) + 1.3 * fbm(wpos.xz * 0.22);
	float layer = hash12(vec2(floor(bed), 3.0));
	float edge = smoothstep(0.0, 0.10 + 0.25 * grain, fract(bed)) * smoothstep(1.0, 0.80, fract(bed));
	vec3 c = rock_color * (0.62 + 0.5 * layer) * (0.72 + 0.55 * grain);
	c = mix(c, band_color * (0.7 + 0.6 * grain), smoothstep(0.66, 0.8, layer) * 0.75 * smoothstep(0.25, 0.6, big + 0.15));
	c *= mix(1.0, 0.55 + 0.45 * edge, side);
	// Dust and salt settle on what faces up.
	float crust = smoothstep(0.72, 0.95, up) * smoothstep(0.45, 0.7, fbm(wpos.xz * 0.9 + 21.0));
	c = mix(c, pale_color * (0.7 + 0.5 * grain), crust * 0.42);
	// Water: runs down the faces in ribbons and pools dark at the foot.
	float run = side * smoothstep(0.52, 0.74, vnoise(vec2((fuv.x + 0.25 * vnoise(fuv * 0.8)) * 1.7, fuv.y * 0.22 + 5.0)));
	float foot = 1.0 - smoothstep(0.05, 0.75 + 0.4 * grain, wpos.y);
	float wet = clamp(max(run, foot * 0.8) * wetness * 1.4 + (1.0 - big) * 0.15, 0.0, 1.0);
	c *= mix(1.0, 0.5, wet);
	// Deepglass ore: flecks strewn through one bed here and there, thickest along its middle.
	vec2 oc = floor(fuv * 5.5);
	float oh = hash12(oc + 3.0);
	vec2 od = fract(fuv * 5.5) - 0.3 - 0.4 * vec2(hash12(oc + 11.0), hash12(oc + 29.0));
	float bedmid = 1.0 - smoothstep(0.15, 0.5, abs(fract(bed) - 0.5));
	float vein = smoothstep(0.60, 0.72, fbm(wpos.xz * 0.13 + 60.0)) * step(0.55, layer) * bedmid * side;
	float thread = step(1.0 - 0.45 * vein, oh) * smoothstep(0.10 + 0.16 * hash12(oc + 5.0), 0.05, abs(od.x) * 1.4 + abs(od.y));
	float gloss = 0.0;
	if (strata > 0.0) {      // slabs of old sea floor, each a shade off the last, dark in the partings
		float sb = wpos.y * 2.7 + 0.5 * vnoise(wpos.xz * 0.35) + wpos.x * 0.05;
		float tone = hash12(vec2(floor(sb), 11.0));
		float part = smoothstep(0.0, 0.14, fract(sb)) * smoothstep(1.0, 0.93, fract(sb));
		c *= mix(1.0, (0.74 + 0.5 * tone) * mix(0.42, 1.0, part), side * strata);
	}
	if (fossils > 0.0) {
		vec2 s = shell(mix(wpos.xz, fuv, step(0.5, side)), 0.42);
		c = mix(c, fossil_color * (0.25 + 0.62 * s.y) * (0.7 + 0.45 * grain), s.x * 0.8 * fossils);
	}
	if (quartz > 0.0) {      // veins that branch across the beds, and grains that catch the lamp as it goes by
		vec2 q = mix(wpos.xz, fuv, step(0.5, side));
		float line = max(veins(q, 0.5, 2.1, 0.085), veins(q, -0.95, 1.5, 0.04) * 0.8) * quartz;
		vec2 gc = floor(q * 9.0);
		float glint = step(0.988, hash12(gc + 77.0)) * smoothstep(0.42, 0.2, length(fract(q * 9.0) - 0.5)) * quartz;
		c = mix(c, quartz_color * (0.7 + 0.45 * grain), max(line, glint * 0.8));
		gloss = max(line * 0.8, glint);
		nn = normalize(nn + (vec3(hash12(gc + 1.0), hash12(gc + 2.0), hash12(gc + 3.0)) - 0.5) * 1.1 * glint);
	}
	if (basalt > 0.0) {      // COLOR.r: the column's own number, on the cave's skin; loose pieces have the one shade
		float tone = COLOR.r;
		float top = smoothstep(0.80, 0.97, n.y);
		vec3 stone = rock_color * (0.62 + 0.62 * fract(tone * 7.31)) * (0.74 + 0.5 * grain);
		stone = mix(stone, band_color * (0.7 + 0.5 * grain), step(0.80, fract(tone * 13.7)) * 0.55);
		float jy = wpos.y * (0.95 + 0.5 * fract(tone * 3.7)) + tone * 9.0 + 0.05 * vnoise(fuv * 2.0);
		float joint = smoothstep(0.0, 0.05, abs(fract(jy) - 0.5) * 0.9);
		stone *= mix(1.0, mix(0.35, 1.0, joint), side);
		stone *= 0.86 + 0.22 * smoothstep(0.3, 0.7, vnoise(vec2(fuv.x * 9.0, fuv.y * 0.6 + tone * 30.0)));      // drawn out as it cooled
		vec3 ash = ash_color * (0.60 + 0.34 * fract(tone * 5.3)) * (0.66 + 0.55 * grain);
		stone = mix(stone, ash, top * smoothstep(0.10, 0.42, grain + 0.35 * big));
		float crust_s = smoothstep(0.54, 0.70, fbm(wpos.xz * 0.21 + 9.0)) * smoothstep(0.42, 0.66, vnoise(mix(wpos.xz, fuv, side) * 4.0) + 0.25 * (1.0 - joint) * side);
		stone = mix(stone, sulphur_color * (0.55 + 0.6 * grain), crust_s * 0.36);
		c = mix(c, stone, basalt);
		wet *= 1.0 - basalt;
		thread *= 1.0 - 0.85 * basalt;
		nn = normalize(mix(nn, normalize(n + (nn - n) * 0.28), basalt));
		gloss = max(gloss, side * 0.34 * (1.0 - crust_s) * basalt);
	}
	ALBEDO = mix(c, seam_color * 0.35, thread);
	ROUGHNESS = mix(mix(0.92 - 0.12 * grain, 0.24, wet), 0.14, gloss);
	SPECULAR = mix(mix(0.3, 0.6, wet), 0.8, gloss);
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(nn, normalize(mix(n, nn, 0.6)), wet), 0.0)).xyz);
	EMISSION = seam_color * thread * seam_share * 1.6;
	AO = 0.45 + 0.55 * smoothstep(0.0, 0.9, wpos.y + up * 0.4);
	AO_LIGHT_AFFECT = 0.2;
}
