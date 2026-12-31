class_name Tolmarrow
extends Knellborn
## Tolmarrow, the Drowned Bell (step 427, PLAN-knellborn; GDD 18): the Knellborn under the Drowned Spire, a colossal hermit crab that took its piece of
## the great bell for a shell. Water, with the storm of the serpent above it. A closed square hall, 30 x 30.
##   CLAW SLAM  (close) a wide red cone; the claw sticks in the stone: a short opening
##   BELL ROLL  its signature: tucks in and rolls three lanes, wall to wall, each aimed where you are then; it ends overturned: the long opening
##   BELL BLOW  (step 668) scuttles to the nearest of the hall's six bells and strikes it: a ring over the whole floor, then its claw is numb
##   GEYSERS, CROSS, STORM GRID  the Leviathan's, by its own hand
## The room (GDD 18 "The boss arena standard", step 668): six great bells hang round the walls and toll by themselves from the start, each a red ring to
## jump or walk out of; when it goes down, the nearest one tolls. A roll that ends at a bell rings it. Strike a bell while the crab is beside it and
## its break gauge fills. They are its own (`_hang_bells`), so a Fault's hall has them too.
## Phase 2 "High Water": the hall floods along its walls, rings come in pairs, and a roll rings off each wall it hits. Phase 3 "The Drowned
## Peal": rolls leave deep water behind, and while it tolls the storm comes down: ring, tile, ring.

const PHASES := ["", "The Tolling", "High Water", "The Drowned Peal"]
const ROTATION := [[], ["slam", "bell", "roll", "slam", "geysers", "cross", "roll", "knell"],
	["cross", "slam", "roll", "echo", "bell", "storm", "geysers", "roll", "echo"],
	["roll", "storm", "bell", "echo", "slam", "geysers", "roll", "cross", "echo", "knell"]]
const SLAM_RADIUS := 9.0
const SLAM_ANGLE := 100.0
const SLAM_STUCK := 2.6
const TILE := 6.0
const FLOOD_DEPTH := 2.6
const POOL_LIFE := 10.0
const POOL_MAX := 6
const HUB := 1.12        # of its model scale: how high the middle of the bell is (it turns round that)

## The hall's bells: where they hang, in shares of the hall's half-size, in the order they toll (round the walls; the one three on hangs across from it).
## None on the near wall: the door, and the camera's side.
const BELL_SPOTS := [Vector2(-1, -0.43), Vector2(-0.45, -1), Vector2(0.45, -1), Vector2(1, -0.43), Vector2(1, 0.43), Vector2(-1, 0.43)]
const BELL_IN := 1.4                       # m in from the wall
const BELL_COL := Color(0.95, 0.3, 0.2)    # their rings: red and in tongues, where the Knell's are gold and whole
const BELL_STROKES := 18
# The room's own tolls (their pace in a topple is Tuning.BOSS_TOPPLE_PACE).
const BELL_FIRST := 3.0                    # s into the fight
const BELL_REST := [6.0, 6.0, 5.2, 4.5]    # s from one toll to the next, by phase
const BELL_PAIR := 0.9                     # from phase 2 the bell across the hall follows this much later
const BELL_WARN := 0.9
const BELL_SPEED := 7.0
const BELL_REACH := 12.5                   # m: short of the far side, so you can walk out of it
const BELL_SHARE := 0.08                   # of max HP (x the mode, as every hazard)
const BELL_MOST := 2                       # rings of the room's out at once
# He strikes one.
const BELL_STAND := 3.4                    # m from it as he swings
const BELL_RUN := 9.0                      # m/s on the way
const BELL_CLAW_TELL := 0.9
const BELL_NUMB := 2.6                     # s the claw is numb: open
const BELL_ROLL_REACH := 4.6               # a roll that ends this near one rings it
# You strike one.
const BELL_NEAR := 7.0                     # m: he is beside it
const BELL_GAUGE := 0.22                   # of a full break gauge
const BELL_SLEEP := 12.0                   # s before the same bell can do it again

var bells: Array[HallBell] = []
var bells_struck := 0                      # by a player, with him beside them (tests, the bot)
var tolls := 0                             # of the room's own
var _rings: Array[LowRing] = []
var _bell_t := BELL_FIRST
var _bell_i := 0
var _pair := -1                            # the bell that follows
var _pair_t := 0.0
var _was_open := false
var flooded := false
var _flood: Array = []
var _waters: Array = []    # [hazard, seconds left]
var _angle := 0.0         # how far the bell has turned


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
		["bell_blow", "tell"]: return "tm_raise"
		["bell_blow", "strike"]: return "tm_slam"
		["bell_blow", "recover"]: return "tm_stuck"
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
	if m.id == "bell_blow":
		return "CLAW NUMB"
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
		"bell": return BellBlow.new() if not bells.is_empty() else _geysers()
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
		var bell := (who as Tolmarrow).rolled_into(to) if who is Tolmarrow else -1
		if i < lanes - 1:   # the last leaves it on its back: the room answers that itself
			if bell >= 0:
				(who as Tolmarrow).bell_answers(bell, 0.35)
			elif who.phase >= 2:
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
	_tick_bells(delta)
	_tick_turn(delta)


func clear_arena() -> void:
	super.clear_arena()
	for n in _rings + bells:
		if is_instance_valid(n):
			n.queue_free()
	_rings.clear()
	bells.clear()
	while not _waters.is_empty():
		_drop_pool()
	for h in _flood:
		if is_instance_valid(h):
			h.queue_free()
	_flood.clear()
	flooded = false


# --- The hall's bells ---------------------------------------------------------------------------------------

func _hang_bells() -> void:
	if not bells.is_empty() or not is_inside_tree():
		return
	for i in BELL_SPOTS.size():
		var b := HallBell.make(i, bell_at(i), -_wall_way(i), BELL_IN)
		b.struck.connect(_on_bell_struck)
		move_add_piece(b)
		bells.append(b)


## From the hall towards the wall bell `i` hangs on.
func _wall_way(i: int) -> Vector3:
	var s: Vector2 = BELL_SPOTS[i]
	return Vector3(signf(s.x), 0, 0) if absf(s.x) >= 1.0 else Vector3(0, 0, signf(s.y))


func bell_at(i: int) -> Vector3:
	return center + Vector3(BELL_SPOTS[i].x * arena_half.x, 0, BELL_SPOTS[i].y * arena_half.y) - _wall_way(i) * BELL_IN


func near_bell(p: Vector3) -> int:
	var best := 0
	for i in BELL_SPOTS.size():
		if bell_at(i).distance_to(_flat(p)) < bell_at(best).distance_to(_flat(p)):
			best = i
	return best


## The bell a roll that ended at `to` ran into, swinging from it; -1 for none.
func rolled_into(to: Vector3) -> int:
	if bells.is_empty():
		return -1
	var i := near_bell(to)
	if bell_at(i).distance_to(_flat(to)) > BELL_ROLL_REACH:
		return -1
	bells[i].toll(true)
	return i


## It hit bell `i`: a ring over the whole floor. From phase 2 the bell across the hall answers after it, with its own warning.
func bell_answers(i: int, tell := 0.05) -> void:
	_bell_ring(i, tell)
	if phase >= 2:
		_bell_ring((i + 3) % BELL_SPOTS.size(), tell + BELL_PAIR + BELL_WARN)
	_pair = -1
	_bell_t = maxf(_bell_t, float(BELL_REST[phase]))


func _bell_ring(i: int, tell: float) -> void:
	var r := RingVolley.new(1, element, tell)
	r.id = "bell_ring"
	r.silent = true
	r.centre = bell_at(i)
	r.col = BELL_COL
	r.strokes = BELL_STROKES
	moves.start(r, self, target, 1.0, false)
	if tell > 0.1:
		bells[i].swing_up(tell)
	else:
		bells[i].toll(true)


## The room's clock: a bell tolls every BELL_REST s, round the walls; when it goes down the nearest one tolls at once (its fall shakes it). They hold their
## peace in a Knell and a roar, which have rings of their own, and while a ring he struck himself is out.
func _tick_bells(delta: float) -> void:
	_hang_bells()
	for r in _rings:
		if is_instance_valid(r) and not r.is_queued_for_deletion():
			var before := r.radius()
			r.advance(delta, room_pace())
			if before < 0.0 and r.radius() >= 0.0:
				bells[r.get_meta(&"bell")].toll()
	_rings = _rings.filter(func(r): return is_instance_valid(r) and not r.is_queued_for_deletion())
	for b in bells:
		b.rest = maxf(b.rest - delta, 0.0)
		b.offered = _would_shake(b.index)
	var open := is_open()
	var fell := open and not _was_open
	_was_open = open
	if stage in [Stage.KNELL, Stage.ROAR]:
		_pair = -1
		_bell_t = maxf(_bell_t, 1.5)
		return
	if fell and not _struck_ring_out():
		_pair = -1
		_toll(near_bell(global_position))
		return
	_bell_t -= delta * room_pace()
	if _pair >= 0:
		_pair_t -= delta * room_pace()
		if _pair_t <= 0.0:
			_send_ring(_pair)
			_pair = -1
	elif _bell_t <= 0.0 and _rings.size() < BELL_MOST and not _struck_ring_out():
		_toll(_bell_i)
		_bell_i = (_bell_i + 1) % BELL_SPOTS.size()


func _struck_ring_out() -> bool:
	return moves.running.any(func(m): return m.id == "bell_ring")


func _toll(i: int) -> void:
	_send_ring(i)
	_bell_t = float(BELL_REST[phase])
	if phase >= 2:
		_pair = (i + 3) % BELL_SPOTS.size()
		_pair_t = BELL_PAIR


func _send_ring(i: int) -> void:
	tolls += 1
	var r := LowRing.new()
	r.driven = true
	r.mode = mode
	r.reach = BELL_REACH
	r.warn = BELL_WARN
	r.warn_pace = room_pace()
	r.speed = BELL_SPEED
	r.share = BELL_SHARE
	r.col = BELL_COL
	r.strokes = BELL_STROKES
	r.position = bell_at(i)
	r.set_meta(&"bell", i)
	move_add_piece(r)
	_rings.append(r)
	bells[i].swing_up(BELL_WARN / r.warn_pace)


## A blow of yours on bell `i` would shake it now: it is beside it, awake, and its gauge can fill.
func _would_shake(i: int) -> bool:
	return bells[i].rest <= 0.0 and not is_dead() and stage in [Stage.IDLE, Stage.MOVE] and pressure.gauge_open() \
		and bell_at(i).distance_to(_flat(global_position)) <= BELL_NEAR


func _on_bell_struck(i: int) -> void:
	var shook := _would_shake(i)
	bells[i].answer(shook)
	if not shook:
		return
	bells_struck += 1
	bells[i].rest = BELL_SLEEP
	break_gauge += break_max * BELL_GAUGE
	if is_inside_tree():
		popup_text("Shaken!", GOLD)
		get_tree().call_group("camera_rig", "add_trauma", 0.25)


func _rushing() -> bool:
	return super._rushing() or (_cur is BellBlow and (_cur as BellBlow).running())


func _tick_move(delta: float) -> void:
	if _cur is BellBlow and not _cur.is_open():
		_turn_to((_cur as BellBlow).mark(), delta, 9.0)
		return
	super._tick_move(delta)


# --- The bell turning ---------------------------------------------------------------------------------------

## How it lies when it is overturned: tipped back this far, so the rim and the shoulder of the shell are on the floor and the legs in the air before it.
const LIE := 1.72
const FALL_TIME := 0.34          # s from tipping to the floor: it comes down hard
const ROCK := 0.42               # rad of the first rock after it lands; each after it is smaller
const TUCK_ARMS := 0.42          # its claws drawn into the shell to roll
## The shell on the Hips joint, as the sculpt has it (tools/blender/monsters_knell.py `tolmarrow`): its lip's middle, and tipped back.
const SHELL_AT := Vector3(0, -0.1, 0.1)
const SHELL_TIP := deg_to_rad(9.0)

var _over_t := -1.0       # seconds since it went over; -1 on its feet
var _fell_from := 0.0
var _landed := false
var _on_shell := 0.0      # 0 its legs carry it .. 1 its shell does


## Rolling, it turns by the metres it has run; overturned or toppled it falls on its back and rocks there; else it stands.
func _tick_turn(delta: float) -> void:
	var roll := _cur is LaneRush and _cur.id == "bell_roll"   # a borrowed Drive is run on its feet
	var rolling := roll and _cur.is_running() and not _cur.is_open()
	_on_shell = move_toward(_on_shell, 1.0 if rolling else 0.0, delta * 5.0)
	if rolling:
		_over_t = -1.0
		_angle = (_cur as LaneRush).ran / (HUB * model_scale())
		return
	if stage == Stage.TOPPLED or (roll and _cur.is_open()):
		if _over_t < 0.0:
			_over_t = 0.0
			_landed = false
			_fell_from = -LIE + wrapf(_angle + LIE, -PI, PI)   # the short way round to lying on its back
		_over_t += delta
		_angle = lying(_over_t, _fell_from)
		if _over_t >= FALL_TIME and not _landed:
			_landed = true
			_thump()
		return
	_over_t = -1.0
	_angle = lerp_angle(wrapf(_angle, -PI, PI), 0.0, MoveFeel.smooth(9.0, delta))


## Its angle `t` seconds after it went over from `start`: down faster and faster, then a rock towards its crown that dies away, and never quite still
## while the legs kick.
static func lying(t: float, start: float) -> float:
	if t < FALL_TIME:
		var k := t / FALL_TIME
		return lerpf(start, -LIE, k * k)
	var u := t - FALL_TIME
	return -LIE - ROCK * exp(-1.5 * u) * absf(sin(u * 4.2)) - 0.07 * (0.5 - 0.5 * cos(u * 5.0))


func _thump() -> void:
	if not is_inside_tree():
		return
	Sfx.play("lev_crash", global_position, 0.0, 0.7)
	Sfx.play("bell_hit", global_position + Vector3(0, 1.0, 0), 2.0, 0.6)
	ImpactFx.burst(get_parent(), global_position - forward() * 1.8 + Vector3(0, 0.3, 0), Vector3.UP, Color(0.7, 0.8, 0.8), 14)
	get_tree().call_group("camera_rig", "add_trauma", 0.3)


func _process(delta: float) -> void:
	super._process(delta)
	if model == null or is_dead():
		return
	_pose_shell()


## The whole model hangs under `body_mesh`, so that is what turns: CreatureModel writes its own `rotation` every frame, which undid a turn put on the
## model itself (step 668: it stood upright, up in the air, where it should have lain on its back).
func _pose_shell() -> void:
	for i in model.arms.size():
		model.arms[i].scale = Vector3.ONE * lerpf(1.0, TUCK_ARMS, _on_shell)
	var hang := Transform3D(Basis.IDENTITY, Vector3(0, _body_height * 0.5, 0))
	var at := turned(_angle, model_scale())
	var low := shell_low(at * hang * model.transform * model.hips.transform * Transform3D(Basis(Vector3.RIGHT, SHELL_TIP), SHELL_AT))
	at.origin.y -= low * maxf(_on_shell, smoothstep(0.2, 1.2, absf(wrapf(_angle, -PI, PI))))
	body_mesh.transform = at * hang


## Turned by `angle` about the middle of its bell, forward (its front goes down first), before it is set on the floor.
static func turned(angle: float, size: float) -> Transform3D:
	var b := Basis(Vector3.RIGHT, -angle)
	var hub := Vector3(0, HUB * size, 0)
	return Transform3D(b, hub - b * hub)


## The lowest point of the shell (its outline spun round) in the space `x` puts it in.
static func shell_low(x: Transform3D) -> float:
	var out := INF
	var across := Vector2(x.basis.x.y, x.basis.z.y).length()
	for i in 10:   # the outside, crown to lip
		out = minf(out, x.origin.y + x.basis.y.y * BellKit.OUTLINE[i][1] - across * BellKit.OUTLINE[i][0])
	return out


func _on_died() -> void:
	if model:
		_angle = 0.0
		_on_shell = 0.0
		_pose_shell()
	super._on_died()
