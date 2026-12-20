class_name CometCharge
extends BossMove
## The Astrarch's Comet Charge (PLAN-region4 "The Royals"), the kit's first move: a red lane for Tuning.RK_COMET_TELL,
## then a charge along it (a per-tick lerp, never a teleport) that hurts anyone in the lane it has run so far, once.
## A charge that hits nobody pins the antlers (Tuning.RK_COMET_PIN) as the opening; a hit leaves none. Thunder, and
## it stays Thunder when the Zenith Sovereign borrows it.

const LENGTH := 12.0
const MIN_LENGTH := 7.0
const WIDTH := 2.6

var from := Vector3.ZERO
var dir := Vector3.FORWARD
var to := Vector3.ZERO
var _pos := Vector3.ZERO


func _init() -> void:
	id = "comet_charge"
	element = Enums.Element.THUNDER
	moves_body = true
	tell_time = Tuning.RK_COMET_TELL
	active_time = Tuning.RK_COMET_DASH
	blow = Tuning.RK_COMET_BLOW


func _aim() -> void:
	from = _flat(host.move_origin())
	_pos = from
	var d := _flat(target.global_position) - from if is_instance_valid(target) else Vector3.FORWARD * LENGTH
	dir = d.normalized() if d.length() > 0.1 else Vector3.FORWARD
	to = host.move_clamp(from + dir * clampf(d.length(), MIN_LENGTH, LENGTH))


func _draw_tell() -> void:
	if not _in_tree():
		return
	_decal(AttackTelegraph.line(host.move_parent(), from, dir, from.distance_to(to), WIDTH, tell_time + _active_len()))


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("pipe_charge", from, 1.0, 0.6)


func _contact() -> void:
	if _in_tree():
		Sfx.play("pipe_charge", from, 2.0, 0.6)


func _tick_active(k: float) -> void:
	_pos = from.lerp(to, k)
	host.move_set_pos(_pos)


## The lane it has run so far: the charge hurts where it has been, up close that is you.
func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE:
		return false
	var len := from.distance_to(_pos)
	return AttackTelegraph.point_in_line(point, from, dir, len, WIDTH, margin) and len > 0.0


func _proposed_opening() -> float:
	return 0.0 if hit_any else Tuning.RK_COMET_PIN


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)
