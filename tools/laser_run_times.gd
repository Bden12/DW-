extends SceneTree
## Step 647: plays each Grounds laser run for real (the field, the physics, the move and jump buttons) and prints the
## time from the plate to the kill switch, the wall's catches and the beams' hits, for the grade times.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/laser_run_times.gd -- [style=careful|rush] [mode=0]
## careful: waits short of a gate, vent or grating that would catch it, steps round half gates, jumps low beams.
## rush: never waits or steps round; only jumps.

var arena: Node
var style := "careful"
var mode := 0
var frames := 0
var run_i := 0
var run: LaserRun
var t_run := 0.0
var hits := 0
var last_hp := 0.0
var jump_t := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv[0] == "style":
			style = kv[1]
		elif kv[0] == "mode":
			mode = int(kv[1])
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	arena.forced_field_events = ["", "", "", ""]
	arena.rng.seed = 4
	root.add_child(arena)
	physics_frame.connect(_step)


func _physics_process(_delta: float) -> bool:
	return false


func _step() -> void:
	var delta := 1.0 / Engine.physics_ticks_per_second
	frames += 1
	var player: PlayerController = arena.player
	if player == null:
		return
	if frames == 3:
		arena.mode = mode as Enums.Mode
		var def := RegionDef.by_id(AetherworksField.ID)
		if def.unlock_after != &"":
			arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(player, AetherworksField.ID)
		return
	if frames < 30:
		return
	if not (arena.field is AetherworksField) or arena.zone != "field":
		if frames > 600:
			print("could not reach the Grounds (zone %s)" % arena.zone)
			quit(1)
		return
	for e in get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.global_position.y = -200.0
	var runs: Array = (arena.field as AetherworksField).runs.runs
	if run == null:
		if run_i >= runs.size():
			quit(0)
			return
		run = runs[run_i]
		player.max_hp = 100000.0
		player.hp = player.max_hp
		player.global_position = run.to_global(Vector3(run.plate_x(), 0.1, 0))
		player.velocity = Vector3.ZERO
		arena.rig.yaw = 0.0
		arena.rig.rotation.y = 0.0
		t_run = 0.0
		hits = 0
		last_hp = player.hp
		run.start()
		return
	t_run += delta
	if player.hp < last_hp - 1.0:
		hits += 1
	player.hp = player.max_hp
	player.statuses.clear_debuffs(true)
	last_hp = player.hp
	var at := run.to_local(player.global_position)
	if at.x >= run.console_x() - 1.6 or t_run > 90.0:
		_release(player)
		run.kill_switch()
		var wall_at := (run.console_x() - (run.plate_x() - Tuning.LASER_RUN_WALL_GAP)) / Tuning.LASER_RUN_WALL_SPEED
		print("%s [%s, mode %d]: %.2f s, caught %d, beam/floor hits %d (pace %.2f s, wall at the console %.2f s, x reached %.1f)" % [
			run.title, style, mode, run.elapsed, run.catches, hits - run.catches, run.pace_time(), wall_at, at.x])
		run = null
		run_i += 1
		return
	var move := Vector2(1.0, 0.0)
	var want_z := 0.0
	var careful := style == "careful"
	var jump := false
	for l in run.lasers:
		if not l.active:
			continue
		var lx: float = l.position.x
		var ahead: float = lx - at.x
		if l.kind == LaserHazard.Kind.GATE:
			var half: bool = l.length < run.width * 0.75
			if half:
				if careful and ahead > -0.8 and ahead < 6.0:
					want_z = 1.3 if l.position.z < -run.width * 0.25 else -1.3
			elif careful and ahead > 0.6 and ahead < 1.8:
				var c := fmod(l._t + l.phase_offset, l.gate_period())
				var arrive: float = c + (ahead + 0.6) / LaserRun.PACE_RUN
				if not (arrive < l.gate_dead() + LaserHazard.GATE_WARN - 0.05 or c >= l.gate_period() - 0.05):
					move.x = 0.0
		elif l.low or l.kind == LaserHazard.Kind.TRIPWIRE:
			var pose: Dictionary = l.pose_at(l._t + 0.16)
			if pose.live or l.kind == LaserHazard.Kind.TRIPWIRE:
				for b in pose.beams:
					var g := Vector2(player.global_position.x, player.global_position.z)
					var ahead_dir := run.global_transform.basis.x
					var probe := g + Vector2(ahead_dir.x, ahead_dir.z) * 0.9
					if LaserHazard._seg_dist(probe, b.a, b.b) < 0.55 or LaserHazard._seg_dist(g, b.a, b.b) < 0.7:
						jump = true
	for f in run.floors:
		if f.kind == FloorHazard.Kind.CONVEYOR or not careful:
			continue
		var fx: float = f.position.x
		var ahead: float = fx - at.x
		if f.kind == FloorHazard.Kind.COOLANT and absf(f.position.z) > 0.5:
			if ahead > -1.8 and ahead < 5.0:
				want_z = -signf(f.position.z) * 1.4
			continue
		var reach := FloorHazard.GEYSER_RADIUS if f.kind == FloorHazard.Kind.COOLANT else 1.5
		if ahead > reach - 0.2 and ahead < reach + 0.9:
			var bad := false
			if f.kind == FloorHazard.Kind.COOLANT:
				var left: float = f.geyser_period() - f._clock()
				bad = left < (2.0 * reach + 1.0) / LaserRun.PACE_RUN
			else:
				bad = f.phase() != FloorHazard.Phase.OFF or f.shock_off() - f._clock() < (2.0 * reach + 0.8) / LaserRun.PACE_RUN
			if bad:
				move.x = 0.0
	move.y = clampf((want_z - at.z) * 1.6, -1.0, 1.0)
	var world := run.global_transform.basis * Vector3(move.x, 0, move.y)
	_hold(player, "right", maxf(world.x, 0.0))
	_hold(player, "left", maxf(-world.x, 0.0))
	_hold(player, "down", maxf(world.z, 0.0))
	_hold(player, "up", maxf(-world.z, 0.0))
	jump_t -= delta
	if jump and player.is_on_floor() and jump_t <= 0.0:
		Input.action_press(PlayerInput.action(player.player_id, "jump"))
		jump_t = 0.45
	elif jump_t <= 0.0:
		Input.action_release(PlayerInput.action(player.player_id, "jump"))


func _hold(player: PlayerController, what: String, k: float) -> void:
	var a := PlayerInput.action(player.player_id, what)
	if k > 0.05:
		Input.action_press(a, k)
	else:
		Input.action_release(a)


func _release(player: PlayerController) -> void:
	for w in ["left", "right", "up", "down", "jump"]:
		Input.action_release(PlayerInput.action(player.player_id, w))
