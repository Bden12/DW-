extends SceneTree
## Captures the area-change cover (ScreenTransition) at three moments: closing, shut with its
## caption, and opening on the new area.  tools/sh/render.sh screenshot_transition out.png
## (writes out_1.png, out_2.png, out_3.png).

var arena: Node
var frames := 0
var out_path := "user://transition.png"
var t0 := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 5:
		ScreenTransition.run(arena, arena.player, "Saltmere Flats",
			func(): arena.travel_to_region(arena.player, SaltmereFlats.ID))
		t0 = Time.get_ticks_msec()
	if t0 > 0:
		var ms := Time.get_ticks_msec() - t0
		for i in [[250, 1], [900, 2], [2200, 3]]:
			if ms >= i[0] and not FileAccess.file_exists(out_path.replace(".png", "_%d.png" % i[1])):
				root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%d.png" % i[1]))
		if ms > 2400:
			return true
	return false
