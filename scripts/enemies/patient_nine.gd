class_name PatientNine
extends Enemy
## Step 246 (PLAN-region3 R3-15; GDD 08, 18): the Crucible's first mini-boss, the ninth subject: a long-limbed
## grafted Gristlehop, years in a tank. An experiment (Burn x1.5). It waits in its round holding pen in
## Specimen Holding; six specimen tanks (EggCluster "tank" style, tag TANK_TAG, never armed) stand on a ring,
## joined by overhead pipes to a hub over the pen's centre. Clearing the pen drops the Override Key (the room
## does it, Crucible). Its specials rotate (the pipe run first: it makes the opening):
##   Pipe run    - it hops to the nearest tank's mouth and dives in; a bulge and sparks run along the
##                 pipes (tank -> hub -> tank, a real path, never a teleport) to the tank nearest you, a red
##                 circle shows at that tank's mouth for PN_BURST_TELL s, then it bursts out. A burst that
##                 catches nobody leaves it stuck half out of the tank for PN_STUCK s: the opening its own move
##                 makes (x PN_OPEN_MULT damage, break gauge x PN_OPEN_GAUGE). Broken tanks still serve as pipe
##                 mouths (the pipes are overhead), so smashing all six never takes the opening away.
##   Pounce chain - three red lines, three pounces (short, short, long), each leaving a Shock puddle.
##   Pipe burst   - (E3) the pipes overload: a red circle at each of the three tank mouths nearest you, then they
##                 blast and leave Shock puddles. Step out of the ring or between the circles.
##   Hub slam     - (E3) it hops to the pen's centre, a wide red circle fills under it, the slam hurts and sends
##                 Shock puddles out along three spokes toward the tanks. Run to the rim.
##   Graft surge  - below half health it hops to an unbroken tank and gulps for PN_GULP s (a held tell), then
##                 heals PN_HEAL of its max HP and the tank is drained (smashed). Smash the tank first and it
##                 gets nothing; with all six broken it stops healing.
## Phase 2 (half health): the pen's coolant vents (FloorHazard COOLANT, tag VENT_TAG) wake. Two phases are
## enough for a mini-boss (GDD 18's three are for bosses).
## The room (step 664, playtest 6 row B1): the pen's wall lasers (PenLasers) fire on their own clock from the start, more and crossing as it goes;
## half pace in a topple. A line crosses it whenever it is stuck or toppled: hit, step, hit. Be near the row or column of the tank it
## drinks from and the line goes through that tank: no heal, and it shakes the break gauge.
## Elite gates (the owner's wish): Tuning.PN_GATE1 Elites at 75%, PN_GATE2 Super Elites at 25%, dropping from the pipes. Shielded meanwhile, it goes on
## fighting, but doesn't drink or get stuck. No blow takes it past a gate that hasn't begun (`hp_floor`).
## Break gauge (as the Matriarch): damage fills it, full at BREAK_SHARE of max HP, then it topples.

enum Pn { NONE, PIPE, BURST, STUCK, GULP, TOPPLED }

const TANK_TAG := &"pn_tank"
const VENT_TAG := &"pn_vents"
const MOVES := ["pipe", "pounce", "burst", "pipe", "slam", "pounce"]
const MOVES2 := ["slam", "pipe", "burst", "pipe", "pounce", "burst"]   # phase 2: busier, pipes live; opens on the slam (step 374), so a fast kill still meets it
const VENT_AT := [Vector3(4.5, 0, 5.0), Vector3(-4.5, 0, -6.5)]   # from the pen's middle: between the spokes, clear of the door's line
const GATE_KINDS := ["Gristlehop"]   # what it was: its own kind, out of the same tanks. No Shock kinds: this is a laser room (Encounter.lasers_allowed)
const PIPE_Y := 4.6              # the pipes' height (Crucible builds them; the bulge runs along them)
const PIPE_SPEED := 11.0
const MOUTH := 1.6               # a tank's mouth: this far from the tank toward the pen's centre
const DIVE_TELL := 0.45
const BURST_RADIUS := 2.6
const BURST_REACH := 3.0         # how far toward you the circle sits from the mouth
const POUNCE_TELL := [0.55, 0.4, 0.6]
const POUNCE_LEN := [4.5, 4.5, 9.0]
const POUNCE_SPEED := 15.0
## Step 655 (plan row BL9): drawn this much bigger. Its capsule, hit radius and height in SliceContent are scaled to match
## (0.5, 0.55 and 2.4 before), and so are the pounce's drawn line and the travel radius that makes its hit (1.8 and 1.0 before):
## with the old one its own chest would stop at your feet before the pounce reached you.
const MODEL_SCALE := 1.8
const POUNCE_WIDTH := 2.4
const POUNCE_RADIUS := 1.3
const PUDDLE_RADIUS := 1.3
const PUDDLE_TIME := 5.0
const SURGE_CD := 9.0
const BREAK_SHARE := 0.2
const BREAK_GROWTH := 1.25
const TOPPLE_TIME := 3.0

var pn: Pn = Pn.NONE
var tanks: Array = []            # EggClusters, found by tag on entering the tree (tests may set them)
var center := Vector3.INF
var phase2 := false
var hold := false                # tests and tools: it does nothing
var break_gauge := 0.0
var break_max := 1.0
var gates := true                # tests: false leaves the Elite gates out
var gates_done := 0              # 0 -> 1 -> 2 begun, once each: healing back over a line never brings one again
var lasers: PenLasers            # the pen's, found by tag (tests may set it); it fights without
var vents: Array = []
# Counters for tests and the bot.
var backfires := 0
var gate_time := 0.0             # s spent behind the shield
var pipe_runs := 0
var stuck_count := 0
var open_hits := 0
var heals := 0
var denied := 0
var topples := 0
var bursts := 0   # pipe bursts and hub slams (playtest 3 E3)
var slams := 0
var _move_index := 0
var _pn_t := 0.0
var _path: Array[Vector3] = []   # the hidden run's ground points (mouth -> centre -> mouth)
var _exit_tank: Node3D
var _burst_at := Vector3.ZERO
var _gulp_tank: Node3D
var _surge_cd := 0.0
var _pn_hidden := false
var _layer_saved := 0
var _bulge: MeshInstance3D
var _spark_t := 0.0
var _looked := false
var _room_found := false


func _pn_find_tanks() -> void:
	tanks = get_tree().get_nodes_in_group(EggCluster.GROUP).filter(func(t): return t.tag == TANK_TAG)
	if not tanks.is_empty():
		var c := Vector3.ZERO
		for t in tanks:
			c += (t as Node3D).global_position
		center = c / tanks.size()
		center.y = 0.0


func setup(p_kind: String, p_level: int, p_variant: Enums.Variant, seed_value: int = 0,
		p_mode: Enums.Mode = Enums.Mode.NORMAL, p_affinity: int = 0) -> void:
	super(p_kind, p_level, p_variant, seed_value, p_mode, p_affinity)
	stats.hp *= Tuning.PN_HP_MULT
	set_stats(stats)
	break_max = max_hp * BREAK_SHARE
	if model:
		model.scale = Vector3.ONE * MODEL_SCALE


## No single blow passes a gate that hasn't begun.
func hp_floor() -> float:
	if not gates or gates_done >= 2 or not is_inside_tree():
		return super()
	return max_hp * float(Tuning.PN_GATE_AT[gates_done]) * 0.999


func is_open() -> bool:   # also Enemy's (an open window: plates and guards off)
	return pn == Pn.STUCK or pn == Pn.TOPPLED or super()


func has_break_gauge() -> bool:
	return true


func break_fill() -> float:
	return 1.0 if pn == Pn.TOPPLED else clampf(break_gauge / maxf(break_max, 0.001), 0.0, 1.0)


func bar_state_text() -> String:
	match pn:
		Pn.STUCK: return "STUCK IN THE TANK  ·  STRIKE NOW"
		Pn.TOPPLED: return "TOPPLED  ·  STRIKE NOW"
	return "OPEN  ·  STRIKE NOW" if is_open() else ""


func is_hidden() -> bool:
	return _pn_hidden


func live_tanks() -> Array:
	return tanks.filter(func(t): return is_instance_valid(t) and t.is_live())


func mouth(t: Node3D) -> Vector3:
	var c := center if center != Vector3.INF else global_position
	var away := Vector3(c.x - t.global_position.x, 0, c.z - t.global_position.z)
	var d := away.normalized() if away.length() > 0.01 else Vector3.BACK
	return Vector3(t.global_position.x, 0, t.global_position.z) + d * MOUTH


# --- Damage: the opening, the break gauge -----------------------------------------------------------

func hit_radius() -> float:
	return -1000.0 if _pn_hidden else super()


func modify_incoming(damage: float, result: Dictionary) -> float:
	var d := super(damage, result)
	return d * Tuning.PN_OPEN_MULT if is_open() and not result.get("dot", false) else d


func receive(result: Dictionary, from: Node = null) -> void:
	if is_dead() or _pn_hidden:   # in the pipes nothing reaches it (a Burn waits for it to come out)
		return
	var before := hp
	var was_half := hp <= max_hp * 0.5
	super(result, from)
	var taken := before - hp
	if is_dead():
		_pn_show()
		clear_arena()
		return
	if not was_half and hp <= max_hp * 0.5:
		_pn_phase2()
	if _pn_check_gates() or taken <= 0.0:
		return
	if pn == Pn.STUCK and not result.get("dot", false):
		open_hits += 1
	if pn != Pn.TOPPLED:
		break_gauge += taken * (Tuning.PN_OPEN_GAUGE if pn == Pn.STUCK else 1.0)
		if break_gauge >= break_max:
			_pn_topple()


## A parry or a stun weapon doesn't daze a mini-boss; it only shakes the break gauge.
func stun(_seconds: float, _say: String = "Stunned!") -> void:
	if is_dead() or _pn_hidden or pn == Pn.TOPPLED or gated():
		return
	break_gauge += break_max * 0.15
	if break_gauge >= break_max:
		_pn_topple()


func _pn_topple() -> void:
	topples += 1
	break_gauge = 0.0
	break_max *= BREAK_GROWTH
	_queued = Callable()
	_pn_enter(Pn.TOPPLED, TOPPLE_TIME)
	_pn_call_line()
	animate("pn_topple", TOPPLE_TIME)
	if is_inside_tree():
		popup_text("Toppled!", Color(0.55, 0.75, 1.0))
		get_tree().call_group("camera_rig", "add_trauma", 0.35)


func _pn_phase2() -> void:
	if phase2:
		return
	phase2 = true
	_move_index = 0
	if is_inside_tree():
		_pn_charge_pipes()
		var n := FloorHazard.set_group_active(get_tree(), VENT_TAG, true)
		if n > 0:
			popup_text("Vents open!", Color(0.6, 0.85, 1.0))


# --- The Elite gates (step 664) ------------------------------------------------------------------------

## True when one began just now.
func _pn_check_gates() -> bool:
	if not gates or gates_done >= 2 or gated() or not is_inside_tree() or hp > max_hp * float(Tuning.PN_GATE_AT[gates_done]):
		return false
	var second := gates_done == 1
	gates_done += 1
	var n := int(Tuning.PN_GATE2[mode] if second else Tuning.PN_GATE1[mode])
	begin_elite_gate(GATE_KINDS, n, 0.0, 0.9, BossAdds.RING, "drop", float(Tuning.PN_GATE_HP[1 if second else 0]),
		Enums.Variant.SUPER_ELITE if second else Enums.Variant.ELITE, _pn_gate_spots(n))
	gate_adds.emitted.connect(func(add: Enemy): add._summoned_once = true)   # a Super Elite's helpers would gate nothing
	if not gate_open.is_connected(_pn_gate_opened):
		gate_open.connect(_pn_gate_opened)
	if pn in [Pn.STUCK, Pn.TOPPLED, Pn.GULP]:   # it shakes free: nothing says STRIKE NOW over a shield
		_pn_done(0.5)
		animate("pn_crouch", 0.5)
	return true


## Out of the pipes, over the tank mouths farthest from you.
func _pn_gate_spots(n: int) -> Array:
	var from := target.global_position if is_instance_valid(target) else global_position
	var list := tanks.filter(func(t): return is_instance_valid(t)).map(mouth)
	list.sort_custom(func(a, b): return a.distance_squared_to(from) > b.distance_squared_to(from))
	return list.slice(0, n)


## The shield falls: the pipe run is next, and with it the opening.
func _pn_gate_opened() -> void:
	_move_index = MOVES2.find("pipe") if phase2 else 0
	_special_cd = minf(_special_cd, 0.6)


# --- The room (step 664) -------------------------------------------------------------------------------

## What stands in the pen besides its tanks and pipes; the Crucible builds the vents itself (their map marks).
func _pn_find_room() -> void:
	if lasers == null:
		lasers = get_tree().get_first_node_in_group(PenLasers.TAG) as PenLasers
	vents = get_tree().get_nodes_in_group("hazards").filter(func(h): return h is FloorHazard and h.tag == VENT_TAG)
	for v in vents:
		v.set_physics_process(false)   # _pn_room runs them, at the room's pace


## How many lines a volley has (PenLasers.VOLLEYS): one step up at each line it crosses, one down while its Elites are out.
func room_stage() -> int:
	var s := 3 if gates_done >= 2 else (2 if phase2 else gates_done)
	return maxi(s - 1, 0) if gated() else s


func room_pace() -> float:
	return Tuning.BOSS_TOPPLE_PACE if pn == Pn.TOPPLED else 1.0


func _pn_room(delta: float) -> void:
	var step := delta * room_pace()
	for v in vents:
		if is_instance_valid(v):
			v.advance(step)
	if not is_instance_valid(lasers):
		return
	var aim := target.global_position if is_instance_valid(target) else lasers.center
	lasers.run(step, room_stage(), aim, hard != null and hard.running())
	if pn == Pn.GULP and is_instance_valid(_gulp_tank) and _gulp_tank.is_live() and lasers.crosses(_gulp_tank.global_position, EggCluster.RADIUS):
		_pn_backfire()


## It is open: the room's next line goes through it, on the side you stand.
func _pn_call_line() -> void:
	if is_instance_valid(lasers) and not gated():
		lasers.call_line(global_position, target.global_position if is_instance_valid(target) else center)


## It starts to drink: be near the row or column of its tank and the line comes through the tank.
func _pn_bait_line() -> void:
	if not is_instance_valid(lasers) or not is_instance_valid(target):
		return
	var at := _gulp_tank.global_position
	var off := target.global_position - at
	if minf(absf(off.x), absf(off.z)) <= Tuning.PN_GULP_LANE:
		lasers.call_line(at, target.global_position)


func _pn_backfire() -> void:
	backfires += 1
	_gulp_tank.smash()   # the gulp then finds it gone: Denied!
	break_gauge += break_max * Tuning.PN_BACKFIRE
	if break_gauge >= break_max:
		_pn_topple()


## Dead or gone: the room sleeps and its Elites leave, so a retry starts clean.
func clear_arena() -> void:
	if is_instance_valid(gate_adds) and not gate_adds.is_queued_for_deletion():
		gate_adds.dismiss()
	gate_adds = null
	if is_instance_valid(lasers):
		lasers.rest()
	for v in vents:
		if is_instance_valid(v):
			v.set_active(false)


func _exit_tree() -> void:
	clear_arena()


# --- The loop ------------------------------------------------------------------------------------------

func _pn_enter(s: Pn, t: float) -> void:
	pn = s
	_pn_t = t
	_state = State.SPECIAL if s != Pn.NONE else State.MOVE
	_timer = t
	_stop()


func _physics_process(delta: float) -> void:
	if hold:
		return
	if tanks.is_empty() and not _looked and is_inside_tree():
		_looked = true   # the pen's tanks (Crucible builds them before the wave spawns it)
		_pn_find_tanks()
	if not _room_found and is_inside_tree():
		_room_found = true
		_pn_find_room()
	_pn_room(delta)
	if gated():
		gate_time += delta
	_surge_cd -= delta
	if pn == Pn.NONE:
		super(delta)
		return
	_pn_t -= delta
	match pn:
		Pn.PIPE: _pn_pipe_step(delta)
		Pn.BURST: _pn_bulge_at(_burst_at)   # the bulge waits at the exit tank while the circle fills
		Pn.GULP:
			if not is_instance_valid(_gulp_tank) or not _gulp_tank.is_live():
				denied += 1
				if is_inside_tree():
					popup_text("Denied!", Color(1.0, 0.95, 0.6))
				_pn_done(0.6)
			elif _pn_t <= 0.0:
				_pn_drink()
		Pn.STUCK, Pn.TOPPLED:
			if _pn_t <= 0.0:
				_pn_done(0.3)
	velocity = Vector3.ZERO
	if not _pn_hidden:
		move_and_slide()


func _pn_done(recover: float) -> void:
	pn = Pn.NONE
	_state = State.RECOVER
	_timer = recover
	_attack_cd = maxf(_attack_cd, recover)


func _special_range() -> float:
	return 30.0


func _start_special() -> void:
	_special_cd = rng.randf_range(float(profile.special_cd[0]), float(profile.special_cd[1])) * windup_mult
	if hp <= max_hp * 0.5 and _surge_cd <= 0.0 and not live_tanks().is_empty() and not gated():   # behind the shield it doesn't drink
		_surge_cd = SURGE_CD
		_pn_surge()
		return
	_state = State.SPECIAL
	var extra := hard_move_time()
	if extra > 0.0:
		_timer = extra
		return
	var list: Array = MOVES2 if phase2 else MOVES
	var move: String = list[_move_index % list.size()]
	_move_index += 1
	if move in ["pipe", "burst", "slam"] and tanks.is_empty():
		move = "pounce"
	match move:
		"pipe": _pn_pipe()
		"burst": _pn_burst()
		"slam": _pn_slam()
		_: _pn_pounce(0)


func _aim() -> Vector3:
	var dir := (target.global_position - global_position) if is_instance_valid(target) else forward()
	dir.y = 0.0
	return dir.normalized() if dir.length() > 0.01 else forward()


func _nearest(list: Array, to: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for t in list:
		var d := mouth(t).distance_to(Vector3(to.x, 0, to.z))
		if d < bd:
			bd = d
			best = t
	return best


## Hop (a real travel) to `at`, then call `then`. Already there: call it at once.
func _pn_hop_to(at: Vector3, action: String, then: Callable) -> void:
	var to := Vector3(at.x - global_position.x, 0, at.z - global_position.z)
	if to.length() < 0.4:
		then.call()
		return
	_begin_travel(to, to.length(), POUNCE_SPEED, action, 0.0, Callable(), State.SPECIAL, 0.0, "", then)


# --- Pipe run ----------------------------------------------------------------------------------------

func _pn_pipe() -> void:
	var entry := _nearest(tanks, global_position)
	_state = State.SPECIAL
	var tell := DIVE_TELL * windup_mult
	_timer = tell
	face(mouth(entry) - global_position, 1.0, 1000.0)
	animate("pn_crouch", tell)
	_queued = func(): _pn_hop_to(mouth(entry), "pn_leap", func(): _pn_dive(entry))


func _pn_dive(entry: Node3D) -> void:
	pipe_runs += 1
	var dest := target.global_position if is_instance_valid(target) else global_position
	var others := tanks.filter(func(t): return t != entry)
	_exit_tank = _nearest(others if not others.is_empty() else tanks, dest)
	_path = [center, mouth(_exit_tank)]
	_pn_hide()
	_pn_enter(Pn.PIPE, 30.0)
	if is_inside_tree():
		Sfx.play("toxic_bubble", global_position, 0.0, 1.3)
		ImpactFx.burst(get_parent(), mouth(entry) + Vector3(0, 1.0, 0), Vector3.UP, Color(0.4, 0.9, 1.0), 12)


func _pn_pipe_step(delta: float) -> void:
	var step := PIPE_SPEED * delta
	while step > 0.0 and not _path.is_empty():
		var to: Vector3 = _path[0] - Vector3(global_position.x, 0, global_position.z)
		if to.length() <= step:
			global_position = Vector3(_path[0].x, global_position.y, _path[0].z)
			step -= to.length()
			_path.pop_front()
		else:
			global_position += to.normalized() * step
			step = 0.0
	_pn_bulge_at(global_position)
	_spark_t -= delta
	if _spark_t <= 0.0 and is_inside_tree():
		_spark_t = 0.12
		ImpactFx.burst(get_parent(), _bulge_point(global_position), Vector3.DOWN, Color(0.5, 0.9, 1.0), 4)
	if _path.is_empty():
		_pn_burst_tell()


## The bulge's point on the pipes over a ground point: spokes run from each tank's top to the hub, so the
## point over the run is the same direction from the centre, pushed out to the tank where the run nears it.
func _bulge_point(p: Vector3) -> Vector3:
	if center == Vector3.INF:
		return Vector3(p.x, PIPE_Y, p.z)
	var off := Vector3(p.x - center.x, 0, p.z - center.z)
	var ring := MOUTH
	if not tanks.is_empty():
		ring = Vector3((tanks[0] as Node3D).global_position.x - center.x, 0, (tanks[0] as Node3D).global_position.z - center.z).length()
	var r := off.length()
	var out := off.normalized() * (r * ring / maxf(ring - MOUTH, 0.1)) if r > 0.01 else Vector3.ZERO
	return center + out + Vector3(0, PIPE_Y, 0)


func _pn_bulge_at(p: Vector3) -> void:
	if not is_inside_tree():
		return
	if _bulge == null:
		_bulge = MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.55
		m.height = 0.9
		_bulge.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.35, 0.5, 0.45)
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.9, 1.0)
		mat.emission_energy_multiplier = 1.2
		_bulge.material_override = mat
		_bulge.top_level = true
		add_child(_bulge)
	_bulge.visible = true
	_bulge.global_position = _bulge_point(p)


func _pn_burst_tell() -> void:
	var m := mouth(_exit_tank)
	var to := _aim() if is_instance_valid(target) else Vector3.ZERO
	if is_instance_valid(target):
		var flat := Vector3(target.global_position.x - m.x, 0, target.global_position.z - m.z)
		to = flat.normalized() * minf(flat.length(), BURST_REACH) if flat.length() > 0.01 else Vector3.ZERO
	_burst_at = m + to
	var tell := Tuning.PN_BURST_TELL   # never shortened: it is the warning
	_pn_enter(Pn.BURST, tell + 5.0)
	global_position = Vector3(m.x, global_position.y, m.z)
	var t := AttackTelegraph.circle(get_parent(), _burst_at, BURST_RADIUS, tell)
	t.landed.connect(_pn_burst_landed)
	if is_inside_tree():
		Sfx.play("toxic_bubble", m, 0.0, 0.9)


func _pn_burst_landed(at: Vector3, radius: float) -> void:
	if not is_inside_tree() or is_dead() or pn != Pn.BURST:
		return
	_pn_show()
	if _bulge:
		_bulge.visible = false
	var caught := _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, at, radius, p.telegraph_margin()))
	Sfx.play("slam_water", at, -2.0)
	ImpactFx.burst(get_parent(), mouth(_exit_tank) + Vector3(0, 0.8, 0), Vector3.UP, Color(0.4, 0.9, 1.0), 16)
	if caught.is_empty():
		if gated():   # shielded, nothing holds it: a short rest, no opening
			_pn_done(0.8 * windup_mult)
		else:
			_pn_stuck()
		return
	for pc in caught:
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * 1.6, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.THUNDER)), false)
	face(at - global_position, 1.0, 1000.0)
	pn = Pn.NONE
	_begin_travel(at - global_position, maxf(Vector3(at.x - global_position.x, 0, at.z - global_position.z).length(), 0.5),
		POUNCE_SPEED, "pn_burst", 0.0, Callable(), State.RECOVER, 0.7 * windup_mult, "")


func _pn_stuck() -> void:
	stuck_count += 1
	_pn_enter(Pn.STUCK, Tuning.PN_STUCK)
	_attack_cd = maxf(_attack_cd, Tuning.PN_STUCK)
	animate("pn_stuck", Tuning.PN_STUCK)
	_pn_call_line()
	if is_inside_tree():
		popup_text("Stuck!", Color(1.0, 0.95, 0.6))


func _pn_hide() -> void:
	if _pn_hidden:
		return
	_pn_hidden = true
	if is_in_group("enemies"):
		remove_from_group("enemies")
	_layer_saved = collision_layer
	collision_layer = 0
	if model:
		model.visible = false
	if _shield_mesh:
		_shield_mesh.visible = false


func _pn_show() -> void:
	if not _pn_hidden:
		return
	_pn_hidden = false
	collision_layer = _layer_saved
	if not is_in_group("enemies"):
		add_to_group("enemies")
	if _shield_mesh:
		_shield_mesh.visible = true
	if model:
		model.visible = true
		snap_visual()


# --- Pounce chain --------------------------------------------------------------------------------------

func _pn_pounce(i: int) -> void:
	if i >= POUNCE_LEN.size() or is_dead():
		_state = State.RECOVER
		_timer = 0.8 * windup_mult
		return
	var dir := _aim()
	var length: float = POUNCE_LEN[i]
	var tell: float = float(POUNCE_TELL[i]) * windup_mult
	_state = State.SPECIAL
	_timer = tell
	face(dir, 1.0, 1000.0)
	animate("pn_crouch", tell)
	AttackTelegraph.line(get_parent(), global_position, dir, length, POUNCE_WIDTH, tell)
	var from := global_position
	_queued = func():
		_begin_travel(dir, length, POUNCE_SPEED, "pn_leap", POUNCE_RADIUS,
			func(pc: Combatant): _deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * (1.4 if i == 2 else 1.0),
				pc.stats.spirit, pc.stats.get_res(Enums.Element.THUNDER)), false),
			State.SPECIAL, 0.0, "", func(): _pn_land(from, i))


func _pn_land(from: Vector3, i: int) -> void:
	if is_inside_tree():
		var mid := (from + global_position) * 0.5
		for p in [mid, global_position]:
			var h := FloorHazard.shock_puddle(Vector3(p.x, 0.02, p.z), PUDDLE_RADIUS, PUDDLE_TIME, mode)
			get_parent().add_child(h)
		Sfx.play("slam_water", global_position, -6.0)
	_pn_pounce(i + 1)


# --- Graft surge ----------------------------------------------------------------------------------------

func _pn_surge() -> void:
	_gulp_tank = _nearest(live_tanks(), global_position)
	_state = State.SPECIAL
	_timer = 0.0
	_queued = Callable()
	_pn_hop_to(mouth(_gulp_tank), "pn_leap", _pn_gulp_start)


func _pn_gulp_start() -> void:
	if not is_instance_valid(_gulp_tank) or not _gulp_tank.is_live():
		_pn_done(0.4)
		return
	face(_gulp_tank.global_position - global_position, 1.0, 1000.0)
	_pn_enter(Pn.GULP, Tuning.PN_GULP)
	animate("pn_gulp", Tuning.PN_GULP)
	_pn_bait_line()
	if is_inside_tree():
		popup_text("Gulping!", Color(0.5, 0.95, 0.7))
		Sfx.play("toxic_bubble", global_position, 0.0, 0.7)


func _pn_drink() -> void:
	heals += 1
	heal(max_hp * Tuning.PN_HEAL)
	_gulp_tank.smash()   # drained: it can't serve again (it still works as a pipe mouth)
	_pn_done(0.5)


# --- Pipe burst, hub slam, charged pipes (playtest 3 E3) ---------------------------------------------------

## Phase 2's arena change: the overhead pipes carry current, so three alternating tank mouths hold a Shock puddle.
func _pn_charge_pipes() -> void:
	var i := 0
	for t in tanks:
		if i % 2 == 0 and is_instance_valid(t):
			var m := mouth(t)
			get_parent().add_child(FloorHazard.shock_puddle(Vector3(m.x, 0.02, m.z), PUDDLE_RADIUS, Tuning.PN_LIVE_TIME, mode))
		i += 1


func _pn_blast(at: Vector3, radius: float, mult: float, puddle: bool) -> void:
	if not is_inside_tree() or is_dead():
		return
	var caught := _players_where(func(p): return AttackTelegraph.point_in_circle(p.global_position, at, radius, p.telegraph_margin()))
	Sfx.play("slam_water", at, -3.0)
	ImpactFx.burst(get_parent(), at + Vector3(0, 0.8, 0), Vector3.UP, Color(0.5, 0.9, 1.0), 14)
	for pc in caught:
		_deal(pc, DamageCalc.unblockable(stats.strength * dmg_mult * mult, pc.stats.spirit,
			pc.stats.get_res(Enums.Element.THUNDER)), false)
	if puddle:
		get_parent().add_child(FloorHazard.shock_puddle(Vector3(at.x, 0.02, at.z), PUDDLE_RADIUS, PUDDLE_TIME, mode))


func _pn_burst() -> void:
	bursts += 1
	var dest := target.global_position if is_instance_valid(target) else global_position
	var picks: Array = []
	var pool := tanks.duplicate()
	for n in mini(3, pool.size()):
		var best := _nearest(pool, dest)
		picks.append(best)
		pool.erase(best)
	var tell := Tuning.PN_BLAST_TELL   # never shortened: it is the warning
	_state = State.SPECIAL
	_timer = tell
	face(dest - global_position, 1.0, 1000.0)
	animate("pn_crouch", tell)
	for t in picks:
		var m := mouth(t)
		var tg := AttackTelegraph.circle(get_parent(), m, Tuning.PN_BLAST_RADIUS, tell)
		tg.landed.connect(func(at: Vector3, r: float): _pn_blast(at, r, 0.9, true))
		ImpactFx.burst(get_parent(), _bulge_point(m), Vector3.DOWN, Color(0.5, 0.9, 1.0), 6)
	if is_inside_tree():
		Sfx.play("toxic_bubble", global_position, 0.0, 0.8)
	_queued = func():
		_state = State.RECOVER
		_timer = 0.9 * windup_mult


func _pn_slam() -> void:
	var c := center if center != Vector3.INF else global_position
	_state = State.SPECIAL
	_timer = 0.0
	_queued = Callable()
	_pn_hop_to(c, "pn_leap", _pn_slam_start)


func _pn_slam_start() -> void:
	slams += 1
	var tell := Tuning.PN_SLAM_TELL
	_state = State.SPECIAL
	_timer = tell
	animate("pn_crouch", tell)
	var tg := AttackTelegraph.circle(get_parent(), global_position, Tuning.PN_SLAM_RADIUS, tell)
	var once := [false]
	tg.landed.connect(func(at: Vector3, r: float):
		if once[0]:
			return
		once[0] = true
		_pn_blast(at, r, 1.2, false)
		for i in 3:   # puddles out along three spokes toward the tanks
			var a := TAU * i / 3.0 + (0.5 if phase2 else 0.0)
			var p := at + Vector3(cos(a), 0, sin(a)) * (Tuning.PN_SLAM_RADIUS + 1.6)
			if is_inside_tree():
				get_parent().add_child(FloorHazard.shock_puddle(Vector3(p.x, 0.02, p.z), PUDDLE_RADIUS, PUDDLE_TIME, mode)))
	_queued = func():
		_state = State.RECOVER
		_timer = 1.0 * windup_mult
