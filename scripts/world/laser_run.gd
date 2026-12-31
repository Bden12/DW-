class_name LaserRun
extends Node3D
## A laser run (plan row R3-22, step 295; step 647; PLAN-region3 "Laser runs"; GDD 14 "Laser runs"): a long corridor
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
## A placed run is TURNED to lie along its field (`rotation.y`, set before it enters the tree). LaserHazard and
## FloorHazard work in world axes, so each child cancels the turn and gets world headings (`_square`; step 647: until
## then the gates of the north and south runs lay along a side wall and their belts pushed sideways).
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
## Side walls stop you up to BLOCK_H; what you SEE is lower, so the camera looks over it (WALL_VIS), and lower still
## where the wall stands between the camera and the floor (WALL_LOW: the near wall of an east or west run).
const BLOCK_H := 3.0
const WALL_VIS := 1.8
const WALL_LOW := 0.7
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
var district := -1              # the field's district (0 Gardens, 1 Test Range, 2 Reactor Yard): the corridor's dressing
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
var _sweep: LaserHazard          # the harder modes' extra scan bar, made anew each start
var _arch_sign: Label3D
var _console_sign: Label3D
var _back_sign: Label3D
var _arrows: Node3D              # on the wall tops, pointing back to the start; hidden while running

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
		match run.state:
			LaserRun.State.RUNNING:
				return "hit the kill switch"
			LaserRun.State.READY:
				return "nothing: it is dead. Start the run at the entry arch"
		return "nothing: powered down" + (" (re-run it from the entry arch)" if run.lit else "")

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


## Half a gate: it closes only the left (`side` -1) or right (+1) half of the corridor, so you step to the other.
func add_half_gate(x: float, side: int, offset: float = 0.0) -> LaserHazard:
	var g := LaserHazard.gate(Vector3(x, 0, -width * 0.5 if side < 0 else 0.0), PI * 0.5, width * 0.5, offset, mode, overload)
	_add_laser(g)
	obstacles.append({"x": x, "kind": &"weave", "cost": 0.2, "laser": g, "side": side})
	return g


## A low bar `span` m long that slides from side to side round `x`: jump it.
func add_slide_bar(x: float, span: float) -> LaserHazard:
	var s := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3(x, 0, 0), Vector2(span, width), mode, overload)
	s.low = true
	_add_laser(s)
	obstacles.append({"x": x, "kind": &"low"})
	return s


## A floor hazard `span` m long at `x`, `wide` m across (the whole corridor by default), `z` m off the middle. A throw
## never lands in it.
func add_floor(kind: FloorHazard.Kind, x: float, span: float, z: float = 0.0, wide: float = 0.0) -> FloorHazard:
	var f := FloorHazard.make(kind, Vector3(x, 0, z), Vector2(span, width if wide <= 0.0 else wide), 0.0, mode, overload)
	_add_floor(f)
	var reach := maxf(span * 0.5, FloorHazard.GEYSER_RADIUS if kind == FloorHazard.Kind.COOLANT else 0.0)
	obstacles.append({"x": x, "kind": &"floor", "cost": 0.3, "no_land": Vector2(x - reach - 0.2, x + reach + 0.2)})
	return f


## A conveyor lane from x0 to x1; `with_you` carries you toward the console, otherwise against you.
func add_conveyor(x0: float, x1: float, with_you: bool) -> FloorHazard:
	var c := FloorHazard.make(FloorHazard.Kind.CONVEYOR, Vector3((x0 + x1) * 0.5, 0, 0), Vector2(x1 - x0, width))
	c.heading = 0.0 if with_you else PI
	_add_floor(c)
	obstacles.append({"x": x0, "kind": &"conveyor", "to": x1, "with": with_you})
	return c


## Anything else the run holds (a grate course, a pool): `cost` s of extra time at `x` for the pace check, and
## `no_land` (an x span) a throw must not land in.
func add_obstacle(x: float, kind: StringName, cost: float, no_land: Vector2 = Vector2.ZERO) -> void:
	obstacles.append({"x": x, "kind": kind, "cost": cost, "no_land": no_land})


func _add_laser(l: LaserHazard) -> void:
	l.tag = tag()
	l.active = false
	if is_inside_tree():
		_square(l)
	add_child(l)
	lasers.append(l)


func _add_floor(f: FloorHazard) -> void:
	f.tag = tag()
	if is_inside_tree():
		_square(f)
	add_child(f)
	floors.append(f)


func _enter_tree() -> void:
	# Before the children are ready, so their posts, plates and drawn beams are built in world axes.
	for h in lasers + floors:
		_square(h)


## Cancels the run's turn on a hazard and hands it world headings (and, on a quarter turn, a swapped footprint).
func _square(h: Node3D) -> void:
	if h.has_meta("squared") or is_zero_approx(rotation.y):
		return
	h.set_meta("squared", true)
	h.rotation.y = -rotation.y
	var quarter := absf(sin(rotation.y)) > 0.7
	if h is LaserHazard:
		h.heading -= rotation.y
		h.start_angle -= rotation.y
		if quarter and h.is_sweep():
			h.size = Vector2(h.size.y, h.size.x)
	elif h is FloorHazard:
		h.heading -= rotation.y
		if quarter:
			h.size = Vector2(h.size.y, h.size.x)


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
	var panels := EnvMaterials.tech_panel(alloy, alloy.darkened(0.55), Color(0.25, 0.5, 0.55), 2.0)
	if walls:
		for side in [-1.0, 1.0]:
			_wall_box(Vector3(length * 0.5, 0, side * (width * 0.5 + 0.25)), Vector3(length, wall_height(side), 0.5), panels, alloy)
	_wall_box(Vector3(length + 0.25, 0, 0), Vector3(0.5, minf(wall_height(-1.0), wall_height(1.0)) if _faces_camera() else WALL_VIS, width + 1.0), panels, alloy)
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
	_plate.add_child(GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(1.8, 1.8), safe,
		Color(safe, 0.45), 0.24, 0.03))
	_build_arch(safe)
	_console = Console.new()
	_console.run = self
	_console.talk_range = 2.2
	_console.position = Vector3(console_x(), 0, 0)
	add_child(_console)
	LevelGeometry.box(_console, Vector3(0.5, 0.6, 0), Vector3(0.5, 1.2, 1.2), Color(0.25, 0.3, 0.3))
	_console_sign = Interactable.label(_console, "KILL SWITCH", Color(0.6, 0.95, 1.0), 1.9, 40)
	_back_sign = Interactable.label(self, "", Color(0.75, 0.97, 1.0), 1.1 if _faces_camera() else 2.9, 40)
	_back_sign.position += Vector3(length + (0.8 if _faces_camera() else 0.3), 0, 0)
	_dress()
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


## A wall standing on the floor at `at`: `look.y` tall to the eye, BLOCK_H to the body.
func _wall_box(at: Vector3, look: Vector3, mat: Material, alloy: Color) -> void:
	var body := LevelGeometry.box(self, at + Vector3(0, BLOCK_H * 0.5, 0), Vector3(look.x, BLOCK_H, look.z), alloy)
	for c in body.get_children():
		if c is MeshInstance3D:
			c.visible = false
	BellKit.box(self, look, mat, at + Vector3(0, look.y * 0.5, 0))


## How tall side `side` (-1, +1 along local z) is drawn: low when it is the camera's side (world +z) of the floor.
func wall_height(side: float) -> float:
	return WALL_LOW if Vector3(0, 0, side).rotated(Vector3.UP, rotation.y).z > 0.7 else WALL_VIS


## The back wall's outer face looks toward the camera (a run going down the screen).
func _faces_camera() -> bool:
	return Vector3.RIGHT.rotated(Vector3.UP, rotation.y).z > 0.7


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
	_drop_sweep()
	_set_power(false)
	_set_shutter(false)
	_set_signs()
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
	_set_signs()
	if _wall:
		_wall.visible = true
		_wall.position.x = wall_x
	enemies = _spawn_adds()
	_sound("run_klaxon", 0.0, Vector3(plate_x(), 1.5, 0))
	started.emit()


## The adds for this mode: enemy kinds through `spawner`, "sweep" as a low scan bar across the corridor.
func _spawn_adds() -> Array:
	_drop_sweep()
	var kinds: Array = []
	for k in adds_for(mode):
		if k == "sweep":
			var s := LaserHazard.security(LaserHazard.Kind.SCAN, Vector3(length * 0.55, 0, 0), Vector2(length * 0.3, width), mode, overload)
			s.low = true
			_add_laser(s)
			s.set_active(true)
			_sweep = s
		else:
			kinds.append(k)
	if kinds.is_empty() or not spawner.is_valid():
		return []
	var spots: Array = []
	for i in kinds.size():
		var u := 0.4 + 0.35 * float(i) / maxf(1.0, kinds.size() - 1.0)
		spots.append(to_global(Vector3(length * u, 0, 0)) if is_inside_tree() else Vector3(length * u, 0, 0))
	return spawner.call(kinds, spots)


func _drop_sweep() -> void:
	if _sweep == null or not is_instance_valid(_sweep):
		return
	_sweep.set_active(false)
	lasers.erase(_sweep)
	if _sweep.is_inside_tree():
		_sweep.queue_free()
	else:
		_sweep.free()
	_sweep = null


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
		for dz in [-width * 0.3, 0.0, width * 0.3]:
			var g: Vector3 = to_global(Vector3(x, 0, dz)) if is_inside_tree() else Vector3(x, 0, dz) + position
			if l.danger_near(Vector2(g.x, g.z), SAFE_PAD):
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
	_set_signs()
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


# --- The arch, the signs and the dressing (step 647) ---------------------------------------------

## The one way in, seen from outside: two lit posts, a beam, what the run is and what it pays, and arrows on the floor
## to the start plate.
func _build_arch(safe: Color) -> void:
	var post := EnvMaterials.flat(Color(0.2, 0.25, 0.27))
	var glow := EnvMaterials.flat(safe.darkened(0.3), safe, 1.2)
	for side in [-1.0, 1.0]:
		var z: float = side * (width * 0.5 + 0.25)
		var h := 3.4 if wall_height(side) > 1.0 else 2.0   # the near post of an east run stays low
		BellKit.box(self, Vector3(0.6, h, 0.6), post, Vector3(-0.5, h * 0.5, z))
		BellKit.box(self, Vector3(0.12, h - 0.2, 0.12), glow, Vector3(-0.84, h * 0.5, z))
	if not _sideways():   # over the way in, where it hangs across the screen; an east run's would hide the floor
		BellKit.box(self, Vector3(0.4, 0.25, width + 1.1), post, Vector3(-0.5, 3.4, 0))
		BellKit.box(self, Vector3(0.46, 0.08, width + 0.2), glow, Vector3(-0.5, 3.24, 0))
	_arch_sign = Interactable.label(self, "", Color(0.75, 0.97, 1.0), 2.6, 36)
	_arch_sign.position += Vector3(-0.5, 0, 0)
	_arch_sign.no_depth_test = true   # wider than the arch: the posts cut it off
	_arch_sign.render_priority = 3
	_arch_sign.outline_render_priority = 2
	_arch_sign.alpha_cut = Label3D.ALPHA_CUT_DISABLED   # cut letters draw as opaque, and the outline lands on them
	var x := 1.6
	while x < plate_x() - 1.4:
		_chevron(self, Vector3(x, 0.03, 0), glow, 1.3, false)
		x += 1.7
	var light := OmniLight3D.new()
	light.light_color = safe
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.position = Vector3(-0.8, 2.8, 0)
	add_child(light)


## The corridor runs across the screen (east or west).
func _sideways() -> bool:
	return minf(wall_height(-1.0), wall_height(1.0)) < 1.0


## A flat arrow: two strokes, `size` m across. `back`: it points at the entry (-x), else at the console.
func _chevron(parent: Node3D, at: Vector3, mat: Material, size: float, back: bool) -> void:
	var tip := -1.0 if back else 1.0
	for s in [-1.0, 1.0]:
		BellKit.box(parent, Vector3(size * 0.2, 0.03, size * 0.68), mat, at + Vector3(0, 0, s * size * 0.22), Vector3(0, -s * tip * 0.72, 0))


## Words on the arch, the console and the back wall, for where the run stands.
func _set_signs() -> void:
	if _arrows:
		_arrows.visible = state != State.RUNNING
	if _arch_sign == null:
		return
	var running := state == State.RUNNING
	var over := state == State.DONE and not lit
	_arch_sign.text = "" if running else title.to_upper() + ("\nPowered down" if over else \
		"\nBlue plate: outrun the red wall\nKill switch pays shards and gold")
	match state:
		State.RUNNING:
			_console_sign.text = "KILL SWITCH"
			_back_sign.text = ""
		State.DONE:
			_console_sign.text = "POWERED DOWN"
			_back_sign.text = "" if not lit else "RE-RUN: start at the lit arch\nat the other end"
		_:
			_console_sign.text = "KILL SWITCH: DEAD\nStart the run at the entry arch"
			_back_sign.text = "BACK WALL\nThe way in is the lit arch\nat the other end"


## Lab fittings on and outside the walls (nothing on the floor but a thin kerb, so no landing or warning line is hidden):
## a pipe along each wall, hazard stripes at both ends, arrows on the wall tops back to the start, and each district's own
## wear: the Gardens' creepers, the Test Range's target boards, the Yard's ducts and stripes.
func _dress() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(String(run_id))
	var steel := EnvMaterials.flat(Color(0.36, 0.4, 0.42))
	var dark := EnvMaterials.flat(Color(0.12, 0.14, 0.15))
	var amber := EnvMaterials.flat(Color(0.85, 0.66, 0.12))
	var safe := SignalPalette.get_color("safe")
	var glow := EnvMaterials.flat(safe.darkened(0.3), safe, 1.6)
	_arrows = Node3D.new()
	add_child(_arrows)
	var x := 4.0
	while x < length - 2.0:
		for side in [-1.0, 1.0]:
			_chevron(_arrows, Vector3(x, (wall_height(side) if walls else WALL_VIS) + 0.04, side * (width * 0.5 + 0.25)), glow, 0.55, true)
		x += 5.0
	if not walls:
		return
	for side in [-1.0, 1.0]:
		var h := wall_height(side)
		var tall := h > 1.0
		var edge: float = side * (width * 0.5 + 0.25)
		var out: float = side * (width * 0.5 + 0.62)
		BellKit.box(self, Vector3(length, 0.04, 0.14), dark, Vector3(length * 0.5, 0.02, side * (width * 0.5 - 0.07)))
		BellKit.rod(self, Vector3(0.3, h * 0.72, out), Vector3(length, h * 0.72, out), 0.13, steel)
		var at := 2.0
		while at < length:
			BellKit.box(self, Vector3(0.34, h + 0.2, 0.2), dark, Vector3(at, (h + 0.2) * 0.5, side * (width * 0.5 + 0.55)))   # a buttress
			BellKit.box(self, Vector3(0.3, 0.1, 0.56), steel, Vector3(at, h + 0.05, edge))
			at += 8.0
		for i in int(length / 9.0) if tall else 0:   # broken panels: hung by a corner, or leaning at the foot
			var px := 5.0 + i * 9.0 + dice.randf_range(-1.5, 1.5)
			var low := dice.randf() < 0.5
			BellKit.box(self, Vector3(dice.randf_range(1.0, 1.7), dice.randf_range(0.6, 1.0), 0.08), steel,
				Vector3(px, 0.4 if low else 1.0, side * (width * 0.5 + (0.75 if low else 0.56))),
				Vector3(side * (0.45 if low else 0.0), 0, dice.randf_range(-0.35, 0.35)))
		for end in [0.25, length - 0.25]:   # hazard stripes, slanted, on the wall tops at both ends
			for i in 4:
				BellKit.box(self, Vector3(0.22, 0.03, 0.6), amber if i % 2 == 0 else dark,
					Vector3(end + (i * 0.3 if end < 1.0 else -i * 0.3), h + 0.02, edge), Vector3(0, 0.6, 0))
	for i in 8:
		BellKit.box(self, Vector3(0.06, 0.34, width * 0.13), amber if i % 2 == 0 else dark,
			Vector3(length - 0.02, 0.35, -width * 0.5 + (i + 0.5) * width / 8.0), Vector3(0.5, 0, 0))
	match district:
		0:   # the Gardens ran wild: creepers over the top and down both faces
			var vine := EnvMaterials.bark(Color(0.16, 0.22, 0.11))
			var leaf := EnvMaterials.flat(Color(0.2, 0.34, 0.14))
			for i in int(length / 2.6):
				var side := 1.0 if dice.randf() < 0.5 else -1.0
				var h := wall_height(side)
				var vx := dice.randf_range(1.0, length - 1.0)
				var was := Vector3(vx, h + 0.05, side * (width * 0.5 + 0.1))
				for p in [Vector3(vx, h + 0.1, side * (width * 0.5 + 0.55)), Vector3(vx + dice.randf_range(-0.5, 0.5), dice.randf_range(0.2, h * 0.6), side * (width * 0.5 + 0.62))]:
					BellKit.rod(self, was, p, 0.07, vine)
					BellKit.box(self, Vector3(0.34, 0.18, 0.26), leaf, p, Vector3(dice.randf(), dice.randf() * 3.0, 0))
					was = p
		1:   # the Test Range: target boards on the outer faces, scorched
			var pale := EnvMaterials.flat(Color(0.75, 0.73, 0.66))
			for i in int(length / 11.0):
				for side in [-1.0, 1.0]:
					var k := minf(wall_height(side) / WALL_VIS, 1.0)
					var at := Vector3(7.0 + i * 11.0, 1.0 * k, side * (width * 0.5 + 0.54))
					BellKit.box(self, Vector3(1.2 * k, 1.2 * k, 0.05), pale, at, Vector3(0, 0, dice.randf_range(-0.15, 0.15)))
					BellKit.ring(self, 0.42 * k, 0.06, amber, at + Vector3(0, 0, side * 0.05), Vector3(PI * 0.5, 0, 0))
					BellKit.box(self, Vector3(0.22 * k, 0.22 * k, 0.06), dark, at + Vector3(0, 0, side * 0.05), Vector3(0, 0, PI * 0.25))
		2:   # the Reactor Yard: fat ducts and striped collars
			for side in [-1.0, 1.0]:
				var z: float = side * (width * 0.5 + 0.8)
				BellKit.rod(self, Vector3(1.0, 0.3, z), Vector3(length - 1.0, 0.3, z), 0.24, steel)
				var at := 4.0
				while at < length - 2.0:
					BellKit.box(self, Vector3(0.3, 0.56, 0.56), amber, Vector3(at, 0.3, z))
					BellKit.box(self, Vector3(0.1, 0.58, 0.58), dark, Vector3(at, 0.3, z))
					at += 7.0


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
	_shutter.position.y = 1.5 if closed else -1.45   # open, it drops into the floor: nothing hangs over the arch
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
