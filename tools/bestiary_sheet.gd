extends SceneTree
## A contact sheet of the bestiary's model viewer (step 462): every kind as BestiaryView frames it, to see at a
## glance that each fits, faces the camera and stands on its plate.
## Run: tools/sh/render.sh bestiary_sheet <out.png> [half 0|1] [pose 0 idle | 1 | 2] [frame to shoot]     28-29 kinds a half
var frames := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var half := int(args[1]) if args.size() > 1 else 0
	var kinds := CompendiumPages.all_kinds()
	kinds = kinds.slice(0, 29) if half == 0 else kinds.slice(29)
	var grid := GridContainer.new()
	grid.columns = 8
	root.add_child(grid)
	for k in kinds:
		var cell := VBoxContainer.new()
		grid.add_child(cell)
		var l := Label.new()
		l.text = k
		cell.add_child(l)
		var v := BestiaryView.new(k)
		v.custom_minimum_size = Vector2(194, 190)
		v.clip_contents = true
		v._buttons[0].get_parent().visible = false
		v._taken = true
		cell.add_child(v)
		v.show_pose(mini(int(args[2]) if args.size() > 2 else 0, v.poses.size() - 1))


func _process(_delta: float) -> bool:
	frames += 1
	if frames == (14 if OS.get_cmdline_user_args().size() < 3 else int(OS.get_cmdline_user_args()[3]) if OS.get_cmdline_user_args().size() > 3 else 14):
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
		return true
	return false
