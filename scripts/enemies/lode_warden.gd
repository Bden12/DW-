class_name LodeWarden
extends Enemy
## The Lode Warden (step 435, GDD 20 and 18): the Drowned Gate's boss, a blind burrower that ate the miners' great lamps. The fight
## is about light. What it is fought over (posts, lamps, iron, roof) is the LodeHall; without one it makes its own.
##   RUSH    a red lane; an iron post in it catches the lode: "Stuck fast!", the main opening, and that post's lamp is gone
##   RAKE    a red cone (two from phase 2); SLAM: a red ring at its hands, then the roof comes down
##   PULL    (phase 2) the walls' iron down red lanes, and you with it; it wears the iron until it THROWS it off: open after
##   SNUFF   (phase 2) it goes for a post that burns and eats the light: open for a moment after
##   BURROW  (phase 3, every lamp drunk) follow the glow under the floor; it comes up through a red ring, and is stuck if it missed
## Its five back lamps break one at a time in openings; each rolls free and burns, a small safe circle for the rest of the fight,
## and the Pull weakens. From phase 2 a post that dies brings LIGHT BEARERS in (step 667): kill one and its lamp burns where it fell, for a while. That holds
## off the Hush, and is bait for the next Rush. In phase 3 its own glow no longer reaches you. The hall's hazards (LodeRoom) run by themselves. Break gauge -> toppled. The Royals' hold and topple rule (RoyalPressure: no guards, no circles).

signal phase_changed(phase: int)
signal toppled_now
signal lamp_broke(left: int)
signal caught_fast(post: int)

enum Stage { IDLE, MOVE, ROAR, TOPPLED, RECOVER }

const PHASE_HP := [1.0, 0.65, 0.3]
const MAX_PHASE := 3
const PHASES := ["", "Lamplight", "The Pull", "Lights Out"]
const ROTATION := [[], ["rush", "rake", "slam", "rush", "rake"], ["snuff", "pull", "rake", "throw", "rush", "slam", "snuff", "rush"],
	["burrow", "rake", "rush", "pull", "throw", "burrow", "slam"]]
const MODEL_SCALE := 2.4
const LAMPS := 5
const ROAR_TIME := 1.8
const ROAR_PUSH := 8.0
const RECOVER_TIME := 0.6
const WALL_MARGIN := 2.6
const PASS_OUT := 8.0            # m/s: how fast it slides you out from under it
const POST_CLEAR := 2.8          # metres its middle keeps from a standing post
const RAKE_REACH := 7.5
const RAKE_ANGLE := 105.0
const SLAM_REACH := 3.4          # metres ahead of it its hands come down
const SLAM_RING := 4.6
const THROW_RING := 8.5
const DEPTH := 3.8               # metres its body goes down
const HALF_OUT := 1.2            # and how far it is still down when it came up and missed
const GLOW_UP := 4.6             # how high its lamps' light hangs
const BLUE := Color(0.55, 0.8, 1.0)
const DUST := Color(0.6, 0.56, 0.5)
## Where each lamp sits on its back, in the model's own metres (the builder's `lamps`), and where the iron it wears hangs: [spot, turn].
const LAMP_SPOTS := [Vector3(0.02, 1.62, -0.02), Vector3(0.27, 1.52, -0.42), Vector3(-0.3, 1.5, -0.44), Vector3(-0.3, 1.5, 0.06), Vector3(0.27, 1.48, 0.08)]
const WORN := [[Vector3(0.0, 0.62, -0.72), Vector3(-0.5, 0.2, 0.3)], [Vector3(0.62, 0.36, -0.2), Vector3(0.2, 1.3, -0.9)],
	[Vector3(-0.62, 0.36, -0.2), Vector3(0.2, -1.3, 0.9)], [Vector3(0.5, 0.36, 0.5), Vector3(0.3, 0.8, -0.8)],
	[Vector3(-0.5, 0.36, 0.5), Vector3(0.3, -0.8, 0.8)], [Vector3(0.0, 0.56, 0.72), Vector3(0.5, 0.3, 0.2)]]

var hall: LodeHall
var phase := 1
var stage: Stage = Stage.IDLE
var moves := BossMoveSet.new()
var pressure := RoyalPressure.new(self, [], Enums.Element.GROUND)
var break_gauge := 0.0
var break_max := 1.0
var lamps := LAMPS
var lamp_hp := 1.0
var lamp_max := 1.0
var armoured := false
var under := false
var hold := false               # tests and tools: the brain stands still
# What happened (tests, the bot, tools).
var topples := 0
var open_hits := 0
var caught := 0
var skids := 0
var snuffed := 0
var baited := 0
var carts_hit := 0
var bearers_called := 0
var uses := {}

var _anchored := false
var _cur: BossMove
var _stage_t := 0.0
var _attack_timer := 1.2
var _move_index := 0
var _lamp_circle := {}
var _lamp_glow: OmniLight3D
var _glass: ShaderMaterial
var _power := 1.25              # how bright its lamps burn, eased
var _down := 0.0                # metres its body is down
var _down_goal := 0.0
var _mounds: Node3D              # the glow under the floor and the earth it throws up
var _mounds_t := 0.0
var _worn: Array[Node3D] = []
var _layer_saved := 1
var _last_at := Vector3.ZERO
var _back := Vector3.ZERO       # metres it still backs off a post
var _bearers: Array[BossAdds] = []
var _bearer_cd := 0.0
var _passing: Array = []        # players its rush has run over and who still stand in it (_pass_players)


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.LW_HP_MULT
	set_stats(stats)
	pressure.hold_moves = Tuning.LW_PHASE_MOVES
	break_max = max_hp * Tuning.LW_BREAK_SHARE
	lamp_max = max_hp * Tuning.LW_LAMP_SHARE
	lamp_hp = lamp_max
	popup_lift = 1.6
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
		_dress()


## Its lamps take the lamp glass; its light, and the iron it will wear, hang from its back.
func _dress() -> void:
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://scripts/visuals/shaders/lode_lamp.gdshader")
	_glass.set_shader_parameter(&"power", _power)
	for n in model.find_children("*sac*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = _glass
	_lamp_glow = OmniLight3D.new()
	_lamp_glow.light_color = LodeHall.FLAME
	_lamp_glow.omni_range = 9.0
	_lamp_glow.light_energy = 2.0
	_lamp_glow.omni_attenuation = 1.1
	_lamp_glow.light_volumetric_fog_energy = 0.7
	_lamp_glow.position = Vector3(0, GLOW_UP, 0.4)
	add_child(_lamp_glow)
	var hips := model.find_child("Hips", true, false) as Node3D
	if hips == null:
		return
	for w: Array in WORN:
		var m := LodeHall.scrap()
		m.transform = Transform3D(Basis.from_euler(w[1]) * Basis.from_scale(Vector3.ONE * 0.62), w[0])
		m.visible = false
		hips.add_child(m)
		_worn.append(m)


# --- Where it fights ----------------------------------------------------------------------------------------

func set_hall(h: LodeHall) -> void:
	hall = h
	hall.mode = mode
	hall.overload = overload
	_anchored = true


## The hall the dungeon made for it, or one of its own round the spot it was placed on.
func _anchor() -> void:
	var h: LodeHall = null
	for n in get_tree().get_nodes_in_group("lode_hall"):
		if not n.is_queued_for_deletion():
			h = n
	if h == null:
		h = LodeHall.new()
		h.position = _flat(global_position)
		move_add_piece(h)
	set_hall(h)
	h.wake()
	if h.light != null:
		_lamp_circle = h.light.add_lamp(self, Tuning.LW_BACK_LIGHT[0], 1.0)
	_last_at = global_position


func center() -> Vector3:
	return _flat(hall.world(Vector3.ZERO)) if hall != null else _flat(global_position)


func _clamp_in_arena(p: Vector3, margin: float) -> Vector3:
	if hall == null:
		return _flat(p)
	var c := center()
	return Vector3(clampf(p.x, c.x - hall.half.x + margin, c.x + hall.half.x - margin), 0.0,
		clampf(p.z, c.z - hall.half.y + margin, c.z + hall.half.y - margin))


## `p`, moved off any post that still stands: it walks and comes up beside them, never through them.
func clear_of_posts(p: Vector3) -> Vector3:
	if hall == null:
		return p
	for i in hall.posts.size():
		if hall.posts[i].state == LodeHall.Post.FELLED:
			continue
		var off := _flat(p - hall.post_at(i))
		if off.length() < POST_CLEAR:
			p = _flat(hall.post_at(i)) + (off.normalized() if off.length() > 0.05 else Vector3.BACK) * POST_CLEAR
	return p


func drop_point() -> Vector3:
	return _clamp_in_arena(global_position, 3.0)


# --- Boss bar ----------------------------------------------------------------------------------------------

func is_open() -> bool:
	return moves.is_open() or stage == Stage.TOPPLED


## Seconds it stays open (0: it isn't).
func open_left() -> float:
	if stage == Stage.TOPPLED:
		return maxf(_stage_t, 0.0)
	var left := 0.0
	for m in moves.running:
		if m.is_open():
			left = maxf(left, m.opening_left)
	return left


## How fast the hall's own hazards run (GDD 18 "The boss arena standard"): on through an opening, at half pace in a topple, never off.
func room_pace() -> float:
	return Tuning.BOSS_TOPPLE_PACE if stage == Stage.TOPPLED else 1.0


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
	elif under:
		out = "UNDER THE FLOOR  ·  FOLLOW THE GLOW"
	elif moves.is_open() and _cur != null:
		out = "%s  ·  STRIKE NOW" % open_text()
	elif armoured:
		out = "WEARING THE IRON"
	if lamps < LAMPS:
		out += ("   ·   " if out != "" else "") + "LAMPS FREED %d/%d" % [LAMPS - lamps, LAMPS]
	return out


func open_text() -> String:
	match _cur.id:
		"rush": return "STUCK FAST" if (_cur as LodeMoves.Rush).caught else "SKIDDING"
		"slam": return "HANDS STUCK"
		"snuff": return "MOUTH FULL"
		"throw": return "IRON SPENT"
		"burrow": return "HALF OUT"
	return "OPEN"


func gap() -> float:
	return SpireLeviathan.mode_gap(Tuning.LW_GAP[phase] * pressure.gap_share(), mode)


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
	return DamageCalc.unblockable(stats.strength * dmg_mult * mult * Tuning.LW_DMG_MULT, p.stats.spirit, p.stats.get_res(p_element))


func move_beat(beat: String, seconds: float) -> void:
	var key := clip(_cur.id if _cur != null else "", beat)
	if key != "":
		animate(key, minf(seconds, 60.0))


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
		["rush", "tell"]: return "lw_scent"
		["rush", "strike"]: return "lw_rush"
		["rush", "recover"]: return "lw_stuck" if (_cur as LodeMoves.Rush).caught else "lw_skid"
		["snuff", "tell"]: return "lw_scent"
		["snuff", "strike"]: return "lw_rush"
		["snuff", "recover"]: return "lw_skid"
		["rake", "tell"]: return "lw_cock"
		["rake", "strike"]: return "lw_rake"
		["slam", "tell"]: return "lw_raise"
		["slam", "strike"]: return "lw_slam"
		["slam", "recover"]: return "lw_hands"
		["pull", "tell"]: return "lw_pull"
		["throw", "tell"]: return "lw_brace"
		["throw", "strike"]: return "lw_throw"
		["throw", "recover"]: return "lw_spent"
		["burrow", "tell"]: return "lw_dive"
		["burrow", "recover"]: return "lw_half"
	return ""


# --- Damage ------------------------------------------------------------------------------------------------

## Under the floor nothing reaches it.
func out_of_reach() -> bool:
	return under


func hit_radius() -> float:
	return -1000.0 if under else super()


func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	if result.get("dot", false):
		return d
	if is_open():
		return d * Tuning.LW_OPEN_MULT
	return d * Tuning.LW_IRON_TAKEN if armoured else d


func hp_floor() -> float:
	return pressure.hp_floor()


## RoyalPressure asks (no circles here).
func strikes_ok() -> bool:
	return false


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or under or pressure.blocks(result):
		return
	var before := hp
	super.receive(result, from)
	var taken := before - hp
	if taken <= 0.0 or is_dead() or result.get("dot", false):
		return
	if is_open():
		if stage != Stage.TOPPLED:
			open_hits += 1
		_hurt_lamp(taken, from)
	elif armoured and is_inside_tree():
		Sfx.play("lode_clang", global_position + Vector3(0, 2.0, 0), -14.0, 1.6)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and pressure.gauge_open():
		break_gauge += taken * (Tuning.LW_OPEN_GAUGE if is_open() else 1.0)


## A parry or a stun doesn't daze it; it shakes the gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or under or stage in [Stage.TOPPLED, Stage.ROAR] or moves.committed():
		return
	if pressure.gauge_open():
		break_gauge += break_max * 0.15


## Blows in an opening go into a lamp; when it gives, it rolls free towards whoever broke it.
func _hurt_lamp(amount: float, from: Node) -> void:
	if lamps <= 0:
		return
	lamp_hp -= amount
	if lamp_hp > 0.0:
		return
	var i := LAMPS - lamps
	lamps -= 1
	lamp_hp = lamp_max
	var way := _flat((from as Node3D).global_position - global_position) if from is Node3D else forward()
	way = (way.normalized() if way.length() > 0.1 else Vector3.BACK).rotated(Vector3.UP, 0.7 if i % 2 == 0 else -0.7)
	var at := lamp_point(i)
	_hide_lamp(i)
	if hall != null:
		hall.free_lamp(at, _flat(global_position) + way * Tuning.LW_FREE_ROLL)
	if is_inside_tree():
		popup_text("A lamp breaks free!", BLUE)
		RewardFx.burst(get_parent(), at, LodeHall.FLAME, 30, 5.5, 0.9)
		Sfx.play("lamp_burst", at, 3.0, 1.1)
		get_tree().call_group("camera_rig", "add_trauma", 0.25)
	lamp_broke.emit(lamps)


## Where lamp `i` sits, in the world.
func lamp_point(i: int) -> Vector3:
	return (global_transform if is_inside_tree() else transform) * (LAMP_SPOTS[i] * MODEL_SCALE)


func _hide_lamp(i: int) -> void:
	if model:
		for n in model.find_children("*sac%d*" % (i + 1), "", true, false):
			(n as Node3D).visible = false


func _topple() -> void:
	topples += 1
	pressure.toppled()
	break_gauge = 0.0
	break_max *= Tuning.LW_BREAK_GROWTH
	moves.cancel_all()
	if armoured:
		_drop_iron()
	_enter(Stage.TOPPLED, Tuning.LW_TOPPLE)
	animate("lw_topple", Tuning.LW_TOPPLE)
	if is_inside_tree():
		popup_text("Toppled!", BLUE)
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("post_fall", global_position, 3.0, 0.8)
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
	if hall != null:
		hall.burn(delta)
		hall.room.run(delta * room_pace(), self)
	_call_for_light(delta)
	if stage not in [Stage.TOPPLED, Stage.ROAR] and break_gauge >= break_max and not moves.committed() and not under:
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
				if _cur is LodeMoves.Rush and (_cur as LodeMoves.Rush).caught:
					_wrench()
				else:
					_idle(1.0)
		Stage.TOPPLED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, RECOVER_TIME)
				_back = _off_post()
				animate("lw_up", RECOVER_TIME)
		Stage.RECOVER:
			if _back != Vector3.ZERO:
				velocity = _back / RECOVER_TIME
				global_position = clear_of_posts(_clamp_in_arena(global_position + velocity * delta, WALL_MARGIN))
			if _stage_t <= 0.0:
				_idle(0.8)
		Stage.ROAR:
			if _stage_t <= 0.0:
				_idle(0.4)
	# What the gait reads: how far a rush really carried it this step.
	if _cur is LaneRush and delta > 0.0:
		velocity = _flat(global_position - _last_at) / delta
	_last_at = global_position


## While a move runs: turn to the target through its tell; a rush faces its lane, or the post it hangs on.
func _tick_move(delta: float) -> void:
	if _cur is LodeMoves.Rush and _cur.is_running():
		var r := _cur as LodeMoves.Rush
		if not r.is_open():
			_turn_to(global_position + r.dir * 4.0, delta, 12.0)
		elif r.caught:      # the lode drags it the last of the way
			var post := _flat(hall.post_at(r.post))
			var way := post - _flat(global_position)
			move_set_pos(_flat(global_position).move_toward(post - way.normalized() * Tuning.LW_POST_STAND, 6.0 * delta))
			_turn_to(post, delta, 9.0)
	elif _cur is LodeMoves.Snuff:
		_turn_to(global_position + (_cur as LodeMoves.Snuff).dir * 4.0, delta, 9.0)
	elif _cur != null and _cur.beat == BossMove.Beat.TELL and _cur.id != "throw":
		_turn_to(target.global_position, delta, 2.4)


## A rush runs over whoever is in its lane and on, never carrying them into the wall (as the Knellborn's, step 434). Solid for each of
## them again once they are clear; if it stops on top of them they slide out to the open side.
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


## Off the post: it tears itself loose and backs away, so its next lane has room.
func _wrench() -> void:
	_cur = null
	_enter(Stage.RECOVER, RECOVER_TIME)
	animate("lw_wrench", RECOVER_TIME)
	_back = _off_post()
	if is_inside_tree():
		Sfx.play("lode_clang", global_position + Vector3(0, 1.5, 0), -4.0, 0.7)


## How far it backs from the post it hangs on (none within reach: it stays).
func _off_post() -> Vector3:
	for i in hall.posts.size() if hall != null else 0:
		var off := _flat(global_position - hall.post_at(i))
		if off.length() < Tuning.LW_POST_STAND + 1.5:
			return (off.normalized() if off.length() > 0.05 else -forward()) * Tuning.LW_BACK_OFF
	return Vector3.ZERO


func _walk(delta: float) -> void:
	var to := _flat(target.global_position - global_position)
	if to.length() < Tuning.LW_NEAR:
		return
	velocity = to.normalized() * Tuning.LW_WALK
	global_position = clear_of_posts(_clamp_in_arena(global_position + velocity * delta, WALL_MARGIN))


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


func _idle(share: float) -> void:
	_cur = null
	_back = Vector3.ZERO
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	animate("lw_ready")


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


## Start the move called `which`; false if it has no use for it now (a throw with no iron on).
func use(which: String) -> bool:
	var m := make_move(which)
	if m == null:
		return false
	uses[which] = int(uses.get(which, 0)) + 1
	_cur = m
	_enter(Stage.MOVE, 0.0)
	if not moves.start(m, self, target, 1.0, true):
		_idle(1.0)
	return true


# --- Moves -------------------------------------------------------------------------------------------------

func make_move(which: String) -> BossMove:
	match which:
		"rush": return _rush_move()
		"rake":
			# Out of its reach it runs you down instead.
			if is_instance_valid(target) and _flat(target.global_position - global_position).length() > RAKE_REACH + 2.5:
				return _rush_move()
			return _rake_move()
		"snuff": return _snuff_move()
		"slam": return _slam_move()
		"pull": return null if armoured else _pull_in()
		"throw": return _throw_move() if armoured else null
		"burrow": return LodeMoves.Burrow.new(Tuning.LW_DIVES)
	return null


func _rush_move() -> LodeMoves.Rush:
	var m := LodeMoves.Rush.new(hall, 1 if phase == 1 else 2)
	m.on_leg = _rush_over
	if hall != null and phase >= 2:
		m.lure = hall.bait(_flat(global_position))
		if not m.lure.is_empty():
			baited += 1
			if is_inside_tree():
				popup_text("It smells the light!", LodeHall.FLAME)
	return m


## The lit post nearest you with nothing in the way to it, or null.
func _snuff_move() -> LodeMoves.Snuff:
	var best := -1
	var near := INF
	for i in hall.posts.size() if hall != null else 0:
		var way := _flat(hall.post_at(i) - global_position)
		if hall.posts[i].state != LodeHall.Post.LIT or way.length() < Tuning.LW_POST_STAND + 1.0 \
				or hall.post_in_lane(_flat(global_position), way.normalized(), way.length() - 1.0, Tuning.LW_RUSH_WIDTH) >= 0:
			continue
		var d := _flat(hall.post_at(i) - target.global_position).length() if is_instance_valid(target) else 0.0
		if d < near:
			near = d
			best = i
	if best < 0:
		return null
	var m := LodeMoves.Snuff.new(hall, best)
	m.on_leg = func(_i: int, _from: Vector3, _to: Vector3) -> void: _snuff_over(best)
	hall.gutter(best, Tuning.LW_SNUFF_TELL)
	if is_inside_tree():
		popup_text("It goes for the lamp!", LodeHall.FLAME)
	return m


func _snuff_over(i: int) -> void:
	if not hall.put_out(i, self):
		return
	snuffed += 1
	if is_inside_tree():
		Sfx.play("lamp_burst", hall.post_at(i) + Vector3(0, LodeHall.POST_LAMP, 0), 2.0, 0.9)
		get_tree().call_group("camera_rig", "add_trauma", 0.25)
	_post_died()


## A light is gone: from phase 2 on, things that live in the dark crawl in with lamps of their own.
func _post_died() -> void:
	if phase >= 2:
		call_bearers(int(Tuning.LW_BEARERS[phase]))


func bearers_alive() -> int:
	_bearers = _bearers.filter(func(b): return is_instance_valid(b) and not b.is_queued_for_deletion())
	var n := 0
	for b in _bearers:
		n += b.alive()
	return n


## `n` of them (fewer if that is more than LW_BEARERS_MAX at once), round you. They pay nothing.
func call_bearers(n: int) -> void:
	n = mini(n, Tuning.LW_BEARERS_MAX - bearers_alive())
	if n <= 0 or hall == null or not is_inside_tree() or not is_instance_valid(target):
		return
	_bearer_cd = Tuning.LW_BEARER_CD
	bearers_called += n
	var spots: Array = []
	var turn := rng.randf() * TAU
	for i in n:
		# Never under it: the first spot round you that is clear of its body.
		var at := Vector3.ZERO
		for k in 8:
			at = clear_of_posts(_clamp_in_arena(target.global_position + Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / n + 0.8 * k) * Tuning.LW_BEARER_RING, 1.5))
			if _flat(at - global_position).length() > body_radius + 1.5 and _flat(at - target.global_position).length() > 2.5:
				break
		spots.append(at)
	var b := BossAdds.call_in(self, [Tuning.LW_BEARER_KIND], n, Enums.Variant.NORMAL, "burrow", Tuning.LW_BEARER_RING, Tuning.LW_BEARER_HP, spots, false)
	_bearers.append(b)
	b.emitted.connect(func(e: Enemy) -> void:
		e.dmg_mult *= summon_dmg() * Tuning.LW_BEARER_DMG
		hall.carry(e)
		summoned.emit(e))


## No post burns (lights out, or it has put out all four before that): there is always a light to win. None about and none left lying: more come.
func _call_for_light(delta: float) -> void:
	_bearer_cd = maxf(_bearer_cd - delta, 0.0)
	if phase >= 2 and hall != null and hall.lit_posts() == 0 and stage != Stage.ROAR and _bearer_cd <= 0.0 and not hall.light_lies(Tuning.LW_DROP_LOW) and bearers_alive() == 0:
		call_bearers(Tuning.LW_BEARERS_MORE)


## An ore cart ran into it at `at`. Open, that costs it (its gauge and a lamp with it); shut, it only rings.
func cart_struck(at: Vector3, way: Vector3) -> void:
	if is_inside_tree():
		Sfx.play("lode_clang", at, 5.0, 0.75)
		ImpactFx.burst(get_parent(), at, -way + Vector3.UP, DUST, 14)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
	if not is_open() or is_dead():
		return
	carts_hit += 1
	if is_inside_tree():
		popup_text("The cart hits it!", BLUE)
	receive({"damage": max_hp * Tuning.LW_CART.into / Tuning.LW_OPEN_MULT, "crit": false, "blocked": false})


## Lane `i` of the rush in hand has ended: on a post, or in a skid.
func _rush_over(i: int, from: Vector3, to: Vector3) -> void:
	var m := _cur as LodeMoves.Rush
	if m == null:
		return
	if hall != null:
		hall.trample(from, to, Tuning.LW_RUSH_WIDTH)
	if m.post < 0:
		skids += 1
		if is_inside_tree():
			Sfx.play("lode_skid", to, 1.0)
			get_tree().call_group("camera_rig", "add_trauma", 0.2)
			ImpactFx.burst(get_parent(), to + m.dir * 2.4 + Vector3(0, 0.4, 0), -m.dir + Vector3.UP, DUST, 12)
		return
	m.caught = true
	m.legs = i + 1
	caught += 1
	var burned: bool = hall.posts[m.post].state == LodeHall.Post.LIT
	hall.slam_post(m.post, m.dir)
	if burned:
		_post_died()
	if is_inside_tree():
		popup_text("Stuck fast!", BLUE)
		Sfx.play("lode_clang", to + Vector3(0, 2.0, 0), 6.0, 0.8)
		FinisherFx.quake(get_parent(), hall.post_at(m.post), 1.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.55)
	caught_fast.emit(m.post)


func _rake_move() -> PatternMove:
	var m := PatternMove.new("rake", Enums.Element.GROUND)
	m.beat_each = true
	for i in (1 if phase == 1 else 2):
		m.shot({"at": 0.75 * i, "tell": 0.9, "shape": "cone", "r": RAKE_REACH, "ang": RAKE_ANGLE, "blow": Tuning.LW_BLOWS.rake,
			"aim": func(s: Dictionary) -> void:
				s.pos = _flat(global_position)
				s.dir = _to_target(),
			"fx": func(s: Dictionary) -> void:
				Sfx.play("lode_rake", s.pos + s.dir * 3.0, 1.0, 1.0 - 0.08 * i)
				ImpactFx.burst(get_parent(), s.pos + s.dir * 4.0 + Vector3(0, 0.3, 0), s.dir + Vector3.UP * 0.5, DUST, 10)
				get_tree().call_group("camera_rig", "add_trauma", 0.2)})
	return m


func _slam_move() -> PatternMove:
	var m := PatternMove.new("slam", Enums.Element.GROUND)
	m.opening = Tuning.LW_HANDS
	m.shot({"tell": 1.1, "r": SLAM_RING, "blow": Tuning.LW_BLOWS.slam,
		"aim": func(s: Dictionary) -> void: s.pos = _clamp_in_arena(global_position + _to_target() * SLAM_REACH, 1.0),
		"fx": func(s: Dictionary) -> void:
			Sfx.play("lode_slam", s.pos, 4.0)
			FinisherFx.quake(get_parent(), s.pos, SLAM_RING * 0.7)
			get_tree().call_group("camera_rig", "add_trauma", 0.5)
			hall.cave_in(fall_spots(int(Tuning.LW_FALLS[phase])))})
	return m


## Where the roof comes down: under each player, then round the first.
func fall_spots(n: int) -> Array:
	var out: Array = []
	for p in move_players():
		out.append(_clamp_in_arena(p.global_position, 1.5))
	var about: Vector3 = out[0] if not out.is_empty() else center()
	var turn := rng.randf() * TAU
	for i in range(out.size(), n):
		out.append(_clamp_in_arena(about + Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / maxf(n - 1, 1)) * rng.randf_range(4.5, 7.5), 1.5))
	return out


func _pull_in() -> LodeMoves.Pull:
	if is_inside_tree():
		Sfx.play("lode_hum", global_position + Vector3(0, 2.5, 0), 3.0)
	return LodeMoves.Pull.new(self, hall, pull_speed())


## Metres a second it drags you: less for each lamp broken off its back.
func pull_speed() -> float:
	return Tuning.LW_PULL.x + Tuning.LW_PULL.y * lamps


## The Pull ends: its hands meet, and what flew to it stays on it.
func clap() -> void:
	animate("lw_slam", 0.7)
	if is_inside_tree():
		Sfx.play("lode_clang", global_position + Vector3(0, 1.4, 0), 5.0, 0.62)
		FinisherFx.quake(get_parent(), global_position, Tuning.LW_PULL_RING * 0.7)
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
		popup_text("It wears the iron", Color(0.78, 0.75, 0.7))
	armoured = true
	for w in _worn:
		w.show()


func _drop_iron() -> void:
	armoured = false
	for w in _worn:
		w.hide()
	if hall != null:
		hall.fling_iron(global_position)


func _throw_move() -> PatternMove:
	var m := PatternMove.new("throw", Enums.Element.GROUND)
	m.opening = Tuning.LW_SPENT
	m.shot({"tell": 1.5, "r": THROW_RING, "blow": Tuning.LW_BLOWS.throw,
		"aim": func(s: Dictionary) -> void: s.pos = _flat(global_position),
		"fx": func(_s: Dictionary) -> void:
			_drop_iron()
			Sfx.play("iron_burst", global_position + Vector3(0, 1.5, 0), 5.0)
			WaveRing.pulse(get_parent(), global_position, 1.0, THROW_RING, 0.4, Color(0.8, 0.76, 0.7), 0.7)
			popup_text("Iron spent!", BLUE)
			get_tree().call_group("camera_rig", "add_trauma", 0.45)})
	return m


func _to_target() -> Vector3:
	var d := _flat(target.global_position - global_position) if is_instance_valid(target) else forward()
	return d.normalized() if d.length() > 0.1 else forward()


# --- Under the floor ----------------------------------------------------------------------------------------

## Down, or up again (the Burrow calls it). Down there it can't be reached or bumped into.
func went_under(on: bool) -> void:
	if on == under:
		return
	under = on
	if on:
		remove_from_group("enemies")
		_layer_saved = collision_layer
		collision_layer = 0
		_down_goal = DEPTH
		if is_inside_tree():
			Sfx.play("lode_dig", global_position, 2.0)
			ImpactFx.burst(get_parent(), global_position + Vector3(0, 0.3, 0), Vector3.UP, DUST, 16)
	else:
		collision_layer = _layer_saved
		add_to_group("enemies")
		_down_goal = 0.0
	if on and _mounds == null:
		_build_mounds()
	_mounds.visible = on


func rising(_seconds: float) -> void:
	if is_inside_tree():
		Sfx.play("roof_groan", global_position, 0.0, 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.15)


func erupted(at: Vector3) -> void:
	animate("lw_erupt", 0.6)
	if not is_inside_tree():
		return
	Sfx.play("lode_slam", at, 5.0, 0.85)
	FinisherFx.quake(get_parent(), at, Tuning.LW_ERUPT_RING * 0.8)
	get_tree().call_group("camera_rig", "add_trauma", 0.55)
	_push_off(hit_radius() + 0.8)


## Whoever stands within `reach` of it is thrown clear.
func _push_off(reach: float) -> void:
	for p in _players_where(func(q): return _flat(q.global_position - global_position).length() < reach):
		var away := _flat(p.global_position - global_position)
		move_shove(p, (away.normalized() if away.length() > 0.1 else Vector3.BACK) * 9.0)


func _build_mounds() -> void:
	_mounds = Node3D.new()
	add_child(_mounds)
	_mounds.add_child(GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2.ONE * 2.6, Color(LodeHall.FLAME, 0.0), Color(1.0, 0.62, 0.22, 0.85), 0.9, 0.05))
	for i in 4:
		var m := LodeHall.piece(&"rubble")
		var a := TAU * i / 4.0 + 0.6
		m.position = Vector3(sin(a) * 1.5, -0.08, cos(a) * 1.5)
		m.rotation.y = a * 2.3
		m.scale = Vector3.ONE * 0.9
		_mounds.add_child(m)


# --- Phases ------------------------------------------------------------------------------------------------

func _advance_phase() -> void:
	phase += 1
	pressure.phase_began()
	_move_index = 0
	_cur = null
	_enter(Stage.ROAR, ROAR_TIME)
	animate("lw_roar", ROAR_TIME)
	if is_inside_tree():
		Sfx.play("lode_roar", global_position + Vector3(0, 2.0, 0), 5.0, 1.0 if phase == 2 else 0.85)
		WaveRing.pulse(get_parent(), global_position, 1.0, ROAR_PUSH, 0.5, LodeHall.FLAME, 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
		_push_off(ROAR_PUSH)
	if phase >= 3 and hall != null:
		if armoured:
			_drop_iron()
		hall.drink(self)
	phase_changed.emit(phase)
	if phase >= 3:
		call_bearers(int(Tuning.LW_BEARERS[phase]))


# --- How it looks -------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	super._process(delta)
	if model == null:
		return
	if not under:
		_down_goal = HALF_OUT if stage == Stage.MOVE and _cur is LodeMoves.Burrow and _cur.is_open() else 0.0
	_down = move_toward(_down, _down_goal, delta * DEPTH / (0.35 if _down_goal > 0.0 else 0.14))
	model.position.y = -_body_height * 0.5 - _down      # it hangs under body_mesh, half its height up (Combatant.attach_model)
	model.visible = _down < DEPTH - 0.05
	if _mounds != null and _mounds.visible:
		_mounds_t += delta
		for i in range(1, _mounds.get_child_count()):      # the mounds heave as it digs
			(_mounds.get_child(i) as Node3D).position.y = -0.1 + 0.14 * absf(sin(_mounds_t * 9.0 + i * 1.7))
	var last := phase >= 3
	_power = lerpf(_power, 0.0 if is_dead() else (2.0 if last else 1.25), MoveFeel.smooth(2.0, delta))
	_glass.set_shader_parameter(&"power", _power)
	_lamp_glow.light_energy = _power * (2.6 if last else 0.6 + 1.0 * lamps / LAMPS)
	_lamp_glow.omni_range = 13.0 if last else 8.0
	_lamp_glow.position.y = lerpf(_lamp_glow.position.y, 0.9 if under else GLOW_UP, MoveFeel.smooth(8.0, delta))
	if not _lamp_circle.is_empty():
		_lamp_circle.radius = lerpf(_lamp_circle.radius, Tuning.LW_BACK_LIGHT[1 if last else 0] * (Tuning.LW_UNDER_LIGHT if under else 1.0), MoveFeel.smooth(3.0, delta))


# --- Death and retries -------------------------------------------------------------------------------------

func clear_arena() -> void:
	moves.cancel_all()
	pressure.clear()
	for b in _bearers:
		if is_instance_valid(b):
			b.dismiss()
	_bearers.clear()
	if hall != null and is_instance_valid(hall):
		hall.clear_lights()
		hall.room.clear()
	if hall != null and is_instance_valid(hall) and hall.light != null and is_instance_valid(hall.light) and not _lamp_circle.is_empty():
		hall.light.remove_lamp(_lamp_circle)


func _exit_tree() -> void:
	if is_dead() or hp <= 0.0:
		return
	clear_arena()
	if hall != null and is_instance_valid(hall) and hall.is_inside_tree() and not hall.is_queued_for_deletion():
		hall.reset()


func _on_died() -> void:
	clear_arena()
	if hall != null:
		if armoured:
			_drop_iron()
		for i in range(LAMPS - lamps, LAMPS):      # what it still held comes loose
			_hide_lamp(i)
			hall.free_lamp(lamp_point(i), _flat(global_position) + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / LAMPS) * 4.0)
		hall.restore()
	if is_inside_tree():
		popup_text("The lamps go home", BLUE)
		get_tree().call_group("camera_rig", "add_trauma", 0.6)
		Sfx.play("lode_roar", global_position + Vector3(0, 2.0, 0), 4.0, 0.65)
	super._on_died()
