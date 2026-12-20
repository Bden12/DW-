class_name Glare
extends BossMove
## The Solarch's own Glare (step 329, R4-16): the court heats. A red wash over the court and a blue rect on each live pillar's
## shade for Tuning.RK_GLARE_TELL, then everyone in the court outside every shade rect is burnt once. Not borrowed by the
## Sovereign (it needs the sanctum's shade); `shades` is set before `start`, and `court` is the disc's middle and radius.

var shades: Array = []   # Array[Rect2], world (x, z)
var court := Vector3.ZERO
var court_radius := 20.0
var dmg_scale := 1.0


func _init() -> void:
	id = "glare"
	element = Enums.Element.FIRE
	tell_time = Tuning.RK_GLARE_TELL
	active_time = 0.4
	blow = Tuning.RK_GLARE_BLOW


func _draw_tell() -> void:
	if not _in_tree():
		return
	_decal(AttackTelegraph.circle(host.move_parent(), court, court_radius, tell_time))
	for r in shades:
		var rect: Rect2 = r
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = rect.size
		mi.mesh = pm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.55, 1.0, 0.45)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.move_parent().add_child(mi)
		mi.global_position = Vector3(rect.get_center().x, 0.08, rect.get_center().y)
		_decal(mi)


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("glare_hum", court, 2.0, 0.7)


func _contact() -> void:
	if _in_tree():
		Sfx.play("glare_burn", court, 3.0, 0.7)


func _blow_mult() -> float:
	return blow * dmg_scale


## In the court, in no shade.
func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE:
		return false
	if not AttackTelegraph.point_in_circle(point, court, court_radius):
		return false
	for r in shades:
		if (r as Rect2).grow(-margin).has_point(Vector2(point.x, point.z)):
			return false
	return true
