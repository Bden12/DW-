class_name GravityWell
extends BossMove
## The Lunarch's Gravity Well (R4-18, built on the kit so the Zenith Sovereign can borrow it): a violet ring on the floor
## under the target for Tuning.RK_WELL_TELL, then a pull toward its middle (slower than a run: you can out-walk it)
## and a push out that hurts in the red core only. The host's `move_shove` decides how far anyone is moved, so the
## well never throws a player off an isle. Water, and Water when borrowed.

const WELL_COL := Color(0.62, 0.4, 0.95)

var centre := Vector3.ZERO
var _pull_share := 0.8
var _rings: Array[WaveRing] = []   # step 386: three rings drawn in while it pulls, one thrown out as it bursts
var _burst := false


func _init() -> void:
	id = "gravity_well"
	element = Enums.Element.WATER
	tell_time = Tuning.RK_WELL_TELL
	active_time = Tuning.RK_WELL_PULL + Tuning.RK_WELL_PUSH
	blow = Tuning.RK_WELL_BLOW
	_pull_share = Tuning.RK_WELL_PULL / active_time


func _aim() -> void:
	var at: Vector3 = target.global_position if is_instance_valid(target) else host.move_origin()
	centre = host.move_clamp(Vector3(at.x, host.move_origin().y, at.z))


func _draw_tell() -> void:
	if _in_tree():
		_decal(AttackTelegraph.circle(host.move_parent(), centre, Tuning.RK_WELL_RADIUS, tell_time + _active_len(), WELL_COL))
		_decal(AttackTelegraph.circle(host.move_parent(), centre, Tuning.RK_WELL_CORE,
			tell_time + _active_len() * _pull_share))   # full the moment the push begins, which is when it hurts


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("moon_well", centre, 1.0, 0.7)


func _contact() -> void:
	if _in_tree():
		Sfx.play("moon_well", centre, 3.0, 1.0)
		for i in 3:
			var w := WaveRing.make(WELL_COL, WELL_COL, 0.3, 0.28)
			host.move_parent().add_child(w)
			w.global_position = Vector3(centre.x, 0.05, centre.z)
			_rings.append(w)
			_decal(w)


func _draw_pull(k: float) -> void:
	if _rings.is_empty():
		return
	for i in _rings.size():
		var u := fposmod(k / _pull_share * 2.5 + float(i) / _rings.size(), 1.0)
		if is_instance_valid(_rings[i]):
			_rings[i].pose(Tuning.RK_WELL_RADIUS * (1.0 - u * u), sin(u * PI) if k < _pull_share else 0.0)
	if k >= _pull_share and not _burst:
		_burst = true
		Sfx.play("geyser_burst", centre, 3.0, 0.7)
		WaveRing.pulse(host.move_parent(), centre, Tuning.RK_WELL_CORE * 0.4, Tuning.RK_WELL_RADIUS, 0.45, WELL_COL, 0.9)


## The pull while the first part of the attack runs, the push in the last.
func _tick_active(k: float) -> void:
	var pulling := k < _pull_share
	_draw_pull(k)
	for p in host.move_players():
		var rel: Vector3 = p.global_position - centre
		rel.y = 0.0
		var d := rel.length()
		if d > Tuning.RK_WELL_RADIUS:
			continue
		if pulling:
			var toward := -rel.normalized() if d > 0.05 else Vector3.ZERO
			host.move_shove(p, toward * minf(Tuning.RK_WELL_PULL_SPEED, d * 4.0))
		else:
			var out := rel.normalized() if d > 0.05 else Vector3.RIGHT
			host.move_shove(p, out * Tuning.RK_WELL_PUSH_SPEED * clampf(1.2 - d / Tuning.RK_WELL_RADIUS, 0.3, 1.0))


## The core, once the push begins (the drawn red ring is the shape that hurts).
func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE or _t / _active_len() < _pull_share:
		return false
	return AttackTelegraph.point_in_circle(point, centre, Tuning.RK_WELL_CORE, margin)


func _proposed_opening() -> float:
	return 0.0
