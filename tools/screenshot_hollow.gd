extends SceneTree
## Renders a Blightroot Hollow room from the game camera and saves a PNG (step 177, the region 2
## look pass). Goes to Gloamfen and through the Hollow's door (as screenshot_matriarch), then stands
## the player in a room with its enemies removed, so the shot shows the room itself:
##   tools/sh/render.sh screenshot_hollow out.png [room] [dx] [dz]
##   room: a room glyph (A W N B D M q u z n l T H), "E" the entrance corridor, "vat" the Ring,
##         "shaft" the Rot Shaft, "brood" the dry vat with its brood risen (step 710). dx/dz: metres from the room's centre (default 0, 3).
##   DIST=24 PITCH=45 pull the camera back for an overview.

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://hollow.png"
var room := "A"
var off := Vector3(0, 0, 3)
var entered := false
var brood_t := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		room = args[1]
	if args.size() > 3:
		off = Vector3(float(args[2]), 0, float(args[3]))
	var scratch := "user://hollow_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("gloamfen").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


func _where(d: BlightrootHollow) -> Vector3:
	match room:
		"E": return d.layout.center(19, d.layout.rows.size() - 3)
		"vat": return d.layout.center(14, 22)
		"brood": return d.stair_down.position
		"shaft": return d.layout.center(27, 29)
	return d.layout.room_center(room)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	var player: PlayerController = arena.player
	if player == null:
		return time > 90.0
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
	if frames == 4 and room == "brood":
		for v in d.valves:
			v.finish_turn()
	if frames == 5:
		player.global_position = _where(d) + off + Vector3(0, 0.1, 0)
		player.snap_visual()
		var dist := OS.get_environment("DIST")
		if dist != "":
			arena.rig.distance = float(dist)
			arena.rig.pitch_degrees = float(OS.get_environment("PITCH")) if OS.get_environment("PITCH") != "" else 45.0
	if frames >= 5 and frames < 150 and room != "brood":
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(player.global_position) < 30.0:
				e.queue_free()
	brood_t += delta if frames > 5 else 0.0
	if (frames >= 150 and room != "brood") or (room == "brood" and brood_t > 4.6):
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size())
		return true
	return time > 120.0
