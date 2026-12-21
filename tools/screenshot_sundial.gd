extends SceneTree
## Renders the Dawn Sanctum's sun-dial up close (step 355, playtest 4 S1) and saves a PNG.
##   tools/sh/render.sh screenshot_sundial out.png [unlit|half|lit|room] [lens]
## unlit: the shadow at rest; half: the beam half-way through warming it; lit: locked (glow, mark lit);
## room: puzzle 1's room from its middle a moment after the dial locks (the solved beat). `lens` shoots the lens room's dial.

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://sundial.png"
var mode := "unlit"
var lens := false
var entered := false
var cam: Camera3D
var shoot_at := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	for a in ["unlit", "half", "lit", "room"]:
		if args.has(a):
			mode = a
	lens = args.has("lens")
	var scratch := "user://sundial_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("skyreach").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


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
		arena.travel_to_region(player, RegionDef.by_key("skyreach").id)
		arena.dungeon_key = "sun"
		arena.build_dungeon()
		arena.enter_dungeon(player)
		entered = arena.dungeon is DawnSanctum
		frames = 0
		return time > 90.0
	var d := arena.dungeon as DawnSanctum
	var dl: SunDial = d.lens_dial if lens else d.dial
	if frames == 5:
		var c := d.layout.room_center("L" if lens else "C")
		player.global_position = c + Vector3(0, 0.1, 9.0)
		player.snap_visual()
		cam = Camera3D.new()
		root.add_child(cam)
		var at := dl.global_position + Vector3(0, dl.plate_radius * 1.25, 0)
		if mode == "room":
			var g: Vector3 = (d.lens_gate if lens else d.gate_g).global_position
			cam.global_position = c + Vector3(-4.0, 9.0, 10.0)
			cam.look_at(c.lerp(g, 0.5))
		else:
			var r := dl.plate_radius
			cam.global_position = at + Vector3(-1.6 * r, 2.2 * r, 2.6 * r)
			cam.look_at(dl.global_position + Vector3(0, r * 1.2, 0))
			cam.fov = 40.0
		cam.current = true
		if mode == "half":
			dl.sun_hit(Tuning.LENS_DIAL_TIME * 0.5)
		elif mode == "lit":
			dl.sun_hit(Tuning.LENS_DIAL_TIME + 0.1)
		return false
	if frames == 60 and mode == "room":
		dl.sun_hit(Tuning.LENS_DIAL_TIME + 0.1)
	if frames == (120 if mode == "room" else 90):
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " lit=", dl.is_lit, " progress=", dl.progress())
		return true
	return false
