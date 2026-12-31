class_name SwarmTrial
extends CrucibleTrial
## The Trial of the Swarm (step 678; docs/PLAN-crucible-trials.md; GDD 09 "The Crucible"): a hatchery that boils over.
##   Lines     tanks stand on a pipe and a surge runs along it, tank by tank. Struck while it glows and swells, a tank bursts and
##             everything still joined to it on the pipe goes with it, empty.
##   Dull      a dull tank cracks at the first blow (the crack heals in CRACK_HEAL s); the next breaks it: one Splicerling slips out,
##             the tank is wasted and the pipe is cut there. A burst line beside it wins over blows that landed with it.
##   Boil      a line left too long hatches tank by tank, each wasted. BOIL wasted tanks and the hatchery boils over: lost.
##   Rounds    one line, two, three, each with a wave out of the vents. A round ends when its tanks and its brood are gone.
##   Mother    three rounds inside `par()` and the brood-mother breaks out of the great tank; twice she drops a clutch.
## Grade: Bronze the rounds, Silver the mother, Gold the mother and no tank wasted. The enemies come from `make` and `make_mother`.

const ID := "crucible_swarm"               # its best time, in PlayerProgress.laser_run_best
const BROOD := &"swarm_trial"
const LINE_Z := [-8.5, 2.0, 7.5]
const TANK_X := [-8.0, -3.5, 1.0, 5.5]
const VENTS := [Vector3(10.5, 0, -4.0), Vector3(10.5, 0, 5.0), Vector3(-11.0, 0, -3.5)]
const MOTHER_AT := Vector3(7.5, 0, 12.0)
const ROUND_LINES := [[0], [1, 2], [0, 1, 2]]
const SURGE := [1.25, 1.1, 0.95]            # s a tank glows, by round
const SURGE_MODE := [1.0, 0.95, 0.9, 0.86]
const FILL := [16.0, 19.0, 23.0]            # s until a line hatches, by round
const FILL_MODE := [1.0, 0.94, 0.88, 0.82]
const STAGGER := 2.0                        # steps each line's surge runs ahead of the line before
const HATCH_GAP := 0.9
const HATCH := 2                            # Splicerlings out of a tank left too long
const LATE := 0.12                          # a blow this late after the glow still counts
const CRACK_HEAL := 3.0
const CRACK_GAP := 0.25                     # one swing's several hits are one blow
const POP_GAP := 0.12                       # the burst runs down the pipe
const BOIL := 6
const BREAK := 1.4
const STRAY := 1.0
const WAVES := [
	[["Splicerling", 3]],
	[["Splicerling", 3], ["Gristlehop", 1]],
	[["Splicerling", 4], ["Gristlehop", 2]],
]
const PAR := [55.0, 58.0, 61.0, 64.0]          # s for the three rounds: a sure hand takes about half (tools/screenshot_crucible_trials.gd)
const MOTHER_KIND := "Voltoad"
const MOTHER_SIZE := 1.3                    # on top of an Elite's own
const MOTHER_TELL := 1.6
const CLUTCH_AT := [0.66, 0.33]             # shares of her health
const CLUTCH_PULSE := 4.0
const CLUTCH_COUNT := 3
const GLOW := Color(1.0, 0.78, 0.3)


## A tank of the hatchery: the trial steps it and judges every blow.
class TrialTank extends EggCluster:
	var trial: SwarmTrial
	var line := 0
	var place_no := 0
	var hot := false
	var crack := -1.0                 # s since it cracked (-1 = whole)
	var pop_in := -1.0                # s until the burst down the pipe reaches it
	var fill := 0.0                   # how near the line is to hatching, 0-1

	func _physics_process(_delta: float) -> void:
		pass

	func strike() -> bool:
		return trial.struck(self)

	func _animate(_delta: float) -> void:
		if _glow == null or _eggs.is_empty():
			return
		var lvl := lerpf(0.35, 1.0, fill)
		var fat := 1.0
		var c := TANK_FLUID.lerp(Color(0.95, 0.35, 0.25), clampf((fill - 0.6) / 0.4, 0.0, 1.0))
		var energy := 0.25
		if hot:
			fat = 1.22 + 0.05 * sin(trial._clock * 22.0)
			lvl = 1.0
			c = GLOW
			energy = 2.2
		elif crack >= 0.0:
			energy = 0.1 + 0.3 * absf(sin(trial._clock * 30.0))
		_eggs[0].scale = Vector3(fat, lvl, fat)
		_eggs[0].position.y = 0.18 + 0.8 * lvl
		_glow.albedo_color = c
		_glow.emission = c
		_glow.emission_energy_multiplier = energy


## Makes one enemy: Callable(kind: String, at: Vector3) -> Enemy (the dungeon's; tests bring their own).
var make := Callable()
var make_mother := Callable()
var tanks: Array[TrialTank] = []
var lines: Array = []               # the round's: {"no": row, "t": s, "off": s its surge is ahead, "next": s until the next hatch, "said": bool}
var round_i := 0
var wasted := 0
var bursts := 0                     # lines (or parts of one) burst the right way
var paid_rounds := 0                # rounds whose wave has paid this trip
var mother_paid := false
var mother: Enemy
var mothers := 0
var phase := &"rest"                # rest, round, tell, mother
var rng := Sim.dice()
var _t := 0.0
var _cold: Array[TrialTank] = []    # dull tanks struck since the last step
var _clutches: Array = []
var _next_clutch := 0
var _pipes: Array = []              # per line: its glowing pipe segments
var _womb: Node3D
var _womb_glass: StandardMaterial3D
var _shape: Node3D
var _lamp: OmniLight3D
var _heat := 0.0
var _brood: Array = []


func _init() -> void:
	title = "Trial of the Swarm"
	hint = "Strike a tank while it glows: its whole line bursts"
	hall = Vector2(25, 30)
	plate_at = Vector3(-1.2, 0, -3.2)
	back_at = plate_at + Vector3(-3.0, 0, 0)
	chest_at = Vector3(-7.0, 0, 12.5)
	tint = EggCluster.TANK_FLUID
	frame_at = Vector3(-0.5, 0, 0.5)
	frame_share = 0.72


func par() -> float:
	return by_mode(PAR)


func surge_step() -> float:
	return float(SURGE[round_i]) * by_mode(SURGE_MODE)


func fill_time() -> float:
	return float(FILL[round_i]) * by_mode(FILL_MODE)


# --- Playing it -------------------------------------------------------------------------------------------

func _begin() -> void:
	_clear_brood()
	round_i = 0
	wasted = 0
	bursts = 0
	mother = null
	_next_clutch = 0
	_rest(1.0)
	sound("core_reboot", plate_at, -2.0, 0.8)
	said.emit("The hatchery wakes. Wait for a tank to glow, then strike it: its whole line bursts.")


func _rest(seconds: float) -> void:
	phase = &"rest"
	_t = seconds


func _open_round() -> void:
	phase = &"round"
	lines.clear()
	for no in ROUND_LINES[round_i]:
		lines.append({"no": no, "t": 0.0, "off": lines.size() * STAGGER * surge_step(), "next": 0.0, "said": false})
		for k in row(no):
			k.restock()
			k.add_to_group("breakables")
			k.crack = -1.0
			k.pop_in = -1.0
			k.fill = 0.0
			k.hot = false
	sound("pipe_groan", Vector3(0, 0, LINE_Z[ROUND_LINES[round_i][0]]), 0.0, 1.0 + 0.1 * round_i)
	_send_wave()


func row(no: int) -> Array:
	return tanks.filter(func(k): return k.line == no)


## The wave out of the vents: it pays the first time a trip reaches the round.
func _send_wave() -> void:
	var pays := round_i >= paid_rounds
	paid_rounds = maxi(paid_rounds, round_i + 1)
	var v := 0
	for w in WAVES[round_i]:
		var n: int = w[1] + (mini(int(mode), 2) if w[0] == "Splicerling" else 0)
		_spawn("swarm", VENTS[(round_i + v) % VENTS.size()], w[0], n, pays)
		v += 1


func _spawn(style: String, at: Vector3, kind: String, n: int, pays: bool) -> void:
	if not make.is_valid() or not is_inside_tree():
		return
	SpawnStyle.start(self, style, to_global(at), _maker(kind, pays), n, BROOD)


func _maker(kind: String, pays: bool) -> Callable:
	return func(at: Vector3) -> Enemy:
		var e: Enemy = make.call(kind, at)
		if e != null:
			_adopt(e, pays)
		return e


func _adopt(e: Enemy, pays: bool) -> void:
	e.add_to_group(BROOD)
	e.can_leash = false   # the hall is longer than a leash: they gave up and stood by their vent, and the round never ended
	if not pays:
		e.reward_mult = 0.0   # no experience, no drops (test_arena._on_enemy_died)
	_brood.append(e)


## Enemies of the trial alive, and those still on their way out.
func brood_left() -> int:
	var n := 0
	for e in _brood:
		if is_instance_valid(e) and not e.is_dead():
			n += 1
	if is_inside_tree():
		for s in get_tree().get_nodes_in_group("emerging"):
			if s.room == BROOD and not s.is_queued_for_deletion():
				n += 1
	return n


## What the try is waiting for, in one line (the bot's stall report, tools/screenshot_crucible_trials.gd).
func waiting_on() -> String:
	var out := "%s, round %d, %d tanks" % [phase, round_i + 1, tanks_left()]
	for e in _brood:
		if is_instance_valid(e) and not e.is_dead():
			out += "; %s at %s, hp %.0f of %.0f%s%s%s" % [e.display_name(), local_of(e), e.hp, e.max_hp, ", buried" if e.buried else "",
				"" if inside(local_of(e)) else ", OUT OF THE HALL", "" if e.is_physics_processing() else ", asleep"]
			if e.aggro_range > 0.0 or e._returning:
				out += ", NOT HUNTING"
	for q in get_tree().get_nodes_in_group("emerging") if is_inside_tree() else []:
		if q.room == BROOD:
			out += "; emerging %s, %d left" % [q.style, q._left]
	return out


func tanks_left() -> int:
	var n := 0
	for l in lines:
		n += row(l.no).filter(func(k): return k.is_live()).size()
	return n


## Nobody waits for an enemy they can't reach: one out of the hall for STRAY s (or thrown over the walls: a leech coming off its
## host can be) sinks away; the mother is put back by her tank.
func _call_back(delta: float) -> void:
	for e in _brood:
		if not is_instance_valid(e) or e.is_dead():
			continue
		var at := local_of(e)
		var out: float = float(e.get_meta(&"stray", 0.0)) + delta if not inside(at) or at.y > 6.0 or at.y < -3.0 else 0.0
		e.set_meta(&"stray", out)
		if out < STRAY:
			continue
		if e == mother:
			e.set_meta(&"stray", 0.0)
			e.velocity = Vector3.ZERO
			e.position += world(MOTHER_AT + Vector3(-1.5, 0.1, -2.5)) - world(at)
			e.snap_visual()
		else:
			e.remove_from_group("enemies")
			e.remove_from_group(BROOD)
			e.queue_free()
	_brood = _brood.filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion())


func _step(delta: float, _pool: Array) -> void:
	_call_back(delta)
	match phase:
		&"rest":
			_t -= delta
			if _t <= 0.0:
				_open_round()
		&"round":
			_step_lines(delta)
			if state == State.RUNNING and tanks_left() == 0 and brood_left() == 0:
				_round_over()
		&"tell":
			_t -= delta
			if _t <= 0.0:
				_release_mother()
		&"mother":
			_step_mother(delta)


func _step_lines(delta: float) -> void:
	var step := surge_step()
	for l in lines:
		l.t += delta
		var at := surge_at(l)
		var boiling: bool = l.t >= fill_time()
		for k: TrialTank in row(l.no):
			if not k.is_live():
				continue
			var into := at - k.place_no * step
			var was := k.hot
			k.hot = not boiling and into >= 0.0 and into < step
			k.fill = clampf(l.t / fill_time(), 0.0, 1.0)
			if k.hot and not was:
				sound("pipe_charge", k.position, -9.0, 0.9 + 0.12 * k.place_no)
			if k.crack >= 0.0:
				k.crack += delta
				if k.crack > CRACK_HEAL:
					k.crack = -1.0
			if k.pop_in >= 0.0:
				k.pop_in -= delta
				if k.pop_in < 0.0:
					_pop(k)
		if boiling:
			if not l.said:
				l.said = true
				said.emit("A line is hatching! Break what is left of it.")
			l.next -= delta
			if l.next <= 0.0:
				l.next = HATCH_GAP
				var live := row(l.no).filter(func(k): return k.is_live() and k.pop_in < 0.0)
				if not live.is_empty():
					_hatch(live[0])
	# Dull blows are judged after the glowing one: a line that is going takes its tanks along.
	for k in _cold:
		if k.is_live() and k.pop_in < 0.0 and state == State.RUNNING:
			_dull_blow(k)
	_cold.clear()


## Where line `l`'s surge is, s since it left the first tank; one step of quiet between two surges.
func surge_at(l: Dictionary) -> float:
	return fmod(l.t + l.off, surge_step() * (TANK_X.size() + 1))


## A blow on tank `k` (EggCluster.strike). True when it breaks at once.
func struck(k: TrialTank) -> bool:
	if state != State.RUNNING or phase != &"round" or not k.is_live() or k.pop_in >= 0.0:
		return false
	if glows(k):
		_burst_line(k)
		return true
	if not k in _cold:
		_cold.append(k)
	return false


## Whether a blow on `k` now sets its line off.
func glows(k: TrialTank) -> bool:
	if k.hot:
		return true
	for l in lines:
		if l.no == k.line and l.t < fill_time():
			var into := surge_at(l) - k.place_no * surge_step()
			return into >= 0.0 and into < surge_step() + LATE
	return false


## `k` bursts, and the burst runs both ways down the pipe as far as it is whole.
func _burst_line(k: TrialTank) -> void:
	bursts += 1
	var on := row(k.line)
	for way in [-1, 1]:
		var i: int = k.place_no + way
		while i >= 0 and i < on.size() and on[i].is_live():
			if on[i].pop_in < 0.0:
				on[i].pop_in = POP_GAP * absi(i - k.place_no)
			i += way
	_pop(k)
	sound("pipe_slam", k.position, 0.0, 1.1 + 0.1 * round_i)


func _pop(k: TrialTank) -> void:
	k.pop_in = -1.0
	k.hot = false
	k.smash()
	if is_inside_tree():
		WaveRing.pulse(self, k.global_position, 0.4, 2.6, 0.4, GLOW, 0.6)


func _dull_blow(k: TrialTank) -> void:
	if k.crack >= 0.0 and k.crack < CRACK_GAP:
		return
	if k.crack < 0.0:
		k.crack = 0.0
		sound("glass_burn", k.position, -2.0, 1.3)
		return
	k.smash()
	_spawn("hatch", k.position, "Splicerling", 1, false)
	_waste()


func _hatch(k: TrialTank) -> void:
	k.hot = false
	k.smash()
	_spawn("hatch", k.position, "Splicerling", HATCH, false)
	_waste()


func _waste() -> void:
	wasted += 1
	if is_inside_tree() and is_instance_valid(runner) and runner.is_inside_tree():
		runner.popup_text("wasted: %d of %d" % [wasted, BOIL], Color(1.0, 0.75, 0.4))
	if wasted >= BOIL:
		lose("The hatchery boils over, and the brood sinks back into the pipes.")


func _round_over() -> void:
	if round_i < 2:
		round_i += 1
		_rest(BREAK)
		sound("core_surge", Vector3.ZERO, -2.0, 0.9 + 0.1 * round_i)
		said.emit("Round %d: %s lines, and a quicker surge." % [round_i + 1, ["", "two", "three"][round_i]])
		return
	if elapsed > par() or not make_mother.is_valid():
		said.emit("The hatchery is empty. You were too slow to wake what sleeps in the great tank.")
		finish(1)
		return
	phase = &"tell"
	_t = MOTHER_TELL
	sound("roof_groan", MOTHER_AT, 2.0, 0.8)
	sound("volt_croak", MOTHER_AT, 2.0, 0.6)
	said.emit("In time! The great tank cracks. The brood-mother is awake.")


func _release_mother() -> void:
	phase = &"mother"
	mothers += 1
	mother = make_mother.call(world(MOTHER_AT + Vector3(-1.5, 0.1, -2.5)))
	if mother == null:
		finish(1)
		return
	_adopt(mother, not mother_paid)
	mother_paid = true
	mother.title = "Brood-mother"
	mother.refresh_plate()
	mother.grow_to(mother.scale.x * MOTHER_SIZE)
	sound("glass_burn", MOTHER_AT, 4.0, 0.6)
	sound("beast_roar", MOTHER_AT, 0.0, 0.8)
	if is_inside_tree():
		WaveRing.pulse(self, to_global(MOTHER_AT), 1.0, 6.0, 0.6, EggCluster.TANK_FLUID, 0.8)


func _step_mother(delta: float) -> void:
	for c in _clutches:
		if is_instance_valid(c):
			c.advance(delta)
	if not is_instance_valid(mother) or mother.is_dead():
		finish(3 if wasted == 0 else 2)
		return
	if _next_clutch < CLUTCH_AT.size() and mother.hp <= mother.max_hp * CLUTCH_AT[_next_clutch]:
		_next_clutch += 1
		_drop_clutch()


## Spawn off her back: any blow smashes it before it hatches.
func _drop_clutch() -> void:
	if not is_inside_tree():
		return
	var away := to_local(mother.global_position)
	var to_mid := Vector3(-away.x, 0, -away.z)
	var at := away + (to_mid.normalized() if to_mid.length() > 1.0 else Vector3.LEFT) * 3.0
	var c := EggCluster.place(self, to_global(at), "Splicerling", CLUTCH_COUNT, 1, mode, BROOD)
	c.set_physics_process(false)
	c.room = BROOD
	c.make = _maker("Splicerling", false)
	c.arm(CLUTCH_PULSE)
	_clutches.append(c)
	sound("sac_pop", at, 2.0, 0.8)
	said.emit("She drops a clutch! Smash it before it hatches.")


## The brood sinks away; the tanks go dark.
func _quiet() -> void:
	phase = &"rest"
	_cold.clear()
	lines.clear()
	for k in tanks:
		k.hot = false
		k.pop_in = -1.0
		k.crack = -1.0
		k.fill = 0.0
		k.restock()
		k.remove_from_group("breakables")
	_clear_brood()


func _clear_brood() -> void:
	if is_inside_tree():
		for s in get_tree().get_nodes_in_group("emerging"):
			if s.room == BROOD:
				s.remove_from_group("emerging")
				s.queue_free()
	for c in _clutches:
		if is_instance_valid(c):
			c.queue_free()
	_clutches.clear()
	for e in _brood:
		if is_instance_valid(e) and not e.is_dead():
			e.remove_from_group("enemies")
			e.remove_from_group(BROOD)
			e.queue_free()
	_brood.clear()


func status() -> String:
	if phase == &"mother" or phase == &"tell":
		return "the brood-mother\nwasted %d of %d" % [wasted, BOIL]
	var left := par() - elapsed
	return "round %d of 3 · wasted %d of %d\n%s" % [round_i + 1, wasted, BOIL,
		"%d s left to wake her" % ceili(left) if left > 0.0 else "too slow to wake her"]


func banner_text() -> String:
	return "%s: %s  %.1f s%s" % [title.to_upper(), LaserRun.GRADE_NAMES[last_grade].to_upper(), elapsed, "  NEW BEST" if is_record() else ""]


## Only a try that beat her is timed: a slower finish without her is shorter.
func is_record() -> bool:
	return last_grade >= 2 and (best <= 0.0 or elapsed < best)


func chest_hint() -> String:
	return "Empty the hatchery to open it"


# --- The bot (tests and tests/smoke_arena.gd) ----------------------------------------------------------

## The tank to stand by: on the line nearest to hatching, the next whole one the surge comes to that `at` can be at by then.
func next_tank(at: Vector3, speed: float) -> TrialTank:
	var pick_line: Dictionary = {}
	for l in lines:
		if row(l.no).any(func(k): return k.is_live() and k.pop_in < 0.0) and (pick_line.is_empty() or l.t > pick_line.t):
			pick_line = l
	if pick_line.is_empty():
		return null
	var lap := surge_step() * (TANK_X.size() + 1)
	var best_tank: TrialTank = null
	var soonest := INF
	for k: TrialTank in row(pick_line.no):
		if not k.is_live() or k.pop_in >= 0.0:
			continue
		var walk := maxf(flat(at - k.position) - 1.4, 0.0) / speed + 0.1
		var wait: float = k.place_no * surge_step() - surge_at(pick_line)
		while wait + surge_step() * 0.8 < walk:
			wait += lap
		if wait < soonest:
			soonest = wait
			best_tank = k
	return best_tank


# --- Look ---------------------------------------------------------------------------------------------------

func _build() -> void:
	Sim.reseed(rng)
	var steel := LabKit.worn(LabKit.STEEL, 0.5)
	for no in LINE_Z.size():
		for i in TANK_X.size():
			var k := TrialTank.new()
			k.trial = self
			k.line = no
			k.place_no = i
			k.style = "tank"
			k.kind = "Splicerling"
			k.mode = mode
			k.tag = BROOD
			k.position = Vector3(TANK_X[i], 0, LINE_Z[no])
			add_child(k)
			tanks.append(k)
		# The pipe: a dark run on the floor with a light in it for each stretch.
		var length: float = TANK_X[-1] - TANK_X[0]
		mesh_in(self, box(Vector3(length, 0.16, 0.5)), steel, Vector3(TANK_X[0] + length * 0.5, 0.06, LINE_Z[no]))
		var lights: Array = []
		for i in TANK_X.size() - 1:
			var gap: float = TANK_X[i + 1] - TANK_X[i]
			lights.append(mesh_in(self, box(Vector3(gap - 1.5, 0.06, 0.2)), glow_mat(EggCluster.TANK_FLUID), Vector3(TANK_X[i] + gap * 0.5, 0.17, LINE_Z[no])))
		_pipes.append(lights)
	for v in VENTS:
		mesh_in(self, cylinder(0.95, 0.9, 0.1), steel, v + Vector3(0, 0.05, 0))
		mesh_in(self, cylinder(0.65, 0.65, 0.12), glow_mat(Color(0.03, 0.04, 0.05)), v + Vector3(0, 0.06, 0))
	# The great tank and the shape asleep in it.
	_womb = Node3D.new()
	_womb.position = MOTHER_AT
	add_child(_womb)
	mesh_in(_womb, cylinder(2.1, 2.0, 0.3), steel, Vector3(0, 0.15, 0))
	var brim := TorusMesh.new()   # open above, so she shows from the game's camera
	brim.inner_radius = 1.75
	brim.outer_radius = 2.1
	mesh_in(_womb, brim, steel, Vector3(0, 2.28, 0))
	for i in 6:
		var a := TAU * i / 6.0
		mesh_in(_womb, box(Vector3(0.16, 2.0, 0.16)), steel, Vector3(cos(a) * 1.9, 1.3, sin(a) * 1.9))
	_womb_glass = glow_mat(Color(EggCluster.TANK_FLUID, 0.13))
	_womb_glass.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_womb_glass.roughness = 0.1
	mesh_in(_womb, cylinder(1.8, 1.8, 1.98), _womb_glass, Vector3(0, 1.29, 0))
	_shape = Node3D.new()
	_womb.add_child(_shape)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.09, 0.1)
	dark.roughness = 0.6
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	for b in [[Vector3(0, 0.95, 0.1), Vector3(2.3, 1.35, 1.9)], [Vector3(-0.2, 1.15, -0.75), Vector3(1.5, 0.95, 1.1)],
			[Vector3(-0.85, 0.6, -0.4), Vector3(0.6, 0.7, 0.9)], [Vector3(0.75, 0.6, -0.4), Vector3(0.6, 0.7, 0.9)]]:
		mesh_in(_shape, ball, dark, b[0]).scale = b[1]
	var spawn := glow_mat(Color(GLOW, 0.8))
	for i in 7:   # the spawn on her back
		var a := TAU * i / 7.0
		mesh_in(_shape, ball, spawn, Vector3(cos(a) * 0.55, 1.6, 0.25 + sin(a) * 0.4)).scale = Vector3.ONE * 0.24
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 2.0
	shape.height = 2.4
	cs.shape = shape
	cs.position.y = 1.2
	body.add_child(cs)
	body.position = MOTHER_AT
	add_child(body)
	_lamp = OmniLight3D.new()
	_lamp.light_color = EggCluster.TANK_FLUID
	_lamp.omni_range = 18.0
	_lamp.position = Vector3(-1, 4.5, 1)
	add_child(_lamp)


func _dress(delta: float) -> void:
	if _lamp == null:
		return
	var running := state == State.RUNNING
	_heat = move_toward(_heat, (0.35 + 0.25 * round_i + (0.2 if phase == &"mother" else 0.0)) if running else 0.0, delta)
	_lamp.light_energy = 0.4 + 1.2 * _heat
	_lamp.light_color = EggCluster.TANK_FLUID.lerp(GLOW, clampf(wasted / float(BOIL), 0.0, 1.0) if running else 0.0)
	# The surge in the pipes: each stretch lights as it leaves one tank for the next, and goes out where the pipe is cut.
	for no in _pipes.size():
		var on := row(no)
		var live: Array = lines.filter(func(l): return l.no == no)
		for i in _pipes[no].size():
			var whole: bool = on[i].is_live() and on[i + 1].is_live()
			var a := 0.12
			var c := EggCluster.TANK_FLUID
			if running and not live.is_empty() and whole:
				a = 0.4
				var x: float = surge_at(live[0]) / surge_step() - i
				if x > 0.35 and x < 1.1:
					a = 1.0
					c = GLOW
			(_pipes[no][i].material_override as StandardMaterial3D).albedo_color = Color(c, a) if whole or not running else Color(0.05, 0.06, 0.07, 1.0)
	var out := running and phase == &"mother"
	_shape.visible = not out and mothers == 0 or not running and last_grade < 2
	_shape.position = Vector3(sin(_clock * 60.0), 0, cos(_clock * 47.0)) * (0.05 if running and phase == &"tell" else 0.0)
	_shape.scale = Vector3.ONE * (1.0 + 0.02 * sin(_clock * 1.6))
	_womb_glass.albedo_color.a = 0.06 if out else 0.13 + (0.25 * absf(sin(_clock * 18.0)) if phase == &"tell" and running else 0.0)
