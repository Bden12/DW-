extends SceneTree
## Renders the Crucible (region 3 dungeon) from the game camera and saves a PNG: the two mini-bosses mid-move,
## or any room with its enemies removed (modelled on screenshot_zero.gd and screenshot_hollow.gd).
##   tools/sh/render.sh screenshot_crucible out.png patient    Patient Nine in its pen, caught mid pipe run / burst
##   tools/sh/render.sh screenshot_crucible out.png custodian  the Custodian on the gantry, caught mid sweep / vent
##   tools/sh/render.sh screenshot_crucible out.png room <glyph> [dx] [dz]   a room glyph (A B C D H I N G O ...)
##   tools/sh/render.sh screenshot_crucible out.png alarm <west|east>   a lockdown: the HUD's bell, the red circle, the box (step 411)
##   DIST=24 PITCH=45 pull the camera back for an overview.

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://crucible.png"
var shot := "room"
var room := "A"
var off := Vector3(0, 0, 3)
var entered := false
var posed_at := -1.0
var boss: Enemy


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		shot = args[1]
	if args.size() > 2:
		room = args[2]
	if args.size() > 4:
		off = Vector3(float(args[3]), 0, float(args[4]))
	var scratch := "user://crucible_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("aetherworks").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


func _save() -> bool:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("saved ", out_path, " ", img.get_size(), " t=", snappedf(time, 0.1))
	return true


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
		arena.travel_to_region(player, RegionDef.by_key("aetherworks").id)
		arena.enter_dungeon(player)
		entered = arena.dungeon is Crucible
		frames = 0
		return time > 90.0
	var d := arena.dungeon as Crucible
	var glyph := room if shot == "room" else ("F" if shot == "patient" else "U")
	var c: Vector3 = d.layout.room_center(glyph)
	if frames == 5 and shot != "alarm":
		player.global_position = c + (off if shot == "room" else Vector3(0, 0.1, 8.0)) + Vector3(0, 0.1, 0)
		player.snap_visual()
		var dist := OS.get_environment("DIST")
		if dist != "":
			arena.rig.distance = float(dist)
			arena.rig.pitch_degrees = float(OS.get_environment("PITCH")) if OS.get_environment("PITCH") != "" else 45.0
	if shot == "alarm":
		var al: CrucibleAlarm = d.alarms[StringName(room)]
		if frames == 6:
			player.global_position = d.layout.center_v(Vector2i(16, 41) if room == "west" else Vector2i(40, 22)) + Vector3(0, 0.1, 1.0)
			player.snap_visual()
		if frames == 60:
			if room == "west":
				d._start_generator(0)
			al.alarm.pips = LabAlarm.MAX_PIPS - 1
			al.alarm.raise()
		return _save() if frames == 110 else time > 120.0
	if shot == "room":
		if frames >= 5 and frames < 150:
			for e in arena.get_tree().get_nodes_in_group("enemies"):
				if e.global_position.distance_to(player.global_position) < 30.0:
					e.queue_free()
		return _save() if frames == 150 else time > 120.0
	if boss == null:
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if (shot == "patient" and e is PatientNine) or (shot == "custodian" and e is Custodian):
				boss = e
		return time > 90.0
	var to: Vector3 = boss.global_position - player.global_position
	if not boss.is_visible_in_tree() or to.length() > 40.0:
		to = c - player.global_position
	to.y = 0
	player.rotation.y = atan2(-to.x, -to.z)
	if posed_at < 0.0:
		if frames < 120:
			return false
		posed_at = time
		boss.target = player
		return false
	var ready := false
	if shot == "patient":
		var p := boss as PatientNine
		ready = p.pn == PatientNine.Pn.BURST or p.pn == PatientNine.Pn.STUCK
	else:
		var u := boss as Custodian
		ready = u.cu == Custodian.Cu.SWEEP or u.cu == Custodian.Cu.VENT
	if ready and time - posed_at > 0.8 or time - posed_at > 30.0:
		print("stage ", (boss as PatientNine).pn if shot == "patient" else (boss as Custodian).cu)
		return _save()
	return false
