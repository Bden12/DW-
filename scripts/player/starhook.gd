class_name Starhook
extends RefCounted
## The Starhook's flight (step 299, plan row R4-02; GDD 03 "Tools"). One per player. States: IDLE, FLY
## (a smoothed arc to the anchor's hang point, 0.35-0.6 s), HANG (hold HOOK_HANG s: chain the next anchor or
## drop). The flight is driven by velocity, never by setting the position: walls stop it and VisualSmoother
## sees continuous motion. No invulnerability in any state (GDD 03: no dodge, no dash, no stamina).

enum Phase { IDLE, FLY, HANG }

var phase := Phase.IDLE
var anchor: StarAnchor
var chain := 0            # anchors grabbed since the last time you stood on something
var _t := 0.0
var _total := 1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _stall := 0
var _planned := Vector3.INF
var queued := false      # step 386: the Tool was pressed late in the flight: chain on as soon as the hang begins
var last_end := ""      # step 345: how the last flight or hang ended ("stall", "hang over", "no anchor"): the bots print it on a miss


func active() -> bool:
	return phase != Phase.IDLE


# --- Pure maths (unit tests call these) ---------------------------------------------------------------

## Flight time for a hop of `dist` m: longer for farther anchors, so the step stays short.
static func flight_time(dist: float) -> float:
	return lerpf(Tuning.HOOK_FLIGHT_MIN, Tuning.HOOK_FLIGHT_MAX, clampf(dist / Tuning.HOOK_RANGE, 0.0, 1.0))


## A point on the flight, s in 0..1: eased along the line plus a small rise in the middle.
static func arc_point(from: Vector3, to: Vector3, s: float) -> Vector3:
	s = clampf(s, 0.0, 1.0)
	var e := s * s * (3.0 - 2.0 * s)
	var rise := minf(Tuning.HOOK_ARC_RISE, from.distance_to(to) * 0.12)
	return from.lerp(to, e) + Vector3.UP * rise * sin(PI * s)


## The largest move in one physics step of a flight over `dist` m (the unit test keeps it under the smoother's snap).
static func peak_step(dist: float, dt: float = 1.0 / 60.0) -> float:
	var T := flight_time(dist)
	var from := Vector3.ZERO
	var to := Vector3(dist, 0, 0)
	var worst := 0.0
	var n := int(ceil(T / dt))
	for i in n:
		worst = maxf(worst, arc_point(from, to, float(i + 1) / n).distance_to(arc_point(from, to, float(i) / n)))
	return worst


## The best anchor for a player at `from` facing `facing` (flat, unit): in range, inside the cone, not blocked
## by a wall (skipped when `world` is null), nearest to the facing line first. `exclude` is the one you hang from.
static func pick(world: World3D, from: Vector3, facing: Vector3, anchors: Array, exclude: StarAnchor = null) -> StarAnchor:
	var best: StarAnchor = null
	var best_score := INF
	var eye := from + Vector3(0, 1.0, 0)
	for a in anchors:
		if a == exclude or not (a is StarAnchor) or not a.active:
			continue
		var to: Vector3 = a.global_position - eye
		var d := to.length()
		if d > Tuning.HOOK_RANGE or d < 0.5:
			continue
		var flat := Vector3(to.x, 0, to.z)
		var ang := 0.0
		if flat.length() > 0.5:
			ang = rad_to_deg(facing.angle_to(flat.normalized()))
		if ang > Tuning.HOOK_CONE_DEG:
			continue
		if world != null and Projectile.blocked(world, eye, a.global_position):
			continue
		var score := ang + d * 0.5
		if score < best_score:
			best_score = score
			best = a
	return best


## What the pull would take: the nearest thing in range and cone, in line of sight, that can be pulled. Candidates
## are enemies (those whose shell can be torn, `Ascended1.can_tear`) and `hook_light` nodes with `can_hook_pull()`.
static func pick_pull(world: World3D, from: Vector3, facing: Vector3, candidates: Array) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	var eye := from + Vector3(0, 1.0, 0)
	for n in candidates:
		var c := n as Node3D
		if c == null or not is_instance_valid(c):
			continue
		if c is Enemy:
			if not Ascended1.can_tear(c as Enemy):
				continue
		elif not (c.has_method("can_hook_pull") and c.can_hook_pull()):
			continue
		var to: Vector3 = c.global_position + Vector3(0, 1.0, 0) - eye
		var flat := Vector3(to.x, 0, to.z)
		if to.length() > Tuning.HOOK_PULL_RANGE or flat.length() < 0.3:
			continue
		if rad_to_deg(facing.angle_to(flat.normalized())) > Tuning.HOOK_PULL_CONE_DEG:
			continue
		if world != null and Projectile.blocked(world, eye, c.global_position + Vector3(0, 1.0, 0)):
			continue
		if to.length() < best_d:
			best_d = to.length()
			best = c
	return best


## Sizing check for a set of anchor positions in route order (the course's own rules, like JumpCourse.validate):
## each gap at most HOOK_RANGE, and the chain no longer than HOOK_CHAIN_MAX without a platform. `rests` lists
## the indices after which a platform stands. Returns problems ("" none).
static func validate(points: Array, rests: Array = []) -> Array[String]:
	var out: Array[String] = []
	var run := 0
	for i in points.size():
		run += 1
		if i > 0 and points[i].distance_to(points[i - 1]) > Tuning.HOOK_RANGE:
			out.append("gap %d-%d is %.1f m (max %.0f)" % [i - 1, i, points[i].distance_to(points[i - 1]), Tuning.HOOK_RANGE])
		if run > Tuning.HOOK_CHAIN_MAX:
			out.append("chain passes %d anchors without a platform at %d" % [Tuning.HOOK_CHAIN_MAX, i])
		if i in rests:
			run = 0
	return out


# --- In play ------------------------------------------------------------------------------------------

## A press while flying (step 386): kept if it comes in the last HOOK_BUFFER s, so a chain pressed a moment early still chains.
## An earlier one is the end of the press that threw the hook, and is dropped.
func queue_press() -> void:
	if phase == Phase.FLY and _total - _t <= Tuning.HOOK_BUFFER:
		queued = true


## Whether a kept press is due now (hanging); reading it uses it up.
func take_queued() -> bool:
	if not queued or phase != Phase.HANG:
		return false
	queued = false
	return true


## Starts (or chains) a flight to `a`. `pos` is the player's feet.
func begin(a: StarAnchor, pos: Vector3) -> void:
	anchor = a
	_from = pos
	_to = a.hang_point()
	_total = flight_time(_from.distance_to(_to))
	_t = 0.0
	_stall = 0
	_planned = pos
	chain += 1
	queued = false
	phase = Phase.FLY


func cancel() -> void:
	phase = Phase.IDLE
	anchor = null
	queued = false
	_planned = Vector3.INF


## Called when you stand on something again: the chain count starts over.
func landed() -> void:
	chain = 0


## One physics step: returns the velocity the body should have (move_and_slide follows) and moves the phases
## on. `pos` is the body now. `done` flips phase to IDLE when the hang ends or the flight is blocked.
func drive(pos: Vector3, delta: float) -> Vector3:
	match phase:
		Phase.FLY:
			if _planned != Vector3.INF and pos.distance_to(_planned) > Tuning.HOOK_STALL_DIST:
				_stall += 1
				if _stall >= 2:   # a wall holds you: let go and fall
					cancel()
					last_end = "stall at %s, planned %s" % [pos, _planned]
					return Vector3.ZERO
			else:
				_stall = 0
			_t += delta
			var s := _t / _total
			_planned = arc_point(_from, _to, s)
			var v := (_planned - pos) / delta
			if s >= 1.0:
				phase = Phase.HANG
				_t = 0.0
				_planned = _to
			return v
		Phase.HANG:
			_t += delta
			if _t >= Tuning.HOOK_HANG:
				cancel()
				last_end = "hang over"
				return Vector3.ZERO
			return (_to - pos) * MoveFeel.smooth(14.0, delta) / delta
	return Vector3.ZERO


func hang_time_left() -> float:
	return maxf(Tuning.HOOK_HANG - _t, 0.0) if phase == Phase.HANG else 0.0
