class_name SpecimenZero
extends Enemy
## Boss of the Crucible (step 247, plan row R3-16; GDD 18, PLAN-region3 "Bosses"): the lab's first success,
## a huge grafted creature locked in a containment harness mech, in arena M under the atrium. Its loop:
##   FLARE: the harness's core flares, the beam's start lies red on the floor and the gap ring shows blue (the tell) →
##   SWEEP: a clock-hand beam from its shoulders, two turns: the first LOW (jump it), the second TALL with a radial
##          gap (stand at the gap ring's distance; the blue ring marks it from the tell on) →
##   VENT:  the harness overheats; vents open and the creature's core is bare for Tuning.SZ_VENT[phase] s
##          (the opening its own move makes: x OPEN_MULT, break gauge x2, the array in reach from every side).
## Second string: COIL (a red lane toward you) → LUNGE along it (its own stage, never a teleport) → a slam circle
## that leaves a shock puddle. A lunge that hits nobody PINs its arm in the floor (a short opening).
## Break gauge: damage fills it (x2 while open), full at BREAK_SHARE of max HP, BREAK_GROWTH more each time;
## full, it is TOPPLED for TOPPLE_TIME s.
## Emitter array: Tuning.SZ_ARRAY_SHARE of max HP, hit from behind (REAR_ARC) or while open. Broken: no full
## sweeps (a short low ARC toward you instead, then the same vent), and the phase-2 puzzle runs on the arena's
## own emitter (south wall) instead of the sweep.
## Phases (PHASE_HP): 1 Containment (learn sweep, vent, lunge); 2 Breach (a roar: coolant channels crack the floor
## into four platforms, two rail platforms cross them, four prisms ring the arena: a sweep that crosses a prism bends
## along its facing, and a beam that reaches the coolant receiver floods the harness: a LONG_VENT, the biggest
## opening of the fight). Phase 3 Meltdown (step 258, R3-17): it tears free of the harness: feral (a faster dash,
## shorter gaps, Burn on every blow, the tells unchanged), and every hazard of the Crucible at once: the coolant vents
## stay, the reactor lasers cross the floor (paused while its own beam is up, so one beam reaches you at a time) and
## conveyor belts in the quarters drag toward the coolant channels. Its vent still opens after each sweep.
## Elite gates (playtest 3 E5, Step 292; GDD 18): at 75% of max HP a blue shell (Immune) while Tuning.SZ_GATE1 Elites live,
## and it heals 1% max HP/s up to 90% (green motes); at 25% the shell returns with it STUNNED (slumped, no attacks of its
## own) and SZ_GATE2 Elites, no heal, while the arena's laser patterns (cross, rotating pair, closing box) run faster with
## shorter quiet gaps, each still warned by the rails and the floor line. When the last Elite falls: Tuning.SZ_STUN_OPEN s
## dazed and open (x OPEN_MULT), then the last phase with the patterns still running, slower.
## Repair drones (step 258): while the array is whole, Tuning.SZ_DRONE_COUNT drones fly in at each SZ_DRONE_STEP of max
## HP lost and tether to the harness (a red line) for SZ_DRONE_TETHER s; a tether that holds drains the break gauge by
## half. They are its puppets (their own brain is off: they never heal it), pay nothing, and leave with the array.

signal phase_changed(phase: int)
signal toppled_now
signal array_broken
signal receiver_hit
signal drones_called
## An elite gate began (1: 75%, heals; 2: 25%, stunned) / its elites all fell.
signal gate_began(n: int)
signal gate_ended(n: int)
## A telegraphed blow landed and missed the player it was aimed at (the balance run, GDD 09).
signal aimed_miss(player: Node, hit: Dictionary)

enum Stage { IDLE, FLARE, SWEEP, VENT, COIL, LUNGE, PINNED, TOPPLED, ROAR, LONG_VENT, RECOVER, STUNNED, DAZED }

const HALF := Vector2(17.5, 15.0)    # arena M: 7 x 6 cells of 5 m (x, z)
const WALL_MARGIN := 3.5
const START := Vector3(0, 0, 4.0)    # from the arena's middle: south of it, facing the way in (north)
const MODEL_SCALE := 2.2
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Containment", "Breach", "Meltdown"]
const MAX_PHASE := 3
const ATTACK_GAP := [1.4, 1.4, 1.1, 0.9]   # tighter than the Matriarch's (1.8 / 1.5 / 1.3)
const OPEN_MULT := 1.5
const BREAK_SHARE := 0.10
const BREAK_GROWTH := 1.25
const TOPPLE_TIME := 5.0
const ROAR_TIME := 1.6
const ROAR_PUSH := 7.0
const REAR_ARC := 140.0              # degrees behind it the array can be struck from
## The sweep: the beam starts at the harness and runs to the wall.
const SWEEP_TURN := 3.0              # one full turn (s): fast enough to jump even hugging it (LaserHazard.MIN_CROSS_SPEED)
const SWEEP_BEAT := 0.5              # between the low turn and the tall one (the beam rises)
const BEAM_FROM := 1.6               # the beam starts this far out (the body)
const BEAM_W := 0.25                 # half width of a beam's hit band (m), plus the body (LaserHazard.BODY_R)
const JUMP_CLEAR := 0.35             # feet this far above the ground clear the low beam (LaserHazard.LOW_H - BEAM_W)
const GAP_WIDTH := 2.8               # the tall turn's radial gap (m)
const GAP_RADII := [5.0, 8.5, 12.0]  # where the gap ring can lie, from the harness
const AHEAD := 0.7                   # the floor ghost shows the beam this far ahead (LaserHazard.AHEAD)
const ARC_HALF := 55.0               # array broken: the short arc's half angle (degrees), low
const ARC_TIME := 1.1
const ARC_REACH := 14.0
## The lunge.
const LUNGE_LEN := 12.0
const LUNGE_TIME := 0.45
const LUNGE_WIDTH := 2.6
const SLAM_RADIUS := 3.4
const PUDDLE_RADIUS := 2.6
const PUDDLE_LIFE := 9.0
const CHAIN_BEAT := 0.35              # between two lunges of a chain: it tears its arm free
## Every slam spits sparks: circles round where it lands, the first where you stand, each leaving a small puddle.
const SPIT_RADIUS := 2.0
const SPIT_NEAR := 4.2               # from the slam's middle at least (past its own puddle) ..
const SPIT_FAR := 8.0                # .. and at most
const SPIT_PUDDLE := 1.6
const SPIT_LIFE := 6.0
const LUNGE_MIN := 7.0               # up close it charges through you and on: at least this far
## What each blow costs: a share of the boss's strength (the Matriarch's flop is 2.7), times Tuning.SZ_DMG_MULT (step 260:
## the owner wants it at least 20% above the Matriarch's blows, on top of D12's skill). Whether a hit is about a third of max HP is R3-17's boss_hits check.
const BLOWS := {"sweep": 2.4, "slam": 2.7, "lane": 2.0, "arc": 2.0, "spit": 1.8}
const ROTATION := [[], ["sweep", "lunge", "sweep", "lunge", "lunge"], ["lunge", "sweep", "lunge", "sweep"], ["lunge", "sweep"]]   # a new phase opens with the lunge: starting over at the sweep, a topple could keep it from ever coming
## Phase 2 (Breach): coolant channels on both axes, two rails across them, four prisms, the receiver, the emitter.
const CHANNEL_W := 3.6
const CHANNEL_STEP := 3.6
const RAIL_Y := 0.45                 # a rail's top (one step up); coolant never reaches above SAFE_ABOVE
const SAFE_ABOVE := 0.4
const PRISM_AT := [Vector3(-10, 0, -8), Vector3(10, 0, -8), Vector3(10, 0, 8), Vector3(-10, 0, 8)]   # NW NE SE SW
const PRISM_START := [2, 0, 0, 1]    # no path at first (S N N E); one blow on the north-east one, and every prism's leads to the receiver
const FIRST_PRISM := 1               # stands from phase 1, with the receiver: the fight's lesson, one blow away
const PREVIEW := 4.0                 # m of blue line on the floor from a prism that leads nowhere
const RECEIVER_AT := Vector3(17.0, 0, -8)    # the east wall, in line with the north prisms
const EMITTER_AT := Vector3(10, 0, 14.5)     # the south wall, firing north, in line with the east prisms (array broken)
const EMITTER_DIR := 0
const EMITTER_CYCLE := 8.0
const EMITTER_WARN := 0.9
const FLASH_TIME := 0.7
# Meltdown's floor (step 258): conveyor belts in the quarters, each dragging toward the north-south coolant channel.
const BELT_AT := [Vector3(-6, 0, -5), Vector3(6, 0, -5), Vector3(6, 0, 7), Vector3(-6, 0, 7)]
const BELT_SIZE := Vector2(6.0, 6.0)    # step 665 (was 4 x 4): most of a quarter moves, its corners stand still
const DRONE_FROM := [Vector3(-16, 4.5, -13), Vector3(16, 4.5, -13), Vector3(16, 4.5, 13), Vector3(-16, 4.5, 13)]
const DRONE_HOVER := 3.6             # a tethered drone hovers this high, DRONE_OFF from the harness
const DRONE_OFF := 3.2

var center := Vector3.ZERO
var phase: int = 1
var stage: Stage = Stage.IDLE
var break_gauge := 0.0
var break_max := 1.0
var topples := 0
var array_hp := 1.0
var array_max := 1.0
var is_array_broken := false
## Tests and tools: freeze the brain.
var hold := false
## Step 426, an Aether Fault's Warden: `gates` false leaves the elite gates out; twist &"phase2" starts it in the Breach.
var gates := true
var twist: StringName = &""
## Counters (tests and the bot).
var sweeps := 0
var low_hits := 0
var tall_hits := 0
var vents := 0
var long_vents := 0
var open_hits := 0
var lunges := 0
var pins := 0
var arcs := 0
var receiver_hits := 0
var emitter_shots := 0
var prism_turns := 0
var drone_calls := 0
var drones_killed := 0
var reseals := 0
var burns := 0
var feral := false
## The sweep now: low or tall, its angle (radians, 0 = +x), the gap ring's inner radius.
var low_turn := true
var beam_angle := 0.0
var gap_from := 8.5
var lunge_dir := Vector3.FORWARD
var lunge_to := Vector3.ZERO
## Phase 2's pieces (freed by clear_arena).
var relay: ZeroRelay
var rails: Array = []
var coolant: Array = []
var receiver: Node3D
var reactor: LaserHazard
var belts: Array = []
var line: ContainmentLine            # the room's own beam, from phase 1 (step 665)
## Live repair drones: {"e": Enemy, "from": Vector3, "t": seconds since called, "line": MeshInstance3D}.
var drones: Array = []
## E5: 0 → 1 → 2 gates begun (one-shot: healing back above a threshold never re-gates); the laser patterns of gate 2.
var gates_done := 0
var patterns: Array = []
var _pat_cur := 0
var _stun_anim := 0.0

var _anchored := false
var _stage_t := 0.0
var _attack_timer := 2.0
var _move_index := 0
var _turned := 0.0           # how far the beam has turned this turn (radians)
var _spin := 1.0             # +1 or -1
var _hit_this_turn := {}
var _fed_this_turn := {}
var _flood_due := false      # a prism beam reached the receiver: the sweep ends in a long vent
var _lunge_from := Vector3.ZERO
var _lunge_hit := false
var _lane_hit := {}
var _puddles: Array = []
var _beam: ArmBeam
var _gap_ring: MeshInstance3D
var _stage_len := 0.0        # how long this stage was meant to last
var _chain := 0              # lunges still to come in this string
var _spits: Array = []       # {"at": Vector3, "t": s until it lands}
var spits := 0
var _flashes: Array = []
var _emitter_t := EMITTER_CYCLE
var _emitter_warned := false
var _drones_counted := 0
var _drone_seq := 0
var _resealed := {}


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.SZ_HP_MULT
	stats.defense *= Tuning.SZ_DEF_MULT
	set_stats(stats)
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
	break_max = max_hp / Tuning.SZ_HP_MULT * BREAK_SHARE   # shares of the old HP: the tankier body doesn't stretch topples
	array_max = max_hp / Tuning.SZ_HP_MULT * Tuning.SZ_ARRAY_SHARE
	array_hp = array_max


func is_open() -> bool:
	return stage in [Stage.VENT, Stage.PINNED, Stage.TOPPLED, Stage.LONG_VENT, Stage.DAZED]


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	match stage:
		Stage.VENT: return "VENTING  ·  STRIKE NOW"
		Stage.LONG_VENT: return "HARNESS FLOODED  ·  STRIKE NOW"
		Stage.PINNED: return "ARM PINNED  ·  STRIKE NOW"
		Stage.DAZED: return "DAZED  ·  STRIKE NOW"
		Stage.TOPPLED: return "TOPPLED  ·  STRIKE NOW"
	return ""


func phase_name() -> String:
	return PHASE_NAMES[phase]


## Hard and above shorten the gaps, never the warnings (the Leviathan's scale).
func gap() -> float:
	return SpireLeviathan.mode_gap(ATTACK_GAP[phase], mode)


## The lunge's dash (s): faster once feral (Meltdown); the red lane's tell never shortens.
func dash_time() -> float:
	return LUNGE_TIME * (Tuning.SZ_FERAL_DASH if feral else 1.0)


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 2.0)


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	return Vector3(clampf(p.x, center.x - HALF.x + margin, center.x + HALF.x - margin), 0.0,
		clampf(p.z, center.z - HALF.y + margin, center.z + HALF.y - margin))


# --- Damage: the openings, the break gauge and the array ------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * OPEN_MULT if is_open() and not result.get("dot", false) else d


## Whether a hit from `from` reaches the array on its shoulders: from behind, or from anywhere while open.
func array_exposed(from: Node) -> bool:
	if is_open():
		return true
	if not (from is Node3D):
		return false
	var to: Vector3 = (from as Node3D).global_position - global_position
	to.y = 0.0
	return to.length() > 0.05 and _facing_angle(to) >= 180.0 - REAR_ARC * 0.5


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	var dot: bool = result.get("dot", false)
	if is_open() and stage != Stage.TOPPLED and not dot:
		open_hits += 1
	if not is_array_broken and not dot and array_exposed(from):
		array_hp -= taken
		if array_hp <= 0.0:
			_break_array()
	_check_gates()
	if stage not in [Stage.TOPPLED, Stage.ROAR, Stage.STUNNED, Stage.DAZED]:
		break_gauge += taken * (Tuning.SZ_OPEN_GAUGE if is_open() else 1.0)
		if break_gauge >= break_max and stage not in [Stage.SWEEP, Stage.LUNGE]:
			_topple()


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage in [Stage.TOPPLED, Stage.SWEEP, Stage.LUNGE, Stage.STUNNED, Stage.DAZED]:
		return
	break_gauge += break_max * 0.15
	if break_gauge >= break_max:
		_topple()


func _topple() -> void:
	topples += 1
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_end_sweep()
	_enter(Stage.TOPPLED, TOPPLE_TIME)
	animate("sz_topple", TOPPLE_TIME)
	if is_inside_tree():
		popup_text("Toppled!", Color(0.55, 0.75, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("bulwark_clank", global_position, 3.0, 0.6)
	toppled_now.emit()


func _break_array() -> void:
	is_array_broken = true
	array_hp = 0.0
	if model:
		for n in model.find_children("*array*", "", true, false):
			(n as Node3D).visible = false
	if is_inside_tree():
		var top := global_position + Vector3(0, 4.2, 0)
		for i in 4:
			ImpactFx.burst(get_parent(), top, Vector3(sin(i * 1.6), 0.6, cos(i * 1.6)), Color(1.0, 0.55, 0.3), 10)
		Sfx.play("shock_zap", top, 4.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		popup_text("The emitter array shatters!", Color(0.55, 0.9, 1.0))
	array_broken.emit()


# --- The brain ---------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		center = Vector3(global_position.x, 0.0, global_position.z) - START
		_raise_prisms([FIRST_PRISM])
		if twist == &"phase2" and phase == 1:
			phase = 2
			_breach()
			phase_changed.emit(phase)
	_tick_flashes(delta)
	if is_dead():
		return
	tick_gate(delta)
	_tick_room(delta)
	if hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	_check_phase()
	_tick_emitter(delta)
	_count_drones()
	_tick_drones(delta)
	_tick_spits(delta)
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			_turn_to(target.global_position, delta, 2.2)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_move()
		Stage.FLARE:
			if _stage_t <= 0.0:
				_begin_turn(true)
		Stage.SWEEP:
			_tick_sweep(delta)
		Stage.STUNNED:
			_stun_anim -= delta
			if _stun_anim <= 0.0:
				_stun_anim = 4.5
				animate("sz_topple", 5.0)
		Stage.VENT, Stage.LONG_VENT, Stage.PINNED, Stage.TOPPLED, Stage.DAZED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, 0.5)
				animate("sz_recover", 0.5)
		Stage.RECOVER, Stage.ROAR:
			if _stage_t <= 0.0:
				if _chain > 0 and stage == Stage.RECOVER and not gated():
					_chain -= 1
					_coil()
				else:
					_idle(1.0)
		Stage.COIL:
			_turn_to(_lunge_from + lunge_dir * 4.0, delta, 6.0)
			if _stage_t <= 0.0:
				_launch()
		Stage.LUNGE:
			var k := clampf(1.0 - _stage_t / dash_time(), 0.0, 1.0)
			var g := _lunge_from.lerp(lunge_to, k)
			global_position = Vector3(g.x, global_position.y, g.z)
			_lane_hits()
			if _stage_t <= 0.0:
				_sz_slam()


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t
	_stage_len = t
	if s not in [Stage.COIL, Stage.LUNGE, Stage.RECOVER]:
		_chain = 0   # a topple, a roar or a flood breaks the string


func _idle(share: float) -> void:
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	animate("sz_ready", -1.0)


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


func _next_move() -> void:
	var extra := hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + gap()
		return
	var list: Array = ROTATION[phase]
	var move: String = list[_move_index % list.size()]
	_move_index += 1
	match move:
		"sweep": _flare()
		"lunge":
			_coil()
			_chain = int(Tuning.SZ_LUNGES[phase]) - 1


func _check_phase() -> void:
	if phase >= MAX_PHASE or hp / max_hp > PHASE_HP[phase]:
		return
	if stage in [Stage.FLARE, Stage.SWEEP, Stage.COIL, Stage.LUNGE, Stage.LONG_VENT]:
		return   # finish the move in hand, then roar
	_advance_phase()


func _advance_phase() -> void:
	phase += 1
	_move_index = 0
	_roar()
	if phase == 2:
		_breach()
	elif phase == 3:
		_meltdown()
	phase_changed.emit(phase)


func _roar() -> void:
	_end_sweep()
	_enter(Stage.ROAR, ROAR_TIME)
	animate("sz_roar", ROAR_TIME)
	if not is_inside_tree():
		return
	Sfx.play("lev_roar", global_position + Vector3(0, 2.0, 0), 4.0, 0.7)
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	for p in _players_where(func(p): return _flat(p.global_position).distance_to(_flat(global_position)) < ROAR_PUSH):
		var away: Vector3 = p.global_position - global_position
		away.y = 0.0
		if p.has_method("shove"):
			p.shove(away.normalized() * 9.0)


# --- The sweep -------------------------------------------------------------------------------------

## The tell: the core flares, the beam's first line lies red on the floor, the gap ring shows blue.
func _flare() -> void:
	if is_array_broken:
		_arc_tell()
		return
	var to := _flat(target.global_position) - _flat(global_position)
	beam_angle = atan2(to.z, to.x) + PI * 0.5   # starts a quarter turn off you: you see it come
	_spin = 1.0 if (sweeps % 2 == 0) else -1.0
	gap_from = GAP_RADII[(sweeps + phase) % GAP_RADII.size()]
	_enter(Stage.FLARE, Tuning.SZ_FLARE_TELL)
	animate("sz_flare", Tuning.SZ_FLARE_TELL)
	if not is_inside_tree():
		return
	var dir := Vector3(cos(beam_angle), 0, sin(beam_angle))
	AttackTelegraph.line(get_parent(), _flat(global_position) + dir * BEAM_FROM, dir,
		beam_length(beam_angle), BEAM_W * 2.0, Tuning.SZ_FLARE_TELL)
	_show_gap_ring(true)
	Sfx.play("shock_crackle", global_position + Vector3(0, 3.0, 0), 2.0, 0.6)


## Array broken: a short low arc toward you instead of the full sweep (the same tell, a wedge).
func _arc_tell() -> void:
	var to := _flat(target.global_position) - _flat(global_position)
	var mid := atan2(to.z, to.x)
	beam_angle = mid - deg_to_rad(ARC_HALF)
	_spin = 1.0
	_enter(Stage.FLARE, Tuning.SZ_FLARE_TELL)
	animate("sz_flare", Tuning.SZ_FLARE_TELL)
	if is_inside_tree():
		AttackTelegraph.cone(get_parent(), _flat(global_position), to, ARC_REACH, ARC_HALF * 2.0, Tuning.SZ_FLARE_TELL)


func _begin_turn(low: bool) -> void:
	low_turn = low
	_turned = 0.0
	_hit_this_turn = {}
	_fed_this_turn = {}
	if low:
		sweeps += 1
		if is_array_broken:
			arcs += 1
	_enter(Stage.SWEEP, SWEEP_TURN + (SWEEP_BEAT if low and not is_array_broken else 0.0))
	animate("sz_sweep", -1.0)


func _tick_sweep(delta: float) -> void:
	var limit := deg_to_rad(ARC_HALF * 2.0) if is_array_broken else TAU
	var rate := limit / (ARC_TIME if is_array_broken else SWEEP_TURN)
	if _turned >= limit:
		# The beat between the turns (the beam rises), or the end of the sweep.
		_hide_beam()
		if _stage_t <= 0.0 or is_array_broken:
			if low_turn and not is_array_broken:
				_begin_turn(false)
			else:
				_end_sweep()
				_overheat()
		return
	var step := minf(rate * delta, limit - _turned)
	var from_a := beam_angle
	beam_angle += step * _spin
	_turned += step
	_sweep_hits(from_a, beam_angle)
	_feed_prisms(from_a, beam_angle)
	_draw_beam(rate, limit - _turned, delta)


## Players the beam crossed between two angles: the low beam spares the airborne, the tall one the gap.
func _sweep_hits(a0: float, a1: float) -> void:
	if not is_inside_tree():
		return
	var me := _flat(global_position)
	for p in _players_where(func(_p): return true):
		if _hit_this_turn.has(p.get_instance_id()):
			continue
		var rel: Vector3 = _flat(p.global_position) - me
		var r := rel.length()
		if r < BEAM_FROM - 0.5 or r > reach(atan2(rel.z, rel.x)) + BEAM_FROM:
			continue
		if not _angle_between(atan2(rel.z, rel.x), a0, a1, (BEAM_W + LaserHazard.BODY_R) / maxf(r, 0.5)):
			continue
		if not beam_strikes(p.global_position, r, low_turn or is_array_broken):
			continue
		_hit_this_turn[p.get_instance_id()] = true
		if low_turn or is_array_broken:
			low_hits += 1
		else:
			tall_hits += 1
		_sz_deal(p, _physical(BLOWS.arc if is_array_broken else BLOWS.sweep).call(p), false)


## Whether a beam at distance `r` strikes a player whose feet are at `feet`: a low beam misses feet clear of
## the ground under them (a jump); a tall beam misses only inside the gap ring.
func beam_strikes(feet: Vector3, r: float, low: bool) -> bool:
	if low:
		return feet.y - ground_under(feet) <= JUMP_CLEAR
	return not (r >= gap_from and r <= gap_from + GAP_WIDTH)


## The ground's height under `p`: the floor, or a rail platform's top (a beam is measured from where you stand).
func ground_under(p: Vector3) -> float:
	var g := 0.0
	for r in rails:
		if is_instance_valid(r) and r.is_inside_tree() and r.holds(p):
			g = maxf(g, r.top_y())
	return g


## How far the beam reaches at angle `a`: to the wall, or ARC_REACH for the broken array's short arc.
func reach(a: float) -> float:
	return minf(beam_length(a), ARC_REACH - BEAM_FROM) if is_array_broken else beam_length(a)


## How far the beam runs at angle `a` before the arena's wall.
func beam_length(a: float) -> float:
	var d := Vector2(cos(a), sin(a))
	var o := Vector2(global_position.x - center.x, global_position.z - center.z)
	var t := 60.0
	if absf(d.x) > 0.001:
		t = minf(t, ((HALF.x if d.x > 0 else -HALF.x) - o.x) / d.x)
	if absf(d.y) > 0.001:
		t = minf(t, ((HALF.y if d.y > 0 else -HALF.y) - o.y) / d.y)
	return maxf(t - BEAM_FROM, 0.0)


static func _angle_between(a: float, a0: float, a1: float, pad: float) -> bool:
	var lo := minf(a0, a1) - pad
	var span := absf(a1 - a0) + pad * 2.0
	return fposmod(a - lo, TAU) <= span


func _end_sweep() -> void:
	_hide_beam()
	_show_gap_ring(false)


## The sweep is over: the harness overheats (or floods: a prism beam reached the receiver).
func _overheat() -> void:
	if _flood_due:
		_flood_due = false
		_long_vent()
		return
	vents += 1
	var t: float = Tuning.SZ_VENT[phase]
	_enter(Stage.VENT, t)
	animate("sz_vent", t)
	if is_inside_tree():
		popup_text("Overheated!", Color(0.55, 0.75, 1.0))
		Sfx.play("steam_hiss", global_position + Vector3(0, 2.5, 0), 3.0, 0.7)


func _long_vent() -> void:
	long_vents += 1
	_end_sweep()
	_enter(Stage.LONG_VENT, Tuning.SZ_LONG_VENT)
	animate("sz_vent", Tuning.SZ_LONG_VENT)
	if is_inside_tree():
		if relay and is_instance_valid(relay):
			_flash([[relay.receiver, _flat(global_position)]], true)   # its own beam comes back into it
		popup_text("Flooded! The harness vents!", Color(0.55, 0.75, 1.0))
		Sfx.play("steam_hiss", global_position + Vector3(0, 2.5, 0), 5.0, 0.55)


# --- The lunge ---------------------------------------------------------------------------------------

func _coil() -> void:
	_lunge_from = _flat(global_position)
	var to := _flat(target.global_position) - _lunge_from
	lunge_dir = to.normalized() if to.length() > 0.1 else -forward()
	lunge_to = _clamp_in_arena(_lunge_from + lunge_dir * clampf(to.length(), LUNGE_MIN, LUNGE_LEN), WALL_MARGIN)
	_enter(Stage.COIL, Tuning.SZ_COIL_TELL)
	animate("sz_coil", Tuning.SZ_COIL_TELL)
	if is_inside_tree():
		var length := _lunge_from.distance_to(lunge_to)
		AttackTelegraph.line(get_parent(), _lunge_from, lunge_dir, length + SLAM_RADIUS, LUNGE_WIDTH,
			Tuning.SZ_COIL_TELL + dash_time())
		AttackTelegraph.circle(get_parent(), lunge_to, SLAM_RADIUS, Tuning.SZ_COIL_TELL + dash_time())


func _launch() -> void:
	lunges += 1
	_lunge_hit = false
	_lane_hit = {}
	_enter(Stage.LUNGE, dash_time())
	animate("sz_lunge", dash_time())
	if is_inside_tree():
		Sfx.play("pipe_charge", global_position, 2.0, 0.6)


## The charge itself hurts: anyone in the lane it has run so far (once per lunge). Up close that is you.
func _lane_hits() -> void:
	if not is_inside_tree():
		return
	var a := _lunge_from
	var b := _flat(global_position)
	for p in _players_where(func(p): return not _lane_hit.has(p.get_instance_id())):
		var q: Vector3 = _flat(p.global_position)
		var ab := b - a
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		if q.distance_to(a + ab * t) <= LUNGE_WIDTH * 0.5 + p.telegraph_margin():
			_lane_hit[p.get_instance_id()] = true
			_lunge_hit = true
			_sz_deal(p, _physical(BLOWS.lane).call(p), false)


func _sz_slam() -> void:
	global_position = Vector3(lunge_to.x, global_position.y, lunge_to.z)
	var c := lunge_to
	var hit := _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, SLAM_RADIUS,
		p.telegraph_margin()))
	_lunge_hit = _lunge_hit or not hit.is_empty()
	for p in hit:
		_sz_deal(p, _physical(BLOWS.slam).call(p), false)
	if not _lunge_hit and is_instance_valid(target):
		_report_miss(_physical(BLOWS.slam).call(target), true, false)
	if _chain > 0:
		_enter(Stage.RECOVER, CHAIN_BEAT)
		animate("sz_slam", CHAIN_BEAT)
	elif _lunge_hit:
		_enter(Stage.RECOVER, 0.6)
		animate("sz_slam", 0.6)
	else:
		pins += 1
		_enter(Stage.PINNED, Tuning.SZ_PIN)
		animate("sz_pinned", Tuning.SZ_PIN)
	if not is_inside_tree():
		return
	_spit(c)
	popup_text("Pinned!" if stage == Stage.PINNED else "", Color(0.55, 0.75, 1.0))
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	Sfx.play("bulwark_clank", c + Vector3(0, 0.3, 0), 4.0, 0.6)
	ImpactFx.burst(get_parent(), c + Vector3(0, 0.2, 0), Vector3.UP, Color(0.5, 0.75, 1.0), 16)
	_puddle(c, PUDDLE_RADIUS, PUDDLE_LIFE)


func _puddle(c: Vector3, radius: float, life: float) -> void:
	_puddles = _puddles.filter(func(old): return is_instance_valid(old))
	var h := FloorHazard.shock_puddle(c, radius, life, mode)
	h.position = Vector3(c.x, 0, c.z)
	_add_piece(h)
	_puddles.append(h)


## Sparks off the slam (step 665): the first comes down where you stand, the rest at the same distance to its sides, so the
## side you hit it from is one you walk to.
func _spit(c: Vector3) -> void:
	var to := _flat(target.global_position) - c if is_instance_valid(target) else lunge_dir
	var far := clampf(to.length(), SPIT_NEAR, SPIT_FAR)
	var a := atan2(to.x, to.z) if to.length() > 0.1 else 0.0
	var n := int(Tuning.SZ_SPITS[phase])
	for i in n:
		var b := a + TAU * i / n
		var p := _clamp_in_arena(c + Vector3(sin(b), 0, cos(b)) * far, SPIT_RADIUS * 0.5)
		if p.distance_to(c) < SPIT_NEAR - 1.0:
			continue   # a wall in the way
		_spits.append({"at": p, "t": Tuning.SZ_SPIT_TELL})
		AttackTelegraph.circle(get_parent(), p, SPIT_RADIUS, Tuning.SZ_SPIT_TELL)


func _tick_spits(delta: float) -> void:
	if _spits.is_empty():
		return
	for s in _spits:
		s.t -= delta
	var due := _spits.filter(func(s): return s.t <= 0.0)
	_spits = _spits.filter(func(s): return s.t > 0.0)
	for s in due:
		spits += 1
		for p in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, s.at, SPIT_RADIUS, p.telegraph_margin())):
			_sz_deal(p, _physical(BLOWS.spit).call(p), false)
		if is_inside_tree():
			ImpactFx.burst(get_parent(), s.at + Vector3(0, 0.2, 0), Vector3.UP, Color(0.5, 0.75, 1.0), 10)
			Sfx.play("shock_zap", s.at, -2.0, 0.9)
		_puddle(s.at, SPIT_PUDDLE, SPIT_LIFE)


# --- Phase 2: the Breach ---------------------------------------------------------------------------

## The harness cracks: coolant channels split the floor along both axes, two rails cross them, and the other three
## prisms rise beside the first.
func _breach() -> void:
	if get_parent() == null:
		return
	for axis in 2:
		var span := HALF.y if axis == 0 else HALF.x
		var n := int(span * 2.0 / CHANNEL_STEP)
		for i in n:
			var along := -span + CHANNEL_STEP * (i + 0.5)
			if absf(along) < CHANNEL_STEP * 0.6 and axis == 1:
				continue   # the crossing is the north-south channel's
			var at := center + (Vector3(0, 0, along) if axis == 0 else Vector3(along, 0, 0))
			var h := FloorHazard.make(FloorHazard.Kind.COOLANT, at, Vector2(CHANNEL_W, CHANNEL_W),
				0.0, mode)
			h.phase_offset = h.geyser_period() * ((i % 3) / 3.0 + axis / 6.0)   # neighbours never erupt together: there is always a side to stand on
			h.safe_above = SAFE_ABOVE
			h.tag = &"sz_coolant"
			h.ready.connect(h.set_physics_process.bind(false))   # _tick_room drives it, at the room's pace
			_add_piece(h)
			coolant.append(h)
	for ends in [[Vector3(-4.5, RAIL_Y, -11.0), Vector3(4.5, RAIL_Y, -11.0)],
			[Vector3(13.0, RAIL_Y, -4.5), Vector3(13.0, RAIL_Y, 4.5)]]:
		var r := JumpPlatform.make_rail(center + ends[0], center + ends[1], Vector2(3.0, 3.0))
		r.add_to_group("sz_rails")
		_add_piece(r)
		rails.append(r)
	_raise_prisms(range(PRISM_AT.size()))


## The prisms (places in PRISM_AT), the receiver and the south wall's emitter. One already standing keeps its facing.
func _raise_prisms(which: Array) -> void:
	if get_parent() == null:
		return
	var first: int = relay.facings[0] if relay != null and is_instance_valid(relay) else PRISM_START[FIRST_PRISM]
	if relay != null and is_instance_valid(relay):
		relay.queue_free()
	relay = ZeroRelay.new()
	relay.boss = self
	relay.mode = mode
	relay.position = center
	for i in which:
		relay.prism_at.append(center + PRISM_AT[i])
		relay.facings.append(first if i == FIRST_PRISM else PRISM_START[i])
		relay.starts.append(PRISM_START[i])
	relay.emitter = center + EMITTER_AT
	relay.emit_dir = EMITTER_DIR
	relay.receiver = center + RECEIVER_AT
	_add_piece(relay)


## While the beam turns past a prism, the prism bends it along its facing: a trace that reaches the
## receiver floods the harness at the sweep's end (the long vent).
func _feed_prisms(a0: float, a1: float) -> void:
	if relay == null or not is_instance_valid(relay) or is_array_broken:
		return
	var me := _flat(global_position)
	for i in relay.prism_at.size():
		if _fed_this_turn.has(i):
			continue
		var rel: Vector3 = _flat(relay.prism_at[i]) - me
		var a := atan2(rel.z, rel.x)
		if rel.length() > beam_length(a) + BEAM_FROM or not _angle_between(a, a0, a1, 0.02):
			continue
		_fed_this_turn[i] = true
		var others: Array = []
		var faces: Array = []
		for j in relay.prism_at.size():
			if j != i:
				others.append(relay.prism_at[j])
				faces.append(relay.facings[j])
		var beam_path := PrismRelay.trace(relay.prism_at[i], relay.facings[i], others, faces, relay.receiver)
		_flash(beam_path.segments, beam_path.hit)
		if beam_path.hit:
			_on_receiver()


## Array broken: the arena's own emitter fires through the prisms on a cycle (warned on the floor first).
func _tick_emitter(delta: float) -> void:
	if not is_array_broken or relay == null or not is_instance_valid(relay):
		return
	_emitter_t -= delta
	if _emitter_t <= EMITTER_WARN and not _emitter_warned:
		_emitter_warned = true
		relay.warn_emitter(EMITTER_WARN)
	if _emitter_t > 0.0:
		return
	_emitter_t = EMITTER_CYCLE
	_emitter_warned = false
	emitter_shots += 1
	var beam_path := relay.fire()
	_flash(beam_path.segments, beam_path.hit)
	if beam_path.hit:
		_on_receiver()


func _on_receiver() -> void:
	receiver_hits += 1
	receiver_hit.emit()
	if relay and is_instance_valid(relay):
		relay.light_receiver()
		relay.scramble(receiver_hits)
	if stage == Stage.SWEEP:
		_flood_due = true
	elif stage in [Stage.IDLE, Stage.VENT, Stage.RECOVER]:
		_long_vent()
	else:
		_flood_due = true   # it floods at the next sweep's end (a lunge in hand finishes first)


# --- Phase 3: Meltdown (step 258) ------------------------------------------------------------------

## It tears free of the harness: feral from now on, and the Crucible's reactor lasers and belts join the coolant.
func _meltdown() -> void:
	feral = true
	if is_inside_tree():
		popup_text("Meltdown! It tears free!", Color(1.0, 0.55, 0.3))
		for i in 6:
			ImpactFx.burst(get_parent(), global_position + Vector3(0, 3.0, 0), Vector3(sin(i * 1.05), 0.5, cos(i * 1.05)),
				Color(1.0, 0.5, 0.25), 8)
	if get_parent() == null:
		return
	reactor = LaserHazard.security(LaserHazard.Kind.SCAN, center, HALF * 2.0, mode)
	reactor.tag = &"sz_reactor"
	_add_piece(reactor)
	for i in BELT_AT.size():
		var at: Vector3 = center + BELT_AT[i]
		var h := FloorHazard.make(FloorHazard.Kind.CONVEYOR, at, BELT_SIZE, 0.0, mode)
		h.heading = PI if BELT_AT[i].x > 0.0 else 0.0   # toward the north-south channel
		h.tag = &"sz_belt"
		h.ready.connect(h.set_physics_process.bind(false))
		_add_piece(h)
		belts.append(h)


# --- The room (step 665; GDD 18 "The boss arena standard") ---------------------------------------------------

## Every hazard of the room on one clock: on through its openings, at half pace while it is toppled, never off.
func room_pace() -> float:
	return Tuning.BOSS_TOPPLE_PACE if stage == Stage.TOPPLED else 1.0


## Which of the room's beams has the floor, so one beam reaches you at a time: none under its own; in Meltdown the wide ones (the reactor's scan, then
## the patterns) between its moves and the containment line in every long opening; before that the line all along, resting while it
## lunges (a lane and the sparks are the two red shapes you get at once).
func _room_beam() -> StringName:
	if stage in [Stage.FLARE, Stage.SWEEP]:
		return &""
	if is_instance_valid(reactor) or not patterns.is_empty():
		return &"line" if is_open() and _stage_len >= Tuning.SZ_LONG_OPEN else &"wide"
	return &"" if stage in [Stage.COIL, Stage.LUNGE] or _chain > 0 else &"line"


func _tick_room(delta: float) -> void:
	var d := delta * room_pace()
	var who := _room_beam()
	_tick_line(d, who == &"line")
	_tick_patterns(who == &"wide")
	if is_instance_valid(reactor):
		var on := who == &"wide" and patterns.is_empty()
		if reactor.active != on:
			reactor.set_active(on)
	for h in coolant + belts:
		if is_instance_valid(h) and h.is_inside_tree():
			h.advance(d)


func _tick_line(d: float, on: bool) -> void:
	if line == null or not is_instance_valid(line):
		if get_parent() == null:
			return
		line = ContainmentLine.make_line(center, HALF, mode)
		_add_piece(line)
	if not line.is_inside_tree():
		return
	if not on:
		line.set_active(false)
		return
	line.line_speed = Tuning.SZ_LINE_SPEED[phase]
	line.swing = Tuning.SZ_LINE_SWING
	var here := _flat(global_position)
	line.over = here
	var lost := is_open() and _stage_len >= Tuning.SZ_LONG_OPEN and absf(line.at - line._along_travel(here)) > Tuning.SZ_LINE_SWING + 0.5
	if not line.active or lost:   # it lunged away from the line, or the line rested: lit anew beside it, with its whole warning
		var you := _flat(target.global_position) if is_instance_valid(target) else here
		line.light(here, you, Tuning.SZ_LINE_FROM, 0 if phase == 1 else line.lights % 2)
	line.advance(d)


## Every blow it lands; once feral (Meltdown) each also sets the target burning (GDD 14 experiments: Burn).
func _sz_deal(p: Combatant, expected: float, can_block: bool) -> void:
	var before := p.hp
	_deal(p, expected, can_block)
	if feral and p.hp < before and not p.is_dead():
		burns += 1
		p.apply_status(Enums.Status.BURN, before - p.hp)


# --- Elite gates (E5) ---------------------------------------------------------------------------

## Walkers only (a burrower hides for most of its life, and a gate waits for every Elite): light on their feet, lighter in HP.
const GATE_KINDS := ["Gristlehop", "Splicerling"]
const PATTERN_KINDS := [LaserHazard.Kind.CROSS, LaserHazard.Kind.PAIR, LaserHazard.Kind.BOX]


func _check_gates() -> void:
	if not gates or is_dead() or not is_inside_tree() or gated():
		return
	if gates_done == 0 and hp <= max_hp * Tuning.SZ_GATE1_AT:
		gates_done = 1
		hp = maxf(hp, max_hp * Tuning.SZ_GATE1_AT * 0.999)
		if begin_elite_gate(GATE_KINDS, int(Tuning.SZ_GATE1[mode]), Tuning.SZ_HEAL_RATE, Tuning.SZ_HEAL_CAP,
				Tuning.SZ_GATE_RING[0], "burrow", Tuning.SZ_GATE_HP) != null:
			_connect_gate_open()
			gate_began.emit(1)
	elif gates_done == 1 and hp <= max_hp * Tuning.SZ_GATE2_AT:
		gates_done = 2
		hp = maxf(hp, max_hp * Tuning.SZ_GATE2_AT * 0.999)
		while phase < MAX_PHASE:
			_advance_phase()   # a big blow across both lines: Meltdown's floor must stand before the patterns
		_stun()
		begin_elite_gate(GATE_KINDS, int(Tuning.SZ_GATE2[mode]), 0.0, 0.9, Tuning.SZ_GATE_RING[1], "burrow", Tuning.SZ_GATE_HP)
		_connect_gate_open()
		_start_patterns(Tuning.SZ_PAT_STUN)
		gate_began.emit(2)


func _connect_gate_open() -> void:
	if not gate_open.is_connected(_zero_gate_opened):
		gate_open.connect(_zero_gate_opened)


func _stun() -> void:
	_end_sweep()
	_enter(Stage.STUNNED, 999.0)
	_stun_anim = 4.5
	animate("sz_topple", 5.0)
	if is_inside_tree():
		popup_text("Stunned! Destroy the elites!", Color(0.55, 0.8, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.4)


## The last Elite fell: gate 1 just ends (the heal stops); gate 2 leaves it dazed and open, the patterns slower.
func _zero_gate_opened() -> void:
	gate_ended.emit(gates_done)
	if gates_done == 2:
		for h in patterns:
			_pace(h, Tuning.SZ_PAT_AFTER)
		_enter(Stage.DAZED, Tuning.SZ_STUN_OPEN)
		animate("sz_topple", Tuning.SZ_STUN_OPEN)
		if is_inside_tree():
			popup_text("Open!", Color(1.0, 0.9, 0.5))


func _pace(h: LaserHazard, pace: Array) -> void:
	h.speed_mult = pace[0]
	h.rest_mult = pace[1]


## Cross, rotating pair and closing box over the whole arena: one at a time, one pass each (every pass opens with the
## rails' warning), quicker and with shorter quiet gaps than the earlier phases. The Meltdown scan rests for good.
func _start_patterns(pace: Array) -> void:
	if not patterns.is_empty() or get_parent() == null:
		return
	for k in PATTERN_KINDS:
		var h := LaserHazard.security(k, center, HALF * 2.0, mode)
		h.tag = &"sz_pattern"
		_pace(h, pace)
		_add_piece(h)
		patterns.append(h)
	_pat_cur = 0


func _tick_patterns(on: bool) -> void:
	if patterns.is_empty():
		return
	var h: LaserHazard = patterns[_pat_cur]
	if not on:
		h.set_active(false)
		return
	if not h.active:
		h.set_active(true)
	elif h._t >= h.sweep_period():
		h.set_active(false)
		_pat_cur = (_pat_cur + 1) % patterns.size()
		patterns[_pat_cur].set_active(true)


# --- Repair drones (step 258) ----------------------------------------------------------------------

## Counts the drone steps crossed while the array is whole: a pair flies in for each.
func _count_drones() -> void:
	while not is_array_broken and _drones_counted < Tuning.SZ_DRONE_MAX \
			and hp <= max_hp * (1.0 - Tuning.SZ_DRONE_STEP * (_drones_counted + 1)):
		_drones_counted += 1
		_call_drones()


func drones_alive() -> int:
	drones = drones.filter(func(d): return is_instance_valid(d.e) and not (d.e as Enemy).is_dead())
	return drones.size()


## A pair of Repair Drones flies in from the arena's corners (its puppets: their own brain stays off, so they never
## heal it; they pay nothing).
func _call_drones() -> void:
	drone_calls += 1
	if get_parent() == null:
		return
	for i in Tuning.SZ_DRONE_COUNT:
		var from: Vector3 = center + DRONE_FROM[(_drone_seq + i * 2) % DRONE_FROM.size()]
		var e := SliceContent.make_enemy("Repair Drone")
		e.overload = overload
		e.setup("Repair Drone", level, Enums.Variant.NORMAL, rng.randi() | 1, mode)
		e.reward_mult = 0.0
		get_parent().add_child(e)
		e.set_physics_process(false)   # after entering the tree: ready turns it back on
		e.global_position = from
		if e.has_method("snap_visual"):
			e.snap_visual()
		e.died.connect(func(_w): drones_killed += 1)
		drones.append({"e": e, "from": from, "t": 0.0, "line": null, "call": drone_calls})
		summoned.emit(e)
	_drone_seq += 1
	if is_inside_tree():
		popup_text("Repair drones!", Color(1.0, 0.5, 0.4))
		Sfx.play("shock_zap", global_position + Vector3(0, 4.0, 0), 2.0, 1.3)
	drones_called.emit()


## Where drone `i` hovers while it tethers: beside the harness, off its shoulders.
func _drone_spot(i: int) -> Vector3:
	var side := -1.0 if i % 2 == 0 else 1.0
	var r := forward().cross(Vector3.UP).normalized() * side
	return _flat(global_position) + r * DRONE_OFF - forward() * 0.8 + Vector3(0, DRONE_HOVER, 0)


## Drones fly in over SZ_DRONE_FLY s (a flight, never a jump cut), then tether: a red line to the harness. One that
## holds its tether the full SZ_DRONE_TETHER s reseals the harness (the break gauge drains by half, once a pair) and leaves.
func _tick_drones(delta: float) -> void:
	if drones.is_empty():
		return
	if is_array_broken:
		_free_drones()
		return
	var keep: Array = []
	for i in drones.size():
		var d: Dictionary = drones[i]
		if not is_instance_valid(d.e) or d.e.is_dead():   # checked before it is typed: a freed one can't be assigned
			_drop_line(d)
			continue
		var e: Enemy = d.e
		d.t += delta
		if not e.is_inside_tree():
			keep.append(d)
			continue
		var spot := _drone_spot(i)
		var k := clampf(d.t / Tuning.SZ_DRONE_FLY, 0.0, 1.0)
		var at: Vector3 = (d.from as Vector3).lerp(spot, k * k * (3.0 - 2.0 * k))
		e.global_position = at
		if d.t >= Tuning.SZ_DRONE_FLY:
			_draw_tether(d, at)
		if d.t >= Tuning.SZ_DRONE_FLY + Tuning.SZ_DRONE_TETHER:
			if not _resealed.has(d.call):   # a pair reseals once, however many of it hold
				_resealed[d.call] = true
				_reseal()
			_drop_line(d)
			e.remove_from_group("enemies")
			e.queue_free()
			continue
		keep.append(d)
	drones = keep


func _reseal() -> void:
	reseals += 1
	break_gauge *= Tuning.SZ_DRONE_DRAIN
	if is_inside_tree():
		popup_text("Resealed!", Color(1.0, 0.5, 0.4))


func _draw_tether(d: Dictionary, from: Vector3) -> void:
	if not is_inside_tree():
		return
	var line: MeshInstance3D = d.line
	if line == null or not is_instance_valid(line):
		line = MeshInstance3D.new()
		var m := CylinderMesh.new()
		m.top_radius = 0.06
		m.bottom_radius = 0.06
		m.height = 1.0
		line.mesh = m
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.2, 0.15)
		line.material_override = mat
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		get_parent().add_child(line)
		d.line = line
	var to := _flat(global_position) + Vector3(0, 3.0, 0)
	var v := to - from
	if v.length() < 0.1:
		return
	var up := v.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	line.global_transform = Transform3D(Basis(side, v, side.cross(up)), from + v * 0.5)   # the y axis spans the tether


func _drop_line(d: Dictionary) -> void:
	if d.line != null and is_instance_valid(d.line):
		(d.line as Node).queue_free()
	d.line = null


## The array is gone (or the fight is): the drones leave with it.
func _free_drones() -> void:
	for d in drones:
		_drop_line(d)
		if is_instance_valid(d.e) and not d.e.is_dead():
			d.e.remove_from_group("enemies")
			d.e.queue_free()
	drones.clear()


# --- Visuals: the beam, the gap ring and prism flashes ------------------------------------

func _beam_piece(mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	add_child(m)
	return m


func _hide_beam() -> void:
	if is_instance_valid(_beam):
		_beam.rest()


## The look every laser has (step 648): the low turn one line, the tall one a curtain with its gap.
func _draw_beam(rate: float, left: float, delta: float) -> void:
	if not is_inside_tree():
		return
	if not is_instance_valid(_beam):
		_beam = ArmBeam.new()
		_beam.from = BEAM_FROM
		_beam.reach_at = func(a: float) -> float: return reach(a) + BEAM_FROM
		add_child(_beam)
	var low := low_turn or is_array_broken
	_beam.turn_to(global_position, beam_angle, rate * _spin, left, Vector2.ZERO if low else Vector2(gap_from, gap_from + GAP_WIDTH), delta)


func _show_gap_ring(on: bool) -> void:
	if not on:
		if is_instance_valid(_gap_ring):
			_gap_ring.queue_free()
		_gap_ring = null
		return
	if not is_inside_tree() or is_instance_valid(_gap_ring):
		return
	var tm := TorusMesh.new()
	tm.inner_radius = gap_from + 0.1
	tm.outer_radius = gap_from + GAP_WIDTH - 0.1
	tm.rings = 48
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.35, 0.7, 1.0, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_gap_ring = MeshInstance3D.new()
	_gap_ring.mesh = tm
	_gap_ring.material_override = mat
	_gap_ring.top_level = true
	_gap_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_gap_ring)
	_gap_ring.global_transform = Transform3D(Basis().scaled(Vector3(1, 0.02, 1)), _flat(global_position) + Vector3(0, 0.05, 0))


## A prism beam (blue: it never hurts anyone, D3) shown for FLASH_TIME along a trace.
func _flash(segments: Array, hit: bool) -> void:
	if not is_inside_tree():
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.45, 0.8, 1.0, 0.9) if hit else Color(0.45, 0.8, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.75, 1.0)
	mat.emission_energy_multiplier = 2.0
	for seg in segments:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var length := _flat(a).distance_to(_flat(b))
		if length < 0.3:
			continue
		var m := _beam_piece(mat)
		var ang := atan2(b.z - a.z, b.x - a.x)
		(m.mesh as BoxMesh).size = Vector3(length, 0.12, 0.12)
		var mid := (_flat(a) + _flat(b)) * 0.5
		m.global_transform = Transform3D(Basis(Vector3.UP, -ang), Vector3(mid.x, 1.4, mid.z))
		_flashes.append([m, FLASH_TIME])


func _tick_flashes(delta: float) -> void:
	for f in _flashes:
		f[1] -= delta
		if f[1] <= 0.0 and is_instance_valid(f[0]):
			f[0].queue_free()
	_flashes = _flashes.filter(func(f): return f[1] > 0.0)


# --- Helpers -----------------------------------------------------------------------------------------

static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)


func _add_piece(n: Node) -> void:
	if get_parent() == null:
		return
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(n)
	else:
		get_parent().add_child(n)


func _report_miss(expected: float, telegraphed: bool, guardable: bool) -> void:
	if aimed_miss.get_connections().is_empty() or not is_instance_valid(target):
		return
	aimed_miss.emit(target, {"damage": expected, "telegraphed": telegraphed, "guardable": guardable, "blocked": false})


func _physical(mult: float) -> Callable:
	return func(pc): return DamageCalc.unblockable(stats.strength * dmg_mult * mult * Tuning.SZ_DMG_MULT[int(mode)], pc.stats.spirit,
		pc.stats.get_res(Enums.Element.FIRE))


## Takes down everything this fight put in the arena so a retry starts clean.
func clear_arena() -> void:
	_end_sweep()
	_free_drones()
	if gate_adds != null and is_instance_valid(gate_adds):
		for a in gate_adds.adds:
			if is_instance_valid(a):
				a.queue_free()
		gate_adds.queue_free()
	gate_adds = null
	for h in _puddles + coolant + rails + belts + patterns + [relay, reactor, line]:
		if is_instance_valid(h):
			h.queue_free()
	_puddles.clear()
	_spits.clear()
	patterns.clear()
	coolant.clear()
	rails.clear()
	belts.clear()
	relay = null
	reactor = null
	line = null
	for f in _flashes:
		if is_instance_valid(f[0]):
			f[0].queue_free()
	_flashes.clear()


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	if is_inside_tree():
		popup_text("Specimen Zero falls!", Color(0.7, 0.9, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("bulwark_clank", global_position + Vector3(0, 2.0, 0), 6.0, 0.4)
	super._on_died()


## The arena's prisms (PrismRelay's, turned by any blow) without the relay's own live beam: the sweep, or the
## south wall's emitter once the array is broken, is the light. Never latches (a long vent each time it lands).
class ZeroRelay extends PrismRelay:
	var boss: SpecimenZero
	var starts: Array[int] = []
	var _paths: Array = []
	var _emit_mat: StandardMaterial3D

	func _ready() -> void:
		_emit_mat = StandardMaterial3D.new()
		_emit_mat.emission_enabled = true
		_emit_mat.albedo_color = Color(0.3, 0.36, 0.34)
		_emit_mat.emission = Color(0.3, 0.3, 0.3)
		LevelGeometry.box(self, emitter - position + Vector3(0, 0.7, 0), Vector3(0.9, 1.4, 0.9), Color(0.3, 0.36, 0.34), _emit_mat)
		Interactable.label(self, "Emitter", Color(1.0, 0.6, 0.45), 2.3, 34).position = emitter - position + Vector3(0, 2.3, 0)
		var rm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.5, 1.6, 1.6)
		rm.mesh = bm
		rm.position = receiver - position + Vector3(0, 1.3, 0)
		_recv_mat = StandardMaterial3D.new()
		_recv_mat.emission_enabled = true
		rm.material_override = _recv_mat
		add_child(rm)
		Interactable.label(self, "Coolant receiver", Color(0.7, 0.95, 1.0), 2.8, 34).position = receiver - position + Vector3(0, 2.7, 0)
		for i in prism_at.size():
			var p := PrismRelay.Prism.new()
			p.owner_relay = self
			p.index = i
			p.position = prism_at[i] - position
			add_child(p)
			_prisms.append(p)
		rebuild()

	func turn_prism(i: int) -> void:
		super.turn_prism(i)
		if is_instance_valid(boss):
			boss.prism_turns += 1

	## No live beam of its own: the prisms, the receiver, and blue lines on the floor where a beam would go from each prism. One that leads to the
	## receiver is drawn whole and bright: the next sweep over it floods the harness.
	func rebuild() -> void:
		for i in _prisms.size():
			(_prisms[i] as PrismRelay.Prism).paint(facings[i])
		_draw_paths()
		if primed():
			light_receiver()
		elif _recv_mat:
			_recv_mat.albedo_color = Color(0.4, 0.3, 0.2)
			_recv_mat.emission = Color(1.0, 0.6, 0.3)
			_recv_mat.emission_energy_multiplier = 0.6

	func primed() -> bool:
		return not _paths_from_prisms().filter(func(t): return t.hit).is_empty()

	func _paths_from_prisms() -> Array:
		var out: Array = []
		for i in prism_at.size():
			var others: Array = []
			var faces: Array = []
			for j in prism_at.size():
				if j != i:
					others.append(prism_at[j])
					faces.append(facings[j])
			out.append(trace(prism_at[i], facings[i], others, faces, receiver))
		return out

	func _draw_paths() -> void:
		for m in _paths:
			m.queue_free()
		_paths.clear()
		var short := StandardMaterial3D.new()
		short.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		short.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		short.albedo_color = Color(0.4, 0.75, 1.0, 0.45)
		var full := short.duplicate() as StandardMaterial3D
		full.albedo_color = Color(0.55, 0.88, 1.0, 0.9)
		var drawn := {}
		for t in _paths_from_prisms():
			for seg in (t.segments if t.hit else t.segments.slice(0, 1)):
				var a: Vector3 = seg[0]
				var d := Vector3(seg[1].x - a.x, 0, seg[1].z - a.z)
				var length := d.length() if t.hit else minf(d.length(), SpecimenZero.PREVIEW)
				var key := "%s %s" % [a.snapped(Vector3.ONE * 0.1), t.hit]
				if length < 1.0 or drawn.has(key):
					continue
				drawn[key] = true
				d = d.normalized()
				var dashes := maxi(int(length / 0.8), 1)
				for k in dashes:   # dashes, so it is never read as a beam that is there
					var m := MeshInstance3D.new()
					var b := BoxMesh.new()
					b.size = Vector3(0.5, 0.02, 0.22 if t.hit else 0.14)
					m.mesh = b
					m.material_override = full if t.hit else short
					m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					m.position = a - position + d * (0.7 + (k + 0.5) * (length - 0.7) / dashes) + Vector3(0, 0.05, 0)
					m.rotation.y = -atan2(d.z, d.x)
					add_child(m)
					_paths.append(m)

	func light_receiver() -> void:
		if _recv_mat:
			_recv_mat.albedo_color = Color(0.2, 0.4, 0.7)
			_recv_mat.emission = Color(0.35, 0.65, 1.0)
			_recv_mat.emission_energy_multiplier = 2.0

	## After a flood the harness re-routes: the prisms jolt to new facings that miss the receiver.
	func scramble(seed_n: int) -> void:
		for i in facings.size():
			facings[i] = (starts[i] + seed_n) % 4
		var guard := 0
		while (trace(emitter, emit_dir, prism_at, facings, receiver).hit or _any_prism_hits()) and guard < 16:
			facings[guard % facings.size()] = (facings[guard % facings.size()] + 1) % 4
			guard += 1
		rebuild()

	func _any_prism_hits() -> bool:
		return primed()

	func warn_emitter(t: float) -> void:
		if is_inside_tree():
			AttackTelegraph.line(get_parent(), emitter, PrismRelay.DIRS[emit_dir], 6.0, 0.6, t, Color(0.45, 0.8, 1.0))
		if _emit_mat:
			_emit_mat.emission = Color(0.4, 0.75, 1.0)
			_emit_mat.emission_energy_multiplier = 2.0

	func fire() -> Dictionary:
		if _emit_mat:
			_emit_mat.emission = Color(0.3, 0.3, 0.3)
			_emit_mat.emission_energy_multiplier = 1.0
		return trace(emitter, emit_dir, prism_at, facings, receiver)
