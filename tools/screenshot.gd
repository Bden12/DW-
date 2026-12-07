extends SceneTree
## Renders the test arena a few seconds in and saves a PNG.
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png

var arena: Node
var frames := 0
var out_path := "user://arena.png"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames % 20 == 0:
		player.swing()
	if frames == 260:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size())
		return true
	return false
