class_name Knellborn
extends Enemy
## What the four Knellborn share (step 427, docs/PLAN-knellborn.md; GDD 18 "The Knellborn"): the bosses of the second floors, each grown round a
## piece of the one great bell. A Knellborn fights with kit moves (BossMove) and adds four things of its own kind:
##   the KNELL     as each phase turns and at the end of a rotation in phases 1 and 3 (Knell): break the shell, or be above the line and jump the rings
##   BELL-WOUNDS   a heavy blow comes back unless healed off in time (BellWound)
##   ECHOES        from phase 2, one signature move of every other Knellborn ever beaten (`echoes`, set by the scene from the kills)
##   the PIECE     its bell can be broken during openings: the Knell's shell is thinner from then on
## Break gauge -> toppled; the Royals' hold and topple rule (RoyalPressure without guards or circles); no adds. It needs nothing of where it
## stands but a middle and a half-size (`set_arena`), so any mode can put one anywhere.
## A subclass gives: `rotation_of(phase)`, `make_move(name)`, `clip(move, beat)`, `_phase_began()` and its look.

signal phase_changed(phase: int)
signal toppled_now
signal bell_broke
signal knell_began(share: float)
signal knell_over(broken: bool)
signal echo_played(kind: String)

enum Stage { IDLE, MOVE, ROAR, KNELL, TOPPLED, RECOVER }

const PHASE_HP := [1.0, 0.65, 0.3]
const MAX_PHASE := 3
const ROAR_TIME := 1.6
const ROAR_PUSH := 8.0
const RECOVER_TIME := 0.5
const WALL_MARGIN := 2.4
const GOLD := Color(1.0, 0.88, 0.55)
## The four, in the order of their regions (only those in SliceContent.BOSSES exist yet).
const KINDS := ["Tolmarrow", "Bellwether", "Klaxon", "Vesper"]

var center := Vector3.ZERO
var arena_half := Vector2(15.0, 15.0)
var phase := 1
var stage: Stage = Stage.IDLE
var moves := BossMoveSet.new()
var pressure := RoyalPressure.new(self, [], Enums.Element.NEUTRAL)
var knell: Knell
var echoes: Array = []
## A Distorted run's or a Fault's boss twist (step 452): &"phase2" starts it in its second phase, &"borrow" has it ring back with a sibling's voice from
## the first (one it knows, or the next of the four when none has been beaten).
var twist: StringName = &""
var break_gauge := 0.0
var break_max := 1.0
var bell_hp := 1.0
var bell_max := 1.0
var bell_broken := false
## Tests and tools: the brain stands still.
var hold := false
# What happened (tests, the bot, tools).
var topples := 0
var open_hits := 0
var knells := 0
var knells_broken := 0
var echoes_played := 0
var uses := {}

var _anchored := false
var _cur: BossMove
const PASS_OUT := 8.0   # m/s; faster than a walk, so walking in never holds you there
var _passing: Array = []   # players it has run through and who still stand in it (_pass_players)
var _stage_t := 0.0
var _attack_timer := 2.0
var _move_index := 0
var _echo_i := 0
var _knell_next := false
var _step_v := Vector3.ZERO


# --- For the subclass --------------------------------------------------------------------------------------

## Move names of a phase, in order. "knell" and "echo" are the base's.
func rotation_of(_phase: int) -> Array:
	return []


func make_move(_name: String) -> BossMove:
	return null


## The clip a move's beat ("tell", "strike", "recover") plays; also "ready", "roar", "knell", "toll", "topple", "up". "" = none.
func clip(_move: String, _beat: String) -> String:
	return ""


func phase_name() -> String:
	return ""


## The arena changes with the phase (after the roar began).
func _phase_began() -> void:
	pass


## Toll `k` of a Knell sounds (1..3).
func _tolled(_k: int) -> void:
	pass


func model_scale() -> float:
	return 2.6


## How fast it walks to you between moves (0: never), and how near it comes.
func walk_speed() -> float:
	return 3.0


func keep_near() -> float:
	return 5.5


## Words on the boss bar while move `m` has left it open.
func open_text(_m: BossMove) -> String:
	return "OPEN"


## Rings pair up from phase 2.
func ring_count() -> int:
	return 1 if phase < 2 else 2


# --- Siblings -----------------------------------------------------------------------------------------------

static func kill_key(p_kind: String) -> StringName:
	return StringName(p_kind.to_snake_case())


## The other Knellborn already beaten, by `kills` (PlayerProgress.kills).
static func echoes_for(p_kind: String, kills: Dictionary) -> Array:
	return KINDS.filter(func(k): return k != p_kind and int(kills.get(kill_key(k), 0)) > 0)


## The signature of `p_kind` for `who` to use, or null if that one isn't built yet.
static func signature(p_kind: String, who: Knellborn) -> BossMove:
	match p_kind:
		"Tolmarrow": return Tolmarrow.bell_roll(who, 2)
		"Bellwether": return Bellwether.drive(who, 2, true)
		"Klaxon": return Klaxon.hammerfall(who, 2)
		"Vesper": return Vesper.resound(who, 2)
	return null


# --- Setup and arena ---------------------------------------------------------------------------------------

func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.KB_HP_MULT
	stats.defense *= Tuning.KB_DEF_MULT
	set_stats(stats)
	if model:
		model.scale = Vector3.ONE * model_scale()
	pressure.hold_moves = Tuning.KB_PHASE_MOVES
	popup_lift = maxf(float(SliceContent.enemy_data(p_kind).get("height", 2.0)) - 2.2, 0.0)
	break_max = max_hp / Tuning.KB_HP_MULT * Tuning.KB_BREAK_SHARE   # of the base HP: the tankier body doesn't stretch topples
	bell_max = max_hp / Tuning.KB_HP_MULT * Tuning.KB_BELL_SHARE
	bell_hp = bell_max


## Where it fights. Without this: the 30 x 30 round the spot it was placed on.
func set_arena(p_center: Vector3, half: Vector2) -> void:
	center = Vector3(p_center.x, 0.0, p_center.z)
	arena_half = half
	_anchored = true


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	return Vector3(clampf(p.x, center.x - arena_half.x + margin, center.x + arena_half.x - margin), 0.0,
		clampf(p.z, center.z - arena_half.y + margin, center.z + arena_half.y - margin))


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 3.0)


# --- Boss bar ----------------------------------------------------------------------------------------------

func is_open() -> bool:
	return moves.is_open() or stage == Stage.TOPPLED


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	if stage == Stage.KNELL and knell != null:
		return knell.worn()
	return 1.0 if stage == Stage.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_phase_text() -> String:
	return phase_name()


func bar_state_text() -> String:
	if stage == Stage.TOPPLED:
		return "TOPPLED  ·  STRIKE NOW"
	if stage == Stage.KNELL and knell != null:
		return knell.text()
	for m in moves.running:
		if m.is_open():
			return "%s  ·  STRIKE NOW" % open_text(m)
	return ""


func gap() -> float:
	return SpireLeviathan.mode_gap(Tuning.KB_GAP[phase] * pressure.gap_share(), mode)


# --- The kit's host methods (BossMove header) --------------------------------------------------------------

func move_origin() -> Vector3:
	return global_position


func move_parent() -> Node:
	return get_parent()


func move_players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return p is Combatant and not p.is_dead()) if is_inside_tree() else []


func move_deal(p: Combatant, mult: float, p_element: Enums.Element, can_block: bool) -> void:
	var before := p.hp
	_deal(p, blow_on(p, mult, p_element), can_block)
	var took := before - p.hp
	if took <= 0.0 or p.is_dead():
		return
	if p_element == Enums.Element.THUNDER:
		p.apply_status(Enums.Status.SHOCK, took)
	if mult >= Tuning.KB_WOUND_MIN:
		BellWound.add(p, took * Tuning.KB_WOUND_SHARE)


## What a blow of `mult` costs `p`, before the roll.
func blow_on(p: Combatant, mult: float, p_element: Enums.Element) -> float:
	return DamageCalc.unblockable(stats.strength * dmg_mult * mult * Tuning.KB_DMG_MULT, p.stats.spirit, p.stats.get_res(p_element))


func move_beat(beat: String, seconds: float) -> void:
	_play(clip(_cur.id if _cur != null else "", beat), minf(seconds, 60.0))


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


func _play(key: String, seconds: float = -1.0) -> void:
	if key != "":
		animate(key, seconds)


## Rings from `at` (its own spot if left out), beside whatever else it does.
func send_rings(count: int, at: Vector3 = Vector3.INF, tell: float = Tuning.KB_RING_TELL, p_element: Enums.Element = element) -> RingVolley:
	var r := RingVolley.new(count, p_element, tell)
	r.silent = true
	r.centre = at
	moves.start(r, self, target, 1.0, false)
	return r


# --- Damage ------------------------------------------------------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * Tuning.KB_OPEN_MULT if is_open() and not result.get("dot", false) else d


func hp_floor() -> float:
	return pressure.hp_floor()


## RoyalPressure asks (no circles here).
func strikes_ok() -> bool:
	return false


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
		return
	if stage == Stage.KNELL and knell != null and not result.get("heal", false):
		_hit_shell(result, from)
		return
	if pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead() or result.get("dot", false):
		return
	if is_open():
		if stage != Stage.TOPPLED:
			open_hits += 1
		_bell_damage(taken)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and pressure.gauge_open():
		break_gauge += taken * (Tuning.KB_OPEN_GAUGE if is_open() else 1.0)


## A blow while it tolls: all of it goes into the shell (a status' ticks too: that is what a build is for).
func _hit_shell(result: Dictionary, from: Node) -> void:
	var d := modify_incoming(float(result.damage), result) * statuses.taken_mult()
	d = knell.strike(d)
	if not is_inside_tree():
		return
	var r := result.duplicate()
	r.damage = roundi(d)
	r["blocked"] = true   # drawn as a blow on a shield, in its colour and shape
	DamageNumbers.show(self, r, from)
	if not result.get("dot", false):
		Sfx.play("bell_hit", global_position + Vector3(0, 1.6, 0), -3.0)


## A parry or a stun doesn't daze it; it shakes the gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage in [Stage.TOPPLED, Stage.ROAR, Stage.KNELL] or moves.committed():
		return
	if pressure.gauge_open():
		break_gauge += break_max * 0.15


func _bell_damage(amount: float) -> void:
	if bell_broken:
		return
	bell_hp -= amount
	if bell_hp <= 0.0:
		_break_bell()


## Where its bell breaks from: the sparks and the crack's sound.
func bell_point() -> Vector3:
	return global_position + Vector3(0, 3.0, 0)


func _break_bell() -> void:
	bell_broken = true
	bell_hp = 0.0
	if model:
		for n in model.find_children("*bellpiece*", "", true, false):
			(n as Node3D).visible = false
	if is_inside_tree():
		var top := bell_point()
		for i in 6:
			ImpactFx.burst(get_parent(), top, Vector3(sin(i * 1.1), 0.7, cos(i * 1.1)), GOLD, 10)
		Sfx.play("bell_crack", top, 4.0, 0.85)
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		popup_text("Its bell breaks!", GOLD)
	bell_broke.emit()


func _topple() -> void:
	topples += 1
	pressure.toppled()
	break_gauge = 0.0
	break_max *= Tuning.KB_BREAK_GROWTH
	moves.cancel_all()
	_enter(Stage.TOPPLED, Tuning.KB_TOPPLE)
	_play(clip("", "topple"), Tuning.KB_TOPPLE)
	if is_inside_tree():
		popup_text("Toppled!", GOLD)
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("bulwark_clank", global_position, 3.0, 0.6)
	toppled_now.emit()


# --- The brain ---------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	velocity = Vector3.ZERO
	if not _anchored:
		set_arena(global_position, arena_half)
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
	_tick_arena(delta)
	if stage not in [Stage.TOPPLED, Stage.ROAR, Stage.KNELL] and break_gauge >= break_max and not moves.committed():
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
		Stage.KNELL:
			knell.tick(delta)
		Stage.TOPPLED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, RECOVER_TIME)
				_play(clip("", "up"), RECOVER_TIME)
		Stage.RECOVER, Stage.ROAR:
			if _stage_t <= 0.0:
				_idle(0.6 if _knell_next else 1.0)


## How fast the room's own hazards run (GDD 18 "The boss arena standard"): on through an opening, at half pace in a topple, never off.
func room_pace() -> float:
	return Tuning.BOSS_TOPPLE_PACE if stage == Stage.TOPPLED else 1.0


## The subclass's own hazards and look.
func _tick_arena(_delta: float) -> void:
	pass


## While a move runs: turn to the target through its tell; a rush faces its lane.
func _tick_move(delta: float) -> void:
	if _cur is LaneRush and _cur.is_running() and not _cur.is_open():
		_turn_to(global_position + (_cur as LaneRush).dir * 4.0, delta, 12.0)
	elif _cur is Hammerfall and _cur.is_running() and not _cur.is_open():
		_turn_to((_cur as Hammerfall).mark, delta, 9.0)
	elif _cur != null and _cur.beat == BossMove.Beat.TELL:
		_turn_to(target.global_position, delta, 2.6)


## A body at a run isn't a wall: it hits whoever stands in its lane and goes on past, instead of carrying them along and pressing them into the far wall
## (step 434). Solid for each of them again once they are clear of it.
func _pass_players() -> void:
	if not is_inside_tree():
		return
	var rushing := _rushing()
	for p in get_tree().get_nodes_in_group("players"):
		if not p is PhysicsBody3D:
			continue
		if rushing:
			if p not in _passing:
				_passing.append(p)
				add_collision_exception_with(p)
		elif p in _passing:
			var off := _flat(p.global_position) - _flat(global_position)
			if off.length() > body_radius + 0.7:
				_passing.erase(p)
				remove_collision_exception_with(p)
			else:   # it stopped on top of them: out from under it, to the open side
				var open_side := (_flat(center) - _flat(global_position)).normalized()
				var out := off.normalized() + open_side * 0.6
				if off.normalized().dot(open_side) < -0.3:   # behind it, against the wall: along the wall first
					var along := open_side.cross(Vector3.UP)
					out = along if off.dot(along) >= 0.0 else -along
				move_shove(p, (out.normalized() if out.length() > 0.1 else Vector3.BACK) * PASS_OUT)


## It is running somewhere, through whoever stands in the way.
func _rushing() -> bool:
	return (_cur is LaneRush and _cur.is_running() and (_cur as LaneRush).running) \
		or (_cur is Hammerfall and _cur.is_running() and (_cur as Hammerfall).gliding)


func _walk(delta: float) -> void:
	var to := target.global_position - global_position
	to.y = 0.0
	if walk_speed() <= 0.0 or to.length() < keep_near():
		return
	velocity = to.normalized() * walk_speed()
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
	_play(clip("", "ready"))


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


func _next_move() -> void:
	if twist == &"phase2" and phase == 1:
		_advance_phase()
		_knell_next = false   # roused, not turned: no Knell before it has fought at all
		return
	if phase < MAX_PHASE and hp / max_hp <= PHASE_HP[phase]:
		_advance_phase()
		return
	if _knell_next:
		_knell_next = false
		_begin_knell()
		return
	var extra := hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + gap()
		return
	var list := rotation_of(phase)
	if twist == &"borrow" and not "echo" in list:
		list = list + ["echo"]
	for _try in list.size() + 1:
		var which: String = list[_move_index % list.size()]
		_move_index += 1
		if use(which):
			return


## Start the move called `which`; false if there is none now (an echo with no siblings beaten).
func use(which: String) -> bool:
	if which == "knell":
		_begin_knell()
		return true
	var m: BossMove
	if which == "echo":
		m = _next_echo()
	else:
		m = make_move(which)
	if m == null:
		return false
	uses[which] = int(uses.get(which, 0)) + 1
	_cur = m
	_enter(Stage.MOVE, 0.0)
	if not moves.start(m, self, target, 1.0, true):
		_idle(1.0)
	return true


func _next_echo() -> BossMove:
	var voices := echoes
	if voices.is_empty() and twist == &"borrow":
		voices = [KINDS[(KINDS.find(kind) + 1) % KINDS.size()]]
	for _try in voices.size():
		var k: String = voices[_echo_i % voices.size()]
		_echo_i += 1
		var m := signature(k, self)
		if m != null:
			echoes_played += 1
			popup_text("%s rings back!" % k, Color(0.8, 0.85, 1.0))
			if is_inside_tree():
				Sfx.play("bell_toll", global_position + Vector3(0, 2, 0), 1.0, 1.35)
			echo_played.emit(k)
			return m
	return null


func _begin_knell() -> void:
	knells += 1
	moves.cancel_all()
	_cur = null
	knell = Knell.new(self, phase, bell_broken)
	knell.cracked.connect(_on_cracked)
	knell.rang.connect(_on_rang)
	knell.tolled.connect(_on_toll)
	_enter(Stage.KNELL, 0.0)
	_play(clip("", "knell"), Knell.length() + 0.4)
	knell.begin()
	for p in move_players():
		p.set_meta(&"knell_share", knell.share)
	knell_began.emit(knell.share)


func _on_toll(k: int) -> void:
	_play(clip("", "toll"), Tuning.KB_KNELL_GAP * 0.9)
	if k < Tuning.KB_KNELL_TOLLS:
		send_rings(ring_count(), global_position, 0.05)   # the swing before the toll was its warning
	_tolled(k)


func _on_cracked() -> void:
	knells_broken += 1
	_knell_done(true)
	_topple()


func _on_rang() -> void:
	_knell_done(false)
	_enter(Stage.RECOVER, RECOVER_TIME)
	_play(clip("", "up"), RECOVER_TIME)


func _knell_done(broken: bool) -> void:
	pressure.move_done()
	knell = null
	_clear_marks()
	if broken:
		moves.cancel_all()
	knell_over.emit(broken)


func _clear_marks() -> void:
	for p in move_players():
		p.remove_meta(&"knell_share")


func _advance_phase() -> void:
	phase += 1
	pressure.phase_began()
	_move_index = 0
	_knell_next = true
	_enter(Stage.ROAR, ROAR_TIME)
	_play(clip("", "roar"), ROAR_TIME)
	if is_inside_tree():
		Sfx.play("lev_roar", global_position + Vector3(0, 2.0, 0), 4.0, 0.8)
		WaveRing.pulse(get_parent(), global_position, 1.0, ROAR_PUSH, 0.5, GOLD, 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
		for p in _players_where(func(p): return _flat(p.global_position).distance_to(_flat(global_position)) < ROAR_PUSH):
			var away: Vector3 = p.global_position - global_position
			away.y = 0.0
			move_shove(p, away.normalized() * 9.0)
	_phase_began()
	phase_changed.emit(phase)


# --- Death and retries -------------------------------------------------------------------------------------

func clear_arena() -> void:
	moves.cancel_all()
	pressure.clear()
	if knell != null:
		knell.end()
		knell = null
	_clear_marks()


func _exit_tree() -> void:
	if not is_dead() and hp > 0.0:
		clear_arena()


func _on_died() -> void:
	clear_arena()
	if is_inside_tree():
		popup_text("%s falls silent" % kind, GOLD)
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("bell_crack", global_position + Vector3(0, 2.0, 0), 6.0, 0.6)
	super._on_died()
