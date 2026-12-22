class_name ZenithLance
extends BossMove
## The Zenith Sovereign's Zenith Lance (step 334, R4-22; its own move): a pillar of light lands on where you stand after
## Tuning.ZS_LANCE_TELL, and two more follow, each warned ZS_LANCE_STEP s ahead on where you will be (your run carried
## ZS_LANCE_LEAD s on): it forces movement, and standing still is the one wrong answer. Each pillar hurts once per player.
## No opening: only a borrowed move opens the core.

const COL := Color(1.0, 0.92, 0.6)

var pillars: Array = []   # [{at: Vector3, start: float (s into the strike), fired: bool}]
var live := -1
var _live_until := 0.0


func _init() -> void:
	id = "zenith_lance"
	element = Enums.Element.NEUTRAL
	tell_time = Tuning.ZS_LANCE_TELL
	active_time = Tuning.ZS_LANCE_STRIKE + 2.0 * Tuning.ZS_LANCE_STEP
	blow = Tuning.ZS_LANCE_BLOW


func _aim() -> void:
	pillars = [{"at": _spot(0.0), "start": 0.0, "fired": false}]
	live = -1
	_live_until = 0.0


func _spot(lead: float) -> Vector3:
	var at: Vector3 = host.move_origin()
	if is_instance_valid(target):
		at = target.global_position
		var v = target.get("velocity")
		if lead > 0.0 and v is Vector3:
			at += Vector3(v.x, 0.0, v.z) * lead
	return host.move_clamp(Vector3(at.x, 0.0, at.z))


func _draw_tell() -> void:
	_warn(pillars[0]["at"], tell_time + Tuning.ZS_LANCE_STRIKE)


func _warn(at: Vector3, seconds: float) -> void:
	if _in_tree():
		_decal(AttackTelegraph.circle(host.move_parent(), at, Tuning.ZS_LANCE_RADIUS, seconds, COL.lerp(Color(1, 0.3, 0.2), 0.6)))


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("moon_chime", host.move_origin() + Vector3(0, 3, 0), 0.0, 1.5)


func _tick_active(_k: float) -> void:
	for i in pillars.size():
		var p: Dictionary = pillars[i]
		if p["fired"] or _t < float(p["start"]) / speed:
			continue
		p["fired"] = true
		live = i
		_live_until = _t + Tuning.ZS_LANCE_STRIKE / speed
		_hit.clear()   # one hit per pillar, not one per move
		_fire(p["at"])
		if pillars.size() < 3:
			var from_a := float(p["start"]) + Tuning.ZS_LANCE_STEP
			var nxt := {"at": _spot(Tuning.ZS_LANCE_LEAD), "start": from_a, "fired": false}
			pillars.append(nxt)
			_warn(nxt["at"], Tuning.ZS_LANCE_STEP / speed)


func _fire(at: Vector3) -> void:
	if not _in_tree():
		return
	Sfx.play("shock_zap", at, 4.0, 0.7)
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = Tuning.ZS_LANCE_RADIUS * 0.7
	c.bottom_radius = Tuning.ZS_LANCE_RADIUS
	c.height = 16.0
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(COL, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = COL
	mat.emission_energy_multiplier = 3.0
	m.material_override = mat
	host.move_parent().add_child(m)
	m.global_position = Vector3(at.x, 8.0, at.z)
	var tw := m.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, Tuning.ZS_LANCE_STRIKE / speed)
	tw.tween_callback(m.queue_free)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE or live < 0 or _t > _live_until:
		return false
	var at: Vector3 = pillars[live]["at"]
	return Vector2(point.x - at.x, point.z - at.z).length() <= Tuning.ZS_LANCE_RADIUS + margin
