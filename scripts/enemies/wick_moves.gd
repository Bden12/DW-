class_name WickMoves
extends RefCounted
## The Wickgulper's two moves of its own (step 474, GDD 20), on the boss move kit (BossMove). Its snap and its false lamps are PatternMoves.


## A red lane from it to a light, and it runs it with its mouth open: never to you, but to the light nearest you (a glowseed you threw before
## any). If the light is still there it goes down, and sticks: the long opening. If not (it burned out as it came), it only shakes its head.
class Gulp extends LaneRush:
	var lair: GulperLair
	var meal := {}
	var fed := false

	func _init(p_lair: GulperLair, p_meal: Dictionary) -> void:
		super("gulp", Enums.Element.DARK)
		lair = p_lair
		meal = p_meal
		legs = 1
		first_tell = Tuning.WG_GULP_TELL
		run_speed = Tuning.WG_SPEED
		width = Tuning.WG_WIDTH
		blow = Tuning.WG_BLOWS.gulp
		sound = "wick_crawl"

	func _aim_leg() -> void:
		from = _flat(host.move_origin())
		_at = from
		var d: Vector3 = meal.at - from
		if d.length() > 0.5:
			dir = d.normalized()
		to = _flat(host.move_clamp(from + dir * maxf(d.length() - Tuning.WG_MOUTH, 0.5)))
		leg_started.emit(leg, dir)

	## The lane is drawn as far as its mouth will reach.
	func _draw_tell() -> void:
		if _in_tree():
			_decal(AttackTelegraph.line(host.move_parent(), from, dir, from.distance_to(to) + Tuning.WG_MOUTH + 0.5, width, tell_time))

	func _tell_sound() -> void:
		if _in_tree():
			Sfx.play("wick_inhale", from + Vector3(0, 1.0, 0), 2.0)

	func _end_active() -> void:
		fed = lair.eat(meal)
		if fed:
			host.swallowed(meal)
		super()

	func hits(point: Vector3, margin: float = 0.0) -> bool:
		if beat != Beat.ACTIVE or not running:
			return false
		var back := minf(from.distance_to(_at), 3.0)
		return AttackTelegraph.point_in_line(point, _at - dir * back, dir, back + Tuning.WG_MOUTH, width, margin)

	func _proposed_opening() -> float:
		if not fed:
			return Tuning.WG_SHAKE
		return Tuning.WG_CHOKE + (Tuning.WG_SEED_MORE if meal.cap < 0 else 0.0)


## A red lane through you to the wall. If the last one caught nobody, its jaws hang in the rock.
class Lunge extends LaneRush:
	func _init(p_legs: int) -> void:
		super("lunge", Enums.Element.DARK)
		legs = p_legs
		first_tell = Tuning.WG_LUNGE_TELL
		next_tell = Tuning.WG_LUNGE_NEXT
		run_speed = Tuning.WG_SPEED
		width = Tuning.WG_WIDTH
		blow = Tuning.WG_BLOWS.lunge
		sound = "wick_crawl"

	func _proposed_opening() -> float:
		return Tuning.WG_SHAKE if hit_any else Tuning.WG_STUCK
