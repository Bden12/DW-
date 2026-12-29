extends SceneTree
## Store and share pictures (docs/PLAN-steam.md section 6): Cindrel posed in the real field, close up, with the game's own light.
## Each piece is rendered at its own shape, so nothing is cropped; `tools/store_art.py` adds the logo and the sizes.
##   python tools/sh/quiet_window.py "$GODOT" --path . --rendering-driver vulkan --audio-driver Dummy --resolution 640x360 --script res://tools/store_art.gd -- <out dir> <name:WxH:setting=value,...> ...
## Settings: col,row (field cell, "c=20;22"), dir (degrees the hero faces), yaw / pitch / dist / fov of the camera round the hero,
## x / y (metres the camera looks beside (minus: he stands right of the middle) and above his feet), arm (weapon family), act and t (action, seconds into it).

const BASE := {"c": "30;21", "dir": 0.0, "yaw": 25.0, "pitch": 4.0, "dist": 4.6, "fov": 32.0, "x": 0.0, "y": 1.0, "arm": "Longblade", "act": "", "len": 0.6, "t": 0.0, "roll": 0.0}

var arena: Node
var frames := 0
var out := "user://"
var jobs: Array = []
var _vp: SubViewport
var _cam: Camera3D
var _hero: CharacterBody3D
var _model: CreatureModel
var _wait := 0
var _clock := 0.0
var _job := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	for i in range(1, args.size()):
		var p := args[i].split(":")
		var j := BASE.duplicate()
		j.name = p[0]
		j.size = Vector2i(int(p[1].split("x")[0]), int(p[1].split("x")[1]))
		if p.size() > 2:
			for kv in p[2].split(",", false):
				var k := kv.split("=")
				j[k[0]] = k[1] if BASE[k[0]] is String else float(k[1])
		jobs.append(j)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	arena.forced_field_events = [&"elite", &"elite", &"elite", &"elite"]
	arena.forced_field_hunt = 0
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	if frames == 2:
		arena.travel_to_region(arena.player, SaltmereFlats.ID)
	if frames < 6 or not is_instance_valid(arena.field):
		return false
	arena.player.hp = arena.player.max_hp
	arena.hud.visible = false
	if _vp == null:
		_stage()
		return false
	arena.apply_look(1.0)
	if _job.is_empty():
		if jobs.is_empty():
			return true
		_job = jobs.pop_front()
		_pose(_job)
		_wait = 0
		_clock = 0.0
		return false
	_aim(_job)
	_clock += delta   # by the clock, not by frames: a big picture draws slowly
	if _wait == 0 and _clock > 0.7:   # settled into the idle first
		_wait = 1
		_clock = 0.0
		Engine.max_fps = 60
		if _job.act != "":
			_model.trigger(_job.act, _job.len)
	elif _wait == 1 and _clock >= float(_job.t):
		_model.process_mode = Node.PROCESS_MODE_DISABLED   # hold the pose while the shadows and the haze settle
		_wait = 2
	elif _wait > 1:
		_wait += 1
	if _wait == 14:
		_vp.get_texture().get_image().save_png("%s/%s.png" % [out, _job.name])
		print("wrote ", _job.name)
		_job = {}
	return false


func _stage() -> void:
	var player: PlayerController = arena.player
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.visible = false
	for n in arena.find_children("*", "Label3D", true, false):
		n.visible = false
	_vp = SubViewport.new()
	_vp.world_3d = root.world_3d
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.msaa_3d = Viewport.MSAA_4X
	root.add_child(_vp)
	_cam = Camera3D.new()
	_vp.add_child(_cam)
	_cam.current = true


func _pose(j: Dictionary) -> void:
	if _hero:
		_hero.free()
	var l: TileLayout = arena.field.layout
	var c: PackedStringArray = j.c.split(";")
	var at := l.center(int(c[0]), int(c[1]))
	var hit := root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0, 6, 0), at - Vector3(0, 6, 0), 1))
	if hit:
		at = hit.position
	arena.player.global_position = at + Vector3(0, 0.1, 0)   # grass and ambience follow the player
	_hero = CharacterBody3D.new()
	root.add_child(_hero)
	_hero.global_position = at
	_hero.rotation.y = deg_to_rad(j.dir)
	var f := SliceContent.form(&"cindrel")
	_model = ModelLibrary.build(f.id, f.color, f.element)
	_model.mover = _hero
	_hero.add_child(_model)
	if j.arm != "-":
		var w := SliceContent.weapon(j.arm)
		_model.hold(ModelLibrary.weapon_shape(w))
		if MoveSets.of(j.arm).get("dual", false):
			_model.hold_off(ModelLibrary.weapon_shape(w))
	_vp.size = j.size


func _aim(j: Dictionary) -> void:
	# yaw 0 looks the hero in the face
	var b := Basis(Vector3.UP, deg_to_rad(j.dir + j.yaw))
	var focus: Vector3 = _hero.global_position + b * Vector3(-j.x, j.y, 0)
	var back := b * (Basis(Vector3.RIGHT, deg_to_rad(j.pitch)) * Vector3(0, 0, -j.dist))
	_cam.fov = j.fov
	_cam.look_at_from_position(focus + back, focus)
	_cam.rotate_object_local(Vector3.BACK, deg_to_rad(j.roll))
