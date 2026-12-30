class_name OrreryShield
extends Node3D
## The Zenith Sovereign's last shield (step 342, plan row R4-23; GDD 18): a gold shell round its crown in phase 3. Blows only
## spark on it; it is a Sunlens target (SunLens.TARGETS) that counts only light which bounced off a mirror first
## (`needs_bounce`), so it opens with reflected sunlight: the Sun isle's mirror is there for it (OrreryCitadel.SUN_MIRROR).

const HEIGHT := 8.6   # round her crown at ZenithSovereign.MODEL_SCALE (step 638)
const SHELL := 2.4

var boss: ZenithSovereign
var sun_radius := SHELL
var needs_bounce := true
var _mat: StandardMaterial3D
var _lit := 0.0


func _ready() -> void:
	add_to_group(SunLens.TARGETS)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = SHELL
	sm.height = SHELL * 2.0
	mi.mesh = sm
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(1.0, 0.82, 0.4, 0.28)
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.75, 0.3)
	_mat.emission_energy_multiplier = 0.8
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, HEIGHT, 0) / maxf(get_parent().scale.x if get_parent() is Node3D else 1.0, 0.01)
	add_child(mi)


func sun_progress() -> float:
	return clampf(boss.shield_sun / Tuning.ZS_SHIELD_SUN, 0.0, 1.0) if is_instance_valid(boss) else -1.0


## Reflected sunlight rests on it (SunLens.apply).
func sun_hit(delta: float) -> void:
	_lit = 0.3
	if boss != null and is_instance_valid(boss):
		boss.shield_lit(delta)


func _process(delta: float) -> void:
	_lit = maxf(_lit - delta, 0.0)
	if _mat != null:
		_mat.emission_energy_multiplier = 0.8 + _lit * 10.0
