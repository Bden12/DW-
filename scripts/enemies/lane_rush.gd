class_name LaneRush
extends BossMove
## A rush of several lanes, one after another (step 427, PLAN-knellborn): each lane is drawn in red from where the boss stands,
## through the target, to the arena wall; then the boss runs it. The next lane is aimed where you are when the last ends. The
## Bell Roll is this (three lanes, ends overturned), and the Drive will be. Each lane hurts a player once, clear or jump out of it
## sideways (it is too tall to jump over).
## `on_leg(i, from, to)` is called as a lane ends (a ring off the wall, water left behind).

signal leg_started(i: int, dir: Vector3)

var legs := Tuning.KB_ROLL_LANES
var first_tell := Tuning.KB_ROLL_TELL
var next_tell := Tuning.KB_ROLL_NEXT_TELL
var run_speed := Tuning.KB_ROLL_SPEED
var width := Tuning.KB_ROLL_WIDTH
var stuck := Tuning.KB_ROLL_STUCK
var on_leg := Callable()
var sound := "bell_roll"

var leg := 0
var from := Vector3.ZERO
var to := Vector3.ZERO
var dir := Vector3.FORWARD
var running := false      # false: the lane is being drawn
var ran := 0.0            # metres run in all lanes (the host turns the wheel by it)
var _leg_t := 0.0
var _at := Vector3.ZERO


func _init(p_id: String = "lane_rush", p_element: Enums.Element = Enums.Element.NEUTRAL) -> void:
	id = p_id
	element = p_element
	moves_body = true
	blow = Tuning.KB_ROLL_BLOW


func _aim() -> void:
	tell_time = first_tell
	leg = 0
	ran = 0.0
	running = false
	active_time = INF   # its lanes end it, not a clock
	_aim_leg()


func _aim_leg() -> void:
	from = _flat(host.move_origin())
	_at = from
	var d := _flat(target.global_position) - from if is_instance_valid(target) else dir
	if d.length() > 0.5:
		dir = d.normalized()
	to = host.move_clamp(from + dir * 80.0)
	# Against a wall already, aimed into it: go the other way rather than nowhere.
	if from.distance_to(to) < 4.0:
		dir = -dir
		to = host.move_clamp(from + dir * 80.0)
	to = from + dir * maxf(_flat(to - from).dot(dir), 0.5)
	to = _flat(host.move_clamp(to))
	leg_started.emit(leg, dir)


func _draw_tell() -> void:
	if _in_tree():
		_decal(AttackTelegraph.line(host.move_parent(), from, dir, from.distance_to(to) + 1.0, width, tell_time if leg == 0 else next_tell))


func _enter_active() -> void:
	running = true
	_leg_t = 0.0
	super._enter_active()


func _contact() -> void:
	if _in_tree():
		Sfx.play(sound, from + Vector3(0, 1.0, 0), 2.0)


func tick(delta: float) -> void:
	if beat != Beat.ACTIVE:
		super.tick(delta)
		return
	_leg_t += delta
	if not running:
		if _leg_t >= next_tell:
			running = true
			_leg_t = 0.0
			_beat("strike", _active_len())
			_contact()
		return
	var length := from.distance_to(to)   # may be next to nothing against a wall: then the lane ends at once (step 482: it never did)
	var before := _at
	_at = from.move_toward(to, run_speed * speed * _leg_t)
	ran += before.distance_to(_at)
	host.move_set_pos(_at)
	_hit_pass()
	if from.distance_to(_at) < length - 0.01:
		return
	if on_leg.is_valid():
		on_leg.call(leg, from, to)
	leg += 1
	if leg >= legs:
		_end_active()
		return
	_hit.clear()
	running = false
	_leg_t = 0.0
	_aim_leg()
	_draw_tell()
	_beat("tell", next_tell)


## Between lanes it can be stopped; while it runs it can't.
func committed() -> bool:
	return beat == Beat.ACTIVE and running


## It hurts where the body is and just behind it, never where it has yet to come.
func hits(point: Vector3, margin: float = 0.0) -> bool:
	if beat != Beat.ACTIVE or not running:
		return false
	var back := minf(from.distance_to(_at), 3.0)
	return AttackTelegraph.point_in_line(point, _at - dir * back, dir, back + width * 0.35, width, margin)


func _proposed_opening() -> float:
	return stuck


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)
