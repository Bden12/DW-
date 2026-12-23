class_name Wickgulper
extends Enemy
## The Wickgulper (step 477, GDD 20 and 18): the Lantern Deep's colossus, the mini-boss of every cave at depths 20, 30, 40 and on. A cave angler
## that eats light, so the fight is about what you let it eat. It is fought in the open cave, round the lampstead: no hall, no bars.
##   LUNGE   a red lane at the nearest burning glowseed, else at you. A seed that meets its mouth goes down: "Choked!", the main opening
##   GULP    a red cone that draws you to its mouth (seeds too), then it bites
##   FLOP    a red ring under its belly, then the roof comes down
##   Below half it drinks from the lamps: the safe ground shrinks to WG_DRINK of itself until it falls
##   PROWL   (below half) it leaves the light and goes round you in the dark, only its lure showing, then lunges in
## Openings hurt its lure: broken, it falls and burns there, a small safe circle for the rest of the fight, and the Lunge is shorter.
## Break gauge -> toppled, so nobody is ever stuck without a seed.

signal phase_changed(phase: int)
signal toppled_now
signal choked
signal lure_broke

enum Stage { IDLE, MOVE, PROWL, ROAR, TOPPLED, RECOVER }

const SEEDS := &"glowseeds"      # those that burn (DeepThrown)
const MAX_PHASE := 2
const PHASES := ["", "Lamp-eater", "In the Dark"]
const ROTATION := [[], ["lunge", "gulp", "flop", "lunge", "gulp"], ["prowl", "gulp", "flop", "prowl", "lunge", "flop"]]
const MODEL_SCALE := 2.1
const ARENA := 13.0              # metres round where it woke, where there is no cave (tests, tools)
const ROAR_TIME := 1.6
const ROAR_PUSH := 7.0
const RECOVER_TIME := 0.6
const PASS_OUT := 8.0
const FLOP_AHEAD := 1.4
const LURE_AT := Vector3(0, 0.45, -0.88)      # in the Stalk's own space
const LURE_FALL := 0.7
const BLUE := Color(0.55, 0.8, 1.0)
const DUST := Color(0.6, 0.56, 0.5)

var deep: DeepDungeon            # the cave it is in, or null
var light: DeepLight
var phase := 1
var stage: Stage = Stage.IDLE
var moves := BossMoveSet.new()
var break_gauge := 0.0
var break_max := 1.0
var lure_hp := 1.0
var lure_max := 1.0
var lure_gone := false
var hold := false                # tests and tools: the brain stands still
# What happened (tests, the bot, tools).
var topples := 0
var open_hits := 0
var chokes := 0
var uses := {}

var _anchored := false
var _den := Vector3.ZERO
var _cur: BossMove
var _stage_t := 0.0
var _attack_timer := 1.2
var _move_index := 0
var _last_at := Vector3.ZERO
var _passing: Array = []
var _ember := 0.0                # seconds of what it swallowed still to burn
var _belly := {}                 # that light's circle
var _belly_glow: OmniLight3D
var _throat: Array[ShaderMaterial] = []
var _bulb: Array[ShaderMaterial] = []
var _bulb_glow: OmniLight3D
var _fallen: Node3D              # the lure, once it lies on the floor
var _falls: Array[DeepFall] = []
var _round := 0.0                # radians it has gone about you in the dark
var _way := 1.0
var _sway := 0.0
var _jaw := 0.0


func setup(p_kind: String, p_level: int, _p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, _p_affinity: int = 0) -> void:
	super.setup(p_kind, p_level, Enums.Variant.NORMAL, seed_value, p_mode)
	stats.hp *= Tuning.WG_HP_MULT
	set_stats(stats)
	break_max = max_hp * Tuning.WG_BREAK_SHARE
	lure_max = max_hp * Tuning.WG_LURE_SHARE
	lure_hp = lure_max
	popup_lift = 1.2
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE
		_dress()


## Its gullet takes the see-through skin, its lure the lamp glass, and each its own light.
func _dress() -> void:
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	noise.noise = FastNoiseLite.new()
	(noise.noise as FastNoiseLite).frequency = 0.02
	for mi: MeshInstance3D in model.find_children("*sac*", "MeshInstance3D", true, false):
		var m := ShaderMaterial.new()
		var is_lure := String(mi.name).begins_with("Stalk")
		m.shader = load("res://scripts/visuals/shaders/%s.gdshader" % ("lode_lamp" if is_lure else "wick_throat"))
		if is_lure:
			m.set_shader_parameter(&"power", 1.9)
			_bulb.append(m)
		else:
			m.set_shader_parameter(&"grain", noise)
			m.set_shader_parameter(&"power", 0.0)
			_throat.append(m)
		mi.material_override = m
	_bulb_glow = _glow(2.2, 4.5)
	_bulb_glow.position = LURE_AT
	(model.extra_joints["Stalk"] as Node3D).add_child(_bulb_glow)
	_belly_glow = _glow(0.0, 7.0)
	_belly_glow.position = Vector3(0, 1.4, 0)
	add_child(_belly_glow)


static func _glow(energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = Glimmerwick.LAMP_COLOR
	o.light_energy = energy
	o.omni_range = reach
	return o


# --- Where it fights ----------------------------------------------------------------------------------------

func _anchor() -> void:
	_anchored = true
	_den = _flat(global_position)
	_last_at = global_position
	light = get_tree().get_first_node_in_group(DeepLight.GROUP) as DeepLight
	var n := get_parent()
	while n != null and not n is DeepDungeon:
		n = n.get_parent()
	deep = n as DeepDungeon
	if light != null:
		_belly = light.add_lamp(self, Tuning.WG_BELLY_LIGHT, 0.0)


## Metres of room its body has at `p`: - is in the rock, or in the lampstead or the beetle.
func room_at(p: Vector3) -> float:
	if deep == null:
		return ARENA - _flat(p - _den).length()
	return deep.clearance(p) - Tuning.WG_BODY


## The farthest it can go from where it stands straight towards `p`.
func move_clamp(p: Vector3) -> Vector3:
	var at := _flat(global_position)
	var way := _flat(p) - at
	var far := way.length()
	if far < 0.01:
		return at
	way /= far
	var here := room_at(at)
	var d := 0.0
	while d < far:
		var next := minf(d + 0.5, far)
		var room := room_at(at + way * next)
		if room < 0.0 and room <= here:      # out of a tight spot is always allowed
			break
		here = room
		d = next
	return at + way * d


## A step of `v` metres, round what is in the way rather than against it.
func _step(v: Vector3) -> void:
	var at := _flat(global_position)
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var to := at + v.rotated(Vector3.UP, turn)
		var room := room_at(to)
		if room >= 0.0 or room > room_at(at):
			move_set_pos(to)
			return


func drop_point() -> Vector3:
	return _flat(global_position)


## The nearest glowseed that burns within its scent, or INF.
func prey() -> Vector3:
	var best := Vector3.INF
	var near := Tuning.WG_SCENT
	for s in _seeds():
		var d := _flat(s.global_position - global_position).length()
		if d < near:
			near = d
			best = s.global_position
	return best


func _seeds() -> Array:
	return get_tree().get_nodes_in_group(SEEDS).filter(func(s: Node) -> bool: return not s.is_queued_for_deletion()) if is_inside_tree() else []


## Its mouth at `at`, going along `dir`: what burns across it goes down. True if something did.
func swallow_at(at: Vector3, dir: Vector3) -> bool:
	var any := false
	for s: Node3D in _seeds():
		var off := _flat(s.global_position - at)
		var ahead := off.dot(dir)
		if ahead < 0.6 and ahead > -Tuning.WG_MOUTH and absf(off.dot(dir.cross(Vector3.UP))) <= Tuning.WG_BITE:
			s.queue_free()
			any = true
	if any:
		_choke()
	return any


## The Gulp's wind: seeds in the cone creep to the mouth.
func draw_seeds(s: Dictionary, delta: float) -> void:
	for q: Node3D in _seeds():
		if AttackTelegraph.point_in_cone(q.global_position, s.pos, s.dir, s.r, s.ang):
			var to: Vector3 = s.pos + s.dir * Tuning.WG_MOUTH
			q.global_position = q.global_position.move_toward(Vector3(to.x, q.global_position.y, to.z), Tuning.WG_GULP_SEEDS * delta)


## The Gulp ends: its mouth shuts on what the cone still holds. True if that burned.
func bite(s: Dictionary) -> bool:
	if is_inside_tree():
		Sfx.play("wick_bite", s.pos + s.dir * Tuning.WG_MOUTH + Vector3(0, 1.0, 0), 3.0)
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
	var any := false
	for q: Node3D in _seeds():
		if AttackTelegraph.point_in_cone(q.global_position, s.pos, s.dir, s.r, s.ang):
			q.queue_free()
			any = true
	if any:
		_choke()
	return any


func _choke() -> void:
	chokes += 1
	_ember = Tuning.WG_CHOKE + 0.4
	if is_inside_tree():
		popup_text("Choked!", BLUE)
		Sfx.play("wick_swallow", global_position + Vector3(0, 1.4, 0), 4.0)
		get_tree().call_group("camera_rig", "add_trauma", 0.3)
	choked.emit()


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
	if stage == Stage.TOPPLED:
		return "TOPPLED  ·  STRIKE NOW"
	if stage == Stage.PROWL:
		return "IN THE DARK  ·  WATCH FOR ITS EYES" if lure_gone else "IN THE DARK  ·  WATCH FOR ITS LURE"
	if moves.is_open() and _cur != null:
		return "%s  ·  STRIKE NOW" % open_text()
	return "LURE BROKEN" if lure_gone else ""


func open_text() -> String:
	if choking():
		return "CHOKING"
	return {"lunge": "SPRAWLED", "gulp": "JAWS SHUT", "flop": "ON ITS BELLY"}.get(_cur.id, "OPEN")


## Open because it swallowed something that burns.
func choking() -> bool:
	return _ember > 0.0 and moves.is_open()


func gap() -> float:
	return SpireLeviathan.mode_gap(Tuning.WG_GAP[phase], mode)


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
		animate(key, minf(seconds, 60.0))


func move_set_pos(p: Vector3) -> void:
	global_position = Vector3(p.x, global_position.y, p.z)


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
		["lunge", "tell"]: return "wg_coil"
		["lunge", "strike"]: return "wg_run"
		["lunge", "recover"]: return "wg_choke" if choking() else "wg_sprawl"
		["gulp", "tell"]: return "wg_gape"
		["gulp", "strike"]: return "wg_snap"
		["gulp", "recover"]: return "wg_choke" if choking() else "wg_shut"
		["flop", "tell"]: return "wg_rear"
		["flop", "strike"]: return "wg_flop"
		["flop", "recover"]: return "wg_flat"
	return ""


# --- Damage ------------------------------------------------------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super.modify_incoming(damage, result)
	return d * Tuning.WG_OPEN_MULT if is_open() and not result.get("dot", false) else d


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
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
	if stage not in [Stage.TOPPLED, Stage.ROAR]:
		break_gauge += taken * (Tuning.WG_OPEN_GAUGE if is_open() else 1.0)


## A parry or a stun doesn't daze it; it shakes the gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or stage in [Stage.TOPPLED, Stage.ROAR] or moves.committed():
		return
	break_gauge += break_max * 0.15


func _hurt_lure(amount: float) -> void:
	if lure_gone:
		return
	lure_hp -= amount
	if lure_hp <= 0.0:
		_break_lure()


## It falls where it hung and burns there: a small circle that is yours for the rest of the fight.
func _break_lure() -> void:
	lure_gone = true
	var at := lure_point()
	var to := move_clamp(_flat(global_position) + forward() * 3.6)
	if deep != null and deep.clearance(to) < 1.0:
		to = _flat(global_position)
	_bulb_glow.visible = false
	_fallen = Node3D.new()
	for mi: MeshInstance3D in model.find_children("Stalk__*", "MeshInstance3D", true, false):
		mi.visible = false
		if String(mi.name).contains("sac"):
			var m := MeshInstance3D.new()
			m.mesh = mi.mesh
			m.material_override = mi.material_override
			m.scale = Vector3.ONE * MODEL_SCALE
			m.position = -LURE_AT * MODEL_SCALE
			_fallen.add_child(m)
	var o := _glow(2.6, 7.0)
	o.position.y = 0.6
	_fallen.add_child(o)
	if get_parent() != null:
		move_add_piece(_fallen)
		_fallen.position = Vector3(to.x, 0.35, to.z)
		if light != null and is_instance_valid(light):
			var l := light
			var circle := l.add_lamp(null, Tuning.WG_LURE_LIGHT, 1.0, to)
			_fallen.tree_exited.connect(func() -> void:
				if is_instance_valid(l):
					l.remove_lamp(circle))
	if is_inside_tree():
		_drop_lure.call_deferred(at)
		popup_text("Its lure breaks off!", BLUE)
		RewardFx.burst(get_parent(), at, Glimmerwick.LAMP_COLOR, 24, 4.5, 0.8)
		Sfx.play("lamp_burst", at, 3.0, 1.2)
		get_tree().call_group("camera_rig", "add_trauma", 0.25)
	lure_broke.emit()


func _drop_lure(from: Vector3) -> void:
	if not is_instance_valid(_fallen) or not _fallen.is_inside_tree():
		return
	var to := _fallen.global_position
	var node := _fallen
	node.create_tween().tween_method(func(k: float) -> void:
		var p := from.lerp(to, k)
		p.y = lerpf(from.y, to.y, k * k) + absf(sin(k * PI * 2.0)) * 0.35 * k
		node.global_position = p
		node.rotation.x = (1.0 - k) * 5.0, 0.0, 1.0, LURE_FALL)


## Where its lure hangs, in the world.
func lure_point() -> Vector3:
	var stalk := model.extra_joints.get("Stalk") as Node3D if model else null
	return stalk.global_transform * LURE_AT if stalk != null and stalk.is_inside_tree() else global_position + Vector3(0, 3.0, 0)


func _topple() -> void:
	topples += 1
	break_gauge = 0.0
	break_max *= Tuning.WG_BREAK_GROWTH
	moves.cancel_all()
	hides_in_dark = false
	_enter(Stage.TOPPLED, Tuning.WG_TOPPLE)
	animate("wg_topple", Tuning.WG_TOPPLE)
	if is_inside_tree():
		popup_text("Toppled!", BLUE)
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		Sfx.play("wick_flop", global_position, 2.0, 0.85)
	toppled_now.emit()


# --- The brain ---------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	velocity = Vector3.ZERO
	if not _anchored and is_inside_tree():
		_anchor()
	if is_dead() or hold:
		return
	_ember = maxf(_ember - delta, 0.0)
	_retarget -= delta
	if _retarget <= 0.0 or not is_instance_valid(target) or target.is_dead():
		_retarget = 1.0
		target = _nearest_player()
	if not is_instance_valid(target):
		return
	moves.tick(delta)
	_pass_players()
	if stage not in [Stage.TOPPLED, Stage.ROAR] and break_gauge >= break_max and not moves.committed():
		_topple()
		return
	_stage_t -= delta
	match stage:
		Stage.IDLE:
			_turn_to(target.global_position, delta, 3.0)
			if _flat(target.global_position - global_position).length() > Tuning.WG_NEAR:
				_step(to_target() * Tuning.WG_WALK * delta)
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_next_move()
		Stage.MOVE:
			_tick_move(delta)
			if _cur == null or _cur.is_done():
				_idle(1.0)
		Stage.PROWL:
			_prowl(delta)
			if _stage_t <= 0.0:
				hides_in_dark = false
				use("lunge")
		Stage.TOPPLED:
			if _stage_t <= 0.0:
				_enter(Stage.RECOVER, RECOVER_TIME)
				animate("wg_up", RECOVER_TIME)
		Stage.RECOVER:
			if _stage_t <= 0.0:
				_idle(0.8)
		Stage.ROAR:
			if _stage_t <= 0.0:
				_idle(0.3)
	if delta > 0.0:      # what the gait reads: how far it really went this step
		velocity = _flat(global_position - _last_at) / delta
	_last_at = global_position


func _tick_move(delta: float) -> void:
	if _cur is LaneRush and _cur.is_running():
		if not _cur.is_open():
			_turn_to(global_position + (_cur as LaneRush).dir * 4.0, delta, 12.0)
	elif _cur is WickMoves.Gulp and _cur.beat == BossMove.Beat.TELL:      # its cone lies where it was drawn
		_turn_to(global_position + (_cur as PatternMove).shots[0].dir * 4.0, delta, 10.0)
	elif _cur != null and _cur.beat == BossMove.Beat.TELL:
		_turn_to(target.global_position, delta, 2.4)


## Round you, out past the light: as near as the dark allows.
func _prowl(delta: float) -> void:
	_round += _way * delta * Tuning.WG_PROWL_SPEED / Tuning.WG_PROWL_OUT.x
	var about := _flat(target.global_position)
	var goal := about
	var r: float = Tuning.WG_PROWL_OUT.x
	while r <= Tuning.WG_PROWL_OUT.y:
		goal = about + Vector3.FORWARD.rotated(Vector3.UP, _round) * r
		if light == null or light.light_at(goal) < -1.0:
			break
		r += 1.0
	var to := goal - _flat(global_position)
	if to.length() > 0.3:
		_step(to.normalized() * minf(Tuning.WG_PROWL_SPEED * delta, to.length()))
		_turn_to(global_position + to, delta, 7.0)


## Its lunge goes over whoever is in the lane, never carrying them along (as the Lode Warden's); it is solid for them again once they are clear.
func _pass_players() -> void:
	if not is_inside_tree():
		return
	var rushing: bool = stage == Stage.PROWL or (_cur is LaneRush and _cur.is_running() and (_cur as LaneRush).running)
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
				move_shove(p, (off.normalized() if off.length() > 0.1 else -forward()) * PASS_OUT)


static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x, 0, p.z)


func _enter(s: Stage, t: float) -> void:
	stage = s
	_stage_t = t


func _idle(share: float) -> void:
	_cur = null
	hides_in_dark = false
	_enter(Stage.IDLE, 0.0)
	_attack_timer = gap() * share
	animate("wg_ready")


func _turn_to(p: Vector3, delta: float, speed: float) -> void:
	var d := _flat(p - global_position)
	if d.length() > 0.1:
		face(d.normalized(), delta, speed)


func to_target() -> Vector3:
	var d := _flat(target.global_position - global_position) if is_instance_valid(target) else forward()
	return d.normalized() if d.length() > 0.1 else forward()


func _next_move() -> void:
	if phase < MAX_PHASE and hp / max_hp <= Tuning.WG_DARK_HP:
		_advance_phase()
		return
	var extra := hard_move_time()
	if extra > 0.0:
		_attack_timer = extra + gap()
		return
	var list: Array = ROTATION[phase]
	use(list[_move_index % list.size()])
	_move_index += 1


## Start the move called `which`.
func use(which: String) -> void:
	uses[which] = int(uses.get(which, 0)) + 1
	if which == "prowl":
		_go_dark()
		return
	# Out of its reach it runs you down instead.
	if which != "lunge" and is_instance_valid(target) and _flat(target.global_position - global_position).length() > Tuning.WG_GULP_REACH + 1.0:
		which = "lunge"
	_cur = make_move(which)
	_enter(Stage.MOVE, 0.0)
	if not moves.start(_cur, self, target, 1.0, true):
		_idle(1.0)


# --- Moves -------------------------------------------------------------------------------------------------

func make_move(which: String) -> BossMove:
	match which:
		"gulp":
			if is_inside_tree():
				Sfx.play("wick_inhale", global_position + Vector3(0, 1.6, 0), 3.0)
			return WickMoves.Gulp.new(self)
		"flop": return _flop_move()
	if is_inside_tree():
		Sfx.play("wick_growl", global_position + Vector3(0, 1.6, 0), 1.0)
	var m := WickMoves.Lunge.new(phase, reach())
	m.on_leg = _lunge_over
	return m


## How far a lunge carries it: without its lure it can't see so well.
func reach() -> float:
	return Tuning.WG_LUNGE_REACH.y if lure_gone else Tuning.WG_LUNGE_REACH.x


func _lunge_over(_i: int, _from: Vector3, to: Vector3) -> void:
	var m := _cur as WickMoves.Lunge
	if m == null:
		return
	if not m.swallowed and swallow_at(to + m.dir * Tuning.WG_MOUTH, m.dir):
		m.caught_one()
	if is_inside_tree():
		if not m.swallowed:
			Sfx.play("wick_bite", to + Vector3(0, 1.0, 0), 1.0)
		get_tree().call_group("camera_rig", "add_trauma", 0.2)
		ImpactFx.burst(get_parent(), to + m.dir * 2.0 + Vector3(0, 0.3, 0), -m.dir + Vector3.UP, DUST, 10)


func _flop_move() -> PatternMove:
	var m := PatternMove.new("flop", Enums.Element.DARK)
	m.opening = Tuning.WG_FLAT
	m.shot({"tell": Tuning.WG_FLOP_TELL, "r": Tuning.WG_FLOP_RING, "blow": Tuning.WG_BLOWS.flop,
		"aim": func(s: Dictionary) -> void: s.pos = _flat(global_position) + to_target() * FLOP_AHEAD,
		"fx": func(s: Dictionary) -> void:
			Sfx.play("wick_flop", s.pos, 4.0)
			FinisherFx.quake(get_parent(), s.pos, Tuning.WG_FLOP_RING * 0.7)
			get_tree().call_group("camera_rig", "add_trauma", 0.5)
			cave_in(fall_spots(int(Tuning.WG_FALLS[phase])))})
	return m


## Where the roof comes down: under each player, then round the first.
func fall_spots(n: int) -> Array:
	var out: Array = move_players().map(func(p: Node3D) -> Vector3: return _flat(p.global_position))
	var about: Vector3 = out[0] if not out.is_empty() else _flat(global_position)
	var turn := rng.randf() * TAU
	for i in range(out.size(), n):
		var p := about + Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / maxf(n - 1, 1)) * rng.randf_range(4.0, 7.0)
		if deep == null or deep.open_at(p):
			out.append(p)
	return out


## Rocks at `spots` (world), each with its own ring. They fall once.
func cave_in(spots: Array) -> void:
	var base := get_parent() as Node3D
	_falls = _falls.filter(func(f) -> bool: return is_instance_valid(f))
	for i in spots.size():
		var f := DeepFall.once(DeepFall.Kind.ROCK if i % 2 else DeepFall.Kind.CRYSTAL, base.to_local(spots[i]) if base != null and base.is_inside_tree() else spots[i],
			rng.randf() * TAU, 0.18 * i, mode, overload)
		_falls.append(f)
		move_add_piece(f)


func _go_dark() -> void:
	_cur = null
	_enter(Stage.PROWL, Tuning.WG_PROWL)
	hides_in_dark = true
	_plate_tick()
	_plate_hurt_ms = -100000      # the blow that sent it off doesn't give it away; one that finds it there does
	var off := _flat(global_position - target.global_position) if is_instance_valid(target) else Vector3.FORWARD
	_round = atan2(-off.x, -off.z)
	_way = 1.0 if rng.randf() < 0.5 else -1.0
	animate("wg_ready")
	if is_inside_tree():
		Sfx.play("wick_growl", global_position + Vector3(0, 1.6, 0), 0.0, 0.8)


# --- Phases ------------------------------------------------------------------------------------------------

func _advance_phase() -> void:
	phase += 1
	_move_index = 0
	_cur = null
	_enter(Stage.ROAR, ROAR_TIME)
	animate("wg_roar", ROAR_TIME)
	_ember = ROAR_TIME      # what it drinks burns in its gullet
	if deep != null:
		deep.drink(Tuning.WG_DRINK)
	if is_inside_tree():
		Sfx.play("wick_roar", global_position + Vector3(0, 2.0, 0), 5.0)
		WaveRing.pulse(get_parent(), global_position, 1.0, ROAR_PUSH, 0.5, Glimmerwick.LAMP_COLOR, 0.8)
		get_tree().call_group("camera_rig", "add_trauma", 0.45)
		for p in _players_where(func(q): return _flat(q.global_position - global_position).length() < ROAR_PUSH):
			var away := _flat(p.global_position - global_position)
			move_shove(p, (away.normalized() if away.length() > 0.1 else Vector3.BACK) * 9.0)
	phase_changed.emit(phase)


# --- How it looks -------------------------------------------------------------------------------------------

## How far its mouth stands open now (radians).
func _gape() -> float:
	if is_dead():
		return 0.2
	if stage == Stage.TOPPLED:
		return 0.22 + 0.08 * sin(_sway * 5.0)
	if stage == Stage.ROAR:
		return 0.6
	if choking():
		return 0.12 + 0.12 * maxf(sin(_sway * 9.0), 0.0)
	if _cur == null or not _cur.is_running() or _cur.is_open():
		return 0.04 + 0.03 * sin(_sway * 1.7)
	match _cur.id:
		"gulp": return 0.62 if _cur.beat == BossMove.Beat.TELL else 0.0
		"lunge": return 0.55 if (_cur as LaneRush).running else 0.2
	return 0.1


func _process(delta: float) -> void:
	super._process(delta)
	if model == null:
		return
	_sway += delta
	var burn := clampf(_ember / 0.8, 0.0, 1.0) * (0.85 + 0.15 * sin(_sway * 11.0))
	for m in _throat:
		m.set_shader_parameter(&"power", burn)
	_belly_glow.light_energy = burn * 3.2
	if not _belly.is_empty():
		_belly.power = clampf(_ember / 0.8, 0.0, 1.0)
	_jaw = lerpf(_jaw, _gape(), MoveFeel.smooth(16.0 if _gape() < _jaw else 9.0, delta))
	(model.extra_joints["Jaw"] as Node3D).rotation.x = -_jaw
	var stalk := model.extra_joints["Stalk"] as Node3D
	var back := 0.35 if _cur is LaneRush and _cur.is_running() and not _cur.is_open() else (-0.2 if stage == Stage.PROWL else 0.0)
	stalk.rotation.x = lerpf(stalk.rotation.x, back + 0.07 * sin(_sway * 1.9), MoveFeel.smooth(6.0, delta))
	stalk.rotation.z = 0.09 * sin(_sway * 1.3)
	if not lure_gone:
		var beat := 1.0 + 0.12 * sin(_sway * 2.3)
		_bulb_glow.light_energy = 0.0 if is_dead() else 2.2 * beat * (1.5 if stage == Stage.PROWL else 1.0)
		for m in _bulb:
			m.set_shader_parameter(&"power", 0.0 if is_dead() else 1.9 * beat)


# --- Death and retries -------------------------------------------------------------------------------------

func clear_arena() -> void:
	moves.cancel_all()
	hides_in_dark = false
	for f in _falls:
		if is_instance_valid(f):
			f.active = false
			f.queue_free()
	_falls.clear()
	if deep != null and is_instance_valid(deep) and phase > 1:
		deep.drink(1.0)
	if light != null and is_instance_valid(light) and not _belly.is_empty():
		light.remove_lamp(_belly)
		_belly = {}


func _exit_tree() -> void:
	if is_dead() or hp <= 0.0:
		return
	clear_arena()
	if is_instance_valid(_fallen):
		_fallen.queue_free()


func _on_died() -> void:
	clear_arena()
	if is_inside_tree():
		popup_text("The dark lets go", BLUE)
		get_tree().call_group("camera_rig", "add_trauma", 0.5)
		Sfx.play("wick_roar", global_position + Vector3(0, 2.0, 0), 3.0, 0.7)
	super._on_died()
