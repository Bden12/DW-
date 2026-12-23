class_name Tolmarrow
extends Knellborn
## Tolmarrow, the Drowned Bell (step 427, PLAN-knellborn; GDD 18): the Knellborn under the Drowned Spire, a colossal hermit crab that took its piece of
## the great bell for a shell. Water, with the storm of the serpent above it. A closed square hall, 30 x 30.
##   CLAW SLAM  (close) a wide red cone; the claw sticks in the stone: a short opening
##   BELL ROLL  its signature: tucks in and rolls three lanes, wall to wall, each aimed where you are then; it ends overturned: the long opening
##   GEYSERS, CROSS, STORM GRID  the Leviathan's, by its own hand
## Phase 2 "High Water": the hall floods along its walls, rings come in pairs, and a roll rings off each wall it hits. Phase 3 "The Drowned
## Peal": rolls leave deep water behind, and while it tolls the storm comes down: ring, tile, ring.

const PHASES := ["", "The Tolling", "High Water", "The Drowned Peal"]
const ROTATION := [[], ["slam", "geysers", "roll", "slam", "cross", "roll", "knell"],
	["cross", "slam", "roll", "echo", "storm", "geysers", "roll", "echo"],
	["roll", "storm", "slam", "echo", "geysers", "roll", "cross", "echo", "knell"]]
const SLAM_RADIUS := 9.0
const SLAM_ANGLE := 100.0
const SLAM_STUCK := 2.6
const TILE := 6.0
const FLOOD_DEPTH := 2.6
const POOL_LIFE := 10.0
const POOL_MAX := 6
const HUB := 1.12        # of its model scale: how high the middle of the bell is (it turns round that)

var flooded := false
var _flood: Array = []
var _waters: Array = []    # [hazard, seconds left]
var _angle := 0.0         # how far the bell has turned
var _angle_goal := 0.0


func rotation_of(p: int) -> Array:
	return ROTATION[p]


func phase_name() -> String:
	return PHASES[phase]


func clip(move: String, beat: String) -> String:
	match [move, beat]:
		["slam", "tell"]: return "tm_raise"
		["slam", "strike"]: return "tm_slam"
		["slam", "recover"]: return "tm_stuck"
		["bell_roll", "tell"], ["bell_roll", "strike"]: return "tm_tuck"
		["bell_roll", "recover"]: return "tm_flail"
		# Bellwether's Drive, as a crab does it: claw first, and the claw stays in the wall.
		["drive", "tell"]: return "tm_raise"
		["drive", "strike"]: return "tm_call"
		["drive", "recover"]: return "tm_stuck"
		["hammerfall", "tell"]: return "tm_raise"
		["hammerfall", "strike"]: return "tm_pound"
		["hammerfall", "recover"]: return "tm_stuck"
		["resound", "tell"]: return "tm_call"   # Vesper's, as a crab does it: the claw beats its own bell (step 445)
		["resound", "strike"]: return "tm_toll"
		["resound", "recover"]: return "tm_flail"
		["", "ready"]: return "tm_ready"
		["", "roar"]: return "tm_roar"
		["", "knell"]: return "tm_tuck"
		["", "toll"]: return "tm_toll"
		["", "topple"]: return "tm_flail"
		["", "up"]: return "tm_up"
	return "tm_call" if beat == "tell" else ""


func open_text(m: BossMove) -> String:
	return "CLAW STUCK" if m.id in ["slam", "drive", "hammerfall"] else "OVERTURNED"


func make_move(which: String) -> BossMove:
	match which:
		"slam":
			# Out of the claw's reach it sends water instead.
			if is_instance_valid(target) and _flat(target.global_position).distance_to(_flat(global_position)) > SLAM_RADIUS + 2.0:
				return _geysers()
			return _claw_slam()
		"roll": return Tolmarrow.bell_roll(self, Tuning.KB_ROLL_LANES)
		"geysers": return _geysers()
		"cross": return _cross()
		"storm": return _storm(2.2)
	return null


# --- Moves -------------------------------------------------------------------------------------------------

## The signature, for itself and for a sibling that rings back.
static func bell_roll(who: Knellborn, lanes: int) -> LaneRush:
	var m := LaneRush.new("bell_roll", Enums.Element.WATER)
	m.legs = lanes
	if who.is_inside_tree():
		m.leg_started.connect(func(_i, _d): Sfx.play("bell_hit", who.global_position + Vector3(0, 1.5, 0), 0.0, 0.7))
	m.on_leg = func(i: int, from: Vector3, to: Vector3) -> void:
		if who.is_inside_tree():
			Sfx.play("bell_hit", to + Vector3(0, 1.5, 0), 5.0, 0.55)
			who.get_tree().call_group("camera_rig", "add_trauma", 0.35)
			ImpactFx.burst(who.get_parent(), to + Vector3(0, 0.6, 0), Vector3.UP, Color(0.75, 0.85, 0.85), 12)
		if who.phase >= 2 and i < lanes - 1:
			who.send_rings(1, to, 0.35)
		if who is Tolmarrow and who.phase >= 3:
			(who as Tolmarrow)._leave_water(from, to)
	return m


func _claw_slam() -> PatternMove:
	var m := PatternMove.new("slam", Enums.Element.WATER)
	m.opening = SLAM_STUCK
	m.shot({"tell": 0.95, "shape": "cone", "r": SLAM_RADIUS, "ang": SLAM_ANGLE, "blow": 2.9,
		"aim": func(s):
			s.pos = _flat(global_position)
			s.dir = _dir_to_target(),
		"fx": func(s):
			var at: Vector3 = s.pos + s.dir * 4.0
			Sfx.play("lev_crash", at, 2.0, 0.85)
			ImpactFx.burst(get_parent(), at + Vector3(0, 0.3, 0), Vector3.UP, Color(0.7, 0.8, 0.8), 14)
			get_tree().call_group("camera_rig", "add_trauma", 0.35)})
	return m


## Vents along a line that runs at you, then bends to where you go.
func _geysers() -> PatternMove:
	var m := PatternMove.new("geysers", Enums.Element.WATER)
	m.opening = 0.0
	var st := {"pos": _flat(global_position), "dir": _dir_to_target()}
	var n := 7 + phase
	for i in n:
		m.shot({"at": 0.24 * i, "tell": 0.9, "r": 2.5, "blow": 1.9,
			"aim": func(s):
				if i >= 2 and is_instance_valid(target):
					var want: Vector3 = _flat(target.global_position) - st.pos
					if want.length() > 0.1:
						st.dir = (st.dir as Vector3).slerp(want.normalized(), 0.6).normalized() if (st.dir as Vector3).dot(want.normalized()) > -0.95 else want.normalized()
				st.pos = _clamp_in_arena(st.pos + st.dir * 3.2, 1.2)
				s.pos = st.pos,
			"fx": func(s):
				Sfx.play("water_jet", s.pos, -2.0, 0.9)
				_spout(s.pos)})
	return m


## Two long arms of water crossing where you stand; from phase 2 a second, turned pair behind them.
func _cross() -> PatternMove:
	var m := PatternMove.new("cross", Enums.Element.WATER)
	var span := maxf(arena_half.x, arena_half.y) * 3.0
	for pair in (1 if phase < 2 else 2):
		for arm in 2:
			var turn := PI * 0.25 * pair + PI * 0.5 * arm
			m.shot({"at": 1.0 * pair + 0.3 * arm, "tell": 1.2, "shape": "line", "len": span, "w": 4.4, "blow": 2.4,
				"aim": func(s):
					var at := _flat(target.global_position) if is_instance_valid(target) else center
					s.dir = Vector3.FORWARD.rotated(Vector3.UP, turn)
					s.pos = at - s.dir * span * 0.5,
				"fx": func(_s):
					Sfx.play("lev_crash", center, 0.0, 0.9)
					get_tree().call_group("camera_rig", "add_trauma", 0.25)})
	return m


## The storm grid: 6 m tiles, all struck but the blue ones (one always near each player).
func _storm(warn: float) -> PatternMove:
	var m := PatternMove.new("storm", Enums.Element.THUNDER)
	m.shot({"tell": warn, "shape": "tiles", "size": TILE, "tiles": [], "safe": [], "blow": 3.2,
		"aim": func(s):
			s.tiles = tiles()
			s.safe = SpireLeviathan.pick_safe_tiles(s.tiles.duplicate(), 6 if bell_broken else 4,
				move_players().map(func(p): return p.global_position), rng),
		"fx": func(_s):
			Sfx.play("status_shock", center, 6.0, 0.5)
			get_tree().call_group("camera_rig", "add_trauma", 0.4)})
	return m


func tiles() -> Array:
	var out: Array = []
	var nx := roundi(arena_half.x * 2.0 / TILE)
	var nz := roundi(arena_half.y * 2.0 / TILE)
	for ix in nx:
		for iz in nz:
			out.append(center + Vector3((ix - (nx - 1) * 0.5) * TILE, 0, (iz - (nz - 1) * 0.5) * TILE))
	return out


func _dir_to_target() -> Vector3:
	var d := _flat(target.global_position) - _flat(global_position) if is_instance_valid(target) else forward()
	d.y = 0.0
	return d.normalized() if d.length() > 0.1 else Vector3.FORWARD


func _spout(at: Vector3) -> void:
	var fx := GroundFx.spray(1.6, 9.0, 26)
	get_parent().add_child(fx)
	fx.global_position = at + Vector3(0, 0.1, 0)
	get_tree().create_timer(1.4, false).timeout.connect(fx.queue_free)


# --- The arena ----------------------------------------------------------------------------------------------

func _phase_began() -> void:
	if phase == 2:
		_rise_water()


## Phase 3's Knell: with the first toll the storm grid lights, and lands between two rings.
func _tolled(k: int) -> void:
	if phase >= 3 and k == 1:
		var m := _storm(Tuning.KB_KNELL_GAP * 0.94)
		m.silent = true
		moves.start(m, self, target, 1.0, false)


func _rise_water() -> void:
	if flooded or not is_inside_tree():
		return
	flooded = true
	var hx := arena_half.x
	var hz := arena_half.y
	for spec in [[Vector3(0, 0, -hz + FLOOD_DEPTH * 0.5), Vector2(hx * 2.0, FLOOD_DEPTH)], [Vector3(0, 0, hz - FLOOD_DEPTH * 0.5), Vector2(hx * 2.0, FLOOD_DEPTH)],
			[Vector3(-hx + FLOOD_DEPTH * 0.5, 0, 0), Vector2(FLOOD_DEPTH, (hz - FLOOD_DEPTH) * 2.0)],
			[Vector3(hx - FLOOD_DEPTH * 0.5, 0, 0), Vector2(FLOOD_DEPTH, (hz - FLOOD_DEPTH) * 2.0)]]:
		var h := FloorHazard.make(FloorHazard.Kind.MIRE, center + spec[0], spec[1], 0.0, mode)
		move_add_piece(h)
		_flood.append(h)


## Deep water along a lane it rolled: three pools, gone after a while.
func _leave_water(from: Vector3, to: Vector3) -> void:
	for f in [0.25, 0.5, 0.75]:
		while _waters.size() >= POOL_MAX:
			_drop_pool()
		var h := FloorHazard.make(FloorHazard.Kind.MIRE, _clamp_in_arena(from.lerp(to, f), 2.0), Vector2(3.6, 3.6), 0.0, mode)
		move_add_piece(h)
		_waters.append([h, POOL_LIFE])


func _drop_pool() -> void:
	var old: Array = _waters.pop_front()
	if is_instance_valid(old[0]):
		old[0].queue_free()


func _tick_arena(delta: float) -> void:
	for p in _waters:
		p[1] -= delta
	while not _waters.is_empty() and _waters[0][1] <= 0.0:
		_drop_pool()
	_tick_turn(delta)


func clear_arena() -> void:
	super.clear_arena()
	while not _waters.is_empty():
		_drop_pool()
	for h in _flood:
		if is_instance_valid(h):
			h.queue_free()
	_flood.clear()
	flooded = false


# --- The bell turning ---------------------------------------------------------------------------------------

## Rolling, it turns by the metres it has run; overturned or toppled it lies on its crown; else it stands.
func _tick_turn(delta: float) -> void:
	var roll := _cur is LaneRush and _cur.id == "bell_roll"   # a borrowed Drive is run on its feet
	var rolling := roll and _cur.is_running() and not _cur.is_open()
	if rolling:
		_angle = (_cur as LaneRush).ran / (HUB * model_scale())
		return
	var over := stage == Stage.TOPPLED or (roll and _cur.is_open())
	_angle_goal = PI if over else 0.0
	_angle = lerp_angle(_angle, _angle_goal, MoveFeel.smooth(9.0, delta))


func _process(delta: float) -> void:
	super._process(delta)
	if model == null or is_dead():
		return
	model.transform = turned(_angle, model_scale())


## The model turned by `angle` about the middle of its bell, forward (its front goes down first).
static func turned(angle: float, size: float) -> Transform3D:
	var b := Basis(Vector3.RIGHT, -angle)
	var hub := Vector3(0, HUB * size, 0)
	return Transform3D(b * Basis.from_scale(Vector3.ONE * size), hub - b * hub)


func _on_died() -> void:
	if model:
		model.transform = turned(0.0, model_scale())
	super._on_died()
