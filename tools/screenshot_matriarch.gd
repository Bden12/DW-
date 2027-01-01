extends SceneTree
## Renders the Gloam Matriarch in her arena (Blightroot Hollow, room M) and saves a PNG (step 157).
## Goes straight to Gloamfen and through the Hollow's door (as the bot's `--at dungeon`), drops the
## player in the arena's south half so the gates seal and she comes, then poses the shot:
##   lily  - phase 1: she croaks and swells, the red leap shadow filling where you stand
##   tide  - phase 3 (the Rot Tide): the toxic tide along every wall, the four valves, and a croak
##   sunk  - she has flopped and sunk to the hips (the opening)
##   reel  - step 391: one PNG per key moment of the new moves (REEL), saved as out_<name>.png
##   gloom - step 577: her gloom, one PNG per moment: a small pool and an ember bloom, a joined web, the red circles, the blaze, her
##           caught in it, and the Rot Tide's (GLOOM), saved as out_<name>.png
##   tools/sh/render.sh screenshot_matriarch out.png [lily|tide|sunk|reel|gloom]

## [name, phase, how it starts, the stage to wait for, seconds left in it when the picture is taken, where you stand from her]
const REEL := [
	["haul", 1, "_aim_tongue", GloamMatriarch.Stage.HAUL, 0.25, Vector3.INF],
	["crushed", 0, "", GloamMatriarch.Stage.CRUSHED, 4.2, Vector3.INF],
	["tongue", 1, "_aim_tongue", GloamMatriarch.Stage.LODGED, 1.8, Vector3(3, 0, 9)],
	["wave", 1, "_croak", GloamMatriarch.Stage.SUNK, 2.05, Vector3(0, 0, 12)],
	["bite", 1, "_aim_bite", GloamMatriarch.Stage.BITE, 0.15, Vector3(1.5, 0, 5)],
	["rain", 2, "_rain", GloamMatriarch.Stage.IDLE, -0.35, Vector3(0, 0, 10)],
	["fans", 2, "_spew_fans", GloamMatriarch.Stage.SPEW, 0.35, Vector3(0, 0, 8)],
	["rings", 1, "_spew_rings", GloamMatriarch.Stage.SPEW, 0.45, Vector3(0, 0, 7)],
	["spiral", 3, "_spew_spiral", GloamMatriarch.Stage.SPEW, 2.6, Vector3(0, 0, 6)],
	["dive", 2, "_begin_hunt", GloamMatriarch.Stage.DIVE, 0.35, Vector3(0, 0, 10)],
	["hunt", 0, "", GloamMatriarch.Stage.HUNT, 2.4, Vector3.INF],
	["breach", 0, "", GloamMatriarch.Stage.BREACH, 0.15, Vector3.INF],
	["erupt", 0, "", GloamMatriarch.Stage.ERUPT, 0.25, Vector3.INF],
	["death", 0, "die", GloamMatriarch.Stage.IDLE, -2.2, Vector3(0, 0, 9)],
	["death2", 0, "", GloamMatriarch.Stage.IDLE, -4.4, Vector3.INF],
]

## [name, phase, pools [x, z, radius] from the middle, seconds they creep, seconds after the light (-1: not lit), her spot, where you stand]
const GLOOM := [
	["small", 1, [[3.0, 1.5, 2.0]], 1.5, -1.0, Vector3(-4, 0, -5), Vector3(4, 0, 7)],
	["web", 2, [[4.5, 2.0, 2.2], [0.0, -1.0, 2.4], [-5.0, 1.0, 2.0], [1.0, 5.5, 1.6], [-1.5, -6.5, 1.8]], 11.0, -1.0, Vector3(0, 0, -11), Vector3(4, 0, 9)],
	["warn", 0, [], 0.0, 0.5, Vector3(0, 0, -11), Vector3(6, 0, 9)],
	["blaze", 0, [], 0.0, 0.85, Vector3(0, 0, -11), Vector3(6, 0, 9)],
	["caught", 2, [[0.0, -2.0, 3.2], [4.5, 1.5, 2.0], [-5.0, 0.0, 2.0]], 9.0, 1.45, Vector3(0, 0, -2), Vector3(3, 0, 9)],
	["shadow", 2, [[3.0, 3.0, 2.6], [-1.0, 0.5, 2.0]], 7.0, -1.0, Vector3(0, 0, -9), Vector3(3, 0, 6)],
	["tide", 3, [[4.5, 4.0, 2.0], [-4.0, 1.0, 2.4], [0.0, -5.0, 2.0]], 12.0, -1.0, Vector3(0, 0, -2), Vector3(2, 0, 8)],
	["tide_burns", 0, [], 0.0, 2.4, Vector3(0, 0, -2), Vector3(-2, 0, 6)],
]

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://matriarch.png"
var shot := "tide"
var only := ""   # reel: just these, by name ("rings,rain")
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
	if args.size() > 2:
		only = args[2]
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
	if shot == "gloom":
		return _gloom(delta, player, c)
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
		while only != "" and step < REEL.size() and not REEL[step][0] in only.split(","):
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
			gm.shots.clear()
			gm._weave_t = 99.0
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
	var ready: bool = gm.stage == m[3] and gm._stage_t <= left if left > 0.0 else (gm._dying and gm._death_t >= -left if gm._dying else gm.rains > 0 and step_t > 4.6)
	if not ready and step_t < 9.0:
		return false
	var path := out_path.get_basename() + "_" + String(m[0]) + ".png"
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path, " stage=", GloamMatriarch.Stage.keys()[gm.stage], " t=", snappedf(step_t, 0.1), "" if ready else "  TIMED OUT")
	return true


func _gloom(delta: float, player: PlayerController, c: Vector3) -> bool:
	step_t += delta
	gm.hold = true
	var lit_for := -1.0 if step < 0 else float(GLOOM[step][4])
	if step >= 0 and step_t < maxf(lit_for, 0.0) + 0.6:
		return false
	if step >= 0:
		var file := out_path.get_basename() + "_%s.png" % GLOOM[step][0]
		root.get_viewport().get_texture().get_image().save_png(file)
		print("saved %s: %d pools, %d strands, burning %s, she was burned %d times" % [file, gm.gloom.pools.size(), gm.gloom.strands.size(),
			gm.gloom.is_burning(), gm.gloom_burns])
	step += 1
	step_t = 0.0
	if step >= GLOOM.size():
		return true
	var m: Array = GLOOM[step]
	if m[1] > 0:
		gm.gloom.clear()
		gm.phase = m[1]
		gm._spread_gloom()
		if gm.phase == 3:
			gm._raise_tide()
		for q in m[2]:
			gm._gm_pool(c + Vector3(q[0], 0, q[1]), q[2], 90.0)
		for i in int(float(m[3]) / 0.05):
			gm.gloom.advance(0.05, [])
	gm.global_position = c + m[5]
	player.global_position = c + m[6] + Vector3(0, 0.1, 0)
	player.snap_visual()
	if m[0] == "shadow":   # her red circle over the gloom
		AttackTelegraph.circle(gm.get_parent(), c + Vector3(2, 0, 3), GloamMatriarch.FLOP_RADIUS, 1.0)
	if m[0] == "caught":
		gm._enter(GloamMatriarch.Stage.SUNK, 9.0)
		gm.animate("gm_sunk", 9.0)
	if m[4] > 0.0:
		get_tree_timer(0.6, func(): gm.gloom.ignite_in(c + (Vector3(4.5, 0, 2.0) if gm.phase < 3 else Vector3(4.5, 0, 4.0)), 1.0))
	return false


func get_tree_timer(seconds: float, what: Callable) -> void:
	create_timer(seconds).timeout.connect(what)
