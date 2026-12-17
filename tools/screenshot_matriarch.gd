extends SceneTree
## Renders the Gloam Matriarch in her arena (Blightroot Hollow, room M) and saves a PNG (step 157).
## Goes straight to Gloamfen and through the Hollow's door (as the bot's `--at dungeon`), drops the
## player in the arena's south half so the gates seal and she comes, then poses the shot:
##   lily  - phase 1: she croaks and swells, the red leap shadow filling where you stand
##   tide  - phase 3 (the Rot Tide): the toxic tide along every wall, the four valves, and a croak
##   sunk  - she has flopped and sunk to the hips (the opening)
##   tools/sh/render.sh screenshot_matriarch out.png [lily|tide|sunk]

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://matriarch.png"
var shot := "tide"
var entered := false
var posed_at := -1.0
var gm: GloamMatriarch


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		shot = args[1]
	# Gloamfen opens after the Spire: load its entry fixture into a scratch save (as the bot's
	# --region run), never the player's own.
	var scratch := "user://matriarch_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("gloamfen").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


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
	var c: Vector3 = d.layout.room_center("M")
	if frames == 5:
		player.global_position = c + Vector3(1.5, 0.1, 8.0)
		player.snap_visual()
	if gm == null:
		for e in arena.get_tree().get_nodes_in_group(d.matriarch_room.group_name()):
			if e is GloamMatriarch:
				gm = e
		return time > 90.0
	# Face her, and hold her still until the pose.
	var to: Vector3 = gm.global_position - player.global_position
	to.y = 0
	player.rotation.y = atan2(-to.x, -to.z)
	if posed_at < 0.0:
		gm._attack_timer = 99.0
		if frames < 120:
			return false
		posed_at = time
		gm.target = player
		match shot:
			"tide":
				gm.hp = gm.max_hp * 0.5
				gm._check_phase()
				gm._enter(GloamMatriarch.Stage.IDLE, 0.0)
				gm.hp = gm.max_hp * 0.25
				gm._check_phase()
				gm._enter(GloamMatriarch.Stage.IDLE, 0.0)
				gm._attack_timer = 2.2   # the tide settles in, then she croaks
			_:
				gm._attack_timer = 0.1
		return false
	var ready := false
	match shot:
		"lily":
			ready = gm.stage == GloamMatriarch.Stage.CROAK and gm._stage_t < 0.5
		"tide":
			ready = gm.stage == GloamMatriarch.Stage.CROAK and gm._stage_t < 0.6
		"sunk":
			player.global_position.x = c.x + 9.0   # out of the shadow: watch her land
			ready = gm.stage == GloamMatriarch.Stage.SUNK and gm._stage_t < Tuning.MATRIARCH_SUNK[gm.phase] - 0.8
	if ready or time - posed_at > 20.0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size(), " stage=", GloamMatriarch.Stage.keys()[gm.stage],
			" phase=", gm.phase, " t=", snappedf(time, 0.1))
		return true
	return false
