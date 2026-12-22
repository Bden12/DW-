extends SceneTree
## Step 388: the four shapes of Hard's extra boss attack (HardStrike) on the Spire's floor, a warning and a strike of each, as one sheet.
##   tools/sh/render.sh hard_move_gallery out.png
const KINDS := ["Solarch", "Thornwarden", "Lunarch", "Astrarch"]   # rings, chase, lanes, wedge
const AT := [[0.7, 2.3], [1.5, 1.78], [0.9, 1.27], [1.3, 1.75]]   # s into the move: the warning, the strike

var arena
var frames := 0
var time := 0.0
var out_path := "user://hard_moves.png"
var shots: Array = []
var i := -1
var boss: Enemy
var t := 0.0
var part := 0
var spot := Vector3.ZERO


func _initialize() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		out_path = OS.get_cmdline_user_args()[0]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	if arena.dungeon == null:
		if arena.player:
			arena.travel_to_region(arena.player, SaltmereFlats.ID)
		frames = 0
		return time > 60.0
	var player: PlayerController = arena.player
	player.max_hp = 1.0e7
	player.hp = player.max_hp
	if frames == 3:
		for r in arena.dungeon.rooms:
			r.process_mode = Node.PROCESS_MODE_DISABLED
		spot = arena.dungeon.layout.room_center("C")
		for h in arena.get_tree().get_nodes_in_group("hazards"):
			if h.global_position.distance_to(spot) < 20.0:
				h.queue_free()
	if frames < 40:
		return false
	player.global_position = spot + Vector3(0, 0.1, 3.5)
	player.rotation.y = 0.0
	arena.rig.yaw = 0.0
	if boss == null:
		i += 1
		if i >= KINDS.size():
			return _save()
		boss = SliceContent.make_enemy(KINDS[i])
		boss.setup(KINDS[i], 40, Enums.Variant.NORMAL, 7, Enums.Mode.NIGHTMARE)
		arena.dungeon.add_child(boss)
		boss.set_physics_process(false)
		boss.global_position = spot + Vector3(0, 0, -3.0)
		boss.rotation.y = PI
		boss.target = player
		boss.hard_move_time()
		boss.hard_move_time()
		t = 0.0
		part = 0
		return false
	t = boss.hard.move._clock if boss.hard.running() else 99.0
	if t >= float(AT[i][part]):
		var img := root.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(img.get_width() / 2, img.get_height() / 2)
		shots.append(img)
		part += 1
		if part == 2:
			boss.free()
			boss = null
	return time > 200.0


func _save() -> bool:
	var w: int = shots[0].get_width()
	var h: int = shots[0].get_height()
	var sheet := Image.create(w * 2, h * KINDS.size(), false, Image.FORMAT_RGB8)
	for k in shots.size():
		sheet.blit_rect(shots[k], Rect2i(0, 0, w, h), Vector2i((k % 2) * w, (k / 2) * h))
	sheet.save_png(out_path)
	print("saved ", out_path)
	return true
