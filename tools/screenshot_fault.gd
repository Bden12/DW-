extends SceneTree
## Renders an Aether Fault from the game camera (step 401):
##   tools/sh/render.sh screenshot_fault out.png [look] [room]
##   look: the dungeon whose stone it wears (drowned_spire, blightroot_hollow, crucible, dawn_sanctum, starfall_sanctum);
##   room: 1..6 a room, "path" the passage before room 2, "warden" the hall (WARDEN=<FaultWardens row> picks whose). DIST=60 PITCH=60 pull the camera back.

var arena: Node
var frames := 0
var out_path := "user://fault.png"
var look := "drowned_spire"
var room := "1"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_path = args[0] if args.size() > 0 else out_path
	look = args[1] if args.size() > 1 else look
	room = args[2] if args.size() > 2 else room
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = "user://fault_shot_%d.json" % OS.get_process_id()
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	if player == null or frames < 3:
		return frames > 3000
	player.max_hp = 1e9   # the shot is of the place: no gear, so it must not fall
	player.hp = player.max_hp
	if frames == 3:
		var pr: PlayerProgress = arena.progress
		pr.level = 60
		for id in FaultRooms.DATA:
			pr.record_clear(id, 600.0, Enums.Mode.NIGHTMARE)
		pr.overload_open = true
		pr.fault_key = 5
		var from := FaultRooms.open_for(pr)
		var s := 1
		while String(FaultMap.make(s, from).look) != look and s < 500:
			s += 1
		arena.forced_fault_seed = s
		arena.forced_warden = StringName(OS.get_environment("WARDEN"))
		arena.enter_fault(player, 5)
	var d := arena.dungeon as FaultDungeon
	if frames == 5:
		var at := d.warden_room.position + Vector3(0, 0, 10)
		if room == "path":
			var cells := d.layout.find(FaultMap.HAZARD)
			at = d.layout.center_v(cells[cells.size() - 1]) + Vector3(0, 0, 4)
		elif room != "warden":
			at = d.rooms[int(room) - 1].position
		player.global_position = at + Vector3(0, 0.1, 0)
		player.snap_visual()
		d.run.start()
		if OS.get_environment("DIST") != "":
			arena.rig.distance = float(OS.get_environment("DIST"))
			arena.rig.pitch_degrees = float(OS.get_environment("PITCH")) if OS.get_environment("PITCH") != "" else 45.0
	if frames == (420 if room == "warden" else 170):
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return false
