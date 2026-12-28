extends SceneTree
## Pictures of the Drowned Gate dungeon (step 441), one file a shot, in the real game with its own camera:
##   python tools/sh/quiet_window.py $GODOT --path . --audio-driver Dummy --rendering-driver vulkan --fixed-fps 60 --script res://tools/screenshot_gate.gd -- <out dir> [shot...]

const SHOTS := ["doors", "flame", "lamp1", "geysers", "lamp2", "rocks", "lamp3", "lit", "opening", "open", "past"]

var out := ""
var list: Array = []
var arena
var p: PlayerController
var d: DeepDungeon


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	list = args.slice(1) if args.size() > 1 else SHOTS
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = "user://screenshot_gate.json"
	SaveService.erase(arena.save_path)
	root.add_child(arena)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		p.hp = p.max_hp
		await physics_frame


func _stand(at: Vector3, look: Vector3) -> void:
	p.global_position = at * Vector3(1, 0, 1) + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p.rotation.y = atan2(-(look.x - at.x), -(look.z - at.z))
	p.snap_visual()


func _flame() -> void:
	if not d.carrying():
		d.take_flame(p)
	d.flame.left = Tuning.DEEP_GATE.flame * 0.8


func _shot(id: String) -> void:
	if id in list:
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [out, id])


func _run() -> void:
	await physics_frame
	p = arena.player
	arena.progress.deep_best = 11
	arena.progress.level = 30
	arena.enter_deep(p, DeepChart.GATE)
	d = arena.dungeon
	await _frames(20)
	var b := d.seg.beetle
	d.run.start()
	d.stops[0].logic.state = AmbushRoomState.State.CLEARED
	b.place_at(b.halts[d.gate_stop()] - 1.0)
	b._halt = d.gate_stop()
	b.state = Glimmerwick.State.CRAWL
	var g: Vector3 = d.gate.global_position
	_stand(g + Vector3(2.6, 0, 7.5), g)
	await _frames(150)
	await _shot("doors")
	_flame()
	_stand(g + Vector3(6.5, 0, 12.0), g)
	await _frames(60)
	await _shot("flame")
	var l := d.gate_lamps
	_stand(l[0].global_position + Vector3(-1.6, 0, 1.6), l[0].global_position)
	await _frames(40)
	l[0].interact(p)
	await _frames(100)
	await _shot("lamp1")
	for s in [["geysers", d.seg.spot(4.6, 15.1), 1], ["rocks", d.seg.spot(18.0, 13.1), 2]]:
		_flame()
		_stand(s[1], l[s[2]].global_position)
		await _frames(100)
		d.flame.left = Tuning.DEEP_GATE.flame * 0.6
		await _shot(s[0])
		_flame()
		_stand(l[s[2]].global_position + Vector3(1.6, 0, 1.6), l[s[2]].global_position)
		await _frames(50)
		l[s[2]].interact(p)
		await _frames(120)
		await _shot("lamp%d" % (s[2] + 1))
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	d.triggers[1].logic.state = AmbushRoomState.State.CLEARED
	_stand(g + Vector3(2.6, 0, 7.5), g)
	await _frames(75)
	await _shot("lit")
	await _frames(110)
	await _shot("opening")
	await _frames(170)
	await _shot("open")
	await _frames(240)
	_stand(b.global_position + b.global_basis.x * 2.4, g)
	await _frames(30)
	await _shot("past")
	quit()
