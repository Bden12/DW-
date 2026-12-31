class_name GroundsRuns
extends Node
## The Aetherworks Grounds' three laser runs (plan row R3-23, step 300; PLAN-region3 "Laser runs"; GDD 14): one corridor
## on the route in each district, a `LaserRun` that ends beside the district's relay.
##   Gardens      coolant: phased gates, a coolant vent, low sweepers, then half-width vents you weave between.
##   Test Range   tripwires (one speeds the purge wall up 20% for 3 s, no alarm pip), gates, a low sweeper, and a low
##                bar that slides from side to side.
##   Reactor Yard conveyors (with you and against), a shock grating, gates, then two half gates you step round.
## The map marks each run's start cell with `r` (the shutter sits on that cell's entry edge); HEADS gives the way the
## corridor runs. Open ground, so each run builds its own walls. Once the district's relay is lit the corridor sits dark
## and safe (`lit`) and its plate offers a re-run for a grade. Pay is once per trip; the best time and the first Gold
## are saved through `LaserRun.record` (PlayerProgress), which the host (TestArena._wire_grounds) hands in.
signal run_done(index: int, grade: int, seconds: float)
signal first_gold(index: int, at: Vector3)

const LENGTH := 64.0            # step 647 (was 34)
const WIDTH := 4.0
## The run ids and titles, in the order of the relays (AetherworksField districts) and the `r` cells (west to east).
## Step 647 gave the longer runs new ids: the 34 m records stay in the save under the old ones and never stand against these.
const IDS: Array[StringName] = [&"aw_gardens_2", &"aw_range_2", &"aw_yard_2"]
const TITLES := ["Gardens purge run", "Test Range purge run", "Reactor Yard purge run"]
## Which way each corridor runs from its start cell: a corridor's local +x as a world direction.
const HEADS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]
## Grade times by run, slowest first: Bronze, Silver, Gold (step 647). From tools/laser_run_times.gd, which plays each
## run for real: its careful line took 8.3 s, 8.3 s and 11.7 s (Gardens, Range, Yard) at about 6.9 m/s. Gold is about
## 1.4 times that (a heavy form runs slower), Bronze about 2.3 times, past the wall's 15.5 s, so a caught run still grades.
const GRADES := [[19.0, 15.0, 12.0], [19.0, 14.5, 11.5], [24.0, 18.5, 14.5]]
## Where the shutter sits relative to the start cell's centre (the cell's entry edge).
const EDGE := 2.5
const GATE_MID := 0.5            # a gate is met this far into its dead window by a runner at PACE_RUN

var field: AetherworksField
var progress: PlayerProgress
var runs: Array[LaserRun] = []
var cells: Array[Vector2i] = []
var finishes: Array[int] = [0, 0, 0]      # trips each run was finished this visit (the bot's check)
var catches: Array[int] = [0, 0, 0]


static func build(f: AetherworksField) -> GroundsRuns:
	var g := GroundsRuns.new()
	g.name = "GroundsRuns"
	g.field = f
	f.add_child(g)
	g._build()
	return g


## The run `i` as the field's map states it: start cell, yaw, and the corridor's local frame.
static func yaw_for(head: Vector2i) -> float:
	return atan2(float(-head.y), float(head.x))


## Sets a gate's phase so a runner at PACE_RUN meets it GATE_MID s into its dead window (a green wave).
static func phase_gate(run: LaserRun, g: LaserHazard) -> void:
	var arrive := (g.position.x - run.plate_x()) / LaserRun.PACE_RUN
	var mid := maxf(0.05, minf(GATE_MID, g.gate_dead() - LaserRun.PACE_CROSS - 0.1))
	g.phase_offset = fposmod(mid - arrive, g.gate_period())


## The corridor of run `i` (by id), turned the way it runs and filled by that district's kit. Local space: x along it.
static func make_run(i: int, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> LaserRun:
	var r := LaserRun.new()
	r.run_id = IDS[i]
	r.title = TITLES[i]
	r.district = i
	r.length = LENGTH
	r.width = WIDTH
	r.mode = p_mode
	r.overload = p_overload
	r.grades = GRADES[i]
	r.rotation.y = yaw_for(HEADS[i])
	var gate := func(x: float) -> void:
		phase_gate(r, r.add_gate(x))
	match i:
		0:   # Gardens: coolant vents between the gates; the gaps stay under the Chill's jump reach
			gate.call(14.0)
			gate.call(19.0)
			r.add_floor(FloorHazard.Kind.COOLANT, 24.5, 3.0)
			r.add_low_sweeper(29.5, 0.0)
			r.add_floor(FloorHazard.Kind.COOLANT, 37.0, 2.6, -1.3, 1.4)   # weave: a vent in one half, then the other
			r.add_floor(FloorHazard.Kind.COOLANT, 43.0, 2.6, 1.3, 1.4)
			gate.call(50.0)
			r.add_low_sweeper(56.0, PI)
		1:   # Test Range: a tripwire between the gates speeds the wall up
			gate.call(14.0)
			var w := LaserHazard.tripwire(Vector3(18.0, 0, -WIDTH * 0.5), PI * 0.5, WIDTH)
			r._add_laser(w)
			w.tripped.connect(func(_p): r.boost())
			gate.call(23.0)
			r.add_low_sweeper(28.5, 0.0)
			gate.call(36.0)
			var w2 := LaserHazard.tripwire(Vector3(41.0, 0, -WIDTH * 0.5), PI * 0.5, WIDTH)
			r._add_laser(w2)
			w2.tripped.connect(func(_p): r.boost())
			r.add_slide_bar(48.0, 6.0)
			gate.call(56.0)
		2:   # Reactor Yard: a belt with you, a gate, shock grating, a belt against you, then two half gates
			r.add_conveyor(13.0, 18.0, true)
			gate.call(19.5)
			r.add_floor(FloorHazard.Kind.SHOCK, 23.0, 3.0)
			r.add_conveyor(27.0, 31.0, false)
			phase_gate(r, r.add_half_gate(37.0, -1))
			phase_gate(r, r.add_half_gate(43.0, 1))
			r.add_conveyor(47.0, 52.0, true)
			gate.call(56.0)
	return r


func _build() -> void:
	cells = field.layout.find("r")
	cells.sort_custom(func(a, b): return a.x < b.x)   # west to east = Gardens, Range, Yard (find() lists by row)
	for i in mini(cells.size(), IDS.size()):
		var r := make_run(i, field.mode)
		r.walls = true
		r.spawner = func(kinds: Array, spots: Array) -> Array:
			var out: Array = []
			for k in kinds.size():
				out.append_array(field._pack(spots[k], [kinds[k]], "never"))
			return out
		var head: Vector2i = HEADS[i]
		var c := field.layout.center_v(cells[i]) - Vector3(head.x, 0, head.y) * EDGE
		# The walkable floor is flat at 0; `height_at` is the rock mesh tucked under it (-1.3 on open ground), so until
		# step 647 every run stood 1.3 m underground: its lasers, vents, start plate and console.
		r.position = Vector3(c.x, maxf(field.height_at(c.x, c.z), 0.0), c.z)
		field.add_child(r)
		runs.append(r)
		var idx := i
		r.finished.connect(func(grade, secs): _on_finished(idx, grade, secs))
		# keep the dressing and the packs' ground clear of the corridor and its approach
		for s in range(0, int(LENGTH) + 6, 4):
			field._keep.append(WorldPos.xform(r) * Vector3(float(s) - 3.0, 0, 0))
	if field.puzzles != null:
		_hook_relays(field.puzzles)


## The relays stand after the puzzles are built (GroundsPuzzles builds last); the run goes dark when its relay is lit.
func _hook_relays(gp: GroundsPuzzles) -> void:
	for i in mini(runs.size(), gp.relays.size()):
		var idx := i
		gp.relays[i].lit.connect(func(_r): light(idx))


func light(i: int) -> void:
	var r := runs[i]
	r.lit = true
	if r.state == LaserRun.State.RUNNING:
		return
	r.reset()


## Loads the saved records (called by the host once `progress` is known).
func load_progress(p: PlayerProgress) -> void:
	progress = p
	for i in runs.size():
		runs[i].best = float(p.laser_run_best.get(String(IDS[i]), 0.0))


func _on_finished(i: int, grade: int, secs: float) -> void:
	var r := runs[i]
	finishes[i] += 1
	catches[i] += r.catches
	var rec := {"record": false, "first_gold": false}
	if progress != null:
		rec = LaserRun.record(progress, IDS[i], grade, secs)
	var pay := r.take_pay()
	if not pay.is_empty() and (pay.shards > 0 or pay.gold > 0):
		field.event_reward.emit(pay.shards, pay.gold, r.to_global(Vector3(r.console_x() - 2.0, 0.5, 0)))
	if rec.record:
		r.best = secs
	if rec.first_gold:
		first_gold.emit(i, r.to_global(Vector3(r.console_x() - 2.5, 0.5, 0)))
	run_done.emit(i, grade, secs)


## The HUD timer line of whichever run is on ("" if none).
func timer_text() -> String:
	for r in runs:
		var t := r.timer_text()
		if t != "":
			return t
	return ""


# --- The bot (tests/smoke_arena.gd) -----------------------------------------------------------
## World spots along run `i`: the plate, then a line down the corridor to the console.
func bot_points(i: int) -> Array:
	var r := runs[i]
	var out: Array = []
	var x := r.plate_x()
	while x < r.console_x() - 1.5:
		out.append(_world(r, Vector3(x, 0, 0)))
		x += 5.0
	out.append(_world(r, Vector3(r.console_x() - 1.2, 0, 0)))
	return out


## `at` in the run's own space, in the world (a field built outside the tree has only its transform).
func _world(r: LaserRun, at: Vector3) -> Vector3:
	return r.to_global(at) if r.is_inside_tree() else r.transform * at


## Where the bot stands to use the plate (before it): just outside the shutter, in line with the corridor.
func bot_entry(i: int) -> Vector3:
	return _world(runs[i], Vector3(-2.5, 0, 0))


## Is world point `p` in or just at the mouth of a corridor (`margin` m round it)? The bot walks straight there.
func near_corridor(p: Vector3, margin: float = 3.5) -> bool:
	for r in runs:
		var l := r.to_local(p)
		if l.x > -margin and l.x < r.length + margin and absf(l.z) < r.width * 0.5 + margin * 0.5:
			return true
	return false
