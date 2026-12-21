extends SceneTree
## Renders the Solarch's court in a fight (step 365, playtest 4 S2) and saves a PNG.
##   tools/sh/render.sh screenshot_solarch out.png [1|2|3] [warn|live]
## The fight runs to that phase, then the shot is taken when a sun-eye (phase 1: a flare) is in that part of its cycle.

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://solarch.png"
var phase := 3
var part := &"warn"
var entered := false
var cam: Camera3D
var ready_t := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	for n in [1, 2, 3]:
		if args.has(str(n)):
			phase = n
	if args.has("live"):
		part = &"live"
	var scratch := "user://solarch_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("skyreach").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	if time > 150.0:
		print("timed out")
		return true
	var player: PlayerController = arena.player
	if player == null:
		return false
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
		return false
	var d := arena.dungeon as DawnSanctum
	var c := d.court_center()
	if frames == 5:
		player.global_position = c + Vector3(3.0, 0.1, 8.0)
		player.snap_visual()
		cam = Camera3D.new()
		root.add_child(cam)
		cam.global_position = c + Vector3(0, 30.0, 25.0)
		cam.look_at(c + Vector3(0, 0, 1.0))
		cam.current = true
	for e in get_nodes_in_group("enemies"):
		if e is Solarch and not e.is_dead():
			if e.phase < phase:
				e.hp = e.max_hp * (float(Solarch.PHASE_HP[e.phase]) - 0.05)
			elif e.stage != Solarch.Stage.ROAR:
				ready_t += delta
	var watch: Array = d.court_flares if phase == 1 else d.court_eyes
	if ready_t > 2.0 and watch.any(func(h): return h.look() == part):
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path, " flares ", d.court_flares.map(func(h): return h.look()), " eyes ", d.court_eyes.map(func(h): return h.look()))
		return true
	return false
