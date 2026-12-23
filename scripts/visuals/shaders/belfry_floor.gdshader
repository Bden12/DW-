shader_type spatial;
// The Sunken Belfry's floor (step 427): narrow drowned slate laid herringbone, each 5 m bay framed by a riveted strip of green bronze,
// and in the rooms (style 1) a bell mouth inlaid in every fourth bay. Water lies in the low spots. Low contrast, so red and blue read on top.
#include "res://scripts/visuals/shaders/common.gdshaderinc"

uniform vec3 slate_color : source_color = vec3(0.2, 0.25, 0.29);
uniform vec3 bronze_color : source_color = vec3(0.3, 0.33, 0.25);
uniform vec3 weed_color : source_color = vec3(0.12, 0.24, 0.2);
uniform int style = 0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Herringbone of 0.5 x 1.5 m slates: returns (edge distance in m, a number of its own for the slate).
vec2 slates(vec2 p) {
	p /= 0.5;
	vec2 i = floor(p);
	vec2 f = p - i;
	float k = mod(i.x - i.y, 6.0);
	vec2 o;
	vec2 sz;
	if (k < 3.0) {
		o = vec2(k + f.x, f.y);
		sz = vec2(3.0, 1.0);
		i.x -= k;
	} else {
		float j = 5.0 - k;
		o = vec2(f.x, j + f.y);
		sz = vec2(1.0, 3.0);
		i.y -= j;
	}
	float e = min(min(o.x, sz.x - o.x), min(o.y, sz.y - o.y)) * 0.5;
	return vec2(e, hash12(i + sz * 7.0));
}

void fragment() {
	vec2 s = slates(wpos.xz * mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)));
	float grain = fbm(wpos.xz * 2.3);
	float joint = smoothstep(0.008, 0.03, s.x);
	vec3 c = slate_color * (0.86 + 0.24 * s.y) * (0.84 + 0.32 * grain);
	c = mix(c * 0.6, c, joint);
	// The bays: cells are 5 m, centred on multiples of 5.
	vec2 bay = fract(wpos.xz / 5.0 + 0.5) * 5.0;
	float edge = min(min(bay.x, 5.0 - bay.x), min(bay.y, 5.0 - bay.y));
	float strip = 1.0 - smoothstep(0.09, 0.115, edge);
	vec2 id = floor(wpos.xz / 5.0 + 0.5);
	float r = length(bay - 2.5);
	if (style == 1 && mod(id.x + id.y * 2.0, 4.0) < 0.5) {
		strip = max(strip, 1.0 - smoothstep(0.05, 0.075, abs(r - 1.55)));
		strip = max(strip, 1.0 - smoothstep(0.02, 0.04, abs(r - 1.3)));
	}
	float along = bay.x < bay.y ? (bay.x < 5.0 - bay.y ? bay.y : bay.x) : (bay.x < 5.0 - bay.y ? bay.x : bay.y);
	float rivet = edge < 0.115 ? smoothstep(0.05, 0.03, length(vec2(fract(along * 2.0) * 0.5 - 0.25, edge - 0.03))) : 0.0;
	vec3 b = bronze_color * (0.75 + 0.5 * grain) * (1.0 + 0.5 * rivet);
	c = mix(c, b, strip * 0.8);
	float weed = smoothstep(0.6, 0.82, fbm(wpos.xz * 0.24 + 31.0));
	c = mix(c, weed_color * (0.7 + 0.5 * grain), weed * 0.5 * (1.0 - strip * 0.6));
	// Standing water: darker, glossy, with a slow ripple in its shine.
	float low = smoothstep(0.52, 0.66, fbm(wpos.xz * 0.2 + 4.0));
	c *= 1.0 - 0.25 * low;
	ALBEDO = c;
	float rip = vnoise(wpos.xz * 2.4 + vec2(TIME * 0.35, -TIME * 0.27));
	ROUGHNESS = mix(mix(0.6, 0.86, joint), 0.16 + 0.16 * rip, low);
	METALLIC = strip * 0.35;
	SPECULAR = 0.4;
}
