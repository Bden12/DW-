class_name PatternMove
extends BossMove
## A boss attack written as data (step 427, PLAN-knellborn): a list of shots, each a floor shape with its own warning, struck
## one after another or on top of each other. A geyser chase, crossing lanes, a slam and a storm grid are all lists of these, so
## a boss (or a sibling that borrows the move) needs no code of its own for them.
##   move.shot({"at": 0.3, "tell": 0.9, "shape": "circle", "r": 2.4, "blow": 2.1, "aim": func(s): s.pos = ...})
## Keys of a shot: `at` (s after the move began when its warning is drawn), `tell` (s of warning, never shortened), `live` (s it hurts),
## `shape` "circle" (pos, r) / "line" (pos, dir, len, w) / "cone" (pos, dir, r, ang) / "tiles" (tiles, size, safe: every tile but
## the safe ones, drawn blue) / "run" (pos, dir, len, w, speed, runner(node): a lane something runs down, drawn whole; it hurts where the runner
## is, and `live` is the time it takes) / "turn" (pos, dir at the start, len, w, rate in rad/s, beam(node, len): a bar turning about `pos` for `live` s,
## its first wedge drawn to show the way it goes), `status` (left on whoever it hurts), `blow`, `elem`, `low` (feet over RK_TIDE_HEIGHT are clear), `aim` (called as the warning is drawn: fill
## in where), `fx` (called as it strikes). Each shot hurts a player at most once. `opening` is what the move leaves the boss open for.

const LIVE := 0.12
const TURN_WEDGE := 0.6   # rad of a turning bar's way drawn in its warning
const RUNNER := 2.4      # metres of lane behind a runner's nose that hurt

var shots: Array[Dictionary] = []
var opening := 0.0
## The opening only comes if nobody was hit.
var opening_needs_miss := false
## A strike clip on every shot that lands, not just the first.
var beat_each := false
var _clock := 0.0


func _init(p_id: String = "pattern", p_element: Enums.Element = Enums.Element.NEUTRAL) -> void:
	id = p_id
	element = p_element


func shot(s: Dictionary) -> PatternMove:
	s.merge({"at": 0.0, "tell": 0.9, "live": LIVE, "shape": "circle", "pos": Vector3.ZERO, "dir": Vector3.FORWARD, "r": 2.0, "len": 10.0,
		"w": 3.0, "ang": 90.0, "blow": 2.0, "elem": element, "low": false, "state": 0, "hit": {}})
	shots.append(s)
	return self


func start(p_host: Object, p_target: Node3D, p_speed: float = 1.0, p_own_opening: bool = true) -> void:
	var first := INF
	var last := 0.0
	for s in shots:
		s.state = 0
		s.hit = {}
		if s.shape == "run":
			s.live = s.len / s.speed
		first = minf(first, s.at + s.tell)
		last = maxf(last, s.at + s.tell + s.live)
	tell_time = first if first < INF else 0.1
	active_time = maxf(last - tell_time, 0.05)
	_clock = 0.0
	super.start(p_host, p_target, p_speed, p_own_opening)
	_step_shots()


## The shots run on the move's own clock, so a later warning can overlap an earlier strike.
func tick(delta: float) -> void:
	if beat == Beat.TELL or beat == Beat.ACTIVE:
		_clock += delta
		_step_shots()
	super.tick(delta)


func _active_len() -> float:
	return active_time   # its warnings are inside it: a fast boss may not shorten them


func _step_shots() -> void:
	for s in shots:
		if s.state == 0 and _clock >= s.at - 0.0001:
			s.state = 1
			if s.has("aim"):
				s.aim.call(s)
			if s.get("skip", false):   # `aim` found no room for it
				s.state = 3
				continue
			_warn(s)
		if s.state == 1 and _clock >= s.at + s.tell - 0.0001:
			s.state = 2
			if beat_each and beat == Beat.ACTIVE:
				_beat("strike", 0.4)
			if _in_tree() and s.has("fx"):
				s.fx.call(s)
			if _in_tree() and s.has("runner"):
				_send(s)
			if _in_tree() and s.has("beam"):
				s.node = Node3D.new()
				s.beam.call(s.node, s.len)
				host.move_parent().add_child(s.node)
				_decal(s.node)
		elif s.state == 2 and _clock > s.at + s.tell + s.live:
			s.state = 3
			if s.has("node") and is_instance_valid(s.node):
				s.node.queue_free()
		if s.state == 2 and s.shape == "turn":
			s.now = (s.dir as Vector3).rotated(Vector3.UP, s.rate * (_clock - s.at - s.tell))
			if s.has("node") and is_instance_valid(s.node):
				s.node.position = s.pos
				s.node.rotation.y = atan2(-s.now.x, -s.now.z)
		if s.state == 2 and s.shape == "run":
			s.ran = clampf((_clock - s.at - s.tell) * s.speed, 0.0, s.len)
			if s.has("node") and is_instance_valid(s.node):
				s.node.position = s.pos + s.dir * s.ran + Vector3(0, absf(sin(s.ran * 0.9)) * 0.35, 0)


## What runs down a "run" lane.
func _send(s: Dictionary) -> void:
	var n := Node3D.new()
	s.runner.call(n)
	n.position = s.pos
	n.rotation.y = atan2(-s.dir.x, -s.dir.z)
	host.move_parent().add_child(n)
	s.node = n
	_decal(n)


func _warn(s: Dictionary) -> void:
	if not _in_tree():
		return
	var parent: Node = host.move_parent()
	match s.shape:
		"circle": _decal(AttackTelegraph.circle(parent, s.pos, s.r, s.tell))
		"line", "run": _decal(AttackTelegraph.line(parent, s.pos, s.dir, s.len, s.w, s.tell))
		"cone": _decal(AttackTelegraph.cone(parent, s.pos, s.dir, s.r, s.ang, s.tell))
		"turn":
			_decal(AttackTelegraph.line(parent, s.pos, s.dir, s.len, s.w, s.tell))
			_decal(AttackTelegraph.cone(parent, s.pos, (s.dir as Vector3).rotated(Vector3.UP, signf(s.rate) * TURN_WEDGE * 0.5), s.len * 0.6, rad_to_deg(TURN_WEDGE), s.tell))
		"tiles":
			for c in s.tiles:
				_decal(AttackTelegraph.line(parent, c + Vector3(0, 0, s.size * 0.5 - 0.1), Vector3.FORWARD, s.size - 0.2, s.size - 0.2, s.tell,
					AttackTelegraph.BUFF if s.safe.has(c) else AttackTelegraph.DANGER))


## Whether shot `s` lands on `point`: the shape its warning drew.
static func shot_hits(s: Dictionary, point: Vector3, margin: float = 0.0) -> bool:
	if s.low and point.y - s.pos.y >= Tuning.RK_TIDE_HEIGHT:
		return false
	match s.shape:
		"circle": return AttackTelegraph.point_in_circle(point, s.pos, s.r, margin)
		"line": return AttackTelegraph.point_in_line(point, s.pos, s.dir, s.len, s.w, margin)
		"run":   # the runner's own body, never where it has yet to come
			var back := minf(s.get("ran", 0.0), RUNNER)
			return AttackTelegraph.point_in_line(point, s.pos + s.dir * (s.get("ran", 0.0) - back), s.dir, back + RUNNER * 0.3, s.w, margin)
		"turn": return AttackTelegraph.point_in_line(point, s.pos, s.get("now", s.dir), s.len, s.w, margin)
		"cone": return AttackTelegraph.point_in_cone(point, s.pos, s.dir, s.r, s.ang, margin)
		"tiles": return not s.safe.any(func(c): return absf(point.x - c.x) <= s.size * 0.5 and absf(point.z - c.z) <= s.size * 0.5)
	return false


func hits(point: Vector3, margin: float = 0.0) -> bool:
	return shots.any(func(s): return s.state == 2 and shot_hits(s, point, margin))


func _hit_pass() -> void:
	for s in shots:
		if s.state != 2:
			continue
		for p in host.move_players():
			var key: int = p.get_instance_id()
			if s.hit.has(key) or not shot_hits(s, p.global_position, p.telegraph_margin()):
				continue
			s.hit[key] = true
			hit_any = true
			hit_count += 1
			var before: float = p.hp
			host.move_deal(p, s.blow, s.elem, false)
			if s.has("status") and p.hp < before and not p.is_dead():
				p.apply_status(s.status, before - p.hp)


func _proposed_opening() -> float:
	return 0.0 if opening_needs_miss and hit_any else opening
