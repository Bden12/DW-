extends SceneTree
## Renders the whole Drowned Spire from straight above (an orthographic overview) and saves a
## PNG, e.g. for the GDD. "hard" builds the Hard layout (cracked wall, hidden room).
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/dungeon_overview.gd -- out.png [normal|hard]

var arena: Node
var frames := 0
var out_path := "user://overview.png"
var hard := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	hard = args.size() > 1 and args[1] == "hard"
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)
	# The camp is its own area: go through the Realm Portal so the region (field + Spire) is loaded.
	arena.travel_to_region(arena.player, SaltmereFlats.ID)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1 and hard:
		arena.progress.record_clear(DrownedSpire.ID, 700.0, Enums.Mode.NORMAL)
		arena.set_mode(Enums.Mode.HARD)
	if frames == 3:
		arena.hud.visible = false
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		var b: Rect2 = arena.dungeon.layout.bounds()
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = b.size.y + 10.0
		cam.far = 400.0
		arena.add_child(cam)
		cam.global_position = Vector3(b.get_center().x, 150.0, b.get_center().y)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		cam.current = true
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-70, 30, 0)
		sun.light_energy = 0.5
		arena.add_child(sun)
	if frames == 30:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return false
