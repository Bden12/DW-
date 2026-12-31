extends SceneTree
## Step 647: pictures of the Grounds' laser runs and the Cold Core from the game camera.
##   tools/sh/render.sh laser_run_shot <out prefix>
## Saves <prefix>_arch.png, _arch_range.png and _arch_yard.png (the entries), _garden.png, _range.png, _yard.png (mid-run), _back.png (the Yard's run
## from its far end), _core1.png and _core2.png (the Cold Core as laps 1 and 2 begin).

var arena: Node
var prefix := "user://runs"
var frames := 0
var shot := 0
var t := 0
const SHOTS := ["arch", "arch_range", "arch_yard", "garden", "range", "yard", "back", "core1", "core2"]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		prefix = a[0]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	arena.forced_field_hunt = 0
	arena.forced_field_events = ["", "", "", ""]
	arena.rng.seed = 4
	root.add_child(arena)


func _physics_process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	if player == null:
		return false
	if frames == 3:
		var def := RegionDef.by_id(AetherworksField.ID)
		if def.unlock_after != &"":
			arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}
		arena.travel_to_region(player, AetherworksField.ID)
	if frames < 30 or not (arena.field is AetherworksField) or arena.zone != "field":
		return frames > 900
	for e in get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.visible = false
	player.hp = player.max_hp
	var runs: Array = (arena.field as AetherworksField).runs.runs
	var what: String = SHOTS[shot]
	t += 1
	match what:
		"arch", "arch_range", "arch_yard":
			if t == 1:
				_put(player, runs[["arch", "arch_range", "arch_yard"].find(what)].to_global(Vector3(-2.5, 0.1, 0.3)))
		"garden", "range", "yard":
			var r: LaserRun = runs[["garden", "range", "yard"].find(what)]
			var x: float = {"garden": 34.0, "range": 43.0, "yard": 34.0}[what]
			if t == 1:
				for other in runs:
					other.reset()
				r.start()
				r.set_physics_process(false)
				r.wall_x = x - 6.0
				_put(player, r.to_global(Vector3(x, 0.1, 0.4)))
			r.elapsed = 4.2
			_put(player, r.to_global(Vector3(x, 0.1, 0.4)))
			if t == 70:
				r.set_physics_process(true)
		"back":
			if t == 1:
				for r in runs:
					r.reset()
				_put(player, runs[2].to_global(Vector3(runs[2].length + 3.5, 0.1, 0)))
		"core1", "core2":
			var o: OrdealColdCore = arena.field.ordeal
			if t == 1:
				for r in runs:
					r.reset()
				_put(player, o.global_position + Vector3(0, 0.1, 3.0))
			if t == 5:
				arena.enter_ordeal(player, false)
			if t == 40 and what == "core2":
				o.lap = 1
				o._set_lap(1)
			if o.state == Ordeal.State.RUN:
				o.left = o.limit
				for f in o.fences:
					f.set_active(f.low)
	var wait := 150 if what.begins_with("core") else 80
	if t >= wait:
		root.get_texture().get_image().save_png("%s_%s.png" % [prefix, what])
		print("saved ", what)
		if what == "core1":
			shot += 1
			t = 39   # the same try, on to lap 2
		else:
			shot += 1
			t = 0
		if shot >= SHOTS.size():
			quit(0)
	return false


func _put(player: PlayerController, at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.snap_visual()
