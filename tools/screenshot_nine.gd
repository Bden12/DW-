extends SceneTree
## Shoots Patient Nine in its own pen through the game's own camera, at the four moments that matter (step 655, plan
## row BL9; screenshot_crucible's `patient` view catches whatever move comes, and it is often in its pipes).
##   RES=1600x900 TIMEOUT=540 tools/sh/render.sh screenshot_nine <dir> [glb dir] [take ...]
## One run saves <dir>/<take>_<moment>.png for stand, stuck, slam and gulp, and <..>_mask.png with its body flat magenta
## (to cut a silhouette and measure brightness against the floor); player_stand_mask.png is the player the same way. The moves are the
## fight's own (a real pipe run that misses, the real slam and gulp), then the whole pen freezes, so every take is the same moment.
## MOMENTS=stand,stuck shoots only those: two runs side by side halve the wait.
## Takes: "now" is the shipped model; any other name is <glb dir>/take_<name>.glb, "<name>@1.4" draws it at that size;
## gristlehop and splicerling stand in for their own shapes.

const MOMENTS := ["stand", "stuck", "slam", "gulp"]
## Step 664, only when asked for: the pen's wall lasers warning (`lines`), the last stage's three live (`cross`), the line across it while it is
## stuck (`open`), and the first gate's Elites with its shield up (`gate`).
const HERO := Vector3(1.5, 0.1, 5.5)      # the player, from the pen's middle: outside the slam's red circle

var arena: Node
var out_dir := "user://"
var glb_dir := ""
var takes: Array = ["now"]
var moments: Array = MOMENTS
var boss: PatientNine
var frames := 0
var time := 0.0
var entered := false
var _busy := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	if args.size() > 2:
		glb_dir = args[1]
		takes = Array(args.slice(2))
	if OS.get_environment("MOMENTS") != "":
		moments = Array(OS.get_environment("MOMENTS").split(","))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var scratch := "user://nine_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("aetherworks").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)
	root.disable_3d = true     # nothing is drawn on the way there


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	var player: PlayerController = arena.player
	if player == null or frames < 3:
		return _late()
	player.hp = player.max_hp
	if not entered:
		arena.travel_to_region(player, RegionDef.by_key("aetherworks").id)
		arena.enter_dungeon(player)
		entered = arena.dungeon is Crucible
		frames = 0
		return _late()
	if _busy:
		return _late()
	if frames == 5:
		player.global_position = arena.dungeon.layout.room_center("F") + HERO
		player.snap_visual()
	for e in get_nodes_in_group("enemies"):
		if e is PatientNine and boss == null:
			boss = e
			boss.hold = true
	var rig: CameraRig = arena.rig
	if boss == null or not rig._framing or absf(rig._current_distance - rig.frame_distance) > 0.3:
		return _late()
	_busy = true
	print("in place, clock=", Time.get_ticks_msec() / 1000)
	_shoot(player, arena.dungeon.layout.room_center("F"))
	return false


func _wait(seconds: float) -> void:
	var until := time + seconds
	while time < until:
		await process_frame


func _shoot(player: PlayerController, c: Vector3) -> void:
	arena.hud.visible = false
	boss.target = player
	boss._pn_find_tanks()
	boss._pn_find_room()
	for what: String in moments:
		arena.process_mode = Node.PROCESS_MODE_INHERIT
		boss.hold = true
		boss.pn = PatientNine.Pn.NONE
		boss._queued = Callable()
		_put(player, c + HERO, 0.0)
		_put(boss, c + Vector3(-4.5, 0, -0.5), 215.0)     # between two pipes, in the open
		for t in get_nodes_in_group("telegraphs"):
			t.queue_free()
		await _wait(1.2)
		var act := ""
		var at := 0.0
		var length := 0.0
		match what:
			"stuck":
				boss.hold = false
				boss._pn_pipe()
				while boss.pn != PatientNine.Pn.BURST:
					await process_frame
					player.hp = player.max_hp
				_put(player, c + Vector3(0.5, 0.1, 1.0), 0.0)     # out of the red circle: the burst misses
				while boss.pn != PatientNine.Pn.STUCK:
					await process_frame
				act = "pn_stuck"
				length = Tuning.PN_STUCK
				at = 0.9
			"slam":
				_put(boss, c, 215.0)
				boss.hold = false
				boss._pn_slam_start()
				act = "pn_crouch"
				length = Tuning.PN_SLAM_TELL
				at = 0.8
			"gulp":
				boss._gulp_tank = boss._nearest(boss.live_tanks(), c + Vector3(-5, 0, -5))
				_put(boss, boss.mouth(boss._gulp_tank), 0.0)
				boss.hold = false
				boss._pn_gulp_start()
				act = "pn_gulp"
				length = Tuning.PN_GULP
				at = 0.7
			"lines", "cross":
				boss.lasers.rest()
				boss.lasers._volley(0 if what == "lines" else 3, player.global_position)
				at = 0.6 if what == "lines" else Tuning.PN_LINE_WARN + 0.3
			"open":
				_put(boss, boss.mouth(boss.tanks[4]), 180.0)
				_put(player, boss.mouth(boss.tanks[4]) + Vector3(2.2, 0.1, 1.2), 0.0)
				boss.hold = false
				boss._pn_stuck()
				act = "pn_stuck"
				length = Tuning.PN_STUCK
				at = Tuning.PN_LINE_WARN + 0.3
			"gate":
				boss.receive({"damage": boss.max_hp * 0.3})
				at = 1.4
		for l in ([boss.lasers] if what in ["lines", "cross"] else []):
			var until := time + at
			var was := time
			while time < until:
				await process_frame
				l.run(time - was, 0, player.global_position, true)
				was = time
			at = 0.0
		await _wait(at)
		arena.process_mode = Node.PROCESS_MODE_DISABLED
		root.disable_3d = false
		boss._plate.visible = false     # the nameplate sits over the head it would hide in a still
		print(what, ": it stands at ", (boss.global_position - c).snapped(Vector3.ONE * 0.1), " turned ", snappedf(boss.rotation_degrees.y, 1.0),
			", camera ", snappedf(root.get_camera_3d().global_position.distance_to(boss.global_position), 0.1), " m away")
		if what == "stand":
			var was := _paint(player)
			await _save("player_stand_mask")
			_unpaint(was)
		boss.model.visible = false
		for take in takes:
			var stand := Node3D.new()
			arena.add_child(stand)
			stand.global_transform = boss.global_transform
			var m := _build(take)
			stand.add_child(m)
			for i in 30:
				m._process(1.0 / 60.0)
			if act != "":
				m.trigger(act, length)
				for i in int(at * 60.0):
					m._process(1.0 / 60.0)
			await _save("%s_%s" % [take, what])
			_paint(m)
			await _save("%s_%s_mask" % [take, what])
			stand.queue_free()
			await process_frame
		boss.model.visible = true
		root.disable_3d = true
	quit()


func _put(who: Node3D, at: Vector3, turn: float) -> void:
	who.global_position = Vector3(at.x, who.global_position.y, at.z)
	who.rotation.y = deg_to_rad(turn)
	who.snap_visual()


## A take dressed as the game would: Patient Nine's own rig and materials under the take's meshes.
func _build(take: String) -> CreatureModel:
	var row := SliceContent.enemy_data("Patient Nine")
	var bits := take.split("@")
	var m: CreatureModel
	if bits[0] == "now":
		m = ModelLibrary.build(&"patient_nine", row.color, row.element)
	elif bits[0] in ["gristlehop", "splicerling"]:     # its family, to compare shapes with
		var kin := SliceContent.enemy_data(bits[0].capitalize())
		m = ModelLibrary.build(StringName(bits[0]), kin.color, kin.element)
		m.scale = Vector3.ONE
		return m
	else:
		var doc := GLTFDocument.new()
		var st := GLTFState.new()
		if doc.append_from_file("%s/take_%s.glb" % [glb_dir, bits[0]], st) != OK:
			push_error("no take " + bits[0])
		var packed := PackedScene.new()
		packed.pack(doc.generate_scene(st))
		m = CreatureModel.new()
		m.id = &"patient_nine"
		var b := ModelLibrary.new()
		b._begin(m, row.color, row.element)
		b._r_patient_nine()
		b._dress(packed)
		b._hide(&"patient_nine")
		var tint: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/take_%s.json" % [glb_dir, bits[0]]))
		for slot: String in (tint if tint is Dictionary else {}):     # the take's own colours, as ModelLibrary.HIDES would set them
			var c := Color(String(tint[slot])).srgb_to_linear() * (1.0 / ModelLibrary.HIDE_HEADROOM)
			(b.get(slot) as StandardMaterial3D).albedo_color = Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)).linear_to_srgb()
	if bits.size() > 1:
		m.scale = Vector3.ONE * float(bits[1])
	else:
		m.scale = boss.model.scale
	return m


func _paint(who: Node) -> Dictionary:
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.disable_fog = true
	flat.albedo_color = Color(1, 0, 1)
	var was := {}
	for n in who.find_children("*", "MeshInstance3D", true, false):
		was[n] = (n as MeshInstance3D).material_override
		(n as MeshInstance3D).material_override = flat
	return was


func _unpaint(was: Dictionary) -> void:
	for n in was:
		(n as MeshInstance3D).material_override = was[n]


func _save(what: String) -> void:
	for i in (1 if what.ends_with("_mask") else 3):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, what])
	print("saved ", what, " t=", snappedf(time, 0.1), " clock=", Time.get_ticks_msec() / 1000)


func _late() -> bool:
	if time > 400.0:
		print("timed out: boss ", boss)
		quit(1)
	return false
