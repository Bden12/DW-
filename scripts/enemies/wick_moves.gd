class_name WickMoves
extends RefCounted
## The Wickgulper's two moves of its own (step 477, GDD 20), on the boss move kit (BossMove): the Lunge that a burning glowseed turns aside, and
## the Gulp. Its belly flop is a plain PatternMove (Wickgulper). Whatever burns and meets its mouth goes down, and it chokes on it.


## A red lane from it: at the nearest burning glowseed, else at you. It runs only so far (`reach`); a seed in the lane ends it there.
class Lunge extends LaneRush:
	var reach := 14.0
	var swallowed := false

	func _init(p_legs: int, p_reach: float) -> void:
		super("lunge", Enums.Element.DARK)
		legs = p_legs
		reach = p_reach
		first_tell = Tuning.WG_LUNGE_TELL
		next_tell = Tuning.WG_LUNGE_NEXT_TELL
		run_speed = Tuning.WG_LUNGE_SPEED
		width = Tuning.WG_LUNGE_WIDTH
		stuck = Tuning.WG_SPRAWL
		blow = Tuning.WG_BLOWS.lunge
		sound = "wick_lunge"

	func _aim_leg() -> void:
		from = _flat(host.move_origin())
		_at = from
		var prey: Vector3 = host.prey()
		var far := reach
		var goal := dir
		if prey != Vector3.INF:
			goal = _flat(prey) - from
			far = clampf(goal.length() - Tuning.WG_MOUTH, 0.05, reach)
		elif is_instance_valid(target):
			goal = _flat(target.global_position) - from
		if goal.length() > 0.1:
			dir = goal.normalized()
		to = from + dir * maxf(_flat(host.move_clamp(from + dir * far) - from).dot(dir), 0.0)
		leg_started.emit(leg, dir)

	## Its mouth goes ahead of it, and so does what it hurts.
	func _draw_tell() -> void:
		if _in_tree():
			_decal(AttackTelegraph.line(host.move_parent(), from, dir, from.distance_to(to) + Tuning.WG_MOUTH, width, tell_time if leg == 0 else next_tell))

	func hits(point: Vector3, margin: float = 0.0) -> bool:
		if beat != Beat.ACTIVE or not running:
			return false
		var back := minf(from.distance_to(_at), 2.0)
		return AttackTelegraph.point_in_line(point, _at - dir * back, dir, back + Tuning.WG_MOUTH, width, margin)

	func tick(delta: float) -> void:
		if running and beat == Beat.ACTIVE and not swallowed and host.swallow_at(_at + dir * Tuning.WG_MOUTH, dir):
			caught_one()
		super(delta)

	## The lane ends where it stands.
	func caught_one() -> void:
		swallowed = true
		legs = leg + 1
		to = _at

	func _proposed_opening() -> float:
		return Tuning.WG_CHOKE if swallowed else Tuning.WG_SPRAWL


## A red cone before its open mouth, and a wind into it: whoever stands in the cone is drawn in, and any seed that burns there. Then it bites.
class Gulp extends PatternMove:
	var drawing := false

	## The shot asks `who`, never this move itself: a RefCounted holding its own lambdas would never be freed.
	func _init(who: Wickgulper) -> void:
		super("gulp", Enums.Element.DARK)
		opening = Tuning.WG_SHUT
		shot({"tell": Tuning.WG_GULP_TIME, "shape": "cone", "r": Tuning.WG_GULP_REACH, "ang": Tuning.WG_GULP_ANGLE, "blow": Tuning.WG_BLOWS.gulp,
			"aim": func(s: Dictionary) -> void:
				s.pos = who.move_origin() * Vector3(1, 0, 1)
				s.dir = who.to_target()})

	func tick(delta: float) -> void:
		var s := shots[0]
		var was: int = s.state
		drawing = beat == Beat.TELL and _clock >= Tuning.WG_GULP_FIRST
		if drawing:
			for p in host.move_players():
				if AttackTelegraph.point_in_cone(p.global_position, s.pos, s.dir, s.r, s.ang, p.telegraph_margin()):
					var to: Vector3 = s.pos - p.global_position
					to.y = 0.0
					if to.length() > Tuning.WG_GULP_NEAR:
						host.move_shove(p, to.normalized() * Tuning.WG_GULP_DRAG)
			host.draw_seeds(s, delta)
		super(delta)
		if was < 2 and s.state >= 2 and host.bite(s):
			opening = Tuning.WG_CHOKE
