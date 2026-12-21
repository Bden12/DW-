extends SceneTree
## Renders the Zenith Sovereign's arena in the Orrery Citadel (step 339, R4-22) and saves a PNG. Starts in the citadel with
## the waystone attuned (the retry entry: beside the shrine, the door open), drops the player on the Moon ring so the arena
## seals, and shoots when a ring is locked (the core open) or after 25 s.
##   tools/sh/render.sh screenshot_orrery out.png
## `phase3` as a second argument (step 342, R4-23): it is sent into phase 3 at once and the shot is the broken orrery, the
## isles, bridges and anchors, 7 s after the roar (the player carried onto the Sun isle).

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://orrery.png"
var entered := false
var posed_at := -1.0
var zs: ZenithSovereign
var phase3 := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	phase3 = args.has("phase3")
	var scratch := "user://orrery_shot_%d.json" % OS.get_process_id()
	var prog := SaveService.load_progress(RegionDef.by_key("skyreach").entry_fixture())
	prog.quests_done[OrreryCitadel.ORREY_STONE] = true
	prog.quests_done[SkyreachField.TRIAL_FLAG] = true
	for seal in [SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL]:
		prog.quests_done[seal] = true
	SaveService.save(prog, scratch)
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
		arena.travel_to_region(player, RegionDef.by_key("skyreach").id)
		arena.dungeon_key = "citadel"
		arena.build_dungeon()
		arena.enter_dungeon(player)
		entered = arena.dungeon is OrreryCitadel
		frames = 0
		return time > 90.0
	var d := arena.dungeon as OrreryCitadel
	var c := d.arena_center()
	if frames == 5:
		player.global_position = c + Vector3(0, 0.1, OrreryCitadel.RING_RADII[1] + 6.0)
		player.snap_visual()
	if zs == null:
		for e in arena.get_tree().get_nodes_in_group(d.sovereign_room.group_name()):
			if e is ZenithSovereign:
				zs = e
		return time > 90.0
	var to: Vector3 = zs.global_position - player.global_position
	to.y = 0
	player.rotation.y = atan2(-to.x, -to.z)
	if posed_at < 0.0:
		if frames < 120:
			return false
		posed_at = time
		zs.target = player
		if phase3:
			zs.hp = zs.max_hp * 0.29
			zs.phase = 2
			zs.echoes_called.assign([0])
			zs._advance_phase()
		return false
	if phase3:
		if time - posed_at > 7.0:
			var shot := root.get_viewport().get_texture().get_image()
			shot.save_png(out_path)
			print("saved ", out_path, " shattered=", zs.shattered)
			return true
		return false
	if zs.stage == ZenithSovereign.Stage.LOCK or time - posed_at > 25.0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size(), " stage=", ZenithSovereign.Stage.keys()[zs.stage], " t=", snappedf(time, 0.1))
		return true
	return false
