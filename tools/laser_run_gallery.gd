extends SceneTree
## The laser run kit's gallery (plan row R3-22, step 295; GDD 14 "Laser runs"): LaserRun.gallery() set on open
## ground in the Saltmere field, seen from the game camera (step 297: two phased gates).
##   tools/sh/render.sh laser_run_gallery out.png <run|caught|done|wide>
##     run:    mid-run, the purge wall's bars and barred floor band a few metres behind you, the gate warning
##     caught: the wall on you, the throw just begun
##     done:   after the kill switch: beams down, lights out, shutter open
##     wide:   the whole corridor framed from above, mid-run (layout check)
## The gameplay clocks are set and frozen (the run's physics is off); only the looks keep moving.

var arena
var frames := 0
var time := 0.0
var out_path := "user://laser_run_gallery.png"
var pose := "run"
var run: LaserRun


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		pose = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _physics_process(delta: float) -> bool:
	time += delta
	if not is_instance_valid(arena.field) or arena.zone != "field":
		if arena.player and frames == 0:
			arena.travel_to_region(arena.player, SaltmereFlats.ID)
			frames = 1
		if time > 60.0:
			quit(1)
		return false
	frames += 1
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if run == null:
		_place(player)
		return false
	_pose(player)
	if frames == 110:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path, " wall ", run.wall_x, " state ", run.state, " pace ", run.pace_issues(), " lead ", run.pace_lead())
		quit(0)
	return false


func _place(player: PlayerController) -> void:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.visible = false
	run = LaserRun.gallery()
	run.position = _open_spot(player, player.global_position, Rect2(-2, -4, run.length + 4, 8))
	arena.field.add_child(run)
	print("laser run at ", run.position)


func _pose(player: PlayerController) -> void:
	var c := run.position
	if frames == 4:
		run.start()
		run.set_physics_process(false)
		arena.rig.yaw = -PI * 0.5   # look down the corridor (+x)
		if pose == "wide":
			arena.rig.frame_room(c + Vector3(run.length * 0.5, 0, 0), Vector2(run.length, 8) * 0.8)
	if frames < 6:
		return
	var px := 19.5
	match pose:
		"caught":
			px = 16.0
			run.wall_x = 15.6
		"done":
			px = run.console_x() - 1.0
		_:
			run.wall_x = 14.8
	run.elapsed = 4.2
	if pose != "done":
		run.lasers[1]._t = run.lasers[1].gate_dead() + 0.35 - run.lasers[1].phase_offset   # the second gate's warning line
		if pose == "caught" and frames == 100:
			run._catch(player)
	elif frames == 8:
		run.kill_switch()
	if pose != "caught" or frames < 100:
		player.global_position = c + Vector3(px, 0.1, 0.3)
		player.velocity = Vector3.ZERO
	for l in run.lasers:
		l.advance(0.0, [])


## The nearest spot to `base` where the whole footprint `fp` (local XZ) has bare flat ground at 0.
func _open_spot(player: PlayerController, base: Vector3, fp: Rect2) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var cands := []
	for dx in range(-90, 91, 4):
		for dz in range(-90, 91, 4):
			cands.append(Vector3(base.x + dx, 0, base.z + dz))
	cands.sort_custom(func(a, b): return a.distance_squared_to(base) < b.distance_squared_to(base))
	for o in cands:
		var ok := true
		for x in range(int(fp.position.x), int(fp.end.x) + 1, 3):
			for z in range(int(fp.position.y), int(fp.end.y) + 1, 2):
				var from: Vector3 = o + Vector3(x, 12, z)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20))
				if hit.is_empty() or absf(hit.position.y) > 0.05:
					ok = false
					break
			if not ok:
				break
		if ok:
			return o
	return base
