shader_type spatial;
// The Crucible's dead lift shaft (step 546): a flat plane that looks down into a deep square shaft (interior mapping: the view ray
// is followed to the wall or the floor below), so the pit reads as a drop and not as a blue floor. The plane must not be turned.
render_mode unshaded, cull_back, shadows_disabled;

uniform vec2 half_size = vec2(12.5);
uniform float depth = 16.0;
uniform vec3 steel : source_color = vec3(0.13, 0.17, 0.18);
uniform vec3 glow : source_color = vec3(0.35, 0.75, 1.0);

varying vec3 at_world;
varying vec3 at_local;

void vertex() {
	at_local = VERTEX;
	at_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float v, float period, float width) {
	float d = abs(fract(v / period + 0.5) - 0.5) * period;
	float soft = fwidth(v) + 0.001;
	return 1.0 - smoothstep(width, width + soft, d);
}

void fragment() {
	vec3 ray = normalize(at_world - CAMERA_POSITION_WORLD);
	ray.x = abs(ray.x) < 0.0001 ? 0.0001 : ray.x;
	ray.z = abs(ray.z) < 0.0001 ? 0.0001 : ray.z;
	float to_x = (sign(ray.x) * half_size.x - at_local.x) / ray.x;
	float to_z = (sign(ray.z) * half_size.y - at_local.z) / ray.z;
	float to_floor = depth / max(-ray.y, 0.001);
	float reach = min(min(to_x, to_z), to_floor);
	vec3 hit = vec3(at_local.x, 0.0, at_local.z) + ray * reach;
	vec3 col;
	if (to_floor <= min(to_x, to_z)) {
		// the bottom: dark, with the dead car's square and a low aether glow round it
		float edge = max(abs(hit.x), abs(hit.z));
		col = steel * 0.12 + glow * (0.10 * smoothstep(9.0, 2.0, edge) + 0.28 * (1.0 - smoothstep(0.08, 0.3, abs(edge - 3.2))));
	} else {
		float along = to_x < to_z ? hit.z : hit.x;
		float down = -hit.y;
		float side = to_x < to_z ? 0.75 : 1.0;
		col = steel * side * (0.85 + 0.15 * sin(floor(along / 2.5) * 2.7 + floor(down / 2.0) * 1.9));
		col *= 1.0 - 0.55 * line(along, 2.5, 0.06);          // panel seams
		col = mix(col, steel * 1.7, line(down, 4.0, 0.16));    // the guide ribs
		col += glow * 0.35 * line(along - 1.25, 12.5, 0.07);   // conduits still live
		col *= exp(-down * 0.14);
		col += glow * 0.02 * smoothstep(0.0, depth, down);
	}
	ALBEDO = col;
}
