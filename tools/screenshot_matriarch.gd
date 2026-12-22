extends SceneTree
## Renders the Gloam Matriarch in her arena (Blightroot Hollow, room M) and saves a PNG (step 157).
## Goes straight to Gloamfen and through the Hollow's door (as the bot's `--at dungeon`), drops the
## player in the arena's south half so the gates seal and she comes, then poses the shot:
##   lily  - phase 1: she croaks and swells, the red leap shadow filling where you stand
##   tide  - phase 3 (the Rot Tide): the toxic tide along every wall, the four valves, and a croak
##   sunk  - she has flopped and sunk to the hips (the opening)
##   reel  - step 391: one PNG per key moment of the new moves (REEL), saved as out_<name>.png
##   tools/sh/render.sh screenshot_matriarch out.png [lily|tide|sunk|reel]

## [name, phase, how it starts, the stage to wait for, seconds left in it when the picture is taken, where you stand from her]
const REEL := [
	["haul", 1, "_aim_tongue", GloamMatriarch.Stage.HAUL, 0.25, Vector3.INF],
	["crushed", 0, "", GloamMatriarch.Stage.CRUSHED, 4.2, Vector3.INF],
	["tongue", 1, "_aim_tongue", GloamMatriarch.Stage.LODGED, 1.8, Vector3(3, 0, 9)],
	["wave", 1, "_croak", GloamMatriarch.Stage.SUNK, 2.05, Vector3(0, 0, 12)],
	["bite", 1, "_aim_bite", GloamMatriarch.Stage.BITE, 0.15, Vector3(1.5, 0, 5)],
	["rain", 2, "_rain", GloamMatriarch.Stage.IDLE, -0.35, Vector3(0, 0, 10)],
	["dive", 2, "_begin_hunt", GloamMatriarch.Stage.DIVE, 0.35, Vector3(0, 0, 10)],
	["hunt", 0, "", GloamMatriarch.Stage.HUNT, 2.4, Vector3.INF],
	["breach", 0, "", GloamMatriarch.Stage.BREACH, 0.15, Vector3.INF],
	["erupt", 0, "", GloamMatriarch.Stage.ERUPT, 0.25, Vector3.INF],
	["death", 0, "die", GloamMatriarch.Stage.IDLE, -2.2, Vector3(0, 0, 9)],
	["death2", 0, "", GloamMatriarch.Stage.IDLE, -4.4, Vector3.INF],
]

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://matriarch.png"
var shot := "tide"
var entered := false
var posed_at := -1.0
var gm: GloamMatriarch
var step := -1
var step_t := 0.0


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
	if shot == "reel":
		return _reel(delta, player, c)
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


func _reel(delta: float, player: PlayerController, c: Vector3) -> bool:
	step_t += delta
	if step < 0 or _shoot():
		step += 1
		step_t = 0.0
		if step >= REEL.size():
			return true
		var m: Array = REEL[step]
		if m[1] > 0:
			gm.phase = m[1]
		if m[2] != "":
			for h in arena.dungeon.find_children("*", "FloorHazard", true, false):
				h.queue_free()
			gm._free_waves()
			gm._hunts_left = 0
			gm.global_position = c
			var at: Vector3 = m[5]
			if at == Vector3.INF:   # behind the south-east pillar, so the tongue meets it
				at = Vector3(1, 0, 1) * (GloamMatriarch.PILLAR_OFFSET + 3.0)
			player.global_position = c + at + Vector3(0, 0.1, 0)
			player.snap_visual()
			gm.face(at.normalized(), 1.0, 1000.0)
			gm._enter(GloamMatriarch.Stage.IDLE, 0.0)
			gm.target = player
			if m[2] == "die":
				gm.hp = 0.0
				gm._on_died()
			else:
				gm.call(m[2])
		gm._attack_timer = 99.0
	elif step_t > 0.2 and REEL[step][0] in ["haul", "tongue"] and gm.stage == GloamMatriarch.Stage.AIM:
		player.global_position = gm.global_position + gm.tongue_dir.rotated(Vector3.UP, 0.7) * 8.0   # out of the lane
	return time > 240.0


func _shoot() -> bool:
	var m: Array = REEL[step]
	var left: float = m[4]
	if not is_instance_valid(gm):
		return true
	var ready: bool = gm.stage == m[3] and gm._stage_t <= left if left > 0.0 else (gm._dying and gm._death_t >= -left if gm._dying else gm.rains > 0 and step_t > 1.9)
	if not ready and step_t < 9.0:
		return false
	var path := out_path.get_basename() + "_" + String(m[0]) + ".png"
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path, " stage=", GloamMatriarch.Stage.keys()[gm.stage], " t=", snappedf(step_t, 0.1), "" if ready else "  TIMED OUT")
	return true
