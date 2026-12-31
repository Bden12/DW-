extends SceneTree
## Shoots one of the three Royals in its own arena through the game's own camera (step 642, plan row BL4: nothing did).
##   RES=960x540 TIMEOUT=540 tools/sh/render.sh screenshot_royal <dir> astrarch|lunarch|solarch [guard]
## One run saves <dir>/<kind>_whole.png and <kind>_broken.png (its breakable part gone), with a close crop of each
## (_near). `room` (Astrarch) shoots its live room instead: <kind>_room<phase>_warn.png and _live.png, all three phases.
## The boss holds still, so before and after are the same shot; `guard` stands its guard's model beside it.

const PLACES := {"astrarch": ["star", "M", "crown", "Starstag"], "lunarch": ["moon", "L", "disk", "Tidemoth"],
	"solarch": ["sun", "M", "mane", "Dawn Lion"]}   # sanctum, arena room, part, guard
const STAND := {"astrarch": Vector3(-4.0, 0, -2.0), "lunarch": Vector3(-0.5, 0, 1.0), "solarch": Vector3(-4.0, 0, -2.0)}      # the boss, from the arena's middle
const HERO := {"astrarch": Vector3(3.0, 0.1, 8.0), "lunarch": Vector3(3.0, 0.1, -0.5), "solarch": Vector3(3.0, 0.1, 8.0)}
const TURN := 215.0                        # degrees: it looks past the player, three quarters to the camera
const SETTLE := 30                         # frames for the camera to pull back and the pose to rest

var arena: Node
var out_dir := "user://"
var kind := "astrarch"
var with_guard := false
var room := false
var boss: Enemy
var frames := 0
var time := 0.0
var entered := false
var _busy := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	for k in PLACES:
		if args.has(k):
			kind = k
	with_guard = args.has("guard")
	room = args.has("room")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var scratch := "user://royal_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("skyreach").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)
	root.scaling_3d_scale = 0.25     # nobody sees the frames on the way: a quarter of the size until the shots


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	var player: PlayerController = arena.player
	if player == null or frames < 3:
		return _late()
	player.hp = player.max_hp
	if not entered:
		arena.travel_to_region(player, RegionDef.by_key("skyreach").id)
		arena.dungeon_key = PLACES[kind][0]
		arena.build_dungeon()
		arena.enter_dungeon(player)
		entered = true
		frames = 0
		return false
	var c: Vector3 = arena.dungeon.layout.room_center(PLACES[kind][1])
	if frames == 5:
		player.global_position = c + HERO[kind]
		player.snap_visual()
	if boss == null:
		for e in get_nodes_in_group("enemies"):
			if (e is Astrarch or e is Lunarch or e is Solarch) and not e.is_dead():
				_pose(e, c)
		return _late()
	var rig: CameraRig = arena.rig
	if _busy or frames < SETTLE or (rig._framing and absf(rig._current_distance - rig.frame_distance) > 0.3):
		return false     # the Astrarch's sealed arena pulls the camera back first; the Lunarch's open isles keep the usual distance
	_busy = true
	_shoot()
	return false


func _pose(e: Enemy, c: Vector3) -> void:
	boss = e
	boss.hold = true
	boss.set_physics_process(false)
	boss.global_position = c + STAND[kind]
	boss.rotation.y = deg_to_rad(TURN)
	boss.snap_visual()
	if with_guard:
		var g := SliceContent.ENEMIES[PLACES[kind][3]] as Dictionary
		var m := ModelLibrary.build(ModelLibrary.id_for(PLACES[kind][3]), g.color, g.element)
		arena.add_child(m)
		m.global_position = c + STAND[kind] + Vector3(8.0, 0, 0)
		m.rotation.y = deg_to_rad(TURN)
	frames = 0


func _shoot() -> void:
	arena.hud.visible = false
	root.scaling_3d_scale = 1.0
	boss.model.process_mode = Node.PROCESS_MODE_DISABLED  # one pose for every shot, before and after (step 658):
	boss.model._t = 0.2 * TAU / 7.0                       # wings level, at the point of the beat where it crosses zero
	boss.model._process(0.0)
	if room:
		await _room()
		quit()
		return
	await _save("whole")
	for n in boss.model.find_children("*%s*" % PLACES[kind][2], "", true, false):
		(n as Node3D).visible = false
	await _save("broken")
	await _more()
	quit()


## Runs the Astrarch's room alone (it stands still) until a stroke that is a new figure is warned, then live, in each phase.
func _room() -> void:
	var sky: AstrarchSky = (boss as Astrarch).sky
	boss.target = arena.player
	boss.center = arena.dungeon.layout.room_center("M")
	for ph in [1, 2, 3]:
		boss.phase = ph
		for m in sky.strokes:
			m.cancel()
		sky.strokes.clear()
		sky._step = 0
		sky._phase = ph
		root.scaling_3d_scale = 0.25
		for want in ["warn", "live"]:
			for i in 400:
				sky.tick(1.0 / 30.0)
				for t in boss.get_parent().get_children():
					if t is AttackTelegraph and not t.is_queued_for_deletion():
						t.set_process(false)      # on the room's clock, not the render's (a frame here can last a second)
						t._process(1.0 / 30.0)
				if i % 10 == 0:
					await process_frame
				if sky.lines().any(func(l): return l.live) if want == "live" else (not sky.strokes.is_empty() and sky.strokes[0]._t > 0.7):
					break
			root.scaling_3d_scale = 1.0
			await _save("room%d_%s" % [ph, want])


## What a one-off sheet adds after the two standard shots.
func _more() -> void:
	pass


func _save(what: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var path := "%s/%s_%s" % [out_dir, kind, what]
	img.save_png(path + ".png")
	var at := root.get_camera_3d().unproject_position(boss.global_position + Vector3(0, 2.5, 0))
	at *= Vector2(img.get_size()) / root.get_visible_rect().size   # the canvas is stretched to the window
	var size := Vector2(img.get_size()) * 0.36
	at = at.clamp(size * 0.5, Vector2(img.get_size()) - size * 0.5)
	img.get_region(Rect2i(Vector2i(at - size * 0.5), Vector2i(size))).save_png(path + "_near.png")
	print("saved ", path, ".png  camera ", snappedf(root.get_camera_3d().global_position.distance_to(boss.global_position), 0.1), " m away, t=", snappedf(time, 0.1))


func _late() -> bool:
	if time > 200.0:
		print("timed out: boss ", boss)
		quit(1)
	return false
