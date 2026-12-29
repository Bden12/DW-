extends SceneTree
## A siege heart's last stage as you see it (step 574): the bare side, its tell, the sweep and the end, from the game's own
## camera (55 degrees down, 14 m back), with a player at blade range. One strip of tiles per heart.
##   RES=1600x900 render.sh siege_heart_shot out.png [rot|blight|core] [field]     (`field`: where it stands in its region)
## Tiles: guarded (bare side near you), the tell, open with the root coming, the root closer, the last beat, the burst.

const SECS := [0.9, 0.0, 1.6, 2.3, 1.0, 1.45]   # when each tile is taken, from its own start
var out_path := "user://heart_fight.png"
var kind := "rot"
var in_field := false
var spot := Vector3.ZERO
var holder: Node3D
var h: RotHeart
var cam: Camera3D
var shots: Array[Image] = []
var t := 0.0
var tile := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		kind = args[1]
	in_field = args.has("field")
	Engine.max_fps = 60


func _scene() -> void:
	if holder != null:
		holder.free()
	holder = Node3D.new()
	root.add_child(holder)
	var look := WorldLook.build(holder)
	WorldLook.apply(look.env, look.sun, 1.0)
	var ground := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(120, 120)
	ground.mesh = pl
	ground.material_override = EnvMaterials.flat(Color(0.3, 0.33, 0.18) if kind != "core" else Color(0.3, 0.32, 0.32))
	holder.add_child(ground)
	h = RotHeart.new()
	h.blight = kind == "blight"
	h.core = kind == "core"
	if in_field:
		ground.hide()
		var f: FieldArea = GloamfenField.new() if kind == "blight" else (AetherworksField.new() if kind == "core" else SaltmereFlats.new())
		f.rng.seed = 7
		f.build()
		holder.add_child(f)
		f.siege.set_process(false)
		spot = f.siege.heart_spot()
	h.setup(spot, 5, Enums.Mode.NORMAL, 5)
	h.body_mesh.position.y = 1.6   # already up
	holder.add_child(h)
	h.stage = RotHeart.Stage.GUARDED
	h._gap = 1000.0
	h._runner_cd = 1000.0
	h._aim_t = 1000.0
	h._side_t = 1000.0
	h.side = 1 if tile == 1 else 0
	h.side_dir = 1
	h.side_next = posmod(h.side + 1, 3)
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	holder.add_child(pc)
	pc.set_physics_process(false)
	var a := h.side_angle(h.side)
	pc.global_position = spot + Vector3(cos(a), 0, sin(a)) * 4.0
	pc.rotation.y = atan2(cos(a), sin(a))
	pc.snap_visual()
	for c in root.get_children() + holder.get_children():
		if c is CanvasLayer:
			c.hide()
	cam = Camera3D.new()
	cam.fov = 45.0
	holder.add_child(cam)
	cam.current = true
	var at := (pc.global_position + spot) * 0.5 + Vector3(0, 1, 0)
	cam.look_at_from_position(at + Vector3(0, sin(deg_to_rad(55)), cos(deg_to_rad(55))) * 14.0, at)
	match tile:
		1: h._side_t = RotHeart.SIDE_TELL
		2, 3:
			h._open()
			h._timer = 100.0
			if h._sweeper:
				h._sweeper.life = 100.0
		4, 5:
			h.receive({"damage": h.max_hp * 9.0, "crit": false, "blocked": false}, null)


func _process(delta: float) -> bool:
	t += delta
	if tile < 0 or t >= (0.95 if tile == 1 else SECS[tile]):
		if tile >= 0:
			shots.append(root.get_viewport().get_texture().get_image())
		tile += 1
		if in_field and tile == 0:
			tile = 2   # one picture: the sweep
		elif in_field:
			shots[0].save_png(out_path)
			return true
		if tile >= SECS.size():
			_save()
			return true
		_scene()
		t = 0.0
	return false


func _save() -> void:
	var w := shots[0].get_width() / 2
	var hh := shots[0].get_height() / 2
	var sheet := Image.create(w * 3, hh * 2, false, shots[0].get_format())
	for i in shots.size():
		shots[i].resize(w, hh)
		sheet.blit_rect(shots[i], Rect2i(0, 0, w, hh), Vector2i(w * (i % 3), hh * (i / 3)))
	sheet.save_png(out_path)
