class_name SunfallPounce
extends BossMove
## The Solarch's Sunfall Pounce (step 329, R4-16), built on the kit so the Zenith Sovereign can borrow it: a red circle on
## where you stand for Tuning.RK_POUNCE_TELL (never shortened), then it leaps (a per-tick lerp with an arc, never a teleport:
## `move_set_pos` gets the height too) and the landing hurts the circle once. A MoltenRing stays for RK_POUNCE_RING_LIFE s.
## No opening of its own: the boss's pace decides what follows. Fire, and Fire when borrowed.

const ARC_HEIGHT := 4.0

var from := Vector3.ZERO
var to := Vector3.ZERO
var landed := false
var ring: MoltenRing


func _init() -> void:
	id = "sunfall_pounce"
	element = Enums.Element.FIRE
	moves_body = true
	tell_time = Tuning.RK_POUNCE_TELL
	active_time = Tuning.RK_POUNCE_LEAP
	blow = Tuning.RK_POUNCE_BLOW


func _aim() -> void:
	landed = false
	from = Vector3(host.move_origin().x, 0.0, host.move_origin().z)
	var at := target.global_position if is_instance_valid(target) else from + Vector3.FORWARD * 6.0
	to = host.move_clamp(Vector3(at.x, 0.0, at.z))


func _draw_tell() -> void:
	if _in_tree():
		_decal(AttackTelegraph.circle(host.move_parent(), to, Tuning.RK_POUNCE_RADIUS, tell_time + _active_len()))


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("lion_roar", from, 1.0, 0.7)


func _contact() -> void:
	if _in_tree():
		Sfx.play("lion_pounce", from, 3.0, 0.7)
		WaveRing.pulse(host.move_parent(), from, 0.5, 3.0, 0.35, Color(0.95, 0.8, 0.55), 0.3)


func _tick_active(k: float) -> void:
	var g := from.lerp(to, k)
	g.y = sin(k * PI) * ARC_HEIGHT
	host.move_set_pos(g)
	if k >= 1.0 and not landed:
		landed = true
		if _in_tree():
			Sfx.play("slab_crack", to, 4.0, 0.7)
			WaveRing.pulse(host.move_parent(), to, 1.0, Tuning.RK_POUNCE_RADIUS * 1.5, 0.45, Color(1.0, 0.65, 0.3), 0.7)
			(host.move_parent() as Node).get_tree().call_group("camera_rig", "add_trauma", 0.35)
			for i in 4:
				ImpactFx.burst(host.move_parent(), to + Vector3(0, 0.3, 0), Vector3(sin(i * 1.57), 0.7, cos(i * 1.57)), Color(1.0, 0.7, 0.35), 7)
			_leave_ring()


func _leave_ring() -> void:
	ring = MoltenRing.new()
	ring.deal = func(p, share: float): host.move_deal(p, share, element, false)
	host.move_parent().add_child(ring)
	ring.global_position = to
	host.move_add_piece(ring)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	return landed and AttackTelegraph.point_in_circle(point, to, Tuning.RK_POUNCE_RADIUS, margin)
