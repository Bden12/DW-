class_name Nameplate
extends RefCounted
## The thin bar under an enemy's name (GDD 16, playtest H1). One MeshInstance3D per plate drawn by
## one shared shader (always on top, billboard, per-instance fill), so a pack costs one small quad
## each and nothing is redrawn except when HP changes. Reusable for allies / the player (H2):
## `build(parent, tint)` then `set_fill(bar, hp / max_hp, ward / max_hp)`.

const SHOW_RANGE := 12.0     # m: plates show inside this
const LINGER := 4.0          # s after the last hit / damage before the plate fades out
const SIZE := Vector2(1.2, 0.15)
const MIN_SCALE := 0.8       # distance scale limits: far plates grow a little, never huge
const MAX_SCALE := 1.9
const REF_DIST := 12.0

const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, blend_mix;
instance uniform float fill = 1.0;
instance uniform float ward = 0.0;
instance uniform float alpha = 1.0;
instance uniform vec4 tint : source_color = vec4(0.9, 0.12, 0.1, 1.0);
void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s.x, INV_VIEW_MATRIX[1] * s.y, INV_VIEW_MATRIX[2] * s.z, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 uv = UV;
	float edge = 0.045;
	bool border = uv.x < edge * 0.5 || uv.x > 1.0 - edge * 0.5 || uv.y < edge * 2.4 || uv.y > 1.0 - edge * 2.4;
	vec3 col = vec3(0.03, 0.04, 0.06);
	float a = 0.92;
	if (!border) {
		col = vec3(0.12, 0.08, 0.09);
		float x = (uv.x - edge * 0.5) / (1.0 - edge);
		if (x < fill) {
			col = tint.rgb;
		}
		// Quarter ticks, so the amount reads without colour.
		if (abs(fract(x * 4.0) - 0.0) < 0.012 || abs(fract(x * 4.0) - 1.0) < 0.012) {
			if (x > 0.02 && x < 0.98) { col = col * 0.45; }
		}
		// The barrier: a pale cyan strip along the top edge.
		if (uv.y < 0.42 && x < ward) {
			col = vec3(0.72, 0.95, 1.0);
		}
	}
	ALBEDO = col;
	ALPHA = a * alpha;
}
"""

static var _mat: ShaderMaterial


static func material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SHADER_CODE
		_mat = ShaderMaterial.new()
		_mat.shader = sh
		_mat.render_priority = 5
	return _mat


## Adds the bar to `parent` (centred on its origin) and returns it.
static func build(parent: Node3D, tint: Color = Color(0, 0, 0, 0)) -> MeshInstance3D:
	if tint.a == 0.0:
		tint = SignalPalette.get_color("plate")   # enemy bars are the danger colour
	var q := QuadMesh.new()
	q.size = SIZE
	var mi := MeshInstance3D.new()
	mi.name = "PlateBar"
	mi.mesh = q
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("tint", tint)
	parent.add_child(mi)
	return mi


static func set_fill(bar: MeshInstance3D, ratio: float, ward_ratio: float = 0.0) -> void:
	bar.set_instance_shader_parameter("fill", clampf(ratio, 0.0, 1.0))
	bar.set_instance_shader_parameter("ward", clampf(ward_ratio, 0.0, 1.0))


static func set_alpha(bar: MeshInstance3D, a: float) -> void:
	bar.set_instance_shader_parameter("alpha", a)


## The fill the bar currently shows (for tests and tools).
static func fill_of(bar: MeshInstance3D) -> float:
	return float(bar.get_instance_shader_parameter("fill"))


## Does the plate show? Recently hurt, or close enough to matter.
static func wanted(since_hurt: float, dist: float) -> bool:
	return since_hurt <= LINGER or dist <= SHOW_RANGE


## Scale for a plate `dist` from the camera: roughly constant on screen, within limits.
static func scale_for(dist: float) -> float:
	return clampf(dist / REF_DIST, MIN_SCALE, MAX_SCALE)
