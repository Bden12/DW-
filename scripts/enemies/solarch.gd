class_name Solarch
extends Enemy
## Boss of the Dawn Sanctum (step 329, plan row R4-16; GDD 18, PLAN-region4 "The Royals"): a great winged lion with a
## corona mane, alone in the sun-court (R4-15: four shade pillars on the diagonals, four turnable mirrors on the axes).
## Its moves are `BossMove` units (R4-04) a `BossMoveSet` runs, so the Zenith Sovereign can borrow them later:
##   Corona Beam (CoronaBeam): the mane flares, a beam sweeps and reflects off the mirrors (where they point decides where
##     it is safe; pillars stop it) -> the mane dims and it PANTS (the opening its own move makes: x1.5, break gauge x2);
##   Sunfall Pounce (SunfallPounce): a red circle on you, a leap, a molten ring for 4 s;
##   Glare (Glare, its own): the court heats for 2.5 s; only a live pillar's shade is safe.
## Break gauge: damage fills it (x2 while open), full at SOL_BREAK_SHARE of the base HP (x1.25 each time): TOPPLED 5 s.
## The mane: SOL_MANE_SHARE of the base HP, hit from behind or while open. Broken: no reflections (a plain beam), Glare's
## burn halves, and the kill pays one more roll.
## Phases (1 / 0.65 / 0.3), each a roar: 2 the mirrors start turning on their own (one a notch every SOL_TURN_EVERY s,
## never while a beam is lit); 3 the pillars fall one at a time (red circle, then the crash; the last never falls). A Fire blow
## hits SOL_FIRE_BONUS harder on a player with no Fire resistance.
## The court runs the sanctum's own hazards from the first phase (step 365): SOL_FLARES flares and SOL_EYES sun-eye beams by
## phase. They rest in a roar and a topple (GDD 18's boss arena standard wants half pace in a topple: on trial, not here yet), and the sun-eyes rest in a Glare (its shade must stay safe).

signal phase_changed(phase: int)
signal toppled_now
signal mane_broke
signal pillar_fell(index: int)

enum Stage { IDLE, MOVE, TOPPLED, ROAR, RECOVER }

const START := Vector3(0, 0, -7.0)    # from the court's middle: north of it
const MODEL_SCALE := 2.4
const COURT_R := 20.0
const WALK_R := 17.5
const PHASE_HP := [1.0, 0.65, 0.3]
const PHASE_NAMES := ["", "Dawn", "Zenith", "Noon"]
const MAX_PHASE := 3
const OPEN_MULT := 1.5
const BREAK_GROWTH := 1.25
const TOPPLE_TIME := 5.0
const ROAR_TIME := 1.6
const ROAR_PUSH := 7.0
const REAR_ARC := 140.0
const FALL_RADIUS := 4.2
const BEAM_LEAD := 0.45
const LAND_TIME := 0.6
const ROTATION := [[], ["beam", "pounce", "glare", "pounce"], ["beam", "pounce", "glare", "beam"], ["beam", "glare", "pounce", "pounce"]]

var center := Vector3.ZERO
var phase: int = 1
var stage: Stage = Stage.IDLE
var break_gauge := 0.0
var break_max := 1.0
var topples := 0
var mane_hp := 1.0
var mane_max := 1.0
var is_mane_broken := false
var hold := false
var twist: StringName = &""   # &"phase2": it starts at Zenith (an Aether Fault's Warden, step 432)

var beams := 0
var pounces := 0
var glares := 0
var open_hits := 0
var mirror_turns := 0
var pillars_fallen := 0
var burns := 0

var arena: Node   # the SunCourt it fights in; a Fault sets it, else its sanctum's
var moves := BossMoveSet.new()
var move_name := ""
var last_beam: CoronaBeam

var _anchored := false
var _ground_y := 0.0
var _stage_t := 0.0
var _attack_timer := 2.0
var pressure := RoyalPressure.new(self, ["Starmote", "Skyrake", "Dawn Lion"], Enums.Element.FIRE)   # step 360
var _move_index := 0
var _turn_t := 0.0
var _fall_t := 0.0
var _falling := -1
var _fall_left := 0.0
var _mirror_next := 0
var _pieces: Array = []
var _mane_nodes: Array = []
var _mane_scale: Dictionary = {}
var _dimmed := false
var _ready_in := 0.0      # the landing still being held (s)
var _spin := 1.0
var _court_level := -1    # what the court was last told: the phase, or 0 (quiet)
var _court_beams := true


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.SOL_HP_MULT
	stats.defense *= Tuning.SOL_DEF_MULT
	set_stats(stats)
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
		_mane_nodes = model.find_children("*mane*", "", true, false)
		for n in _mane_nodes:
			_mane_scale[n] = (n as Node3D).scale
	var base := max_hp / Tuning.SOL_HP_MULT   # shares of the base HP: the tankier body doesn't stretch topples
	break_max = base * Tuning.SOL_BREAK_SHARE
	mane_max = base * Tuning.SOL_MANE_SHARE
	mane_hp = mane_max


func is_open() -> bool:
	return moves.is_open() or stage == Stage.TOPPLED


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	if stage == Stage.TOPPLED:
		return "TOPPLED  ·  STRIKE NOW"
	for m in moves.running:
		if m.is_open():
			match m.id:
				"corona_beam": return "PANTING  ·  STRIKE NOW"
	return "OPEN  ·  STRIKE NOW" if is_open() else ""


func phase_name() -> String:
	return PHASE_NAMES[phase]


func gap() -> float:
	return SpireLeviathan.mode_gap(Tuning.SOL_GAP[phase] * pressure.gap_share(), mode)


func drop_point() -> Vector3:
	return _clamp_court(global_position, 2.0)


func _clamp_court(p: Vector3, margin: float) -> Vector3:
	var d := Vector3(p.x - center.x, 0.0, p.z - center.z)
	var r := COURT_R - margin
	if d.length() > r:
		d = d.normalized() * r
	return Vector3(center.x + d.x, 0.0, center.z + d.z)


# --- The host side of the move kit ------------------------------------------------------------------------

func move_origin() -> Vector3:
	return global_position


func move_parent() -> Node:
	return get_parent()


func move_players() -> Array:
	return _players_where(func(_p): return true)


## Every blow is a share of its strength x SOL_DMG_MULT; Fire hits harder on a player with no Fire resistance.
func move_deal(p: Node, mult: float, p_element: Enums.Element, can_block: bool) -> void:
	if p == null or not is_instance_valid(p) or p.is_dead():
		return
	var res: float = p.stats.get_res(p_element)
	var raw := stats.strength * dmg_mult * mult * Tuning.SOL_DMG_MULT * fire_mult(p_element, res)
	_deal(p, DamageCalc.unblockable(raw, p.stats.spirit, res), can_block)


## A Fire blow on a player with no Fire resistance hits SOL_FIRE_BONUS harder; any other blow, or any resistance, 1.
static func fire_mult(p_element: Enums.Element, res: float) -> float:
	return 1.0 + (Tuning.SOL_FIRE_BONUS if p_element == Enums.Element.FIRE and res <= 0.0 else 0.0)


func move_beat(beat: String, seconds: float) -> void:
	match [move_name, beat]:
		["beam", "tell"]: animate("so_flare", seconds)
		["beam", "strike"]: animate("so_sweep", -1.0)
		["beam", "recover"]: animate("so_pant", seconds)
		["pounce", "tell"]: animate("so_crouch", seconds)
		["pounce", "strike"]: animate("so_leap", seconds)
		["pounce", "recover"]: animate("so_land", seconds)
		["glare", "tell"]: animate("so_glare", seconds)
		["glare", "strike"]: animate("so_land", seconds)
		_: animate("so_ready", -1.0)


func move_set_pos(p: Vector3) -> void:
	global_position = Vector3(p.x, _ground_y + p.y, p.z)


func move_clamp(p: Vector3) -> Vector3:
	return _clamp_court(p, 2.0)


func move_add_piece(n: Node) -> void:
	_pieces.append(n)


# --- Damage: the openings, the break gauge and the mane --------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * OPEN_MULT if is_open() and not result.get("dot", false) else d


func mane_exposed(from: Node) -> bool:
	if is_open():
		return true
	if not (from is Node3D):
		return false
	var to: Vector3 = (from as Node3D).global_position - global_position
	to.y = 0.0
	return to.length() > 0.05 and _facing_angle(to) >= 180.0 - REAR_ARC * 0.5


func hp_floor() -> float:
	return pressure.hp_floor()


## Step 360: RoyalPressure's circles pause while this is false.
func strikes_ok() -> bool:
	return move_name != "glare"   # Glare asks you to stand in the shade


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
		return
	if pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead():
		return
	var dot: bool = result.get("dot", false)
	if is_open() and stage != Stage.TOPPLED and not dot:
		open_hits += 1
	if not is_mane_broken and not dot and mane_exposed(from):
		mane_hp -= taken
		if mane_hp <= 0.0:
			_break_mane()
	if stage not in [Stage.TOPPLED, Stage.ROAR]:
		if pressure.gauge_open():
			break_gauge += taken * (Tuning.SOL_OPEN_GAUGE if is_open() else 1.0)
		_check_topple()


## A parry or a stun weapon doesn't daze a boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage in [Stage.TOPPLED, Stage.ROAR] or moves.committed():
		return
	if pressure.gauge_open():
		break_gauge += break_max * 0.15
	_check_topple()


func _check_topple() -> void:
	if break_gauge >= break_max and stage not in [Stage.TOPPLED, Stage.ROAR] and not moves.committed():
		_topple()


func _topple() -> void:
	topples += 1
	pressure.toppled()
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	moves.cancel_all()
	_enter(Stage.TOPPLED, TOPPLE_TIME)
	animate("so_topple", TOPPLE_TIME)
	if is_inside_tree():
		popup_text("Toppled!", Color(1.0, 0.8, 0.4))
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("bulwark_clank", global_position, 3.0, 0.6)
	toppled_now.emit()


func _break_mane() -> void:
	is_mane_broken = true
	mane_hp = 0.0
	for n in _mane_nodes:
		if is_instance_valid(n):
			(n as Node3D).visible = false
	if is_inside_tree():
		var top := global_position + Vector3(0, 3.6, 0)
		for i in 4:
			ImpactFx.burst(get_parent(), top, Vector3(sin(i * 1.6), 0.6, cos(i * 1.6)), Color(1.0, 0.75, 0.3), 10)
		Sfx.play("sun_flare", top, 4.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
		popup_text("The corona shatters!", Color(1.0, 0.85, 0.4))
	mane_broke.emit()


## The mane glows full while it hunts and dims while it pants.
func _sync_dim() -> void:
	var dim := moves.is_open() and not is_mane_broken
	if dim == _dimmed:
		return
	_dimmed = dim
	for n in _mane_nodes:
		if is_instance_valid(n):
			(n as Node3D).scale = (_mane_scale[n] as Vector3) * (0.72 if dim else 1.0)


# --- The brain ---------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not _anchored:
		_anchored = true
		_ground_y = global_position.y
		center = Vector3(global_position.x, 0.0, global_position.z) - START
		if arena == null:
			arena = get_parent().court if get_parent() is DawnSanctum else get_parent()
		if twist == &"phase2" and phase == 1:
			phase = 2
			_turn_t = Tuning.SOL_TURN_EVERY * 0.6
			phase_changed.emit(phase)
	if is_dead():
		return
	if hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	_check_phase()
	_tick_arena(delta)
	moves.tick(delta)
	pressure.tick(delta, stage in [Stage.TOPPLED, Stage.ROAR])
	_sync_dim()
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			if _ready_in > 0.0:
				_ready_in -= delta
				if _ready_in <= 0.0:
					animate("so_ready", -1.0)
			_turn_to(target.global_position, delta, 2.2)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_move()
		Stage.MOVE:
			_steer(delta)
			if moves.running.is_empty():
				pressure.move_done()
				_idle(1.0)
		Stage.TOPPLED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, 0.5)
				animate("so_recover", 0.5)
		Stage.RECOVER, Stage.ROAR:
			if _stage_t <= 0.0:
				_idle(1.0)


## It faces what it is about to do: a lit beam (the mouth is where it starts; the head swings to its first line in the tell's last
## BEAM_LEAD s), the spot it will land on, and you for everything else. Step 386: a pounce was never turned for, so it leapt
## sideways or backwards, and once the first beam had been fired nothing else was turned for either.
func _steer(delta: float) -> void:
	if moves.running.is_empty():
		return
	var m: BossMove = moves.running[moves.running.size() - 1]
	var lit := m.beat == BossMove.Beat.ACTIVE
	if m is CoronaBeam:
		var b := m as CoronaBeam
		if lit or (b.beat == BossMove.Beat.TELL and b.tell_left() < BEAM_LEAD):
			var a := b.angle if lit else b.angle0
			face(Vector3(cos(a), 0.0, sin(a)), delta, 12.0 if lit else 7.0)
		elif b.beat == BossMove.Beat.TELL:
			_turn_to(target.global_position, delta, 3.0)
	elif m is SunfallPounce:
		if (m as SunfallPounce).to.distance_to(Vector3(global_position.x, 0.0, global_position.z)) > 0.6 and not (m as SunfallPounce).landed:
			_turn_to((m as SunfallPounce).to, delta, 9.0)
	elif m.beat == BossMove.Beat.TELL:
		_turn_to(target.global_position, delta, 3.0)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


func _idle(share: float) -> void:
	var leapt := move_name == "pounce"
	_enter(Stage.IDLE, 0.0)
	move_name = ""
	_attack_timer = gap() * share
	_ready_in = LAND_TIME if leapt else 0.0
	animate("so_land" if leapt else "so_ready", LAND_TIME if leapt else -1.0)   # a leap is landed on bent legs, not snapped upright
	global_position.y = _ground_y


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
	var which: String = list[_move_index % list.size()]
	_move_index += 1
	match which:
		"beam": _start_beam()
		"pounce": _start_pounce()
		"glare": _start_glare()


func _start_beam() -> void:
	var m := CoronaBeam.new()
	m.mirrors = [] if is_mane_broken else _court_mirrors()
	m.spin = _spin
	_spin = -_spin
	last_beam = m
	beams += 1
	_run(m, "beam")


func _start_pounce() -> void:
	pounces += 1
	_run(SunfallPounce.new(), "pounce")


func _start_glare() -> void:
	var g := Glare.new()
	g.shades = _live_shades()
	g.court = center
	g.court_radius = COURT_R
	g.dmg_scale = 0.5 if is_mane_broken else 1.0
	glares += 1
	_run(g, "glare")


func _run(m: BossMove, p_name: String) -> void:
	move_name = p_name
	_enter(Stage.MOVE, 0.0)
	if not moves.start(m, self, target):
		_idle(0.5)


func _court_mirrors() -> Array:
	var out: Array = []
	if arena != null and "court_posts" in arena:
		for p in arena.court_posts:
			if is_instance_valid(p) and p.mirror != null:
				out.append(p.mirror)
	return out


func _live_shades() -> Array:
	if arena != null and arena.has_method("live_shades"):
		return arena.live_shades()
	return []


func _check_phase() -> void:
	if phase >= MAX_PHASE or hp / max_hp > PHASE_HP[phase]:
		return
	if moves.committed() or stage == Stage.MOVE and not moves.running.is_empty() and moves.running.any(
			func(m: BossMove): return m.beat == BossMove.Beat.TELL):
		return   # finish the move in hand, then roar
	_advance_phase()


func _advance_phase() -> void:
	phase += 1
	pressure.phase_began()
	_move_index = 0
	moves.cancel_all()
	_roar()
	if phase == 2:
		_turn_t = Tuning.SOL_TURN_EVERY * 0.6
	elif phase == 3:
		_fall_t = 5.0
	phase_changed.emit(phase)


## The court's flares and sun-eyes follow the fight; it is told only when something changes.
func _sync_court() -> void:
	var quiet := stage == Stage.ROAR or stage == Stage.TOPPLED
	_wake(0 if quiet else phase, move_name != "glare")


func _wake(p_level: int, p_beams: bool = true) -> void:
	if p_level == _court_level and p_beams == _court_beams:
		return
	_court_level = p_level
	_court_beams = p_beams
	if is_instance_valid(arena) and arena.has_method("wake_court"):
		arena.wake_court(p_level, p_beams)


func _roar() -> void:
	_enter(Stage.ROAR, ROAR_TIME)
	animate("so_roar", ROAR_TIME)
	if not is_inside_tree():
		return
	Sfx.play("lion_roar", global_position + Vector3(0, 2.0, 0), 4.0, 0.8)
	WaveRing.pulse(get_parent(), global_position, 1.0, ROAR_PUSH, 0.5, Color(1.0, 0.8, 0.4), 0.8)
	get_tree().call_group("camera_rig", "add_trauma", 0.5)
	for p in _players_where(func(p): return Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() < ROAR_PUSH):
		var away: Vector3 = p.global_position - global_position
		away.y = 0.0
		if p.has_method("shove"):
			p.shove(away.normalized() * 9.0)


# --- The arena changes (phases 2 and 3) -------------------------------------------------------------------

func _beam_lit() -> bool:
	return moves.running.any(func(m: BossMove): return m is CoronaBeam and m.beat != BossMove.Beat.OPENING)


func _tick_arena(delta: float) -> void:
	if not is_instance_valid(arena):
		return
	_sync_court()
	if phase >= 2 and stage != Stage.ROAR:
		_turn_t -= delta
		if _turn_t <= 0.0 and not _beam_lit():
			_turn_t = Tuning.SOL_TURN_EVERY
			_turn_mirror()
	if phase >= 3 and stage != Stage.ROAR:
		_tick_fall(delta)


## One mirror a notch, in turn (the same 45 degrees a player's press turns it).
func _turn_mirror() -> void:
	var posts: Array = arena.court_posts
	if posts.is_empty():
		return
	var p = posts[_mirror_next % posts.size()]
	_mirror_next += 1
	if is_instance_valid(p):
		p.turn_once()
		mirror_turns += 1
		if is_inside_tree():
			Sfx.play("slab_crack", p.global_position, 0.0, 1.4)


func _tick_fall(delta: float) -> void:
	if _falling >= 0:
		_fall_left -= delta
		if _fall_left <= 0.0:
			_crash(_falling)
			_falling = -1
		return
	_fall_t -= delta
	if _fall_t > 0.0 or arena.pillars_standing() <= 1:
		return
	_fall_t = Tuning.SOL_FALL_EVERY
	# the pillar nearest to you falls first: shade is taken from where you are standing
	var best := -1
	var bd := INF
	for i in arena.court_pillars.size():
		if arena.court_live[i]:
			var d: float = target.global_position.distance_to(arena.court_pillars[i])
			if d < bd:
				bd = d
				best = i
	if best < 0:
		return
	_falling = best
	_fall_left = Tuning.SOL_FALL_TELL
	if is_inside_tree():
		_pieces.append(AttackTelegraph.circle(get_parent(), arena.court_pillars[best], FALL_RADIUS, Tuning.SOL_FALL_TELL))
		Sfx.play("slab_crack", arena.court_pillars[best], 2.0, 0.6)
		if arena.has_method("shake_pillar"):
			arena.shake_pillar(best, Tuning.SOL_FALL_TELL)


func _crash(i: int) -> void:
	var at: Vector3 = arena.court_pillars[i]
	for p in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, at, FALL_RADIUS, p.telegraph_margin())):
		move_deal(p, Tuning.SOL_FALL_BLOW, Enums.Element.NEUTRAL, false)
	arena.fall_pillar(i)
	pillars_fallen += 1
	if is_inside_tree():
		Sfx.play("slab_crack", at, 5.0, 0.5)
		get_tree().call_group("camera_rig", "add_trauma", 0.4)
		for k in 3:
			ImpactFx.burst(get_parent(), at + Vector3(0, 2.0, 0), Vector3(sin(k * 2.1), 0.5, cos(k * 2.1)), Color(0.8, 0.75, 0.65), 8)
	pillar_fell.emit(i)


# --- Cleanup -------------------------------------------------------------------------------------------------

## Takes down everything this fight put in the arena so a retry starts clean.
func clear_arena() -> void:
	moves.cancel_all()
	pressure.clear()
	for n in _pieces:
		if is_instance_valid(n):
			n.queue_free()
	_pieces.clear()
	_falling = -1
	_wake(0)


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	if is_inside_tree():
		popup_text("The Solarch falls!", Color(1.0, 0.9, 0.55))
	super._on_died()
