extends SceneTree
## Renders Specimen Zero in arena M (the Crucible) and saves a PNG (step 247, R3-16). Goes straight to the Aetherworks and
## through the Crucible's door (as the bot's `--at boss`), drops the player in the arena's north half so the gates seal and
## it comes, then poses the shot:
##   sweep  - phase 1: the low beam mid-turn, its red ghost ahead, the blue gap ring
##   breach - phase 2: the coolant vent lines, the rails, the prisms and the receiver, mid-sweep
##   vent   - it has overheated (the opening)
##   gate1  - 75%: the shield, the green heal motes, the boss bar's "Destroy the elites: n/N" (step 294)
##   gate2  - 25%: stunned in its shell, six Elites, the laser patterns
##   tools/sh/render.sh screenshot_zero out.png [sweep|breach|vent]

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://zero.png"
var shot := "breach"
var entered := false
var posed_at := -1.0
var sz: SpecimenZero


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		shot = args[1]
	var scratch := "user://zero_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("aetherworks").entry_fixture()), scratch)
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
		arena.travel_to_region(player, RegionDef.by_key("aetherworks").id)
		arena.enter_dungeon(player)
		entered = arena.dungeon is Crucible
		frames = 0
		return time > 90.0
	var d := arena.dungeon as Crucible
	var c: Vector3 = d.layout.room_center("M")
	if frames == 5:
		player.global_position = c + Vector3(2.0, 0.1, -9.0)
		player.snap_visual()
	if sz == null:
		for e in arena.get_tree().get_nodes_in_group(d.zero_room.group_name()):
			if e is SpecimenZero:
				sz = e
		return time > 90.0
	var to: Vector3 = sz.global_position - player.global_position
	to.y = 0
	player.rotation.y = atan2(-to.x, -to.z)
	if posed_at < 0.0:
		sz._attack_timer = 99.0
		if frames < 120:
			return false
		posed_at = time
		sz.target = player
		if shot == "breach":
			sz.hp = sz.max_hp * 0.6
			sz._check_phase()
			sz._enter(SpecimenZero.Stage.IDLE, 0.0)
			sz._attack_timer = 2.0   # the Breach settles in, then it flares
		elif shot == "gate1":
			sz.hp = sz.max_hp * 0.8
			sz.receive({"damage": sz.max_hp * 0.06, "crit": false, "blocked": false, "dot": false}, player)
		elif shot == "gate2":
			sz.gates_done = 1
			sz.hp = sz.max_hp * 0.27
			sz.receive({"damage": sz.max_hp * 0.03, "crit": false, "blocked": false, "dot": false}, player)
		else:
			sz._attack_timer = 0.1
		sz._move_index = 0   # "sweep" first
		return false
	var ready := false
	match shot:
		"sweep", "breach":
			ready = sz.stage == SpecimenZero.Stage.SWEEP and sz._turned > 2.2
		"vent":
			ready = sz.stage == SpecimenZero.Stage.VENT and sz._stage_t < Tuning.SZ_VENT[sz.phase] - 0.6
		"gate1":
			ready = time - posed_at > 6.0 and sz.hp > sz.max_hp * 0.77
		"gate2":
			ready = time - posed_at > 8.0
	if ready or time - posed_at > 25.0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size(), " stage=", SpecimenZero.Stage.keys()[sz.stage],
			" phase=", sz.phase, " t=", snappedf(time, 0.1))
		return true
	return false
