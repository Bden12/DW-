class_name LaserRun
extends Node3D
## A laser run (plan row R3-22, step 295; PLAN-region3 "Laser runs"; GDD 14 "Laser runs"): a 30-40 m corridor
## that ends at a district's relay. Built in local space: the corridor runs along +x from the entry shutter
## (x = 0) to the kill-switch console (x = `length`), `width` m across, centred on z = 0.
##   Start plate  use it: a klaxon, the entry shutter slams, the run's lasers wake and the PURGE WALL wakes
##                Tuning.LASER_RUN_WALL_GAP m behind you.
##   Purge wall   a tall laser curtain of vertical bars that advances at LASER_RUN_WALL_SPEED. Its tell is on
##                from the first moment: a pulsing barred floor band BAND_AHEAD m ahead of it and a hum that
##                climbs as it nears you. It pauses while you are Bound or jolted (the security-sweep grace).
##   Caught       one hit (a share of max HP cut by Fire resistance, plus Burn; never the killing blow) and a
##                throw forward LASER_RUN_THROW m past the wall, onto a spot no run laser covers. The wall then
##                holds still and cannot hit for LASER_RUN_HIT_AGAIN s. You can always finish, hurt and slower.
##   Kill switch  the console at the end: every run laser powers down (one loud sound, lights out), the shutter
##                opens, and the run grades your time (Bronze / Silver / Gold) and records it.
## Hazards along the corridor are the region's own (`add_gate`, `add_low_sweeper`, `add_conveyor`); anything
## else a run holds (a grate course, a pool) is registered with `add_obstacle` so the pace check counts it.
## Repeat trips: `lit` (the district's relay is on) leaves the corridor dark and safe; the plate then offers a
## re-run for a grade. Pay is once per trip (`paid`). Lasers never hurt enemies (D3), the wall included.
signal started
signal caught(player: PlayerController, amount: float)
signal finished(grade: int, seconds: float)

enum State { READY, RUNNING, DONE }
enum Grade { NONE, BRONZE, SILVER, GOLD }
const GRADE_NAMES := ["No grade", "Bronze", "Silver", "Gold"]

const BAND_AHEAD := 2.0         # the floor band shows where the wall will be ~0.6 s from now
const WALL_H := 3.2
const SHUTTER_X := 0.0
const PLATE_GAP := 1.0          # the start plate sits this far inside the wall's wake point
const SAFE_PAD := 0.6           # a throw lands this far clear of any run laser
## The pace rule's player: run speed (PlayerController.BASE_MOVE_SPEED) and the lead the wall must never close.
const PACE_RUN := 6.0
const PACE_SLOW := 5.1          # 85% of run speed: a heavy form or a Chill must keep ahead too
const PACE_CROSS := 0.35        # a gate is crossed only with this much of its dead window left
const PACE_MARGIN := 0.0
const THROW_TIME := 0.55         # a catch's throw is this long in the air
const FLOOR_SAFE_HP := 0.15     # below this share of max HP the wall adds no Burn (it never kills)

var run_id: StringName = &"run"
var title := "Laser run"
var length := 36.0
var width := 4.0
var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
## Grade times, slowest first: Bronze, Silver, Gold (seconds from the plate to the console); empty = from the
## pace time (`grade_times`).
var grades: Array = []
var walls := true               # build side walls (the gallery; a field run sits between its own walls)
var lit := false                # the district's relay is on: dark and safe, the plate offers a re-run
var paid := false               # graded pay is once per trip
var best := 0.0                 # the record from earlier trips (0 = none)
## Adds: `spawner.call(kinds: Array, spots: Array[Vector3]) -> Array` (enemies), from Tuning.LASER_RUN_ADDS.
var spawner: Callable
var enemies: Array = []

var state: State = State.READY
var elapsed := 0.0
var wall_x := 0.0
var catches := 0
var last_grade: int = Grade.NONE
var lasers: Array = []          # LaserHazard children, tagged `tag()`
var floors: Array = []          # FloorHazard children (conveyors)
var obstacles: Array = []       # pace entries: {"x", "kind", ...} sorted by x

var _hold := 0.0                # the wall holds still after a catch
var _boost := 1.0
var _boost_t := 0.0
var _hit_cd := 0.0
var _band_beat := 0.0
var _plate: Plate
var _console: Console
var _shutter: StaticBody3D
var _wall: Node3D
var _band: MeshInstance3D
var _band_mat: ShaderMaterial
var _bar_mat: StandardMaterial3D
var _lights: Array = []
var _built := false

const BAND_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec4 col : source_color = vec4(1.0, 0.1, 0.05, 0.8);
uniform float beat = 0.0;
void fragment() {
	// Bars across the corridor (a shape besides colour), brighter toward the wall's side, pulsing on each beat.
	float bars = step(0.45, fract(UV.x * 6.0));
	float pulse = 0.45 + 0.55 * beat;
	ALBEDO = col.rgb;
	ALPHA = col.a * bars * pulse * mix(1.0, 0.45, UV.x);
}
"""


## The start plate: use it to start (or, once the relay is lit, re-run for a grade).
class Plate extends Interactable:
	var run: LaserRun

	func prompt() -> String:
		if run.state == LaserRun.State.RUNNING:
			return ""
		if run.lit:
			return "re-run %s for a grade (%s)" % [run.title, run.grade_line()]
		if run.state == LaserRun.State.DONE:
			return ""
		return "start %s (%s)" % [run.title, run.grade_line()]

	func interact(p: PlayerController) -> void:
		if run.can_start():
			run.start()
			used.emit(p)


## The kill-switch console at the corridor's end.
class Console extends Interactable:
	var run: LaserRun

	func prompt() -> String:
		return "hit the kill switch" if run.state == LaserRun.State.RUNNING else ""

	func interact(p: PlayerController) -> void:
		if run.state == LaserRun.State.RUNNING:
			run.kill_switch()
			used.emit(p)


func tag() -> StringName:
	return StringName("laser_run_" + String(run_id))


func plate_x() -> float:
	return SHUTTER_X + Tuning.LASER_RUN_WALL_GAP + PLATE_GAP


func console_x() -> float:
	return length - 1.2


# --- Building ------------------------------------------------------------------------------------

## A laser gate across the corridor at `x` (phase `offset` s into its cycle when the run starts).
func add_gate(x: float, offset: float = 0.0) -> LaserHazard:
	var g := LaserHazard.gate(Vector3(x, 0, -width * 0.5), PI * 0.5, width, offset, mode, overload)
	_add_laser(g)
	obstacles.append({"x": x, "kind": &"gate", "laser": g})
	return g


## A low half-circle sweeper on the corridor's side at `x` (jumped; never a wait).
func add_low_sweeper(x: float, p_start: float = 0.0) -> LaserHazard:
	var s := LaserHazard.sweeper(Vector3(x, 0, -width * 0.5 + 0.2), true, true, p_start, width - 0.4, mode, overload)
	_add_laser(s)
	obstacles.append({"x": x, "kind": &"low"})
	return s


## A conveyor lane from x0 to x1; `with_you` carries you toward the console, otherwise against you.
func add_conveyor(x0: float, x1: float, with_you: bool) -> FloorHazard:
	var c := FloorHazard.make(FloorHazard.Kind.CONVEYOR, Vector3((x0 + x1) * 0.5, 0, 0), Vector2(x1 - x0, width))
	c.heading = 0.0 if with_you else PI
	c.tag = tag()
	add_child(c)
	floors.append(c)
	obstacles.append({"x": x0, "kind": &"conveyor", "to": x1, "with": with_you})
	return c


## Anything else the run holds (a grate course, a pool): `cost` s of extra time at `x` for the pace check, and
## `no_land` (an x span) a throw must not land in.
func add_obstacle(x: float, kind: StringName, cost: float, no_land: Vector2 = Vector2.ZERO) -> void:
	obstacles.append({"x": x, "kind": kind, "cost": cost, "no_land": no_land})


func _add_laser(l: LaserHazard) -> void:
	l.tag = tag()
	l.active = false
	add_child(l)
	lasers.append(l)


func _ready() -> void:
	add_to_group("laser_runs")
	_build()
	reset()


func _build() -> void:
	if _built:
		return
	_built = true
	var danger := SignalPalette.get_color("danger")
	var alloy := Color(0.3, 0.33, 0.34)
	if walls:
		for side in [-1.0, 1.0]:
			LevelGeometry.box(self, Vector3(length * 0.5, 1.5, side * (width * 0.5 + 0.25)), Vector3(length, 3.0, 0.5), alloy)
	LevelGeometry.box(self, Vector3(length + 0.25, 1.5, 0), Vector3(0.5, 3.0, width + 1.0), alloy)
	_shutter = LevelGeometry.box(self, Vector3(SHUTTER_X - 0.2, 1.5, 0), Vector3(0.4, 3.0, width), Color(0.42, 0.36, 0.3))
	# Strip lights along the walls: the run's power. They go dark at the kill switch.
	for i in int(length / 8.0) + 1:
		var l := OmniLight3D.new()
		l.position = Vector3(4.0 + i * 8.0, 2.6, 0)
		l.light_color = Color(1.0, 0.55, 0.35)
		l.omni_range = 7.0
		l.light_energy = 0.0
		add_child(l)
		_lights.append(l)
	_plate = Plate.new()
	_plate.run = self
	_plate.talk_range = 1.8
	_plate.position = Vector3(plate_x(), 0, 0)
	add_child(_plate)
	var safe := SignalPalette.get_color("safe")
	_plate.add_child(GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(1.2, 1.2), safe,
		Color(safe, 0.22), 0.16, 0.03))
	_console = Console.new()
	_console.run = self
	_console.talk_range = 2.2
	_console.position = Vector3(console_x(), 0, 0)
	add_child(_console)
	LevelGeometry.box(_console, Vector3(0.5, 0.6, 0), Vector3(0.5, 1.2, 1.2), Color(0.25, 0.3, 0.3))
	Interactable.label(_console, "KILL SWITCH", Color(0.6, 0.95, 1.0), 1.7, 40)
	# The purge wall: vertical bars (not dashes) across the corridor, and its barred floor band.
	_wall = Node3D.new()
	add_child(_wall)
	_bar_mat = StandardMaterial3D.new()
	_bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bar_mat.albedo_color = danger
	_bar_mat.emission_enabled = true
	_bar_mat.emission = danger
	_bar_mat.emission_energy_multiplier = 2.5
	var n := int(width / 0.35)
	for i in n:
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, WALL_H, 0.08)
		bar.mesh = bm
		bar.material_override = _bar_mat
		bar.position = Vector3(0, WALL_H * 0.5, -width * 0.5 + (i + 0.5) * width / n)
		_wall.add_child(bar)
	_band = MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(BAND_AHEAD, width)
	_band.mesh = qm
	_band_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = BAND_SHADER
	_band_mat.shader = sh
	_band_mat.set_shader_parameter("col", danger)
	_band.material_override = _band_mat
	_band.position = Vector3(BAND_AHEAD * 0.5, 0.04, 0)
	_wall.add_child(_band)


## Back to the start of a trip (also after the relay is lit: the corridor sits dark and safe).
func reset() -> void:
	state = State.READY
	elapsed = 0.0
	catches = 0
	wall_x = plate_x() - Tuning.LASER_RUN_WALL_GAP
	_hold = 0.0
	_boost = 1.0
	_boost_t = 0.0
	_hit_cd = 0.0
	for l in lasers:
		l.set_active(false)
	for f in floors:
		f.set_active(false)
	_set_power(false)
	_set_shutter(false)
	if _wall:
		_wall.visible = false
		_wall.position.x = wall_x


func can_start() -> bool:
	return state == State.READY or (state == State.DONE and lit)


func start() -> void:
	if state == State.RUNNING:
		return
	state = State.RUNNING
	elapsed = 0.0
	catches = 0
	wall_x = plate_x() - Tuning.LASER_RUN_WALL_GAP
	_hold = 0.0
	_hit_cd = 0.0
	for l in lasers:
		l.set_active(true)
	for f in floors:
		f.set_active(true)
	_set_power(true)
	_set_shutter(true)
	if _wall:
		_wall.visible = true
		_wall.position.x = wall_x
	enemies = _spawn_adds()
	_sound("run_klaxon", 0.0, Vector3(plate_x(), 1.5, 0))
	started.emit()


## The adds for this mode: enemy kinds through `spawner`, "sweep" as a low scan bar across the corridor.
func _spawn_adds() -> Array:
	var kinds: Array = []
	for k in adds_for(mode):
		if k == "sweep":
			var s := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3(length * 0.55, 0, 0), Vector2(length * 0.3, width), mode, overload)
			s.low = true
			_add_laser(s)
			s.set_active(true)
		else:
			kinds.append(k)
	if kinds.is_empty() or not spawner.is_valid():
		return []
	var spots: Array = []
	for i in kinds.size():
		var u := 0.4 + 0.35 * float(i) / maxf(1.0, kinds.size() - 1.0)
		spots.append(to_global(Vector3(length * u, 0, 0)) if is_inside_tree() else Vector3(length * u, 0, 0))
	return spawner.call(kinds, spots)


static func adds_for(m: int) -> Array:
	return Tuning.LASER_RUN_ADDS[clampi(m, 0, Tuning.LASER_RUN_ADDS.size() - 1)]


## Test Range tripwires: the wall speeds up by `mult` for `seconds` (no alarm pip).
func boost(mult: float = Tuning.LASER_RUN_BOOST, seconds: float = Tuning.LASER_RUN_BOOST_TIME) -> void:
	_boost = mult
	_boost_t = seconds


func wall_speed() -> float:
	return Tuning.LASER_RUN_WALL_SPEED * (_boost if _boost_t > 0.0 else 1.0)


# --- Running -------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	advance(delta)


func _process(delta: float) -> void:
	_animate(delta)


## One step of the run. `players` defaults to the "players" group (tests pass their own).
func advance(delta: float, players = null) -> void:
	if state != State.RUNNING:
		return
	elapsed += delta
	_hit_cd = maxf(0.0, _hit_cd - delta)
	_boost_t = maxf(0.0, _boost_t - delta)
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	var graced := false
	for p in pool:
		if p is PlayerController and not p.is_dead() and LaserHazard._graced(p):
			graced = true
	if _hold > 0.0:
		_hold -= delta
	elif not graced:
		wall_x = minf(wall_x + wall_speed() * delta, console_x() - 0.5)
	for p in pool:
		if not (p is PlayerController) or p.is_dead():
			continue
		if _hit_cd <= 0.0 and not graced and local_x(p) < wall_x:
			_catch(p)


func local_x(p: Node3D) -> float:
	var g: Vector3 = p.global_position if p.is_inside_tree() else p.position
	return (to_local(g) if is_inside_tree() else g - position).x


## Caught: one hit, never the killing blow, Burn only above FLOOR_SAFE_HP; then a throw past the wall.
func _catch(p: PlayerController) -> void:
	var dmg := FloorHazard.damage_for(p, Tuning.LASER_RUN_WALL_SHARE * FloorHazard.share_mult(mode, overload), Enums.Element.FIRE)
	dmg *= p.laser_taken_mult()
	dmg = minf(dmg, maxf(0.0, p.hp - 1.0))
	if dmg > 0.0:
		p.receive({"damage": dmg, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	if p.hp > p.max_hp * FLOOR_SAFE_HP:
		p.apply_status(Enums.Status.BURN, dmg)
	catches += 1
	_hit_cd = Tuning.LASER_RUN_HIT_AGAIN
	_hold = Tuning.LASER_RUN_HIT_AGAIN
	var to := throw_target(local_x(p))
	_throw(p, to)
	# The throw passes over the run's own beams: none of them hits you in flight (only the landing is checked).
	for l in lasers:
		l._hit_cd[p.get_instance_id()] = THROW_TIME + 0.15
	_sound("shock_zap", 0.0, Vector3(wall_x, 1.2, 0))
	caught.emit(p, dmg)


## Where a catch throws you (local x): at least LASER_RUN_THROW m past the wall, on a spot no run laser
## covers now or soon (LaserHazard.danger_near) and outside every obstacle's `no_land` span; never back.
func throw_target(from_x: float) -> float:
	var x := maxf(from_x, wall_x) + Tuning.LASER_RUN_THROW
	while x < console_x() - 0.5:
		if safe_at(x):
			return x
		x += 0.5
	return console_x() - 0.5


func safe_at(x: float) -> bool:
	for o in obstacles:
		var nl: Vector2 = o.get("no_land", Vector2.ZERO)
		if nl != Vector2.ZERO and x >= nl.x and x <= nl.y:
			return false
	for l in lasers:
		var g: Vector3 = to_global(Vector3(x, 0, 0)) if is_inside_tree() else Vector3(x, 0, 0) + position
		for dz in [-width * 0.3, 0.0, width * 0.3]:
			if l.danger_near(Vector2(g.x, g.z + dz), SAFE_PAD):
				return false
	return true


func _throw(p: PlayerController, to_x: float) -> void:
	var from := local_x(p)
	var secs := THROW_TIME
	var dir := global_transform.basis.x if is_inside_tree() else Vector3.RIGHT
	dir.y = 0.0
	p.launch_arc(MoveFeel.launch_speed_for(1.2), dir.normalized() * ((to_x - from) / secs), secs)


func kill_switch() -> void:
	if state != State.RUNNING:
		return
	state = State.DONE
	last_grade = grade_for(elapsed, grade_times())
	for l in lasers:
		l.set_active(false)
	for f in floors:
		f.set_active(false)
	_set_power(false)
	_set_shutter(false)
	if _wall:
		_wall.visible = false
	_sound("power_down", 2.0, Vector3(console_x(), 1.5, 0))
	finished.emit(last_grade, elapsed)


static func grade_for(seconds: float, p_grades: Array) -> int:
	if seconds <= p_grades[2]:
		return Grade.GOLD
	if seconds <= p_grades[1]:
		return Grade.SILVER
	if seconds <= p_grades[0]:
		return Grade.BRONZE
	return Grade.NONE


func grade_line() -> String:
	var g := grade_times()
	var s := "Bronze %.1f s / Silver %.1f s / Gold %.1f s" % [g[0], g[1], g[2]]
	return s + ("  best %.1f s" % best if best > 0.0 else "")


func is_record() -> bool:
	return last_grade != Grade.NONE and (best <= 0.0 or elapsed < best)


## The graded pay for this trip ({"shards", "gold"}), once per trip; empty after the first.
func take_pay() -> Dictionary:
	if paid or state != State.DONE:
		return {}
	paid = true
	return {"shards": Tuning.LASER_RUN_SHARDS[last_grade], "gold": Tuning.LASER_RUN_GOLD[last_grade]}


## Writes a finished run into the save: the best time, and whether this is the run's first Gold (the host then
## rolls a schematic or a relic, Tuning.LASER_RUN_FIRST_GOLD_SCHEMATIC). Returns {"record", "first_gold"}.
static func record(progress: PlayerProgress, id: StringName, grade: int, seconds: float) -> Dictionary:
	var out := {"record": false, "first_gold": false}
	if grade == Grade.NONE:
		return out
	var key := String(id)
	var old: float = float(progress.laser_run_best.get(key, 0.0))
	if old <= 0.0 or seconds < old:
		progress.laser_run_best[key] = seconds
		out.record = true
	if grade == Grade.GOLD and not progress.laser_run_gold.has(key):
		progress.laser_run_gold.append(key)
		out.first_gold = true
	return out


## The grade banner's text: the grade word and a count of filled marks besides any colour (GDD 16).
func banner_text() -> String:
	# Without " purge run": the longest banner (44 px font, 1600 px HUD) was 1433 px, too close to the edge (step 315, menu-fit)
	return "%s: %s  %.1f s%s" % [title.replace(" purge run", "").to_upper(), GRADE_NAMES[last_grade].to_upper(), elapsed,
		"  NEW BEST" if is_record() else ""]


## The HUD timer line while running ("" otherwise).
func timer_text() -> String:
	return "%s  %.1f s" % [title, elapsed] if state == State.RUNNING else ""


# --- Pace rule (unit tested for every run) -------------------------------------------------------

## Problems with the corridor's pace, [] when fine. The rule (PLAN-region3 "Laser runs"; owner's pick, step 297: sized on
## the REAL wait): a player who runs at PACE_RUN, and one at PACE_SLOW (a heavy form, a Chill), stays ahead of the wall
## (lead > PACE_MARGIN) at every obstacle and at the console. At a gate they cross only in its dead window with
## PACE_CROSS s to spare, else wait for the next one (`gate_wait`: never more than one cycle). The run's lasers restart
## with `start()`, so that wait is exact: phased gates make a green wave for a runner who keeps moving. Conveyors are
## crossed at run speed ± their speed; every `add_obstacle` costs its `cost`.
func pace_issues() -> Array:
	var issues: Array = []
	for sp in [PACE_RUN, PACE_SLOW]:
		for i in _pace(sp).issues:
			issues.append("at %.1f m/s: %s" % [sp, i])
	return issues


## The lead (m) the pace rule's player (PACE_RUN) keeps at the console.
func pace_lead() -> float:
	return _pace(PACE_RUN).lead


## The pace rule's player's time from the plate to the console (s): a clean line. Grades are multiples of it.
func pace_time() -> float:
	return _pace(PACE_RUN).time


## Seconds a careful player arriving at `g` at run time `t` waits before crossing: none if its dead window has at least
## PACE_CROSS s left, else until the next dead window starts (at most one cycle).
static func gate_wait(g: LaserHazard, t: float) -> float:
	var period := g.gate_period()
	var c := fmod(t + g.phase_offset, period)
	if c <= g.gate_dead() - PACE_CROSS:
		return 0.0
	return period - c


func _pace(speed: float) -> Dictionary:
	var issues: Array = []
	var t := 0.0
	var x := plate_x()
	var w0 := plate_x() - Tuning.LASER_RUN_WALL_GAP
	var list := obstacles.duplicate()
	list.sort_custom(func(a, b): return a.x < b.x)
	list.append({"x": console_x(), "kind": &"console"})
	var lead := 0.0
	var waits := 0.0
	for o in list:
		var ox: float = o.x
		if ox >= x:
			t += (ox - x) / speed
			x = ox
		match o.kind:
			&"gate":
				var w := gate_wait(o.laser, t)
				t += w
				waits += w
			&"conveyor":
				var sp: float = speed + (FloorHazard.CONVEYOR_SPEED if o.with else -FloorHazard.CONVEYOR_SPEED)
				t += (float(o.to) - x) / maxf(sp, 0.5)
				x = o.to
			_:
				t += float(o.get("cost", 0.0))
		lead = x - (w0 + Tuning.LASER_RUN_WALL_SPEED * t)
		if lead <= PACE_MARGIN:
			issues.append("%s at x %.1f: the wall is %.1f m %s" % [o.kind, x, absf(lead), "past you" if lead < 0 else "on you"])
	return {"issues": issues, "lead": lead, "time": t, "waits": waits}


## Grade times (Bronze, Silver, Gold): the run's own `grades`, or Tuning.LASER_RUN_GRADE_MULT x its pace time.
func grade_times() -> Array:
	if grades.size() == 3:
		return grades
	var t := pace_time()
	var out: Array = []
	for m in Tuning.LASER_RUN_GRADE_MULT:
		out.append(snappedf(t * float(m), 0.5))
	return out


## The gallery's corridor (tools/laser_run_gallery.gd, the unit test): 38 m, two phased gates back to back (a green
## wave at run speed), a conveyor running against you, a low sweeper, then the console. The model for R3-23's runs: lessons back to back, a line through.
static func gallery(p_mode: Enums.Mode = Enums.Mode.NORMAL) -> LaserRun:
	var r := LaserRun.new()
	r.run_id = &"gallery"
	r.title = "Laser run"
	r.length = 38.0
	r.mode = p_mode
	r.add_gate(15.0, 0.0)
	r.add_gate(21.0, 1.8)    # phased: open as a 6 m/s runner (and a 5.1 m/s one) arrives from the first
	r.add_conveyor(25.0, 29.0, false)
	r.add_low_sweeper(31.5, 0.0)
	return r


# --- Map -----------------------------------------------------------------------------------------

func map_kind() -> String:
	return "purge"


## The corridor's floor rectangle (world x/z) for the minimap.
func footprint() -> Rect2:
	var a: Vector3 = to_global(Vector3(0, 0, -width * 0.5)) if is_inside_tree() else position + Vector3(0, 0, -width * 0.5)
	var b: Vector3 = to_global(Vector3(length, 0, width * 0.5)) if is_inside_tree() else position + Vector3(length, 0, width * 0.5)
	var r := Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(b.x - a.x), absf(b.z - a.z)))
	return r


# --- Look and sound ------------------------------------------------------------------------------

func _set_power(on: bool) -> void:
	for l in _lights:
		l.light_energy = 1.2 if on else 0.0


func _set_shutter(closed: bool) -> void:
	if _shutter == null:
		return
	_shutter.position.y = 1.5 if closed else 4.6
	for c in _shutter.get_children():
		if c is CollisionShape3D:
			c.disabled = not closed


func _animate(delta: float) -> void:
	if _wall == null or state != State.RUNNING:
		return
	_wall.position.x = wall_x
	# The band beats faster as the wall nears the player; each beat plays the hum, pitched up by closeness.
	var lead := 20.0
	for p in get_tree().get_nodes_in_group("players"):
		if p is PlayerController:
			lead = minf(lead, local_x(p) - wall_x)
	var rate := lerpf(1.2, 3.5, clampf(1.0 - lead / 12.0, 0.0, 1.0))
	_band_beat += delta * rate
	if _band_beat >= 1.0:
		_band_beat -= 1.0
		_sound("purge_hum", -4.0, Vector3(wall_x, 1.4, 0), lerpf(0.85, 1.35, clampf(1.0 - lead / 12.0, 0.0, 1.0)))
	_band_mat.set_shader_parameter("beat", 1.0 - _band_beat)
	_bar_mat.emission_energy_multiplier = 2.0 + 1.5 * (1.0 - _band_beat)


func _sound(p_name: String, db: float, at: Vector3, pitch: float = 1.0) -> void:
	if is_inside_tree():
		Sfx.play(p_name, to_global(at), db, pitch)
