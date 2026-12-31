class_name LodeMoves
extends RefCounted
## The Lode Warden's three moves of its own (step 435, GDD 20), on the boss move kit (BossMove): the Rush its magnet spoils, the
## Pull, and the Burrow; and the Snuff (step 667). Its rake, slam and throw are plain PatternMoves (LodeWarden).


## A red lane from it, through you, to the wall; it runs it. An iron post in the lane stops it dead: `post`, and the long
## opening. With none it runs on to the wall and skids. `legs` rushes in a row; catching a post ends them.
class Rush extends LaneRush:
	var hall: LodeHall
	var post := -1             # the post it runs onto (-1: none in the lane)
	var caught := false
	var lure := {}            # a dropped light it has not been at yet (LodeHall.drops): the first lane goes there, not to you

	func _init(p_hall: LodeHall, p_legs: int) -> void:
		super("rush", Enums.Element.GROUND)
		hall = p_hall
		legs = p_legs
		first_tell = Tuning.LW_RUSH_TELL
		next_tell = Tuning.LW_RUSH_NEXT_TELL
		run_speed = Tuning.LW_RUSH_SPEED
		width = Tuning.LW_RUSH_WIDTH
		stuck = Tuning.LW_SKID
		blow = Tuning.LW_BLOWS.rush
		sound = "lode_run"

	func _aim_leg() -> void:
		var you := target
		if leg == 0 and not lure.is_empty() and is_instance_valid(lure.node):
			lure.seen = true
			target = lure.node
		super()
		target = you
		post = hall.post_in_lane(from, dir, from.distance_to(to), width) if hall != null else -1
		if post >= 0:
			to = from + dir * maxf(_flat(hall.post_at(post) - from).dot(dir) - Tuning.LW_POST_STAND, 0.5)

	func _proposed_opening() -> float:
		return Tuning.LW_STUCK if caught else Tuning.LW_SKID


## It goes for a lamp that burns (step 667): a red lane to the post, up to it and no further. It eats the light, and never fells the post.
class Snuff extends LaneRush:
	var hall: LodeHall
	var post := 0

	func _init(p_hall: LodeHall, p_post: int) -> void:
		super("snuff", Enums.Element.GROUND)
		hall = p_hall
		post = p_post
		legs = 1
		first_tell = Tuning.LW_SNUFF_TELL
		run_speed = Tuning.LW_RUSH_SPEED
		width = Tuning.LW_RUSH_WIDTH
		stuck = Tuning.LW_SNUFF_OPEN
		blow = Tuning.LW_BLOWS.rush
		sound = "lode_run"

	func _aim_leg() -> void:
		from = _flat(host.move_origin())
		_at = from
		var way := _flat(hall.post_at(post)) - from
		dir = way.normalized()
		to = from + dir * maxf(way.length() - Tuning.LW_POST_STAND, 0.5)
		leg_started.emit(leg, dir)


## The iron comes off the walls to it, each piece down a red lane of its own, and it drags you in all the while. A red ring round
## it fills as it pulls, then its hands come together: walk against it and be out of the ring by then.
class Pull extends PatternMove:
	var drag := 3.0            # metres a second towards it
	var pulling := false

	## The shots ask `who` and `p_hall`, never this move itself: a RefCounted holding its own lambdas would never be freed.
	func _init(who: LodeWarden, p_hall: LodeHall, p_drag: float) -> void:
		super("pull", Enums.Element.GROUND)
		drag = p_drag
		if p_hall != null and p_hall.iron_home:
			for i in p_hall.irons.size():
				shot({"at": Tuning.LW_PULL_FIRST + Tuning.LW_PULL_STEP * i, "tell": Tuning.LW_IRON_TELL, "live": 0.2, "shape": "line",
					"w": Tuning.LW_IRON_WIDTH, "blow": Tuning.LW_BLOWS.iron,
					"aim": func(s: Dictionary) -> void:
						s.pos = p_hall.iron_at(i)
						var d: Vector3 = who.move_origin() - s.pos
						d.y = 0.0
						s.len = maxf(d.length(), 1.0)
						s.dir = d.normalized(),
					"fx": func(s: Dictionary) -> void: p_hall.fly_iron(i, s.pos + s.dir * s.len, 0.2)})
		shot({"at": Tuning.LW_PULL_FIRST, "tell": Tuning.LW_PULL_TIME, "r": Tuning.LW_PULL_RING, "blow": Tuning.LW_BLOWS.clap,
			"aim": func(s: Dictionary) -> void: s.pos = LaneRush._flat(who.move_origin())})

	func tick(delta: float) -> void:
		var was := pulling
		super(delta)
		pulling = is_running() and _clock >= Tuning.LW_PULL_FIRST and _clock < Tuning.LW_PULL_FIRST + Tuning.LW_PULL_TIME
		if was and not pulling:
			host.clap()
		if not pulling:
			return
		for p in host.move_players():
			var to: Vector3 = host.move_origin() - p.global_position
			to.y = 0.0
			if to.length() > Tuning.LW_PULL_NEAR:
				host.move_shove(p, to.normalized() * drag)

	func committed() -> bool:
		return is_running()


## Down into the floor and after you: nothing reaches it, but the lode's glow shows where it is. It stops, a red ring closes
## round the glow, and it comes up through it. `times` in a row; if the last catches nobody it is left half out of the ground.
class Burrow extends BossMove:
	enum Step { CHASE, RISE, UP }

	var times := 1
	var step: Step = Step.CHASE
	var at := Vector3.ZERO
	var _step_t := 0.0
	var _left := 1
	var _last_hit := false

	func _init(p_times: int) -> void:
		id = "burrow"
		element = Enums.Element.GROUND
		moves_body = true
		times = p_times
		blow = Tuning.LW_BLOWS.erupt
		tell_time = Tuning.LW_DIVE

	func _aim() -> void:
		_left = times

	func _enter_active() -> void:
		super()
		_go_under()

	func _go_under() -> void:
		at = LaneRush._flat(host.move_origin())
		step = Step.CHASE
		_step_t = Tuning.LW_CHASE
		host.went_under(true)

	func tick(delta: float) -> void:
		if beat != Beat.ACTIVE:
			super(delta)
			return
		_step_t -= delta
		match step:
			Step.CHASE:
				var to := LaneRush._flat(target.global_position) - at if is_instance_valid(target) else Vector3.ZERO
				at = host.clear_of_posts(LaneRush._flat(host.move_clamp(at + to.limit_length(1.0) * Tuning.LW_CHASE_SPEED * delta)))
				host.move_set_pos(at)
				if _step_t <= 0.0:
					step = Step.RISE
					_step_t = Tuning.LW_ERUPT_TELL
					host.rising(Tuning.LW_ERUPT_TELL)
					if _in_tree():
						_decal(AttackTelegraph.circle(host.move_parent(), at, Tuning.LW_ERUPT_RING, Tuning.LW_ERUPT_TELL))
			Step.RISE:
				if _step_t <= 0.0:
					step = Step.UP
					_step_t = Tuning.LW_UP
					_hit.clear()
					var before := hit_count
					host.went_under(false)
					_hit_pass()
					host.erupted(at)
					_last_hit = hit_count > before
			Step.UP:
				if _step_t <= 0.0:
					_left -= 1
					if _left <= 0:
						_end_active()
					else:
						_go_under()

	func hits(point: Vector3, margin: float = 0.0) -> bool:
		return beat == Beat.ACTIVE and step == Step.UP and AttackTelegraph.point_in_circle(point, at, Tuning.LW_ERUPT_RING, margin)

	func _proposed_opening() -> float:
		return Tuning.LW_SKID if _last_hit else Tuning.LW_HALF_OUT
