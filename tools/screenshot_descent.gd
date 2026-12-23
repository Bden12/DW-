extends SceneTree
## Renders a trip down the Lantern Deep in the real scene, HUD and all (step 404):
##   tools/sh/render.sh screenshot_descent out.png [view]
##   view: chart (the Deep Chart, half explored), held (feeding the beetle at a held lampstead), marrow (his bench as you land), shop (his page), throw (a seed lit in the dark, a cap about to go), arrive, ambush, dark (deep in the Hush), stead (the last stand), shaft (in the Leviathan's hall).

var arena: Node
var frames := 0
var out_path := "user://descent.png"
var view := "ambush"
var _capped := false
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
			"chart", "chart_large":
				if view == "chart_large":
					GameSettings.values["text_size"] = 2
					arena.menu.apply_text_size()
				var pr: PlayerProgress = arena.progress
				pr.deep_seed = 11
				pr.deep_moss = 6
				pr.deep_ranks = {&"moss": 1}
				pr.deepglass = 86
				pr.deep_best = 5
				var at := DeepChart.FIRST
				pr.deep_held = [DeepChart.FIRST, 11] as Array[int]
				for i in 4:
					var down: Array = DeepChart.of(pr)[at].links.filter(func(k: int) -> bool: return k > at + 5)
					var lamp := down.filter(func(k: int) -> bool: return DeepChart.of(pr)[k].kind == DeepChart.LAMP)
					at = lamp[0] if not lamp.is_empty() else down[0]
					pr.deep_held.append(at)
				if OS.get_environment("DEPTH") != "":      # the endless Deep: one road held down to there, and a few beside it (step 446)
					pr.deep_moss = 14
					for deep in range(1, int(OS.get_environment("DEPTH")) + 1):
						var row: Array = DeepChart.make(pr.deep_seed, deep).values().filter(func(c: Dictionary) -> bool: return c.depth == deep and (deep == 1 or c.links.any(func(k: int) -> bool: return DeepChart.is_held(pr, k))))
						for c: Dictionary in row.slice(0, 1 + deep % 2):
							DeepChart.hold(pr, c.id)
				GameMenus.open_chart(arena.menu, p, arena)
			"held":
				d.run.start()
				b.place_at(d.seg.road.get_baked_length())
				b.state = Glimmerwick.State.DONE
				d._win()
				_stand(p, b.global_position + Vector3(-2.4, 0, 0.8))
			"marrow", "shop":
				_stand(p, d.seg.place(d.map.arrive) + Vector3(-0.6, 0, -0.6))
				arena.progress.deepglass = 86
				DeepShop.meet(arena.progress)
				arena.progress.deep_ranks = {&"lamp": 1, &"ward": 2}
				if view == "shop":
					GameMenus.open_marrow(arena.menu, p, arena)
			"throw":
				for t in d.triggers:
					t.set_physics_process(false)
				d.run.start()
				DeepShop.meet(arena.progress)
				DeepShop.equip(arena.progress)
				_stand(p, d.seg.spot(17.2, 8.5))
				p.rotation.y = -PI / 2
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
	if d != null and view == "throw" and frames > 6 and _since == 0.0:
		_since = Engine.get_physics_frames() / 60.0
		d.throw(p, DeepShop.SEED)
	if d != null and view == "throw" and _capped == false and _since > 0.0 and Engine.get_physics_frames() / 60.0 > _since + 2.2:
		_capped = true
		_stand(p, d.seg.spot(18.1, 7.9))
		p.rotation.y = PI / 2 - 0.2
		d.throw(p, DeepShop.CAP)
	# Game time, not drawn frames: a fast machine draws hundreds of frames before an enemy has moved.
	var now := Engine.get_physics_frames() / 60.0
	var last := {"arrive": 5.0, "marrow": 5.0, "chart": 4.0, "chart_large": 4.0, "held": 8.0, "shop": 3.0, "throw": 60.0 if not _capped else _since + 3.6, "shaft": 5.0, "ambush": 60.0, "dark": 10.0, "stead": 60.0}[view] as float
	if d != null and view in ["ambush", "stead"]:
		var fight: DeepStop = d.stops[0] if view == "ambush" else d.stead
		if fight.logic.wave_index >= 0:
			if _since == 0.0:
				_since = now
			last = _since + 3.4
	if now >= last or (view == "shop" and frames > 90):
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return false

