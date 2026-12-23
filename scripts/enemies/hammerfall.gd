class_name Hammerfall
extends BossMove
## A hammer that follows you (step 438, PLAN-knellborn row K3): `blows` strikes one after another, each marked where you are as its warning begins. The
## boss glides in under its own tail so that the head comes down on the mark, and each blow runs a short low ring out over the floor (feet over
## Tuning.RK_TIDE_HEIGHT are clear): step off the mark, then jump. The last one sticks: the opening. `on_blow(i, at)` is called as each lands.

const LIVE := 0.12
const SETTLE := 0.25          # s the head lies before the next mark is drawn
const CHASE := 9.0            # m it glides at most between two blows

var blows := 3
var first_tell := 1.15
var gap := Tuning.KB_HAMMER_GAP
var reach := Tuning.KB_HAMMER_REACH
var radius := Tuning.KB_HAMMER_RADIUS
var stuck := Tuning.KB_ROLL_STUCK
var on_blow := Callable()

var landed := 0
var mark := Vector3.ZERO      # where the head comes down
var gliding := false
var _stand := Vector3.ZERO
var _from := Vector3.ZERO
var _since := INF             # s since the last blow
var _marked := false


func _init(p_blows: int, p_element: Enums.Element = Enums.Element.THUNDER) -> void:
	id = "hammerfall"
	element = p_element
	blows = p_blows
	moves_body = true
	blow = Tuning.KB_HAMMER_BLOW


func _aim() -> void:
	tell_time = first_tell
	active_time = INF        # its blows end it, not a clock
	landed = 0
	_since = INF
	_aim_blow()


## The next mark: the target, or as near to it as one glide gets the hammer.
func _aim_blow() -> void:
	_from = _flat(host.move_origin())
	var at := _flat(target.global_position) if is_instance_valid(target) else _from + Vector3.FORWARD * reach
	var off := at - _from
	if off.length() > CHASE + reach:
		at = _from + off.normalized() * (CHASE + reach)
	mark = at
	_stand = stand_for(at, _from)
	gliding = true
	_marked = true


## Where it stands to hit `at`: `reach` from it, on its own side of it, or the nearest way round that keeps it inside the walls.
func stand_for(at: Vector3, me: Vector3) -> Vector3:
	var back := me - at
	back = back.normalized() if back.length() > 0.1 else Vector3.BACK
	var best := at + back * reach
	var best_off := INF
	for k in [0, 1, -1, 2, -2, 3, -3, 4]:
		var p := at + back.rotated(Vector3.UP, k * PI * 0.25) * reach
		var off := _flat(host.move_clamp(p)).distance_to(p)
		if off < best_off - 0.01:
			best_off = off
			best = p
	return _flat(host.move_clamp(best))


func _draw_tell() -> void:
	if _in_tree():
		_decal(AttackTelegraph.circle(host.move_parent(), mark, radius, first_tell if landed == 0 else gap - SETTLE))


func _tell_sound() -> void:
	if _in_tree():
		Sfx.play("whoosh_heavy", _flat(host.move_origin()) + Vector3(0, 3.0, 0), -2.0, 0.6)


func tick(delta: float) -> void:
	if beat == Beat.TELL:
		_t += delta
		_glide(_t / tell_time)
		if _t >= tell_time - 0.0001:
			beat = Beat.ACTIVE
			_land()
		return
	if beat != Beat.ACTIVE:
		super.tick(delta)
		return
	_since += delta
	if _since <= LIVE:
		_hit_pass()
	if landed >= blows:
		if _since > LIVE:
			_end_active()
		return
	if not _marked and _since >= SETTLE:
		_aim_blow()
		_draw_tell()
		_tell_sound()
		_beat("tell", gap - SETTLE)
	elif _marked:
		_glide((_since - SETTLE) / (gap - SETTLE))
		if _since >= gap - 0.0001:
			_land()


func _glide(k: float) -> void:
	host.move_set_pos(_from.lerp(_stand, smoothstep(0.0, 0.85, k)))


func _land() -> void:
	landed += 1
	_since = 0.0
	_marked = false
	gliding = false
	_hit = {}
	host.move_set_pos(_stand)
	_free_decals()
	_beat("strike", SETTLE + 0.1)
	if on_blow.is_valid():
		on_blow.call(landed - 1, mark)
	_hit_pass()


## Only the instant before a blow can't be broken off.
func committed() -> bool:
	return beat == Beat.ACTIVE and (_since < LIVE or _since > gap - 0.2)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	return beat == Beat.ACTIVE and _since <= LIVE and point.y < 3.0 and AttackTelegraph.point_in_circle(point, mark, radius, margin)


func _proposed_opening() -> float:
	return stuck


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)
