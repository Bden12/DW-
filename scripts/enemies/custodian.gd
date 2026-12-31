class_name Custodian
extends Enemy
## Step 249 (PLAN-region3 R3-15b; GDD 08, 14, 18): the Crucible's second mini-boss, a security mech twice a
## Bulwark's size. It guards generator 3 on the Reactor's gantry and is a robot (plates, Shock short-circuits it:
## `on_short_circuit` fills its break gauge). Its basic blow is the Bulwark's shield bash. Specials, in turns:
##   Lockdown - a red circle on the floor (LOCK_TELL, never shortened), then four laser posts rise on a square
##              round the arena's middle and CLOSE IN for LOCK_TIME s (LockdownRing; each post breaks in two
##              blows, breaking one darkens its two beams: the way through). When the ring ends, however it
##              ends, it VENTS HEAT at once: the opening its own move makes.
##   Sweep    - a red circle, then a low beam from its chest turns once round it (jump it: feet above
##              LaserHazard.LOW_H clear it), a hit at most once a sweep.
##   Vent     - the back panel opens and it stands for VENT_TIME s: x CU_OPEN_MULT damage, plates and shield
##              down, break gauge x CU_OPEN_GAUGE.
## Phase 2 (half health): the ring closes tighter and faster and the sweep turns faster. Break gauge (as
## Patient Nine): full at BREAK_SHARE of max HP, then it topples for TOPPLE_TIME s.
## The room (step 680, playtest 6 row B6; GDD 18 "The boss arena standard"): WashDown's coolant curtain crosses the gantry from the start, and comes to it
## whenever it is open; shock plates go live by turns, more from half health. The curtain soaks it, and soaked on a live plate it short-circuits.

enum Cu { NONE, PLANT, SWEEP, VENT, TOPPLED }

const MODEL_SCALE := 2.0
const MOVES := ["lockdown", "sweep", "stomp", "sweep"]
const MOVES2 := ["lockdown", "rain", "sweep", "stomp", "rain", "sweep"]   # phase 2 adds Static rain
const GATE_KINDS := ["Gristlehop", "Cablestalker", "Splicerling"]
const LOCK_TELL := 1.2
const LOCK_RADIUS := [10.0, 5.5]      # the ring's start and end radius (phase 1)
const LOCK_RADIUS2 := [9.0, 4.2]      # phase 2
const LOCK_TIME := [9.0, 7.0]         # phase 1, phase 2
const SWEEP_TELL := 1.0
const SWEEP_TIME := [2.6, 2.0]
const SWEEP_REACH := 9.0
const SWEEP_HALF := 0.6               # the beam's half width plus the body's, in metres
const SWEEP_LEAD := 2.0               # radians behind your bearing the beam starts
const VENT_STEAM := 0.35
const BREAK_SHARE := 0.2
const BREAK_GROWTH := 1.25
const TOPPLE_TIME := 3.0
const SHORT_CIRCUIT_GAUGE := 0.4      # share of the break gauge one short-circuit fills

var cu: Cu = Cu.NONE
var hold := false                     # tests and tools: it does nothing
var phase2 := false
var break_gauge := 0.0
var break_max := 1.0
var arena := Vector3.INF              # the middle of the ring (the gantry's centre), set by the Crucible
var ring: LockdownRing
var wash: WashDown                    # its gantry's, found by tag (tests may set it); it fights without
var locking := false                  # a Lockdown is warned: the boom shuts
var soak_t := 0.0
var _looked := false
# Counters for tests and the bot.
var lock_count := 0
var sweeps := 0
var sweep_hits := 0
var vents := 0
var open_hits := 0
var topples := 0
var circuits := 0
var _move_index := 0
var _cu_t := 0.0
var _vent_due := false
var _ring_age := 0.0
var _ring_time := 1.0
var _ring_phase := 0.0
var _sweep_angle := 0.0
var _sweep_hit := {}
var _beam: MeshInstance3D
var _steam := 0.0


func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_affinity: int = 0) -> void:
	super(p_kind, p_level, p_variant, seed_value, p_mode, p_affinity)
	break_max = max_hp * BREAK_SHARE
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE


func is_open() -> bool:   # also Enemy's: an open window turns plates off (RobotRules.incoming reads it)
	return cu == Cu.VENT or cu == Cu.TOPPLED or super()


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if cu == Cu.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_state_text() -> String:
	match cu:
		Cu.VENT: return "VENTING  ·  STRIKE NOW"
		Cu.TOPPLED: return "TOPPLED  ·  STRIKE NOW"
	if is_open():
		return "OPEN  ·  STRIKE NOW"
	return "SOAKED  ·  LURE IT ONTO A LIVE PLATE" if is_soaked() and is_instance_valid(wash) and not gated() else ""


func is_soaked() -> bool:
	return soak_t > 0.0


# --- The room (step 680) ---------------------------------------------------------------------------------

func room_pace() -> float:
	return Tuning.BOSS_TOPPLE_PACE if cu == Cu.TOPPLED else 1.0


func _cu_room(delta: float) -> void:
	soak_t = maxf(soak_t - delta, 0.0)
	locking = locking and cu == Cu.PLANT
	if not _looked and is_inside_tree():
		_looked = true
		if wash == null:
			wash = get_tree().get_first_node_in_group(WashDown.TAG) as WashDown
	if is_instance_valid(wash) and is_instance_valid(target) and not is_dead():
		wash.run(delta * room_pace(), self, target.global_position)


## It is open: the curtain comes to it.
func _cu_call_boom() -> void:
	if is_instance_valid(wash):
		wash.call_pass(global_position, target.global_position if is_instance_valid(target) else _centre(), hit_radius())


## The curtain ran over it.
func soak() -> void:
	soak_t = Tuning.CU_SOAK
	if is_inside_tree():
		popup_text("Soaked!", Color(0.6, 0.9, 1.0))


## Soaked, on a plate that is live.
func short_out(at: Vector3) -> void:
	soak_t = 0.0
	if is_inside_tree():
		Sfx.play("shock_zap", at, 4.0, 0.6)
		ImpactFx.burst(get_parent(), at + Vector3(0, 1.2, 0), Vector3.UP, Color(0.6, 0.85, 1.0), 20)
		get_tree().call_group("camera_rig", "add_trauma", 0.35)
	on_short_circuit(0.0)


## Dead or gone: the gantry sleeps, so a retry starts clean.
func clear_arena() -> void:
	if is_instance_valid(wash):
		wash.rest()


func _exit_tree() -> void:
	clear_arena()


func claw_guards(from: Vector3, shot: bool = false) -> bool:   # the shield is down while it vents or lies toppled
	return false if is_open() else super(from, shot)


func _centre() -> Vector3:
	return arena if arena != Vector3.INF else global_position


# --- Damage: the opening, the break gauge ---------------------------------------------------------------

func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super(damage, result)
	return d * Tuning.CU_OPEN_MULT if is_open() and not result.get("dot", false) else d


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead():
		return
	var before := hp
	var was_half := hp <= max_hp * 0.5
	super(result, from)
	var taken := before - hp
	if is_dead():
		_cu_clear()
		return
	if taken <= 0.0:
		return
	if not was_half and hp <= max_hp * 0.5:
		phase2 = true
		if Tuning.CUSTODIAN_GATE.size() > mode and not gated():
			begin_elite_gate(GATE_KINDS, int(Tuning.CUSTODIAN_GATE[mode]))
			# The shield drops when the last elite dies: it vents at once, the opening that move makes.
			if not gate_open.is_connected(_cu_gate_opened):
				gate_open.connect(_cu_gate_opened)
		if is_inside_tree():
			popup_text("Overdrive!", Color(1.0, 0.6, 0.3))
	if cu == Cu.VENT and not result.get("dot", false):
		open_hits += 1
	_cu_gauge(taken * (Tuning.CU_OPEN_GAUGE if cu == Cu.VENT else 1.0))


func _cu_gate_opened() -> void:
	_vent_due = not is_dead()


func _cu_gauge(amount: float) -> void:
	if cu == Cu.TOPPLED:
		return
	break_gauge += amount
	if break_gauge >= break_max:
		_cu_topple()


## RobotRules.short_circuit: a boss is never stunned; Shock at full stacks fills its break gauge instead.
func on_short_circuit(_secs: float) -> void:
	circuits += 1
	if is_inside_tree():
		popup_text("Short-circuit!", Color(0.6, 0.85, 1.0))
	_cu_gauge(break_max * SHORT_CIRCUIT_GAUGE)


## A parry or a stun weapon doesn't daze a mini-boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or cu == Cu.TOPPLED:
		return
	_cu_gauge(break_max * 0.15)


func _cu_topple() -> void:
	topples += 1
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_queued = Callable()
	_cu_beam_off()
	_cu_enter(Cu.TOPPLED, TOPPLE_TIME)
	animate("cu_topple", TOPPLE_TIME)
	_cu_call_boom()
	if is_inside_tree():
		popup_text("Toppled!", Color(0.55, 0.75, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.4)


# --- The loop -------------------------------------------------------------------------------------------

func _cu_enter(s: Cu, t: float) -> void:
	cu = s
	_cu_t = t
	_state = State.SPECIAL if s != Cu.NONE else State.MOVE
	_timer = t
	_stop()


func _cu_done(recover: float) -> void:
	cu = Cu.NONE
	_state = State.RECOVER
	_timer = recover
	_attack_cd = maxf(_attack_cd, recover)


func _physics_process(delta: float) -> void:
	if hold:
		return
	if arena == Vector3.INF and is_inside_tree():
		arena = Vector3(global_position.x, 0.0, global_position.z)   # it spawns in the middle of the gantry
	_cu_room(delta)
	_cu_ring_step(delta)
	if cu == Cu.NONE:
		if _vent_due and _state == State.MOVE and not is_dead():
			_cu_vent()
			return
		super(delta)
		return
	_cu_t -= delta
	match cu:
		Cu.SWEEP: _cu_sweep_step(delta)
		Cu.VENT:
			_steam -= delta
			if _steam <= 0.0 and is_inside_tree():
				_steam = VENT_STEAM
				ImpactFx.burst(get_parent(), global_position + back() * 1.8 + Vector3(0, 3.2, 0), Vector3.UP,
					Color(0.9, 0.95, 1.0), 5)
			if _cu_t <= 0.0:
				_cu_done(0.4)
		Cu.TOPPLED:
			if _cu_t <= 0.0:
				_cu_done(0.4)
		_:   # PLANT: the queued action fires from Enemy's SPECIAL timer
			pass
	if cu == Cu.PLANT or cu == Cu.NONE:
		super(delta)
		return
	velocity = Vector3.ZERO
	move_and_slide()


func back() -> Vector3:
	var f := forward()
	f.y = 0.0
	return -f.normalized()


func _special_range() -> float:
	return 30.0


func _start_special() -> void:
	_special_cd = rng.randf_range(float(profile.special_cd[0]), float(profile.special_cd[1])) * windup_mult
	_state = State.SPECIAL
	var extra := hard_move_time()
	if extra > 0.0:
		_timer = extra
		return
	var order: Array = MOVES2 if phase2 else MOVES
	var move: String = order[_move_index % order.size()]
	_move_index += 1
	if move == "lockdown" and (is_instance_valid(ring) or gated()):
		move = "sweep"   # one ring at a time; none while it is shielded (its vent would open nothing)
	match move:
		"lockdown": _cu_lockdown()
		"stomp": _cu_stomp()
		"rain": _cu_rain()
		_: _cu_sweep()


func _aim() -> Vector3:
	var dir := (target.global_position - global_position) if is_instance_valid(target) else forward()
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.01 else forward()


# --- Lockdown -------------------------------------------------------------------------------------------

func _cu_lockdown() -> void:
	lock_count += 1
	locking = true
	var tell := LOCK_TELL   # never shortened: it is the warning
	cu = Cu.PLANT
	_state = State.SPECIAL
	_timer = tell
	_stop()
	animate("cu_plant", tell)
	var r: Array = LOCK_RADIUS2 if phase2 else LOCK_RADIUS
	var at := _centre()
	AttackTelegraph.circle(get_parent(), at, float(r[0]), tell)
	if is_inside_tree():
		Sfx.play("shock_zap", global_position, -2.0, 0.6)
	_queued = func(): _cu_plant(at)


func _cu_plant(at: Vector3) -> void:
	cu = Cu.NONE
	_state = State.RECOVER
	_timer = 0.8 * windup_mult
	if is_dead() or not is_inside_tree():
		return
	var r: Array = LOCK_RADIUS2 if phase2 else LOCK_RADIUS
	_ring_time = float(LOCK_TIME[1] if phase2 else LOCK_TIME[0])
	_ring_age = 0.0
	_ring_phase = PI * 0.25
	ring = LockdownRing.raise(get_parent(), self, at, float(r[0]), 4, _ring_time + 0.5, _ring_phase)
	ring.ended.connect(func(_r): _vent_due = not is_dead())
	if is_inside_tree():
		popup_text("Lockdown!", Color(1.0, 0.45, 0.35))


## The ring closes in while it stands (its posts slide along their own spokes).
func _cu_ring_step(delta: float) -> void:
	if not is_instance_valid(ring) or ring.over:
		return
	_ring_age += delta
	if _ring_age >= _ring_time:
		ring.end()
		return
	var r: Array = LOCK_RADIUS2 if phase2 else LOCK_RADIUS
	var rad := lerpf(float(r[0]), float(r[1]), clampf(_ring_age / _ring_time, 0.0, 1.0))
	ring.radius = rad
	for i in ring.posts.size():
		var p := ring.posts[i]
		if is_instance_valid(p):
			var a := _ring_phase + TAU * i / float(ring.posts.size())
			p.position = Vector3(cos(a), 0, sin(a)) * rad
	ring._refresh()


func _cu_clear() -> void:
	clear_arena()
	_cu_beam_off()
	if is_instance_valid(ring):
		ring.end()


# --- Piston stomp (phase 1) and Static rain (phase 2; playtest 3 E4) -------------------------------------
## Stomp: three red circles march toward you (0.3 s apart), each a blow of its own; walk sideways. Then it
## stands planted: the opening.
func _cu_stomp() -> void:
	var dir := _aim()
	face(dir, 1.0, 1000.0)
	cu = Cu.PLANT
	_state = State.SPECIAL
	_timer = Tuning.CU_STOMP_TELL + 0.6
	_stop()
	animate("cu_plant", Tuning.CU_STOMP_TELL)
	for i in 3:
		_cu_blast(global_position + dir * (3.5 + 3.0 * i), Tuning.CU_STOMP_RADIUS, Tuning.CU_STOMP_TELL + 0.3 * i, 1.2)
	_queued = func(): _cu_done(1.4 * windup_mult)
	if is_inside_tree():
		Sfx.play("sentry_ping", global_position, 0.0, 0.5)


## Rain: one circle on you and four more round the arena, all landing together after the long tell.
func _cu_rain() -> void:
	cu = Cu.PLANT
	_state = State.SPECIAL
	_timer = Tuning.CU_RAIN_TELL
	_stop()
	animate("cu_plant", Tuning.CU_RAIN_TELL)
	var c := _centre()
	var spots: Array[Vector3] = []
	if is_instance_valid(target):
		spots.append(target.global_position)
	while spots.size() < Tuning.CU_RAIN_COUNT:
		var a := rng.randf() * TAU
		spots.append(c + Vector3(cos(a), 0, sin(a)) * rng.randf_range(2.0, 8.0))
	for at in spots:
		_cu_blast(at, Tuning.CU_RAIN_RADIUS, Tuning.CU_RAIN_TELL, 1.3)
	_queued = func(): _cu_done(1.2 * windup_mult)
	if is_inside_tree():
		Sfx.play("shock_zap", global_position, -2.0, 0.7)


func _cu_blast(at: Vector3, radius: float, tell: float, mult: float) -> void:
	var t := AttackTelegraph.circle(get_parent(), Vector3(at.x, 0.0, at.z), radius, tell)
	t.landed.connect(func(c: Vector3, r: float):
		if not is_inside_tree() or is_dead():
			return
		get_tree().call_group("camera_rig", "add_trauma", 0.25)
		Sfx.play("shock_zap", c, -3.0, 0.9)
		ImpactFx.burst(get_parent(), c + Vector3(0, 0.15, 0), Vector3.UP, Color(0.6, 0.85, 1.0), 8)
		for pc in _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, c, r, p.telegraph_margin())):
			_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
				pc.stats.get_res(Enums.Element.THUNDER)), false))


# --- Vent -----------------------------------------------------------------------------------------------

func _cu_vent() -> void:
	_vent_due = false
	vents += 1
	_queued = Callable()
	_cu_enter(Cu.VENT, Tuning.CU_VENT)
	_attack_cd = maxf(_attack_cd, Tuning.CU_VENT)
	animate("cu_vent", Tuning.CU_VENT)
	_cu_call_boom()
	if is_inside_tree():
		popup_text("Venting!", Color(1.0, 0.95, 0.6))
		Sfx.play("bulwark_clank", global_position, 0.0, 0.7)


# --- Sweep ----------------------------------------------------------------------------------------------

func _cu_sweep() -> void:
	var tell := SWEEP_TELL   # never shortened
	cu = Cu.PLANT
	_state = State.SPECIAL
	_timer = tell
	_stop()
	var dir := _aim()
	face(dir, 1.0, 1000.0)
	animate("cu_plant", tell)
	AttackTelegraph.circle(get_parent(), global_position, SWEEP_REACH, tell)
	if is_inside_tree():
		Sfx.play("sentry_ping", global_position, 0.0, 0.6)
	var bearing := atan2(dir.z, dir.x)
	_queued = func(): _cu_sweep_start(bearing - SWEEP_LEAD)


func _cu_sweep_start(angle: float) -> void:
	if is_dead():
		return
	sweeps += 1
	_sweep_angle = angle
	_sweep_hit.clear()
	_cu_enter(Cu.SWEEP, float(SWEEP_TIME[1] if phase2 else SWEEP_TIME[0]))
	_cu_beam_on()
	if is_inside_tree():
		Sfx.play("shock_zap", global_position, -2.0, 0.8)


func _cu_sweep_step(delta: float) -> void:
	var total := float(SWEEP_TIME[1] if phase2 else SWEEP_TIME[0])
	_sweep_angle += TAU * delta / total
	var dir := Vector3(cos(_sweep_angle), 0, sin(_sweep_angle))
	face(dir, 1.0, 1000.0)
	_cu_beam_pose(dir)
	for n in get_tree().get_nodes_in_group("players") if is_inside_tree() else []:
		var p := n as PlayerController
		if p == null or p.is_dead() or _sweep_hit.has(p.get_instance_id()):
			continue
		if beam_hits(p.global_position, dir):
			_sweep_hit[p.get_instance_id()] = true
			sweep_hits += 1
			_deal(p, DamageCalc.unblockable(stats.strength * dmg_mult * 1.3, p.stats.spirit,
				p.stats.get_res(Enums.Element.THUNDER)), false)
	if _cu_t <= 0.0:
		_cu_beam_off()
		_cu_done(0.9 * windup_mult)


## Whether a body at `feet` is in the beam turning from the chest along `dir` (low: a jump clears it).
func beam_hits(feet: Vector3, dir: Vector3) -> bool:
	if feet.y >= LaserHazard.LOW_H:
		return false
	var rel := Vector2(feet.x - global_position.x, feet.z - global_position.z)
	var d := Vector2(dir.x, dir.z)
	var along := rel.dot(d)
	if along < 0.0 or along > SWEEP_REACH:
		return false
	return absf(rel.cross(d)) <= SWEEP_HALF


func _cu_beam_on() -> void:
	if not is_inside_tree():
		return
	if _beam == null:
		_beam = MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(0.14, 0.14, SWEEP_REACH)
		_beam.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.12, 0.06)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.15, 0.08)
		_beam.material_override = mat
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beam.top_level = true
		add_child(_beam)
	_beam.visible = true


func _cu_beam_pose(dir: Vector3) -> void:
	if _beam == null:
		return
	var from := global_position + Vector3(0, 0.3, 0)
	_beam.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), from + dir * SWEEP_REACH * 0.5)


func _cu_beam_off() -> void:
	if _beam:
		_beam.visible = false
