extends "res://tools/screenshot_royal.gd"
## Step 654 (plan row BL5): the arena half of the Solarch design sheet: every take in the sun-court in one run. Not production.
##   RES=1600x900 TIMEOUT=540 tools/sh/render.sh solarch_takes_arena <dir> solarch guard <glb dir>

const Takes := preload("res://tools/solarch_takes.gd")


func _initialize() -> void:
	super()
	root.disable_3d = true     # nothing is drawn on the way there: the shots turn it back on


func _shoot() -> void:
	while arena.dungeon.court_flares.any(func(h): return h.look() in [&"warn", &"live"]):
		await process_frame
	arena.process_mode = Node.PROCESS_MODE_DISABLED     # the whole scene stops, so every take is the same moment
	root.disable_3d = false
	arena.hud.visible = false
	root.scaling_3d_scale = 1.0
	var dir: String = OS.get_cmdline_user_args()[-1]
	boss.model.visible = false
	for take in Takes.TAKES:
		var m := Takes.build(take, dir)
		var stand := Node3D.new()
		arena.add_child(stand)
		stand.global_position = boss.global_position
		stand.rotation.y = boss.rotation.y
		stand.add_child(m)
		m.scale = Vector3.ONE * Solarch.MODEL_SCALE
		for i in 30:
			m._process(1.0 / 60.0)
		await _save(take + "_whole")
		Takes.break_mane(m, true)
		await _save(take + "_broken")
		stand.queue_free()
		await process_frame
	quit()
