class_name WagerThief
extends Enemy
## The Pickpocket's thief (GDD 23): it never strikes. It runs at you, grabs a share of the pot on a
## touch and flees along the rim, stopping for breath now and then, until its time is up. A sack of gold
## over its back tells it from the pack. Slows, roots and stuns work on it as on anyone.

signal grabbed
signal got_away

const TOUCH := 1.4
const SPRINT := 3.2        # it runs this long,
const BREATH := 0.8        # then stands this long
const TURN := 0.5          # seconds between choosing where to run

var arena: WagerArena
var fleeing := false
var clock := 0.0
var _dazed := 0.0
var _goal := Vector3.INF
var _retake := 0.0


## After setup: its own HP, no traits, the sack.
func dress() -> void:
	traits.clear()
	stats.hp *= Tuning.WAGER_THIEF_HP
	set_stats(stats)
	var sack := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.34
	s.height = 0.7
	sack.mesh = s
	sack.material_override = EnvMaterials.flat(WagerTable.COLOR, WagerTable.COLOR, 0.9)
	sack.position = Vector3(0, body_top + 0.2, 0.15)
	add_child(sack)
	var l := OmniLight3D.new()
	l.light_color = WagerTable.COLOR
	l.light_energy = 1.2
	l.omni_range = 4.0
	l.position = sack.position
	add_child(l)


func display_name() -> String:
	return "Pickpocket"


func time_left() -> float:
	return maxf((Tuning.WAGER_THIEF_TIME if fleeing else Tuning.WAGER_THIEF_HUNT) - clock, 0.0)


func is_stunned() -> bool:
	return _dazed > 0.0 and not is_dead()


func stun(seconds: float, say: String = "Stunned!") -> void:
	if is_dead() or _stun_guard > 0.0:
		return
	_stun_guard = seconds + Tuning.STUN_GUARD
	_dazed = seconds
	popup_text(say, Color(1.0, 0.9, 0.5))


func _physics_process(delta: float) -> void:
	if is_dead() or not is_instance_valid(arena) or arena.run.state != WagerRun.State.FIGHT:
		return
	_stun_guard = maxf(_stun_guard - delta, 0.0)
	_dazed = maxf(_dazed - delta, 0.0)
	_update_buff_look()
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	if _knock.length_squared() > 0.0001:
		var push := _knock * MoveFeel.smooth(Tuning.KNOCKBACK_RATE, delta)
		_knock -= push
		if move_and_collide(push) != null:
			_knock = Vector3.ZERO
	clock += delta
	if time_left() <= 0.0:
		_leave()
		return
	var p := arena.player
	var way := Vector3.ZERO
	if _dazed <= 0.0 and not statuses.rooted():
		way = _flee_way(p, delta) if fleeing else _flat(p.global_position - global_position)
	var pace := (Tuning.WAGER_THIEF_FLEE if fleeing else Tuning.WAGER_THIEF_RUN) * statuses.move_mult()
	velocity.x = way.x * pace
	velocity.z = way.z * pace
	if way != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), MoveFeel.smooth(12.0, delta))
	move_and_slide()
	if not fleeing and _dazed <= 0.0 and not p.is_dead() and _gap(p) <= TOUCH:
		fleeing = true
		clock = 0.0
		_goal = Vector3.INF
		Sfx.play("whoosh", global_position, 0.0, 1.3)
		grabbed.emit()


static func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.1 else Vector3.ZERO


func _gap(p: Node3D) -> float:
	var d := p.global_position - global_position
	return Vector2(d.x, d.z).length()


## Toward the rim spot that is far from you and doesn't lead past you.
func _flee_way(p: PlayerController, delta: float) -> Vector3:
	if fmod(clock, SPRINT + BREATH) > SPRINT:
		return Vector3.ZERO
	_retake -= delta
	if _retake <= 0.0 or _goal == Vector3.INF or global_position.distance_to(_goal) < 1.5:
		_retake = TURN
		var toward := _flat(p.global_position - global_position)
		var best := -INF
		for i in 12:
			var spot := arena.rim_spot(TAU * i / 12.0, 2.0)
			if spot.distance_to(global_position) < 2.5:
				continue
			var v := spot.distance_to(p.global_position) - 7.0 * maxf(_flat(spot - global_position).dot(toward), 0.0)
			if v > best:
				best = v
				_goal = spot
	return _flat(_goal - global_position)


## Its time is up: gone over the wall. It did not die, so it pays nothing.
func _leave() -> void:
	ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Vector3.UP, WagerTable.COLOR, 12)
	Sfx.play("whoosh_heavy", global_position, 0.0, 1.2)
	remove_from_group("enemies")
	remove_from_group(WagerArena.GROUP)
	got_away.emit()
	queue_free()
