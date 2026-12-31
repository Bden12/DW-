class_name Wickgulper
extends Enemy
## The Wickgulper (step 474, GDD 20 and 18; its look step 464): the endless Deep's colossus, a cave angler that eats light. A mini-boss of two
## phases, one cave in every tenth row below the Gate. The Lode Warden wants you by a light; this one wants the light, so you must leave it.
## What it is fought over (glowcaps, the beetle's lamp, the cave's hazards) is the GulperLair; without one it makes its own.
##   GULP    a red lane to the light nearest you, a thrown glowseed before any: the light goes down and sticks, "Choking!", the main opening,
##           and what it swallowed shines through its side: a safe circle round it while it chokes
##   LUNGE   a red lane through you to the wall; its jaws hang there if it caught nobody
##   SNAP    a red cone, close; FALSE LAMPS: little lamps flung from its lure, each in a red ring, that burst. They hold off nothing
## The cave (step 679): two of its hazards are awake along the walls from the start, and while it is stuck or toppled one strikes beside it.
## Phase 2, "Dark Water": it drinks the beetle's lamp and all four wake. Break gauge -> toppled: it coughs the lamp up again.
## Its lure can be broken in openings: one false lamp a fling after that, and an extra drop.

signal phase_changed(phase: int)
signal toppled_now
signal lure_broke
signal fed_on(seed: bool)

enum Stage { IDLE, MOVE, ROAR, TOPPLED, RECOVER }

const PHASE_HP := [1.0, 0.5]
const MAX_PHASE := 2
const PHASES := ["", "Hungry", "Dark Water"]
const ROTATION := [[], ["gulp", "snap", "lamps", "gulp", "lunge", "snap"], ["lamps", "gulp", "lunge", "snap", "gulp", "lamps", "lunge"]]
const MODEL_SCALE := 2.1
const ROAR_TIME := 1.7
const ROAR_PUSH := 8.0
const RECOVER_TIME := 0.6
const WALL_MARGIN := 2.8
const PASS_OUT := 8.0            # m/s: how fast it slides you out from under it
const SNAP_REACH := 7.0
const SNAP_ANGLE := 100.0
const FAKE_FLIGHT := 0.35
const BLUE := Color(0.55, 0.8, 1.0)
const LURE := Color(1.0, 0.80, 0.56)      # as the beetle's: that is the trick
## How far its jaw hangs (radians, 0 shut) by clip.
const JAW := {"wg_ready": 0.1, "wg_gape": 0.6, "wg_crawl": 0.62, "wg_choke": 0.34, "wg_shake": 0.22, "wg_coil": 0.4, "wg_hang": 0.3, "wg_cock": 0.55,
	"wg_snap": 0.0, "wg_dip": 0.12, "wg_fling": 0.2, "wg_topple": 0.42, "wg_up": 0.15, "wg_roar": 0.65}

var lair: GulperLair
var phase := 1
var stage: Stage = Stage.IDLE
var moves := BossMoveSet.new()
var pressure := RoyalPressure.new(self, [], Enums.Element.DARK)
var break_gauge := 0.0
var break_max := 1.0
var lure_hp := 1.0
var lure_max := 1.0
var lure_broken := false
var hold := false               # tests and tools: the brain stands still
# What happened (tests, the bot, tools).
var topples := 0
var open_hits := 0
var fed := 0
var stuck := 0
var uses := {}
var strikes: Array = []         # the cave's, beside it: [node, s left]
var struck := 0

var _anchored := false
var _cave := RoomClock.new()
var _cur: BossMove
var _stage_t := 0.0
var _attack_timer := 1.2
var _move_index := 0
var _last_at := Vector3.ZERO
var _passing: Array = []
var _look := {}                 # `dress`: {gut, lure (materials), glow, belly (lights)}
var _gut_circle := {}
var _gut := 0.0                 # 0..1: how bright what it swallowed burns
var _jaw := 0.1
var _clip := "wg_ready"
var _t := 0.0


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.WG_HP_MULT
	set_stats(stats)
	pressure.hold_moves = Tuning.WG_PHASE_MOVES
	break_max = max_hp * Tuning.WG_BREAK_SHARE
	lure_max = max_hp * Tuning.WG_LURE_SHARE
	lure_hp = lure_max
	popup_lift = 1.2
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
		_look = dress(model)


## The see-through gullet, the false lamp and their lights. It goes by joint and part names only, so the model may change under it.
static func dress(m: CreatureModel) -> Dictionary:
	var out := {}
	for mi: MeshInstance3D in m.find_children("*sac*", "MeshInstance3D", true, false):
		var mat := ShaderMaterial.new()
		var lure := String(mi.name).begins_with("Stalk")
		mat.shader = load("res://scripts/visuals/shaders/%s.gdshader" % ("lode_lamp" if lure else "wick_throat"))
		if not lure:
			var noise := NoiseTexture2D.new()
			noise.seamless = true
			noise.noise = FastNoiseLite.new()
			(noise.noise as FastNoiseLite).frequency = 0.02
			mat.set_shader_parameter(&"grain", noise)
		mat.set_shader_parameter(&"power", 1.9 if lure else 0.0)
		mi.material_override = mat
		out["lure" if lure else "gut"] = mat
	if m.extra_joints.has("Stalk"):
		var glow := OmniLight3D.new()
		glow.light_color = LURE
		glow.light_energy = 2.2
		glow.omni_range = 4.5
		glow.position = Vector3(0, 0.45, -0.88)
		m.extra_joints["Stalk"].add_child(glow)
		out["glow"] = glow
	return out


# --- Where it fights ----------------------------------------------------------------------------------------

func set_lair(l: GulperLair) -> void:
	lair = l
	lair.mode = mode
	lair.overload = overload
	_anchored = true


## The lair the dungeon made for it, or one of its own round the spot it was placed on.
func _anchor() -> void:
	var l: GulperLair = null
	for n in get_tree().get_nodes_in_group("gulper_lair"):
		if not n.is_queued_for_deletion():
			l = n
	if l == null:
		l = GulperLair.new()
		l.position = _flat(global_position)
		move_add_piece(l)
	set_lair(l)
	l.wake()
	if l.light != null:
		_gut_circle = l.light.add_lamp(self, Tuning.WG_GUT_LIGHT, 0.0)
		var belly := OmniLight3D.new()
		belly.light_color = LodeHall.FLAME
		belly.light_energy = 0.0
		belly.omni_range = Tuning.WG_GUT_LIGHT * 1.6
		belly.position = Vector3(0, 2.6, 0)
		add_child(belly)
		_look["belly"] = belly
	_last_at = global_position


func center() -> Vector3:
	return _flat(lair.world(Vector3.ZERO)) if lair != null else _flat(global_position)


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	if lair == null:
		return _flat(p)
	var c := center()
	return Vector3(clampf(p.x, c.x - lair.half.x + margin, c.x + lair.half.x - margin), 0.0,
		clampf(p.z, c.z - lair.half.y + margin, c.z + lair.half.y - margin))


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 3.0)


# --- Boss bar ----------------------------------------------------------------------------------------------

func is_open() -> bool:
	return moves.is_open() or stage == Stage.TOPPLED


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func phase_name() -> String:
	return PHASES[phase]


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	var out := ""
	if stage == Stage.TOPPLED:
		out = "TOPPLED  ·  STRIKE NOW"
	elif moves.is_open() and _cur != null:
		out = "%s  ·  STRIKE NOW" % open_text()
	elif _cur is WickMoves.Gulp and _cur.is_running():
		out = "GOING FOR THE LIGHT"
	if lure_broken:
		out += ("   ·   " if out != "" else "") + "LURE BROKEN"
	return out


func open_text() -> String:
	match _cur.id:
		"gulp": return "CHOKING" if (_cur as WickMoves.Gulp).fed else "NOTHING THERE"
		"lunge": return "JAWS STUCK" if not _cur.hit_any else "TURNING"
	return "OPEN"


func gap() -> float:
	return SpireLeviathan.mode_gap(Tuning.WG_GAP[phase] * pressure.gap_share(), mode)


# --- The kit's host methods (BossMove header) --------------------------------------------------------------

func move_origin() -> Vector3:
	return global_position


func move_parent() -> Node:
	return get_parent()


func move_players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return p is Combatant and not p.is_dead()) if is_inside_tree() else []


func move_deal(p: Combatant, mult: float, p_element: Enums.Element, can_block: bool) -> void:
	_deal(p, blow_on(p, mult, p_element), can_block)


## What a blow of `mult` costs `p`, before the roll.
func blow_on(p: Combatant, mult: float, p_element: Enums.Element) -> float:
	return DamageCalc.unblockable(stats.strength * dmg_mult * mult * Tuning.WG_DMG_MULT, p.stats.spirit, p.stats.get_res(p_element))


func move_beat(beat: String, seconds: float) -> void:
	var key := clip(_cur.id if _cur != null else "", beat)
	if key != "":
		_play(key, minf(seconds, 60.0))


func move_set_pos(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)


func move_clamp(p: Vector3) -> Vector3:
	return _clamp_in_arena(p, WALL_MARGIN)


func move_shove(p, v: Vector3) -> void:
	if p.has_method("shove"):
		p.shove(v)


func move_add_piece(n: Node) -> void:
	if get_parent() == null:
		return
	if Engine.is_in_physics_frame():
		get_parent().add_child.call_deferred(n)
	else:
		get_parent().add_child(n)


func clip(move: String, beat: String) -> String:
	match [move, beat]:
		["gulp", "tell"]: return "wg_gape"
		["gulp", "strike"], ["lunge", "strike"]: return "wg_crawl"
		["gulp", "recover"]: return "wg_choke" if (_cur as WickMoves.Gulp).fed else "wg_shake"
		["lunge", "tell"]: return "wg_coil"
		["lunge", "recover"]: return "wg_shake" if _cur.hit_any else "wg_hang"
		["snap", "tell"]: return "wg_cock"
		["snap", "strike"]: return "wg_snap"
		["lamps", "tell"]: return "wg_dip"
		["lamps", "strike"]: return "wg_fling"
	return ""


func _play(key: String, seconds: float = -1.0) -> void:
	_clip = key
	animate(key, seconds)


# --- Damage ------------------------------------------------------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * Tuning.WG_OPEN_MULT if is_open() and not result.get("dot", false) else d


func hp_floor() -> float:
	return pressure.hp_floor()


## RoyalPressure asks (no circles here).
func strikes_ok() -> bool:
	return false


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead() or result.get("dot", false):
		return
	if is_open():
		if stage != Stage.TOPPLED:
			open_hits += 1
		_hurt_lure(taken)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and pressure.gauge_open():
		break_gauge += taken * (Tuning.WG_OPEN_GAUGE if is_open() else 1.0)


## A parry or a stun doesn't daze it; it shakes the gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage in [Stage.TOPPLED, Stage.ROAR] or moves.committed():
		return
	if pressure.gauge_open():
		break_gauge += break_max * 0.15


func _hurt_lure(amount: float) -> void:
	if lure_broken:
		return
	lure_hp -= amount
	if lure_hp <= 0.0:
		_break_lure()


func _break_lure() -> void:
	lure_broken = true
	lure_hp = 0.0
	var at := lure_point()
	if model != null and model.extra_joints.has("Stalk"):
		(model.extra_joints["Stalk"] as Node3D).visible = false
	if is_inside_tree():
		popup_text("Its lure breaks!", BLUE)
		RewardFx.burst(get_parent(), at, LURE, 30, 5.5, 0.9)
		Sfx.play("lamp_burst", at, 3.0, 1.15)
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
	lure_broke.emit()


## Where its false lamp hangs, in the world.
func lure_point() -> Vector3:
	if model != null and is_inside_tree() and model.extra_joints.has("Stalk"):
		return (model.extra_joints["Stalk"] as Node3D).global_transform * Vector3(0, 0.45, -0.88)
	return (global_transform if is_inside_tree() else transform) * Vector3(0, 3.0, -3.0)


func _topple() -> void:
	topples += 1
	pressure.toppled()
	break_gauge = 0.0
	break_max *= Tuning.WG_BREAK_GROWTH
	moves.cancel_all()
	_cur = null
	_enter(Stage.TOPPLED, Tuning.WG_TOPPLE)
	_play("wg_topple", Tuning.WG_TOPPLE)
	if lair != null and lair.cough() and is_inside_tree():
		popup_text("It coughs up the lamp!", BLUE)
		if is_instance_valid(lair.beetle):
			RewardFx.motes_to(get_parent(), global_position + Vector3(0, 1.4, 0), lair.beetle, LodeHall.FLAME, 16)
	elif is_inside_tree():
		popup_text("Toppled!", BLUE)
	if is_inside_tree():
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("post_fall", global_position, 2.0, 0.9)
	toppled_now.emit()


# --- The brain ---------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	velocity = Vector3.ZERO
	if not _anchored and is_inside_tree():
		_anchor()
	if is_dead() or hold:
		return
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	moves.tick(delta)
	_pass_players()
	pressure.tick(delta, true)
	_tick_cave(delta)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and break_gauge >= break_max and not moves.committed():
		_topple()
		return
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			_turn_to(target.global_position, delta, 3.0)
			_walk(delta)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_move()
		Stage.MOVE:
			_tick_move(delta)
			if _cur == null or _cur.is_done():
				pressure.move_done()
				_idle(1.0)
		Stage.TOPPLED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, RECOVER_TIME)
				_play("wg_up", RECOVER_TIME)
		Stage.RECOVER, Stage.ROAR:
			if _stage_t <= 0.0:
				_idle(0.6)
	# What the gait reads: how far a rush really carried it this step.
	if _cur is LaneRush and delta > 0.0:
		velocity = _flat(global_position - _last_at) / delta
	_last_at = global_position


## The cave's own hazards, run from here: at half pace while it is toppled, though what strikes beside it always gives its whole warning.
func _tick_cave(delta: float) -> void:
	if lair == null:
		return
	lair.stir(Tuning.WG_CAVE[phase])
	var pace := Tuning.BOSS_TOPPLE_PACE if stage == Stage.TOPPLED else 1.0
	for s in strikes:
		if is_instance_valid(s[0]) and s[0].is_inside_tree():
			s[0].advance(delta)
			s[1] -= delta
			if s[1] <= 0.0 and not s[0].is_queued_for_deletion():
				s[0].queue_free()
	strikes = strikes.filter(func(s): return is_instance_valid(s[0]) and not s[0].is_queued_for_deletion())
	var open := stage == Stage.TOPPLED or moves.running.any(func(m): return m.is_open() and (m.opening_left >= Tuning.WG_CAVE_LONG or struck > 0 and _cave._was_open))
	lair.run(delta * pace, _flat(global_position) if open else Vector3.INF)
	var warning := strikes.any(func(s): return GulperLair.warns(s[0])) \
		or lair.hazards.any(func(h): return is_instance_valid(h) and h.is_inside_tree() and GulperLair.warns(h) and h.global_position.distance_to(global_position) < GulperLair.NEAR)
	if not _cave.due(delta, open, pace, not open or warning or not RoomClock.has_room(self)):
		return
	_cave.left = Tuning.WG_CAVE_OPEN_REST
	struck += 1
	var d := _to_target()
	var at := _flat(global_position) + d * (body_radius + 0.5 + hit_radius()) * 0.5
	var h := lair.strike(lair.to_local(_clamp_in_arena(at, 0.5)), atan2(d.x, d.z))
	strikes.append([h, GulperLair.strike_time(h)])


func _tick_move(delta: float) -> void:
	if _cur is LaneRush and _cur.is_running():
		if not _cur.is_open():
			_turn_to(global_position + (_cur as LaneRush).dir * 4.0, delta, 12.0)
	elif _cur != null and _cur.beat == BossMove.Beat.TELL:
		_turn_to(target.global_position, delta, 2.4)


## A rush runs over whoever is in its lane and on, never carrying them into the wall (as the Knellborn's, step 434).
func _pass_players() -> void:
	if not is_inside_tree():
		return
	var rushing: bool = _cur is LaneRush and _cur.is_running() and (_cur as LaneRush).running
	for p in get_tree().get_nodes_in_group("players"):
		if not p is PhysicsBody3D:
			continue
		if rushing:
			if p not in _passing:
				_passing.append(p)
				add_collision_exception_with(p)
		elif p in _passing:
			var off := _flat(p.global_position - global_position)
			if off.length() > body_radius + 0.7:
				_passing.erase(p)
				remove_collision_exception_with(p)
			else:
				var open_side := (center() - _flat(global_position)).normalized()
				var out := off.normalized() + open_side * 0.6
				if off.normalized().dot(open_side) < -0.3:      # between it and the wall: along the wall first
					var along := open_side.cross(Vector3.UP)
					out = along if off.dot(along) >= 0.0 else -along
				move_shove(p, (out.normalized() if out.length() > 0.1 else Vector3.BACK) * PASS_OUT)


func _walk(delta: float) -> void:
	var to := _flat(target.global_position - global_position)
	if to.length() < Tuning.WG_NEAR:
		return
	velocity = to.normalized() * Tuning.WG_WALK
	global_position = _clamp_in_arena(global_position + velocity * delta, WALL_MARGIN)


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


func _idle(share: float) -> void:
	_cur = null
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	_play("wg_ready")


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := _flat(p - global_position)
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


func _next_move() -> void:
	if phase < MAX_PHASE and hp / max_hp <= PHASE_HP[phase]:
		_advance_phase()
		return
	var extra := hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + gap()
		return
	var list: Array = ROTATION[phase]
	for _try in list.size() + 1:
		var which: String = list[_move_index % list.size()]
		_move_index += 1
		if use(which):
			return


## Start the move called `which`; false if there is none by that name.
func use(which: String) -> bool:
	var m := make_move(which)
	if m == null:
		return false
	uses[m.id] = int(uses.get(m.id, 0)) + 1
	_cur = m
	_enter(Stage.MOVE, 0.0)
	if not moves.start(m, self, target, 1.0, true):
		_idle(1.0)
	return true


# --- Moves -------------------------------------------------------------------------------------------------

func make_move(which: String) -> BossMove:
	match which:
		"gulp":
			var prey := target.global_position if is_instance_valid(target) else global_position
			var m := lair.meal(prey, global_position) if lair != null else {}
			return WickMoves.Gulp.new(lair, m) if not m.is_empty() else _lunge()      # nothing it will eat: you, then
		"lunge": return _lunge()
		"snap":      # out of its reach it flings lamps at you instead
			if is_instance_valid(target) and _flat(target.global_position - global_position).length() > SNAP_REACH + 2.5:
				return _lamps()
			return _snap()
		"lamps": return _lamps()
	return null


func _lunge() -> WickMoves.Lunge:
	var m := WickMoves.Lunge.new(phase)
	m.on_leg = func(i: int, _from: Vector3, to: Vector3) -> void:
		if i < m_legs() - 1 or not is_inside_tree():
			return
		stuck += int(not _cur.hit_any)
		Sfx.play("wick_snap", to + Vector3(0, 1.0, 0), 3.0, 0.8)
		ImpactFx.burst(get_parent(), to + (_cur as LaneRush).dir * 2.4 + Vector3(0, 0.6, 0), -(_cur as LaneRush).dir + Vector3.UP, LodeWarden.DUST, 14)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
	return m


func m_legs() -> int:
	return (_cur as LaneRush).legs if _cur is LaneRush else 1


## A light has gone down (the Gulp calls it).
func swallowed(m: Dictionary) -> void:
	fed += 1
	_gut = 1.0
	if is_inside_tree():
		var at: Vector3 = m.at + Vector3(0, 1.0, 0)
		popup_text("Choking!", BLUE)
		Sfx.play("wick_gulp", at, 4.0)
		RewardFx.burst(get_parent(), at, GulperLair.COLOR, 24, 4.0, 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
	fed_on.emit(m.cap < 0)


func _snap() -> PatternMove:
	var m := PatternMove.new("snap", Enums.Element.DARK)
	m.shot({"tell": 0.9, "shape": "cone", "r": SNAP_REACH, "ang": SNAP_ANGLE, "blow": Tuning.WG_BLOWS.snap,
		"aim": func(s: Dictionary) -> void:
			s.pos = _flat(global_position)
			s.dir = _to_target(),
		"fx": func(s: Dictionary) -> void:
			Sfx.play("wick_snap", s.pos + s.dir * 3.0 + Vector3(0, 1.0, 0), 2.0)
			ImpactFx.burst(get_parent(), s.pos + s.dir * 4.0 + Vector3(0, 0.3, 0), s.dir + Vector3.UP * 0.5, LodeWarden.DUST, 10)
			get_tree().call_group("camera_rig", "add_trauma", 0.2)})
	return m


## Little lamps off its lure: one to where you stand, one after another, then (phase 2) two beside you together. They look like light; they keep
## off nothing. Without the lure it can still spit one.
func _lamps() -> PatternMove:
	var m := PatternMove.new("lamps", Enums.Element.DARK)
	m.beat_each = true
	for i in (Tuning.WG_FAKES_BROKEN if lure_broken else int(Tuning.WG_FAKES[phase])):
		var beside := 0.0 if i < 3 else (1.0 if i == 3 else -1.0)
		m.shot({"at": 0.6 * mini(i, 3), "tell": 1.05, "r": Tuning.WG_FAKE_RING, "blow": Tuning.WG_BLOWS.lamp,
			"aim": func(s: Dictionary) -> void:
				var at := _flat(target.global_position) if is_instance_valid(target) else center()
				s.pos = _clamp_in_arena(at + _to_target().cross(Vector3.UP) * beside * 5.0, -1.0)
				_fling(s.pos, s.tell),
			"fx": func(s: Dictionary) -> void:
				Sfx.play("lamp_burst", s.pos + Vector3(0, 0.4, 0), -2.0, 1.3 + 0.05 * i)
				RewardFx.burst(get_parent(), s.pos + Vector3(0, 0.4, 0), LURE, 16, 4.5, 0.6)})
	return m


## One of them on its way, and where it lies until it bursts. It goes by itself, whatever becomes of the move.
func _fling(to: Vector3, life: float) -> void:
	if not is_inside_tree():
		return
	var n := FalseLamp.new()
	n.from = lure_point()
	n.to = to + Vector3(0, 0.3, 0)
	n.life = life
	n.position = n.from
	move_add_piece(n)
	Sfx.play("deep_throw", n.from, -2.0, 0.8)


func _to_target() -> Vector3:
	var d := _flat(target.global_position - global_position) if is_instance_valid(target) else forward()
	return d.normalized() if d.length() > 0.1 else forward()


# --- Phases ------------------------------------------------------------------------------------------------

func _advance_phase() -> void:
	phase += 1
	pressure.phase_began()
	_move_index = 0
	_cur = null
	_enter(Stage.ROAR, ROAR_TIME)
	_play("wg_roar", ROAR_TIME)
	if is_inside_tree():
		Sfx.play("wick_roar", global_position + Vector3(0, 2.0, 0), 5.0)
		WaveRing.pulse(get_parent(), global_position, 1.0, ROAR_PUSH, 0.5, Color(0.6, 0.5, 0.75), 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
		for p in _players_where(func(q): return _flat(q.global_position - global_position).length() < ROAR_PUSH):
			var away := _flat(p.global_position - global_position)
			move_shove(p, (away.normalized() if away.length() > 0.1 else Vector3.BACK) * 9.0)
	if lair != null:
		lair.drink(self)
	phase_changed.emit(phase)


# --- How it looks -------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super._process(delta)
	if model == null:
		return
	_t += delta
	var choking: bool = _cur is WickMoves.Gulp and _cur.is_open() and (_cur as WickMoves.Gulp).fed
	_gut = move_toward(_gut, 1.0 if choking else 0.0, delta * (4.0 if choking else 1.4))
	if _look.has("gut"):
		(_look.gut as ShaderMaterial).set_shader_parameter(&"power", _gut * (1.0 + 0.15 * sin(_t * 9.0)))
	if _look.has("belly"):
		(_look.belly as OmniLight3D).light_energy = 2.8 * _gut
	if not _gut_circle.is_empty():
		_gut_circle.power = _gut
	if _look.has("lure"):
		var dying := 0.0 if is_dead() else 1.9 + 0.15 * sin(_t * 2.1)
		(_look.lure as ShaderMaterial).set_shader_parameter(&"power", dying)
		(_look.glow as OmniLight3D).light_energy = dying * 1.15
	_move_jaw(delta)


## The jaw and the stalk are its own to move: the clip says how far the one hangs, and the other swings with it.
func _move_jaw(delta: float) -> void:
	var want: float = JAW.get(_clip, 0.1)
	if _clip == "wg_choke":
		want += 0.22 * sin(_t * 13.0)
	elif _clip in ["wg_ready", "wg_topple"]:
		want += 0.05 * sin(_t * 1.7)
	_jaw = lerpf(_jaw, 0.0 if is_dead() else want, MoveFeel.smooth(28.0 if want < _jaw else 9.0, delta))
	var j := model.extra_joints.get("Jaw") as Node3D
	if j != null:
		j.rotation.x = -_jaw
	var s := model.extra_joints.get("Stalk") as Node3D
	if s != null:
		var dip := {"wg_dip": 0.55, "wg_fling": -0.5, "wg_crawl": 0.35, "wg_topple": -0.3}.get(_clip, 0.0) as float
		s.rotation.x = lerpf(s.rotation.x, dip + 0.08 * sin(_t * 1.3), MoveFeel.smooth(8.0, delta))
		s.rotation.z = 0.12 * sin(_t * 0.9)


# --- Death and retries -------------------------------------------------------------------------------------

func clear_arena() -> void:
	moves.cancel_all()
	pressure.clear()
	for s in strikes:
		if is_instance_valid(s[0]):
			s[0].queue_free()
	strikes.clear()
	_cave.restart(0.0)
	if not _gut_circle.is_empty() and lair != null and is_instance_valid(lair) and lair.light != null and is_instance_valid(lair.light):
		lair.light.remove_lamp(_gut_circle)
	_gut_circle = {}


func _exit_tree() -> void:
	if is_dead() or hp <= 0.0:
		return
	clear_arena()
	if lair != null and is_instance_valid(lair) and lair.is_inside_tree() and not lair.is_queued_for_deletion():
		lair.reset()


func _on_died() -> void:
	clear_arena()
	if lair != null:
		lair.restore()
	if is_inside_tree():
		popup_text("The light gets out", BLUE)
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("wick_roar", global_position + Vector3(0, 1.5, 0), 3.0, 0.7)
	super._on_died()


## A false lamp: it flies, lies there and is gone, by its own clock, whatever becomes of the boss. Only a picture: the ring under it is the danger,
## and it has no circle in the Hush.
class FalseLamp extends Node3D:
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var life := 1.0
	var _t := 0.0

	func _ready() -> void:
		var m := LodeHall.piece(&"great_lamp")
		m.scale = Vector3.ONE * 0.55
		add_child(m)
		var glow := OmniLight3D.new()
		glow.light_color = LURE
		glow.light_energy = 1.6
		glow.omni_range = 3.0
		glow.position = Vector3(0, 0.6, 0)
		add_child(glow)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life:
			queue_free()
			return
		var k := minf(_t / FAKE_FLIGHT, 1.0)
		position = from.lerp(to, k) + Vector3(0, 6.0 * k * (1.0 - k), 0)
		rotation = Vector3(k * TAU, k * 4.0, 0)
