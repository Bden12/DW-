class_name CrownPull
extends BossMove
## The Zenith Sovereign's Crown Pull (step 334, R4-22; its own move): after Tuning.ZS_PULL_TELL (a red circle round it for the
## crown's sweep, a white ring for the floor) the whole floor turns a quarter over ZS_PULL_TIME s, carrying every player round
## it (`move_shove`, so the host's arena edge still stops it) and the lingering hazards with it (the host's `floor_turn`). The
## crown's circle hurts once. The rings turn with the floor, so the next borrowed move is not the one you were reading.

const COL := Color(0.92, 0.95, 1.0)

var centre := Vector3.ZERO
var turned := 0.0
var _dt := 0.0
var _prev_k := 0.0


func _init() -> void:
	id = "crown_pull"
	element = Enums.Element.NEUTRAL
	tell_time = Tuning.ZS_PULL_TELL
	active_time = Tuning.ZS_PULL_TIME
	blow = Tuning.ZS_PULL_BLOW


func _aim() -> void:
	centre = Vector3(host.move_origin().x, 0.0, host.move_origin().z)
	turned = 0.0
	_prev_k = 0.0


func _draw_tell() -> void:
	if _in_tree():
		_decal(AttackTelegraph.circle(host.move_parent(), centre, Tuning.ZS_PULL_RADIUS, tell_time + _active_len()))
		_decal(AttackTelegraph.circle(host.move_parent(), centre, Tuning.ZS_PULL_RADIUS * 0.6, tell_time + _active_len(), COL))


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("moon_chime", centre + Vector3(0, 3, 0), 0.0, 0.5)


func _contact() -> void:
	if _in_tree():
		Sfx.play("slab_crack", centre, 3.0, 0.5)


func tick(delta: float) -> void:
	_dt = delta
	super.tick(delta)


func _tick_active(k: float) -> void:
	var dk := k - _prev_k
	_prev_k = k
	if dk <= 0.0 or _dt <= 0.0:
		return
	var d := dk * (PI * 0.5)
	turned += d
	var omega := d / _dt
	for p in host.move_players():
		var rel: Vector3 = p.global_position - centre
		rel.y = 0.0
		if rel.length() < Tuning.ZS_PULL_RADIUS * 0.6:
			continue   # the crown's own ground holds still
		var tangent := Vector3(-rel.z, 0.0, rel.x) / maxf(rel.length(), 0.1)
		host.move_shove(p, tangent * omega * rel.length())
	if host.has_method("floor_turn"):
		host.call("floor_turn", d)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	return beat == Beat.ACTIVE and Vector2(point.x - centre.x, point.z - centre.z).length() <= Tuning.ZS_PULL_RADIUS + margin
