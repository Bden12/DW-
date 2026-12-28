class_name GroundsRuns
extends Node
## The Aetherworks Grounds' three laser runs (plan row R3-23, step 300; PLAN-region3 "Laser runs"; GDD 14): one corridor
## on the route in each district, a `LaserRun` that ends beside the district's relay.
##   Gardens      coolant: two phased gates, a coolant vent, a low sweeper (gaps stay under the Chill reach).
##   Test Range   tripwires: a tripwire inside the run speeds the purge wall up 20% for 3 s (no alarm pip).
##   Reactor Yard conveyors (one with you, one against) and a shock grating.
## The map marks each run's start cell with `r` (the shutter sits on that cell's entry edge); HEADS gives the way the
## corridor runs. Open ground, so each run builds its own walls. Once the district's relay is lit the corridor sits dark
## and safe (`lit`) and its plate offers a re-run for a grade. Pay is once per trip; the best time and the first Gold
## are saved through `LaserRun.record` (PlayerProgress), which the host (TestArena._wire_grounds) hands in.
signal run_done(index: int, grade: int, seconds: float)
signal first_gold(index: int, at: Vector3)

const LENGTH := 34.0
const WIDTH := 4.0
## The run ids and titles, in the order of the relays (AetherworksField districts) and the `r` cells (west to east).
const IDS: Array[StringName] = [&"aw_gardens", &"aw_range", &"aw_yard"]
const TITLES := ["Gardens purge run", "Test Range purge run", "Reactor Yard purge run"]
## Which way each corridor runs from its start cell: a corridor's local +x as a world direction.
const HEADS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]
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


## The corridor of run `i` (by id), filled by that district's kit. Local space: x along the run.
static func make_run(i: int, p_mode: Enums.Mode = Enums.Mode.NORMAL, p_overload: int = 0) -> LaserRun:
	var r := LaserRun.new()
	r.run_id = IDS[i]
	r.title = TITLES[i]
	r.length = LENGTH
	r.width = WIDTH
	r.mode = p_mode
	r.overload = p_overload
	var gates: Array = []
	match i:
		0:   # Gardens: coolant vents between the gates; the gaps stay under the Chill's jump reach
			gates = [14.0, 19.0]
			r.add_obstacle(24.5, &"coolant", 0.3, Vector2(22.5, 26.5))
			r.add_low_sweeper(29.5, 0.0)
		1:   # Test Range: a tripwire between the gates speeds the wall up
			gates = [14.0, 23.0]
			r.add_low_sweeper(28.5, 0.0)
		2:   # Reactor Yard: a belt with you, a gate, shock grating, a belt against you
			gates = [19.5]
			r.add_obstacle(23.0, &"shock", 0.3, Vector2(22.0, 26.0))
	for x in gates:
		phase_gate(r, r.add_gate(x))
	match i:
		0:
			var v := FloorHazard.make(FloorHazard.Kind.COOLANT, Vector3(24.5, 0, 0), Vector2(3.0, WIDTH), 0.0, p_mode, p_overload)
			v.tag = r.tag()
			r.add_child(v)
			r.floors.append(v)
		1:
			var w := LaserHazard.tripwire(Vector3(18.0, 0, -WIDTH * 0.5), PI * 0.5, WIDTH)
			w.tag = r.tag()
			w.active = false
			r.add_child(w)
			r.lasers.append(w)
			w.tripped.connect(func(_p): r.boost())
		2:
			r.add_conveyor(13.0, 18.0, true)
			var s := FloorHazard.make(FloorHazard.Kind.SHOCK, Vector3(23.0, 0, 0), Vector2(3.0, WIDTH), 0.0, p_mode, p_overload)
			s.tag = r.tag()
			r.add_child(s)
			r.floors.append(s)
			r.add_conveyor(27.0, 31.0, false)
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
		r.position = Vector3(c.x, field.height_at(c.x, c.z), c.z)
		r.rotation.y = yaw_for(head)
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
