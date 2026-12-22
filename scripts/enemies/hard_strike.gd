class_name HardStrike
extends BossMove
## The extra attack a boss gains from Hard up (step 388; GDD 18 "Hard's extra attack"): one kit move with four shapes, each asking
## for a different answer, struck `strikes` times (Tuning.HARD_MOVE_STRIKES per mode). HardMove picks the shape per boss.
##   RINGS  low waves run out from the boss, one behind the other: jump each (feet over RK_TIDE_HEIGHT are clear)
##   CHASE  blasts one after another where you stand: keep moving (HARD_CHASE_MORE more of them than the mode's strikes)
##   LANES  three lanes at once, one through you, each volley turned: step into the space between two
##   WEDGE  all of the floor round the boss but one blue slice, a few steps to your side: stand in the blue
## Every strike has its own full warning (HARD_*_TELL), on every mode; only how many there are changes. Each strike hurts a
## player at most once. No opening of its own: the boss's gap follows it.

enum Shape { RINGS, CHASE, LANES, WEDGE }

const TELL := [Tuning.HARD_RINGS_TELL, Tuning.HARD_CHASE_TELL, Tuning.HARD_LANES_TELL, Tuning.HARD_WEDGE_TELL]
const STEP := [Tuning.HARD_RINGS_STEP, Tuning.HARD_CHASE_STEP, Tuning.HARD_LANES_STEP, Tuning.HARD_WEDGE_TELL]   # a wedge waits for the one before it
const LIVE := 0.12

var shape: Shape = Shape.RINGS
var col := Color(1.0, 0.5, 0.3)
var reach := Tuning.RK_TIDE_REACH
var centre := Vector3.ZERO
## [{state: 0 waiting / 1 warned / 2 live / 3 gone, spots (CHASE), dir + at (LANES), dir (WEDGE), r (RINGS), hit, node}]
var list: Array = []
var _clock := 0.0


func _init(p_shape: Shape = Shape.RINGS, strikes: int = 1, p_reach: float = Tuning.RK_TIDE_REACH) -> void:
	shape = p_shape
	reach = p_reach
	id = "hard_strike"
	tell_time = TELL[shape]
	blow = Tuning.HARD_MOVE_BLOW
	for i in strikes + (Tuning.HARD_CHASE_MORE if shape == Shape.CHASE else 0):
		list.append({"state": 0, "hit": {}, "r": 0.0})
	active_time = (list.size() - 1) * float(STEP[shape]) + _live_time()


func _live_time() -> float:
	return reach / Tuning.RK_TIDE_SPEED if shape == Shape.RINGS else LIVE


## How long the whole of it takes (s): the boss's next move waits this out.
func length() -> float:
	return tell_time + active_time


func _aim() -> void:
	centre = host.move_origin()
	_clock = 0.0
	_step_list()


## The strikes run on the move's own clock: a later one is warned while the first still is, or once it has landed.
func tick(delta: float) -> void:
	if beat == Beat.TELL or beat == Beat.ACTIVE:
		_clock += delta
		_step_list()
	super.tick(delta)


func _step_list() -> void:
	for i in list.size():
		var s: Dictionary = list[i]
		var warn_at := i * float(STEP[shape])
		if s.state == 0 and _clock >= warn_at - 0.0001:
			s.state = 1
			_warn(s, i)
		if s.state == 1 and _clock >= warn_at + tell_time - 0.0001:
			s.state = 2
			_strike(s)
		if s.state == 2:
			var since := _clock - warn_at - tell_time
			s.r = Tuning.RK_TIDE_SPEED * since
			if s.has("node") and is_instance_valid(s.node):
				(s.node as Node3D).scale = Vector3(maxf(s.r, 0.1), 1.0, maxf(s.r, 0.1))
			if since > _live_time():
				s.state = 3
				if s.has("node") and is_instance_valid(s.node):
					s.node.queue_free()


func _hit_pass() -> void:
	for s in list:
		if s.state != 2:
			continue
		for p in host.move_players():
			var key: int = p.get_instance_id()
			if s.hit.has(key) or not strike_hits(s, p.global_position, p.telegraph_margin()):
				continue
			s.hit[key] = true
			hit_any = true
			hit_count += 1
			host.move_deal(p, _blow_mult(), element, false)


func hits(point: Vector3, margin: float = 0.0) -> bool:
	return list.any(func(s): return s.state == 2 and strike_hits(s, point, margin))


## Whether strike `s` lands on `point`: the shape its warning drew.
func strike_hits(s: Dictionary, point: Vector3, margin: float = 0.0) -> bool:
	match shape:
		Shape.RINGS:
			if point.y - centre.y >= Tuning.RK_TIDE_HEIGHT:
				return false
			var d := Vector2(point.x - centre.x, point.z - centre.z).length()
			return absf(d - float(s.r)) <= Tuning.RK_TIDE_WIDTH * 0.5 + margin
		Shape.CHASE:
			return s.spots.any(func(c): return AttackTelegraph.point_in_circle(point, c, Tuning.HARD_CHASE_RADIUS, margin))
		Shape.LANES:
			return _lane_starts(s).any(func(a): return AttackTelegraph.point_in_line(point, a, s.dir, Tuning.HARD_LANES_LENGTH,
				Tuning.HARD_LANES_WIDTH, margin))
	return AttackTelegraph.point_in_cone(point, centre, -s.dir, reach, 360.0 - Tuning.HARD_WEDGE_ANGLE) \
		and not AttackTelegraph.point_in_cone(point, centre, s.dir, reach, Tuning.HARD_WEDGE_ANGLE)


# --- Aim, warnings and strikes --------------------------------------------------------------------------

func _target_at() -> Vector3:
	return target.global_position if is_instance_valid(target) else centre + Vector3(0, 0, 4.0)


func _warn(s: Dictionary, i: int) -> void:
	match shape:
		Shape.CHASE:
			s.spots = host.move_players().map(func(p): return p.global_position)
		Shape.LANES:
			s.at = _target_at()
			var to: Vector3 = s.at - centre
			s.dir = Vector3(to.x, 0, to.z).normalized().rotated(Vector3.UP, i * deg_to_rad(Tuning.HARD_LANES_TURN)) if Vector2(to.x, to.z).length() > 0.5 else Vector3.BACK
		Shape.WEDGE:
			s.dir = _safe_dir(i)
	if i > 0:
		host.move_beat("tell", tell_time)
	if not _in_tree():
		return
	var parent: Node = host.move_parent()
	match shape:
		Shape.RINGS:
			if i == 0:
				_decal(AttackTelegraph.circle(parent, centre, reach, tell_time))
		Shape.CHASE:
			for c in s.spots:
				_decal(AttackTelegraph.circle(parent, c, Tuning.HARD_CHASE_RADIUS, tell_time))
		Shape.LANES:
			for a in _lane_starts(s):
				_decal(AttackTelegraph.line(parent, a, s.dir, Tuning.HARD_LANES_LENGTH, Tuning.HARD_LANES_WIDTH, tell_time))
		Shape.WEDGE:
			_decal(AttackTelegraph.cone(parent, centre, -s.dir, reach, 360.0 - Tuning.HARD_WEDGE_ANGLE, tell_time))
			_decal(AttackTelegraph.cone(parent, centre, s.dir, reach, Tuning.HARD_WEDGE_ANGLE, tell_time, AttackTelegraph.BUFF))
	if i > 0:
		Sfx.play("sentry_ping", centre + Vector3(0, 2.0, 0), -4.0, 0.8)


## The blue slice: HARD_WEDGE_WALK m along the circle from where you stand (never so near you are in it already, never more than a
## quarter turn), to the side with more floor.
func _safe_dir(i: int) -> Vector3:
	var to := _target_at() - centre
	to.y = 0.0
	var dist := maxf(to.length(), 0.5)
	var dir := to.normalized() if to.length() > 0.05 else Vector3.BACK
	var off := clampf(Tuning.HARD_WEDGE_WALK / dist, deg_to_rad(Tuning.HARD_WEDGE_ANGLE * 0.5 + 8.0), PI * 0.5)
	var side := 1.0 if i % 2 == 0 else -1.0
	var a := dir.rotated(Vector3.UP, off * side)
	var b := dir.rotated(Vector3.UP, -off * side)
	return a if _off_floor(centre + a * dist) <= _off_floor(centre + b * dist) + 0.1 else b


func _off_floor(p: Vector3) -> float:
	var q: Vector3 = host.move_clamp(p)
	return Vector2(p.x - q.x, p.z - q.z).length()


func _lane_starts(s: Dictionary) -> Array:
	var side := Vector3(-s.dir.z, 0, s.dir.x) * Tuning.HARD_LANES_APART
	var mid: Vector3 = s.at - s.dir * Tuning.HARD_LANES_LENGTH * 0.5
	return [mid - side, mid, mid + side]


func _strike(s: Dictionary) -> void:
	host.move_beat("strike", 0.45)
	if not _in_tree():
		return
	var parent: Node = host.move_parent()
	match shape:
		Shape.RINGS:
			var m := MeshInstance3D.new()
			var t := TorusMesh.new()   # radius 1, scaled out with the wave
			t.inner_radius = 0.94
			t.outer_radius = 1.06
			t.rings = 48
			m.mesh = t
			m.material_override = _glow(0.7)
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(m)
			m.global_position = centre + Vector3(0, 0.25, 0)
			m.scale = Vector3(0.1, 1.0, 0.1)
			s.node = m
			_decal(m)
			Sfx.play("slab_crack", centre, 2.0, 0.6)
		Shape.CHASE:
			for c in s.spots:
				_column(c, Tuning.HARD_CHASE_RADIUS)
			Sfx.play("blast", s.spots[0] if not s.spots.is_empty() else centre, 0.0, 1.0)
		Shape.LANES:
			for a in _lane_starts(s):
				_bar(a, s.dir)
			Sfx.play("shock_zap", s.at, 2.0, 0.7)
		Shape.WEDGE:
			for k in 14:
				var d: Vector3 = (-s.dir).rotated(Vector3.UP, deg_to_rad((k / 13.0 - 0.5) * (330.0 - Tuning.HARD_WEDGE_ANGLE)))
				ImpactFx.burst(parent, centre + d * reach * (0.4 if k % 2 == 0 else 0.75) + Vector3(0, 0.3, 0), Vector3.UP, col, 8)
			Sfx.play("blast", centre, 3.0, 0.6)
	parent.get_tree().call_group("camera_rig", "add_trauma", 0.2)


func _glow(alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
	return mat


func _fade(m: MeshInstance3D) -> void:
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := m.create_tween()
	tw.tween_property(m.material_override, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(m.queue_free)


func _column(at: Vector3, r: float) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r * 0.55
	c.bottom_radius = r
	c.height = 3.5
	m.mesh = c
	m.material_override = _glow(0.55)
	host.move_parent().add_child(m)
	m.global_position = Vector3(at.x, centre.y + 1.75, at.z)
	_fade(m)
	ImpactFx.burst(host.move_parent(), Vector3(at.x, centre.y + 0.3, at.z), Vector3.UP, col, 10)


func _bar(start: Vector3, dir: Vector3) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(Tuning.HARD_LANES_WIDTH, 0.7, Tuning.HARD_LANES_LENGTH)
	m.mesh = b
	m.material_override = _glow(0.35)
	host.move_parent().add_child(m)
	var mid := start + dir * Tuning.HARD_LANES_LENGTH * 0.5
	m.global_position = Vector3(mid.x, centre.y + 0.35, mid.z)
	m.rotation.y = atan2(dir.x, dir.z)
	_fade(m)
