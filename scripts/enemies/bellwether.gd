class_name Bellwether
extends Knellborn
## Bellwether, the Rot Shepherd (step 434, PLAN-knellborn row K2; GDD 18): the Knellborn under Blightroot Hollow, a colossal rotting ram that led its
## flock down here with its piece of the great bell yoked on its shoulders, and never let them leave. Dark, with the Matriarch's rot. A 30 x 30 hall.
##   HORN HOOK   (close) a wide red cone; the horns stay in the turf: a short opening
##   THE DRIVE   its signature: three charges, each lane drawn where you are; the last one leaves its horns in the wall: the long opening
##   POISON RAIN, ROOTS, ROT TIDE   the Matriarch's, by its own bell (the tide takes half the hall, then the other half)
## Phase 2 "The Rot": the ground sours where it treads and where it has run, and a ghost ram runs beside each charge. Phase 3 "The Lost Flock":
## its dead cross the hall wall to wall with one gap; they cross while it tolls, too. The flock are lanes, not enemies: nothing to kill.
## The room (GDD 18 "The boss arena standard", step 679): from the start a patch of sour ground crawls after the ram, two from phase 2; when it goes
## down one wells up beside where you stand and comes round it to you. A walk outpaces it. They stay away while it tolls or roars.

const PHASES := ["", "The Tolling", "The Rot", "The Lost Flock"]
const ROTATION := [[], ["hook", "rain", "drive", "roots", "hook", "drive", "knell"],
	["roots", "hook", "drive", "echo", "tide", "rain", "drive", "echo"],
	["drive", "flock", "hook", "echo", "tide", "drive", "roots", "flock", "echo", "knell"]]
const HOOK_RADIUS := 9.0
const HOOK_ANGLE := 120.0
const HOOK_STUCK := 2.6
const WALL := 3.6              # its horns reach the wall from here
const GHOST_SIDE := 5.2        # the ghost ram's lane from its own, middle to middle
const GHOST_LATE := 0.35       # and how long after it
const ROT_LIFE := 9.0
const ROT_MAX := 9
const ROT_SIZE := 1.7
const ROT_STEP := 3.4          # metres it walks between two
const LANE := 3.0              # the flock's lanes, and the hall's grid for them
const FLOCK_TELL := 1.5
const FLOCK_SPEED := 17.0
const FLOCK_GAP := 2           # lanes left open side by side
const FLOCK_WAVES := 2
const FLOCK_BETWEEN := 1.7     # s from one crossing to the next; its gap is at most two lanes from the last
const SIZE := 2.3
# The crawling rot (their pace in a topple is Tuning.BOSS_TOPPLE_PACE).
const CREEPS := [0, 1, 2, 2]   # at once, by phase
const CREEP_FIRST := 3.0       # s into the fight
const CREEP_MARK := 1.0        # s its red ring shows before the ground goes
const CREEP_LIFE := 14.0
const CREEP_SIZE := 1.6
const CREEP_SPEED := 2.0       # m/s round the ram
const CREEP_FOLLOW := 3.0      # and after it, when it has moved on
const CREEP_BESIDE := 0.9      # rad from you, round the ram, at which one wells up

var _rot: Array = []           # [hazard, seconds left]
var _trod := Vector3.INF
var gaps: Array = []           # the open lane of each crossing so far (tests)
var creeps: Array[Dictionary] = []   # {at, a (its angle round the ram), way, mark (s of warning left), node}
var _creep_t := CREEP_FIRST
var _creep_n := 0              # wells so far (tests)
var _was_open := false


func rotation_of(p: int) -> Array:
	return ROTATION[p]


func phase_name() -> String:
	return PHASES[phase]


func model_scale() -> float:
	return SIZE


## The middle of its bell, high on its shoulders (step 653), in whatever pose it is in.
func bell_point() -> Vector3:
	if model:
		for n in model.find_children("*bellpiece*", "VisualInstance3D", true, false):
			return (n as VisualInstance3D).global_transform * (n as VisualInstance3D).get_aabb().get_center()
	return super.bell_point()


func walk_speed() -> float:
	return 3.4


func keep_near() -> float:
	return 6.0


func clip(move: String, beat: String) -> String:
	match [move, beat]:
		["hook", "tell"]: return "be_rear"
		["hook", "strike"]: return "be_hook"
		["hook", "recover"]: return "be_stuck"
		["drive", "tell"]: return "be_paw"
		["drive", "strike"]: return "be_charge"
		["drive", "recover"]: return "be_wall"
		# Tolmarrow's roll, as a ram does it: head down, and winded after.
		["bell_roll", "tell"]: return "be_paw"
		["bell_roll", "strike"]: return "be_charge"
		["bell_roll", "recover"]: return "be_wall"
		["hammerfall", "tell"]: return "be_rear"
		["hammerfall", "strike"]: return "be_stomp"
		["hammerfall", "recover"]: return "be_stuck"
		["resound", "tell"]: return "be_call"   # Vesper's, as a ram does it: it tosses the bell on its shoulders (step 445)
		["resound", "strike"]: return "be_toll"
		["resound", "recover"]: return "be_stuck"
		["", "ready"]: return "be_ready"
		["", "roar"]: return "be_roar"
		["", "knell"]: return "be_bow"
		["", "toll"]: return "be_toll"
		["", "topple"]: return "be_topple"
		["", "up"]: return "be_up"
	return "be_call" if beat == "tell" else ""


func open_text(m: BossMove) -> String:
	return "HORNS IN THE TURF" if m.id in ["hook", "hammerfall", "resound"] else "HORNS IN THE WALL"


func make_move(which: String) -> BossMove:
	match which:
		"hook":
			# Out of its horns' reach it calls the rain instead.
			if is_instance_valid(target) and _flat(target.global_position).distance_to(_flat(global_position)) > HOOK_RADIUS + 2.0:
				return _rain()
			return _hook()
		"drive": return Bellwether.drive(self, Tuning.KB_ROLL_LANES, phase >= 2)
		"rain": return _rain()
		"roots": return _roots()
		"tide": return _tide()
		"flock": return _flock(FLOCK_WAVES, FLOCK_TELL)
	return null


# --- Moves -------------------------------------------------------------------------------------------------

## The signature, for itself and for a sibling that rings back. With `ghost`, a red ghost ram runs a lane beside each charge, a beat behind it.
static func drive(who: Knellborn, legs: int, ghost: bool) -> LaneRush:
	var m := LaneRush.new("drive", Enums.Element.DARK)
	m.legs = legs
	m.run_speed = Tuning.KB_ROLL_SPEED * 1.08
	m.sound = "burrow_rumble"
	if ghost:
		var me: WeakRef = weakref(m)   # its own signal may not keep it alive
		m.leg_started.connect(func(i, d): _ghost_beside(who, me.get_ref(), i, d))
	m.on_leg = func(i: int, from: Vector3, to: Vector3) -> void:
		if who.is_inside_tree():
			Sfx.play("lev_crash", to + Vector3(0, 1.5, 0), 2.0, 0.9)
			Sfx.play("bell_hit", to + Vector3(0, 1.8, 0), 1.0, 0.8)
			who.get_tree().call_group("camera_rig", "add_trauma", 0.35)
			ImpactFx.burst(who.get_parent(), to + Vector3(0, 0.8, 0), Vector3.UP, Color(0.6, 0.58, 0.45), 12)
		if who is Bellwether and who.phase >= 2:
			for f in ([0.35, 0.7] if i < legs - 1 else [0.5]):
				(who as Bellwether).sour(from.lerp(to, f))
	return m


## The ghost's lane: beside the charge, on the side with more floor.
static func _ghost_beside(who: Knellborn, m: LaneRush, leg: int, d: Vector3) -> void:
	var side := d.cross(Vector3.UP)
	var mid := (m.from + m.to) * 0.5 - who.center
	if mid.dot(side) > 0.0:
		side = -side
	var g := PatternMove.new("ghost", Enums.Element.DARK)
	g.silent = true
	g.shot({"tell": (m.first_tell if leg == 0 else m.next_tell) + GHOST_LATE, "shape": "run", "speed": m.run_speed, "len": m.from.distance_to(m.to), "w": 3.4,
		"pos": m.from + side * GHOST_SIDE, "dir": d, "blow": 1.8, "runner": red_ram})
	who.moves.start(g, who, who.target, 1.0, false)


static func red_ram(parent: Node3D) -> void:
	BarrowKit.lamb(parent, 2.6, BarrowKit.wraith())
	for s in [-1.0, 1.0]:   # its horns
		var prev := Vector3(0.26 * s, 2.35, -1.0)
		for i in 5:
			var a := 0.6 + i * 0.85
			var p := Vector3(s * (0.5 + 0.08 * i), 2.05 + cos(a) * 0.45, -0.75 + sin(a) * 0.45)
			BellKit.rod(parent, prev, p, 0.15 - 0.02 * i, BarrowKit.wraith())
			prev = p


func _hook() -> PatternMove:
	var m := PatternMove.new("hook", Enums.Element.DARK)
	m.opening = HOOK_STUCK
	m.shot({"tell": 0.95, "shape": "cone", "r": HOOK_RADIUS, "ang": HOOK_ANGLE, "blow": 2.9,
		"aim": func(s):
			s.pos = _flat(global_position)
			s.dir = _dir_to_target(),
		"fx": func(s):
			var at: Vector3 = s.pos + s.dir * 4.0
			Sfx.play("lev_crash", at, 1.0, 1.0)
			ImpactFx.burst(get_parent(), at + Vector3(0, 0.3, 0), Vector3.UP, Color(0.45, 0.42, 0.28), 14)
			get_tree().call_group("camera_rig", "add_trauma", 0.35)})
	return m


## Rot shaken off its fleece: one drop where you stand, the rest round you, in two falls. It poisons.
func _rain() -> PatternMove:
	var m := PatternMove.new("rain", Enums.Element.DARK)
	var n := 5 + phase
	for fall in 2:
		for i in n:
			m.shot({"at": 0.85 * fall + 0.05 * i, "tell": 1.1, "r": 2.3, "blow": 1.5, "status": Enums.Status.POISON,
				"aim": func(s):
					var at := _flat(target.global_position) if is_instance_valid(target) else center
					if i > 0:
						var a := TAU * i / float(n - 1) + rng.randf_range(-0.4, 0.4)
						at += Vector3(sin(a), 0, cos(a)) * rng.randf_range(4.2, 8.0)
					s.pos = _clamp_in_arena(at, 1.0),
				"fx": func(s):
					if i % 2 == 0:
						Sfx.play("toxic_bubble", s.pos, 0.0, 0.8 + 0.05 * i)
					ImpactFx.burst(get_parent(), s.pos + Vector3(0, 0.2, 0), Vector3.UP, BarrowKit.ROT, 6)})
	return m


## Roots split the turf: a fan of three lines, then the ground between them.
func _roots() -> PatternMove:
	var m := PatternMove.new("roots", Enums.Element.DARK)
	var st := {"pos": Vector3.ZERO, "dir": Vector3.FORWARD}
	for fan in 2:
		var turns := [-32.0, 0.0, 32.0] if fan == 0 else ([-16.0, 16.0] if phase < 2 else [-48.0, -16.0, 16.0, 48.0])
		for k in turns.size():
			m.shot({"at": 0.95 * fan, "tell": 1.05, "shape": "line", "len": 26.0, "w": 2.8, "blow": 2.2,
				"aim": func(s):
					if fan == 0 and k == 0:
						st.pos = _flat(global_position)
						st.dir = _dir_to_target()
					s.pos = st.pos
					s.dir = (st.dir as Vector3).rotated(Vector3.UP, deg_to_rad(turns[k])),
				"fx": func(s):
					if k == 0:
						Sfx.play("root_burst", s.pos + s.dir * 5.0, 1.0, 0.9)
						get_tree().call_group("camera_rig", "add_trauma", 0.2)
					_spikes(s.pos, s.dir)})
	return m


## Roots standing along a line for a moment.
func _spikes(from: Vector3, d: Vector3) -> void:
	var fx := Node3D.new()
	get_parent().add_child(fx)
	for i in 9:
		var at := from + d * (3.0 + 2.6 * i)
		if at != _clamp_in_arena(at, 0.3):
			break
		var lean := Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(1.2, 2.0), rng.randf_range(-0.6, 0.6))
		BellKit.rod(fx, at, at + lean, 0.16, BarrowKit.root())
		BellKit.rod(fx, at + d.cross(Vector3.UP) * 0.7, at + d.cross(Vector3.UP) * 0.7 - Vector3(lean.x, -lean.y * 0.7, lean.z), 0.11, BarrowKit.root())
	fx.position.y = -1.8
	var tw := fx.create_tween()
	tw.tween_property(fx, "position:y", 0.0, 0.08)
	tw.tween_interval(0.5)
	tw.tween_property(fx, "position:y", -2.2, 0.35)
	tw.tween_callback(fx.queue_free)


## The Rot Tide: the half of the hall you stand in, then the other (phase 3: and the first again).
func _tide() -> PatternMove:
	var m := PatternMove.new("tide", Enums.Element.DARK)
	var st := {"n": Vector3.RIGHT if rng.randf() < 0.5 else Vector3.BACK, "s": 1.0}
	for i in (2 if phase < 3 else 3):
		m.shot({"at": 1.4 * i, "tell": 1.6, "shape": "line", "blow": 2.6, "status": Enums.Status.POISON,
			"aim": func(s):
				var n: Vector3 = st.n
				var along := Vector3(n.z, 0, n.x)
				if i == 0 and is_instance_valid(target):
					st.s = 1.0 if (_flat(target.global_position) - center).dot(n) >= 0.0 else -1.0
				var sgn: float = st.s * (1.0 if i % 2 == 0 else -1.0)
				var h := Vector3(arena_half.x, 0, arena_half.y)
				var deep := absf(h.dot(n))
				var span := absf(h.dot(along))
				s.w = deep
				s.len = span * 2.0
				s.dir = along
				s.pos = center + n * sgn * deep * 0.5 - along * span,
			"fx": func(s):
				Sfx.play("toxic_bubble", s.pos + s.dir * s.len * 0.5, 5.0, 0.55)
				Sfx.play("root_burst", s.pos + s.dir * s.len * 0.5, -2.0, 0.7)
				get_tree().call_group("camera_rig", "add_trauma", 0.3)
				for k in 5:
					_gout(s.pos + s.dir * s.len * (0.1 + 0.2 * k))})
	return m


func _gout(at: Vector3) -> void:
	var fx := GroundFx.bubbles(2.6, 16)
	get_parent().add_child(fx)
	fx.global_position = at + Vector3(0, 0.1, 0)
	get_tree().create_timer(1.2, false).timeout.connect(fx.queue_free)


## Its dead, wall to wall: every lane of the hall but FLOCK_GAP side by side. A second crossing comes from the other side, its gap at most two
## lanes off the first one's, so a walk from gap to gap is always enough.
func _flock(waves: int, warn: float) -> PatternMove:
	var m := PatternMove.new("flock", Enums.Element.DARK)
	var n := Vector3.RIGHT if rng.randf() < 0.5 else Vector3.BACK
	var along := Vector3(n.z, 0, n.x)
	var h := Vector3(arena_half.x, 0, arena_half.y)
	var deep := absf(h.dot(n))
	var span := absf(h.dot(along))
	var lanes := maxi(roundi(deep * 2.0 / LANE), FLOCK_GAP + 1)
	var wide := deep * 2.0 / lanes
	var gap_at := 0
	for w in waves:
		if w == 0:
			# Near enough to reach, never where you already stand.
			var me := clampi(int((_flat(target.global_position) - center).dot(n) / wide + lanes * 0.5), 0, lanes - 1) if is_instance_valid(target) else 0
			gap_at = me + (2 if me < lanes / 2 else -3)
		else:
			gap_at += -2 if gap_at >= 2 and (rng.randf() < 0.5 or gap_at + 2 > lanes - FLOCK_GAP) else 2
		gap_at = clampi(gap_at, 0, lanes - FLOCK_GAP)
		gaps.append(gap_at)
		var from := -1.0 if w % 2 == 0 else 1.0
		for k in lanes:
			if k >= gap_at and k < gap_at + FLOCK_GAP:
				continue
			m.shot({"at": FLOCK_BETWEEN * w, "tell": warn, "shape": "run", "speed": FLOCK_SPEED, "len": span * 2.0, "w": wide - 0.1, "blow": 1.9,
				"pos": center + n * ((k + 0.5) * wide - deep) + along * from * span, "dir": along * -from, "runner": Bellwether.red_ram,
				"fx": func(s):
					if k % 3 == 0:
						Sfx.play("burrow_rumble", s.pos + s.dir * 6.0, -4.0, 1.25)})
	return m


func _dir_to_target() -> Vector3:
	var d := _flat(target.global_position) - _flat(global_position) if is_instance_valid(target) else forward()
	d.y = 0.0
	return d.normalized() if d.length() > 0.1 else Vector3.FORWARD


## Its horns must meet the wall, not pass it.
func move_clamp(p: Vector3) -> Vector3:
	return _clamp_in_arena(p, WALL)


## Running, its legs run too (the gait reads the velocity; nothing else does).
func move_set_pos(p: Vector3) -> void:
	velocity = (_flat(p) - _flat(global_position)).normalized() * 12.0
	super.move_set_pos(p)


# --- The arena ----------------------------------------------------------------------------------------------

## Phase 3's Knell: with the first toll the flock sets out, and crosses between two rings.
func _tolled(k: int) -> void:
	if phase >= 3 and k == 1:
		var m := _flock(1, Tuning.KB_KNELL_GAP * 0.94)
		m.silent = true
		moves.start(m, self, target, 1.0, false)


## The ground goes bad at `at` for a while.
func sour(at: Vector3) -> void:
	while _rot.size() >= ROT_MAX:
		_drop_rot()
	var h := FloorHazard.toxic_pool(_clamp_in_arena(at, ROT_SIZE), ROT_SIZE, ROT_LIFE + 1.0, mode)
	move_add_piece(h)
	_rot.append([h, ROT_LIFE])


func _drop_rot() -> void:
	var old: Array = _rot.pop_front()
	if is_instance_valid(old[0]):
		old[0].queue_free()


## The room's own: patches that crawl after it and round it, through every opening.
func _tick_creeps(delta: float) -> void:
	var open := is_open()
	if stage in [Stage.KNELL, Stage.ROAR]:
		while not creeps.is_empty():
			_end_creep(0)
		_was_open = open
		_creep_t = 1.0
		return
	if open and not _was_open:
		if creeps.size() >= CREEPS[phase]:
			_end_creep(0)
		_creep_t = 0.0
	_was_open = open
	_creep_t -= delta * room_pace()
	if _creep_t <= 0.0 and creeps.size() < CREEPS[phase]:
		_well_up()
		_creep_t = 1.5
	for i in range(creeps.size() - 1, -1, -1):
		var c := creeps[i]
		if c.mark > 0.0:
			c.mark -= delta
			if c.mark <= 0.0:
				_sour_creep(c)
			continue
		if not is_instance_valid(c.node) or c.node.is_queued_for_deletion():
			creeps.remove_at(i)
			continue
		var h: FloorHazard = c.node
		if h.is_inside_tree():
			h.advance(delta)
			var near: bool = _flat(c.at).distance_to(_flat(global_position)) < _creep_ring() + 1.0
			if near:
				c.a = wrapf(c.a + c.way * CREEP_SPEED * room_pace() * delta / _creep_ring(), -PI, PI)
			c.at = (c.at as Vector3).move_toward(_creep_spot(c.a), (CREEP_SPEED if near else CREEP_FOLLOW) * 1.2 * room_pace() * delta)
			h.global_position = c.at


## They go round it where you stand to hit it.
func _creep_ring() -> float:
	return (body_radius + 0.5 + hit_radius()) * 0.5 + 0.5


func _creep_spot(a: float) -> Vector3:
	return _clamp_in_arena(global_position + Vector3(sin(a), 0, cos(a)) * _creep_ring(), CREEP_SIZE)


## A new one: beside you, round the ram, coming your way; the second goes in on the other side.
func _well_up() -> void:
	var d := _dir_to_target()
	var way: float = 1.0 if creeps.is_empty() and rng.randf() < 0.5 else (-1.0 if creeps.is_empty() else creeps[0].way)
	var a := atan2(d.x, d.z) - way * CREEP_BESIDE
	if not creeps.is_empty() and absf(wrapf(a - creeps[0].a, -PI, PI)) < 1.6:
		a = creeps[0].a + PI
	var at := _creep_spot(a)
	_creep_n += 1
	var c := {"id": _creep_n, "at": at, "a": wrapf(a, -PI, PI), "way": way, "mark": CREEP_MARK, "node": null}
	if is_inside_tree():
		c.ring = AttackTelegraph.circle(get_parent(), at, CREEP_SIZE, CREEP_MARK)
		Sfx.play("toxic_bubble", at, -2.0, 0.7)
	creeps.append(c)


func _sour_creep(c: Dictionary) -> void:
	var h := FloorHazard.toxic_pool(c.at, CREEP_SIZE, CREEP_LIFE, mode, overload)
	h.ready.connect(h.set_physics_process.bind(false))   # driven here
	c.node = h
	move_add_piece(h)


## It sinks away where it is, harmless while it does; `now`: it is simply gone.
func _end_creep(i: int, now := false) -> void:
	var c := creeps[i]
	creeps.remove_at(i)
	if is_instance_valid(c.get("ring")):
		c.ring.queue_free()
	if not is_instance_valid(c.node):
		return
	var h: FloorHazard = c.node
	if now or not h.is_inside_tree():
		h.queue_free()
		return
	h.lifetime = h._life + FloorHazard.POOL_SINK   # its last second is drawn sinking (`_process`)
	var tw := h.create_tween()
	tw.tween_property(h, "_life", h.lifetime, FloorHazard.POOL_SINK)
	tw.tween_callback(h.queue_free)


func _tick_arena(delta: float) -> void:
	_tick_creeps(delta)
	for r in _rot:
		r[1] -= delta
	while not _rot.is_empty() and _rot[0][1] <= 0.0:
		_drop_rot()
	if phase < 2 or stage != Stage.IDLE:
		_trod = Vector3.INF
	elif _trod == Vector3.INF:
		_trod = _flat(global_position)
	elif _trod.distance_to(_flat(global_position)) > ROT_STEP:
		sour(_trod)
		_trod = _flat(global_position)


func clear_arena() -> void:
	super.clear_arena()
	while not _rot.is_empty():
		_drop_rot()
	while not creeps.is_empty():
		_end_creep(0, true)
	_creep_t = CREEP_FIRST
	_was_open = false
	_trod = Vector3.INF
