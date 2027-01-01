extends SceneTree
## The Gloam Matriarch measured (step 577): her frame times, or how long she leaves you with nothing to answer.
##   frames  - goes through her whole fight move by move, twice (`#2` = the second time in one run), and prints the worst frames of each and
##             what was built in them (render pipelines compiled, nodes added). Needs a window and the real GPU:
##               FRESH=1 tools/sh/render.sh matriarch_lab frames        (frames capped at 60 a second: look for spikes, not the average)
##   hurt    - the pace run, with a player who reads the floor: 0.3 s after a mark shows they walk out of it (never jump, never guard), keep off
##             gloom, and light it when two pools have joined. Prints what she takes off them in full health bars a minute.
##   pace    - lets her fight on by herself, each phase on Normal and Hard, against a player who can't die and keeps walking round her, and
##             prints the seconds between her threats (a red mark, a wave, a snare or her wake appearing) and the dead air: no threat and no opening. No window needed:
##               $GODOT --headless --fixed-fps 60 --path . --script res://tools/matriarch_lab.gd -- pace [secs=120]
## Starts as screenshot_matriarch does: the Hollow's entry fixture in a scratch save, never the player's own.

## [name, phase it needs (0: whatever it is), what starts it, seconds watched]
const SCRIPT_MOVES := [
	["idle", 1, "", 3.0], ["leap, flop, wave", 1, "_croak", 6.5], ["tongue, lodged", 1, "_aim_tongue", 4.0], ["bite", 1, "_aim_bite", 3.5],
	["fans", 1, "_spew_fans", 4.0], ["rings", 1, "_spew_rings", 5.0], ["brood call", 1, "_brood_call", 5.0], ["feast", 1, "_begin_feast", 4.0], ["pillar crushed", 1, "PILLAR", 8.0],
	["topple", 1, "_topple", 5.5], ["sac burst", 1, "_burst_sac", 2.5],
	["phase 2: the mere", 2, "PHASE", 3.5], ["spores", 2, "SPORES", 4.0], ["rain", 2, "_rain", 5.0], ["flood", 2, "_begin_flood", 21.0],
	["spiral", 2, "_spew_spiral", 7.0], ["hunt, eruption", 2, "_begin_hunt", 10.0], ["phase 3: the tide", 3, "PHASE", 3.5], ["root line", 3, "_root_slam", 4.0], ["spiral of three", 3, "_spew_spiral", 8.5], ["web of six burns", 3, "BLAZE", 5.0],
	["frenzy of three", 3, "_croak", 13.0]]

const SHOT_NEAR := 2.0
const SHOT_SOON := 1.5
var shot_on := false
var arena: Node
var mode := "frames"
var secs := 120.0
var gm   # GloamMatriarch: untyped, she is freed when she dies
var frames := 0
var time := 0.0
var entered := false
var last_us := 0
var rows := []
var cur := {}
var step := -1
var lap := 0
var step_t := 0.0
var _pipes := 0
var _nodes := 0
# pace
var runs := []
var run_i := -1
var seen := {}
var marks := []
var clock := 0.0
var orbit := 0.0
var hunting := false
var open_s := 0.0
var dead := 0.0
var dead_run := 0.0
var dead_max := 0.0
var dead_by := {}   # her stage -> s of it
var threat_till := 0.0   # when the last of the threats seen so far is over (step 711: a short late mark hid a long early one)
var lost := 0.0
var took := {}   # what took it: {source: [times, share of max HP]}


func _initialize() -> void:
	var only := -1
	var one_phase := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):   # one mode: 0 Normal, 1 Hard
			only = int(a.substr(5))
		if a.begins_with("phase="):   # and one phase
			one_phase = int(a.substr(6))
		if a in ["frames", "pace", "hurt"]:
			mode = a
		elif a.begins_with("secs="):
			secs = float(a.substr(5))
	if mode != "frames":
		for m in [Enums.Mode.NORMAL, Enums.Mode.HARD]:
			for p in [1, 2, 3]:
				if (only < 0 or only == m) and (one_phase == 0 or one_phase == p):
					runs.append([m, p])
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 60
	var scratch := "user://matriarch_lab_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("gloamfen").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


func _compiled() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


func _process(delta: float) -> bool:
	var us := Time.get_ticks_usec()
	var ms := (us - last_us) / 1000.0
	last_us = us
	frames += 1
	time += delta
	var player: PlayerController = arena.player
	if player == null:
		return time > 90.0
	if mode == "hurt" and not player.damaged.is_connected(_took):
		player.damaged.connect(_took)
	if gm != null and mode == "hurt" and not gm.flood_live:
		lost += maxf(player.max_hp - player.hp, 0.0) / player.max_hp
	player.hp = player.max_hp
	if not entered:
		if frames < 3:
			return false
		arena.travel_to_region(player, RegionDef.by_key("gloamfen").id)
		arena.enter_dungeon(player)
		entered = arena.dungeon is BlightrootHollow
		frames = 0
		return time > 90.0
	var d := arena.dungeon as BlightrootHollow
	if d == null:
		return time > 90.0
	var c: Vector3 = d.layout.room_center("M")
	if frames == 180:   # the dungeon has loaded and settled: step in, the gates seal, she comes
		player.global_position = c + Vector3(1.5, 0.1, 8.0)
		player.snap_visual()
		_open("entrance")
	if mode == "frames" and frames == 20:
		_open("the way in (warm-up)")
	if mode == "frames" and frames > 20:
		_note(ms)
	if gm == null and step < 0:
		for e in get_nodes_in_group(d.matriarch_room.group_name()):
			if e is GloamMatriarch:
				gm = e
				print("lab: she is here at frame %d" % frames)
				step_t = 0.0
		return time > 90.0
	step_t += delta
	return _frames(player, c) if mode == "frames" else _pace(delta, player, c)


# --- Frames ---------------------------------------------------------------------------------------------

func _open(name: String) -> void:
	if not cur.is_empty():
		rows.append(cur)
	cur = {"name": name, "ms": [], "worst": []}
	_pipes = _compiled()
	_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


func _note(ms: float) -> void:
	if cur.is_empty():
		return
	var pipes := _compiled()
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	cur.ms.append(ms)
	cur.worst.append([ms, pipes - _pipes, nodes - _nodes, cur.ms.size(),
		GloamMatriarch.Stage.keys()[gm.stage] if is_instance_valid(gm) else "-"])
	if pipes - _pipes >= 10:   # something drawn with shaders nobody had made yet: say what it is made of
		for n in arena.dungeon.get_children().slice(-3) + arena.player.get_children().slice(-3):
			print("  NEW? ", n, " ", n.find_children("*", "", true, false).slice(0, 14).map(func(k): return "%s %s" % [k.name, k.get_class()]))
	if ms > 28.0:   # what it was doing: the likeliest cause is the thing that just appeared
		var kids: Array = arena.dungeon.get_children().slice(-6).map(func(n): return n.name if n.get_script() == null else n.get_script().get_global_name())
		print("SPIKE %.0f ms in %s f%d: %s; frogs %d, player %s" % [ms, cur.name, cur.ms.size(), kids, gm.frogs_alive() if is_instance_valid(gm) else 0,
			arena.player.statuses.active.keys()])
	_pipes = pipes
	_nodes = nodes


func _frames(player: PlayerController, c: Vector3) -> bool:
	if is_instance_valid(gm):
		gm.max_hp = maxf(gm.max_hp, 1.0)
		if gm.stage == GloamMatriarch.Stage.IDLE:
			gm._attack_timer = 99.0
		gm._spore_t = maxf(gm._spore_t, 50.0) if cur.name != "spores" and not cur.name.begins_with("spores") else gm._spore_t
	if step < 0:
		if step_t < 5.0:
			return false
		step = 0
		_begin(player, c)
		return false
	if step >= SCRIPT_MOVES.size():
		if step_t < 6.5:
			return false
		_open("-")
		_report()
		return true
	if step_t < float(SCRIPT_MOVES[step][3]):
		return false
	step += 1
	if step >= SCRIPT_MOVES.size():
		if lap == 0:
			lap = 1
			step = 0
			_back_to_one()
		else:
			step_t = 0.0
			_open("death")
			gm.hp = 0.0
			gm._on_died()
			return false
	_begin(player, c)
	return false


func _back_to_one() -> void:
	gm.clear_arena()
	gm.phase = 1
	gm.hp = gm.max_hp
	gm.sac_broken = false
	gm.sac_hp = gm.sac_max
	gm._flood_next = false
	gm._set_mere(1)
	gm._make_gloom()


func _begin(player: PlayerController, c: Vector3) -> void:
	var m: Array = SCRIPT_MOVES[step]
	step_t = 0.0
	gm._chain = false
	gm._chain_n = 0
	gm._hunts_left = 0
	gm._come_back()
	gm.model.visible = true
	gm._enter(GloamMatriarch.Stage.IDLE, 0.0)
	gm.target = player
	var pillar: bool = m[2] == "PILLAR"
	gm.global_position = c if pillar else c + Vector3(0, 0, -5)
	player.global_position = c + (Vector3(1, 0, 1) * (GloamMatriarch.PILLAR_OFFSET + 3.0) if pillar else Vector3(0, 0, 4)) + Vector3(0, 0.1, 0)
	player.snap_visual()
	_open(m[0] + ("  #2" if lap == 1 else ""))
	match m[2]:
		"":
			pass
		"PHASE":
			gm.hp = gm.max_hp * (0.5 if m[1] == 2 else 0.2)
		"BLAZE":   # with her in it
			gm.global_position = c + Vector3(0, 0, -2)
			for q in [[0, -2, 3.0], [5, 1, 2.0], [-5, 1, 2.0], [5, -6, 1.6], [-4.5, -6, 1.6], [0, 5, 2.0]]:
				gm._gm_pool(c + Vector3(q[0], 0, q[1]), q[2], 60.0)
			for i in 240:
				gm.gloom.advance(0.05, [])
			create_timer(0.5).timeout.connect(func(): gm.gloom.ignite_in(c + Vector3(0, 0, -2), 1.0))
		"SPORES":
			gm._spore_t = 0.05
		"PILLAR":
			gm._aim_tongue()
			create_timer(0.3).timeout.connect(func(): player.global_position = c + Vector3(9, 0.1, -3))
		_:
			gm.call(m[2])


func _report() -> void:
	print("lab: worst frames in ms (pipelines compiled in it, nodes added in it, frame number, her stage)")
	for r in rows:
		if r.name == "-" or r.ms.is_empty():
			continue
		var sorted: Array = r.ms.duplicate()
		sorted.sort()
		var w: Array = r.worst.duplicate()
		w.sort_custom(func(a, b): return a[0] > b[0])
		var over: int = r.ms.filter(func(v): return v > 33.0).size()
		var pipes := 0
		for x in r.worst:
			pipes += x[1]
		print("LAB %-26s worst %6.1f  p50 %5.1f  over33 %2d  compiled %3d | %s" % [r.name, w[0][0], sorted[sorted.size() / 2], over, pipes,
			", ".join(w.slice(0, 4).map(func(x): return "%.0f(%d,%+d,f%d,%s)" % x))])


# --- Pace -----------------------------------------------------------------------------------------------

func _pace(delta: float, player: PlayerController, c: Vector3) -> bool:
	clock += delta
	if run_i < 0 or clock > secs:
		if run_i >= 0:
			_pace_report()
		run_i += 1
		if run_i >= runs.size():
			return true
		clock = 0.0
		marks = []
		threat_till = 0.0
		seen = {}
		_back_to_one()
		gm.mode = runs[run_i][0]
		gm.pressure.phase_moves = 99   # no hold: the plain gaps
		gm.phase = runs[run_i][1]
		if gm.phase == 2:
			gm._set_mere(2)
		elif gm.phase == 3:
			gm._raise_tide()
		gm._move_index = 0
		gm._idle(1.0)
	# Nobody dies, the phase holds, and the player keeps moving round her as a careful one would.
	gm.pressure.phase_moves = 99
	gm.hp = gm.max_hp * (float(GloamMatriarch.PHASE_HP[gm.phase - 1]) - 0.02)
	orbit += delta * 0.55
	var at := c + Vector3(sin(orbit), 0, cos(orbit)) * 7.0
	var off := at - player.global_position
	off.y = 0.0
	var go := off.normalized() * minf(off.length(), 6.0 * delta)
	player.global_position += _read(player, go, delta) if mode == "hurt" else go
	for n in gm.get_parent().get_children():
		if n is AttackTelegraph and not n.has_meta(&"no_parry") and not seen.has(n.get_instance_id()):
			seen[n.get_instance_id()] = true
			if n.color != AttackTelegraph.BUFF:
				_mark(n.duration)
	for w in gm._waves:
		if w.t >= -GloamMatriarch.WAVE_SWELL and not w.has("lab"):
			w["lab"] = true
			_mark(2.0)
	for n in gm._venom:   # root snares (each closes a ring of its own)
		if is_instance_valid(n) and n.one_shot and n.kind == FloorHazard.Kind.ROOTS and not seen.has(n.get_instance_id()):
			seen[n.get_instance_id()] = true
			_mark(1.2)
	if gm.stage == GloamMatriarch.Stage.HUNT:   # the wake after you
		if not hunting:
			_mark(0.1)
		_till(0.05)
	hunting = gm.stage == GloamMatriarch.Stage.HUNT
	if gm.flood_live:
		_till(0.05)
	if _shot_near(player):   # a slow shot that will pass within a stride or two (step 711)
		if not shot_on:
			_mark(0.1)
		_till(0.05)
		shot_on = true
	else:
		shot_on = false
	# Dead air: nothing to answer and no opening to use.
	if gm.is_open():
		open_s += delta
	elif clock > threat_till:
		dead += delta
		var doing: String = GloamMatriarch.Stage.keys()[gm.stage]
		dead_by[doing] = float(dead_by.get(doing, 0.0)) + delta
		dead_run += delta
		dead_max = maxf(dead_max, dead_run)
		return false
	dead_run = 0.0
	return false


func _took(who: Combatant, result: Dictionary) -> void:
	if gm == null or gm.flood_live or result.damage <= 0:
		return
	var k: String = "poison" if result.get("dot", false) else "floor" if result.get("hazard", false) else str(result.get("sfx", "")) + " " + GloamMatriarch.Stage.keys()[gm.stage]
	var row: Array = took.get(k, [0, 0.0])
	took[k] = [row[0] + 1, row[1] + float(result.damage) / who.max_hp]


## Where a player who reads the floor goes: on round her while that is clear, straight out of whatever they stand in.
func _read(player: PlayerController, go: Vector3, delta: float) -> Vector3:
	var at := player.global_position
	var g = gm.get("gloom")
	if g != null and g.biggest_web() >= 2 and gm.embers[0].live:
		gm.embers[0].throw(g.world(g.live()[0].p) - gm.embers[0].global_position)
	if not _danger(at):
		for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2]:   # walk round what is in the way
			var way := go.rotated(Vector3.UP, turn)
			if not _danger(at + way.normalized() * 0.6):
				return way
		return Vector3.ZERO
	for reach in [0.6, 1.2, 2.0, 3.0, 4.5, 6.0]:
		for i in 16:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
			if not _danger(at + d * reach):
				return d * 6.0 * delta
	return go


## In a pool or within 0.6 m of one: nobody careful stands on the lip.
func _wet(h: FloorHazard, p: Vector3) -> bool:
	for off in [Vector2.ZERO, Vector2(0.6, 0), Vector2(-0.6, 0), Vector2(0, 0.6), Vector2(0, -0.6)]:
		if h.covers(Vector3(p.x + off.x, 0.0, p.z + off.y)):
			return true
	return false


func _danger(p: Vector3) -> bool:
	for g in get_nodes_in_group(&"gloam_shots"):   # clear of every shot for the next half second
		for s in g.seen():
			var off: Vector2 = s.at - Vector2(p.x, p.z)
			var v: Vector2 = s.vel
			if s.wait < 0.3 and (off + v * clampf(-off.dot(v) / maxf(v.length_squared(), 0.01), 0.0, minf(float(s.left), 0.5))).length() < 1.1:
				return true
	for n in gm.get_parent().get_children():
		if n is AttackTelegraph and n.color != AttackTelegraph.BUFF and n._t > 0.3 and n.radius < 12.0:
			var o: Vector3 = n.global_position
			match n.shape:
				AttackTelegraph.Shape.CIRCLE:
					if AttackTelegraph.point_in_circle(p, o, n.radius, 0.5):
						return true
				AttackTelegraph.Shape.LINE:
					if AttackTelegraph.point_in_line(p, o, n.direction, n.length, n.width, 0.5):
						return true
				AttackTelegraph.Shape.CONE:
					if AttackTelegraph.point_in_cone(p, o, n.direction, n.radius, n.angle_degrees, 0.5):
						return true
		elif n is FloorHazard and n.active and n.kind in [FloorHazard.Kind.TOXIC, FloorHazard.Kind.POISON] and _wet(n, p):
			return true
	var c: Vector3 = gm.center
	return maxf(absf(p.x - c.x), absf(p.z - c.z)) > GloamMatriarch.ARENA_HALF - 1.0


## A threat begins now and is over `lasts` s later. Marks that appear together (a rain's circles) are one threat.
func _till(more: float) -> void:
	threat_till = maxf(threat_till, clock + more)


## A shot that is out (or budding) and will pass within SHOT_NEAR of where the player stands, soon.
func _shot_near(player: PlayerController) -> bool:
	for g in get_nodes_in_group(&"gloam_shots"):
		for s in g.seen():
			var off: Vector2 = s.at - Vector2(player.global_position.x, player.global_position.z)
			var v: Vector2 = s.vel
			var t := clampf(-off.dot(v) / maxf(v.length_squared(), 0.01), 0.0, minf(float(s.left), SHOT_SOON))
			if s.wait <= SHOT_SOON and (off + v * t).length() < SHOT_NEAR:
				return true
	return false


func _mark(lasts: float) -> void:
	_till(lasts)
	if not marks.is_empty() and clock - float(marks[-1][0]) < 0.25:
		marks[-1][1] = maxf(marks[-1][1], clock + lasts)
		return
	marks.append([clock, clock + lasts])


func _pace_report() -> void:
	var gaps := []
	for i in range(1, marks.size()):
		gaps.append(marks[i][0] - marks[i - 1][0])
	gaps.sort()
	print("PACE %s phase %d: %3d threats, one every %.1f s (median gap %.1f); open to you %d%% of the time; dead air %d%%, %.1f s at the longest" % [
		Enums.MODE_NAMES[runs[run_i][0]], runs[run_i][1], marks.size(), secs / maxf(marks.size(), 1.0),
		gaps[gaps.size() / 2] if not gaps.is_empty() else 0.0, roundi(100.0 * open_s / secs), roundi(100.0 * dead / secs), dead_max])
	print("  dead air by what she was doing, s: ", dead_by)
	dead_by = {}
	if mode == "hurt":
		print("HURT %s phase %d: %.2f health bars a minute" % [Enums.MODE_NAMES[runs[run_i][0]], runs[run_i][1], lost * 60.0 / secs])
		var by := took.keys()
		by.sort_custom(func(a, b): return took[a][1] > took[b][1])
		print("  by source, bars a minute (times): ", ", ".join(by.slice(0, 9).map(func(k): return "%s %.2f (%d)" % [k, took[k][1] * 60.0 / secs, took[k][0]])))
	took.clear()
	lost = 0.0
	open_s = 0.0
	dead = 0.0
	dead_run = 0.0
	dead_max = 0.0
