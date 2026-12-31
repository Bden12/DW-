extends SceneTree
## The Spire Leviathan's first uses (step 645, after tools/matriarch_lab.gd's `frames`): her spawn and every move, twice, with each one's
## worst frames and the render pipelines built in it. `#2` is the second time in one run.
##   FRESH=1 tools/sh/render.sh leviathan_lab     (a window: pipelines; FRESH=1 starts without the shader cache on disk)
##   ... -- sparse   without a GPU: one frame in eight drawn, one lap, for the pipeline counts
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/leviathan_lab.gd     (CPU time alone: meaningful without a GPU)
## Starts from tests/fixtures/spire_entry.json in a scratch save.

## [name, phase, what starts it, seconds watched]
const MOVES := [
	["idle", 1, "", 2.0], ["snap", 1, "_snap", 2.0], ["sweep", 1, "_tide_sweep", 2.0], ["volley", 1, "_brine_volley", 3.0],
	["pipe beam", 1, "PIPE", 3.0], ["lunge, strand", 1, "_rear", 5.0], ["phase 2 roar", 2, "PHASE", 4.0], ["bolts", 2, "_chain_lightning", 3.0],
	["geyser chase", 2, "_geyser_chase", 4.0], ["storm", 2, "_lightning", 6.0], ["tornado", 2, "_summon_tornado", 3.0],
	["pup", 2, "PUP", 4.0], ["phase 3: water", 3, "PHASE", 4.0], ["tide cross", 3, "_tide_cross", 4.0], ["crown breaks", 3, "_break_crown", 3.0],
	["topple", 3, "_topple", 4.0], ["death", 3, "DIE", 5.0]]

var arena: Node
var lv   # SpireLeviathan: untyped, she is freed when she dies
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
var window := false
var sparse := false


func _initialize() -> void:
	window = DisplayServer.get_name() != "headless"
	sparse = "sparse" in OS.get_cmdline_user_args()
	if window:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 60
	var scratch := "user://leviathan_lab_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress("res://tests/fixtures/spire_entry.json"), scratch)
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
		return false
	if sparse:   # no GPU: draw one frame in eight (pipelines are only built on drawn frames), and watch one lap
		RenderingServer.render_loop_enabled = frames % 8 == 0 or (entered and frames < 180)   # the way in is drawn whole: a warm-up shows each piece for three frames
	player.hp = player.max_hp
	player.statuses.active.clear()
	if not entered:
		if frames < 3:
			return false
		arena.travel_to_region(player, RegionDef.by_key("saltmere").id)
		arena.enter_dungeon(player)
		entered = arena.dungeon is DrownedSpire
		frames = 0
		return false
	var d := arena.dungeon as DrownedSpire
	var c: Vector3 = d.layout.room_center("L")
	if frames == 20:
		_open("the way in (warm-up)")
	if frames == 180:
		_open("entrance")
		player.global_position = c + Vector3(1.5, 0.1, 9.0)
		player.snap_visual()
	if frames > 20:
		_note(ms)
	if lv == null:
		for e in get_nodes_in_group("enemies"):
			if e is SpireLeviathan:
				lv = e
				step_t = 0.0
		if lv == null and frames > 900:
			print("lab: she never came")
			return true
		if lv == null:
			for e in d.get_children():
				if e is SpireLeviathan:
					lv = e
					step_t = 0.0
		return false
	step_t += delta
	if is_instance_valid(lv) and not lv.is_dead():
		# Nothing of her own starts: each row is one move.
		lv._attack_timer = 99.0
		lv._pipe_t = 99.0
		lv._lightning_cd = 99.0
		lv.hp = maxf(lv.hp, lv.max_hp * 0.3)
	if step < 0:
		if step_t < 6.0:
			return false
		step = 0
		_begin(player, c)
		return false
	if step_t < float(MOVES[step][3]):
		return false
	step += 1
	if step == MOVES.size() - 1 and lap == 0 and not sparse:   # a second lap before she dies
		lap = 1
		step = 0
		lv.phase = 1
		lv.crown_broken = false
		lv._enter(SpireLeviathan.Stage.SURFACED, 0.0)
	if step >= MOVES.size():
		_open("-")
		return true
	_begin(player, c)
	return false


func _begin(player: PlayerController, c: Vector3) -> void:
	var m: Array = MOVES[step]
	step_t = 0.0
	_open("%s%s" % [m[0], " #2" if lap == 1 else ""])
	if not is_instance_valid(lv):
		return
	lv.phase = int(m[1])
	lv.target = player
	player.global_position = lv.global_position + (c - lv.global_position).normalized() * 6.0
	player.global_position.y = 0.1
	player.snap_visual()
	if lv.stage != SpireLeviathan.Stage.SURFACED:
		lv._come_up()
		lv._enter(SpireLeviathan.Stage.SURFACED, 0.0)
		lv._lift_goal = 0.0
	match m[2]:
		"": pass
		"PIPE": lv._pipe_beam(0, SpireLeviathan.pipe_points(lv.obelisk)[0])
		"_rear":
			lv._lunges_left = 1
			lv._rear(false)
		"PHASE":
			lv._roar()
			if int(m[1]) == 3:
				lv._rise_water()
		"PUP":
			lv._pups_spawned = 0
			var keep: float = lv.hp
			lv.hp = lv.max_hp * (1.0 - SpireLeviathan.PUP_STEP)
			lv._check_pups()
			lv.hp = keep
		"DIE":
			lv.hp = 0.0
			lv._on_died()
		_: lv.call(m[2])


func _open(name: String) -> void:
	if not cur.is_empty():
		rows.append(cur)
		_row(cur)   # as it goes: a software renderer's run can be long
	cur = {"name": name, "ms": [], "pipes": 0}
	_pipes = _compiled()


func _note(ms: float) -> void:
	if cur.is_empty():
		return
	var pipes := _compiled()
	cur.ms.append(ms)
	cur.pipes += pipes - _pipes
	_pipes = pipes


func _row(r: Dictionary) -> void:
	var a: Array = r.ms.duplicate()
	if a.size() < 2:
		return
	a.sort()
	print("%-24s median %7.1f  worst %7.1f  2nd %7.1f  pipelines %d" % [r.name, a[a.size() / 2], a[-1], a[-2], r.pipes])
