extends SceneTree
## Renders a trip down the Lantern Deep in the real scene, HUD and all (step 404):
##   tools/sh/render.sh screenshot_descent out.png [view]
##   view: arrive, ambush, dark (deep in the Hush), stead (the last stand), shaft (in the Leviathan's hall).

var arena: Node
var frames := 0
var out_path := "user://descent.png"
var view := "ambush"
var _since := 0.0      # when the ambush began


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_path = args[0] if args.size() > 0 else out_path
	view = args[1] if args.size() > 1 else view
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = "user://descent_shot_%d.json" % OS.get_process_id()
	root.add_child(arena)


func _stand(p: PlayerController, at: Vector3) -> void:
	p.global_position = at + Vector3(0, 0.1, 0)
	p.snap_visual()


func _process(_delta: float) -> bool:
	frames += 1
	var p: PlayerController = arena.player
	if p == null or frames < 3:
		return frames > 3000
	if view != "dark":
		p.hp = p.max_hp
	if frames == 3:
		arena.progress.level = 20
		p.recompute_stats(true)
		if view == "shaft":
			arena.travel_to_region(p, SaltmereFlats.ID)
		else:
			arena.enter_deep(p)
	if frames == 6 and view == "shaft":
		arena.dungeon.run.start()
		arena.dungeon.open_portal()
		for e in get_nodes_in_group("enemies"):
			e.queue_free()
		_stand(p, (arena.dungeon as DrownedSpire).shaft.global_position + Vector3(-1.2, 0, 2.6))
	var d := arena.dungeon as DeepDungeon
	if frames == 6 and d != null:
		var b := d.seg.beetle
		match view:
			"ambush":
				_stand(p, d.seg.spot(7.4, 15.9))
			"dark":
				for t in d.triggers:
					t.set_physics_process(false)
				d.run.start()
				_stand(p, d.seg.spot(18.5, 8.5))
			"stead":
				d.run.start()
				b.go()
				for s in d.stops:
					s.set_physics_process(false)
				b.halts = [] as Array[float]
				b.along = d.seg.road.get_baked_length() - 1.0
				_stand(p, d.seg.spot(9.8, 5.0))
	if d != null and view == "ambush" and d.seg.beetle.state == Glimmerwick.State.CRAWL:
		_stand(p, d.seg.beetle.global_position + d.seg.beetle.global_basis.x * 2.6)
	# Game time, not drawn frames: a fast machine draws hundreds of frames before an enemy has moved.
	var now := Engine.get_physics_frames() / 60.0
	var last := {"arrive": 5.0, "shaft": 5.0, "ambush": 60.0, "dark": 10.0, "stead": 60.0}[view] as float
	if d != null and view in ["ambush", "stead"]:
		var fight: DeepStop = d.stops[0] if view == "ambush" else d.stead
		if fight.logic.wave_index >= 0:
			if _since == 0.0:
				_since = now
			last = _since + 3.4
	if now >= last:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return false

