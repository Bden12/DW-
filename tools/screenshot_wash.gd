extends SceneTree
## Shoots the Custodian on its gantry through the game's own camera (step 680): what the room does, one picture a moment.
##   tools/sh/render.sh screenshot_wash <dir> [moment ...]
## Moments: warn (the boom about to start), run (the curtain on its way), plates (half health), open (it crosses the venting Custodian).
## Everything is driven by hand and then frozen, so a picture is the same moment every time.

const MOMENTS := ["warn", "run", "plates", "open"]

var arena: Node
var out_dir := "user://"
var moments: Array = MOMENTS
var frames := 0
var entered := false
var boss: Custodian
var clock := 0.0
var _busy := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	if args.size() > 1:
		moments = Array(args.slice(1))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var scratch := "user://wash_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("aetherworks").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)
	root.disable_3d = true     # nothing is drawn on the way there


func _process(delta: float) -> bool:
	frames += 1
	clock += delta
	var player: PlayerController = arena.player
	if clock > 200.0:
		return true
	if player == null or frames < 3 or _busy:
		return false
	player.hp = player.max_hp
	if not entered:
		arena.travel_to_region(player, RegionDef.by_key("aetherworks").id)
		arena.enter_dungeon(player)
		entered = arena.dungeon is Crucible
		frames = 0
		return false
	if frames == 5:
		player.global_position = arena.dungeon.layout.room_center("U") + Vector3(1.5, 0.1, 5.0)
		player.snap_visual()
	for e in get_nodes_in_group("enemies"):
		if e is Custodian and boss == null:
			boss = e
			boss.set_physics_process(false)
	if boss == null or not arena.rig._framing or absf(arena.rig._current_distance - arena.rig.frame_distance) > 0.3:
		return false
	_busy = true
	_shoot(player, arena.dungeon.layout.room_center("U"))
	return false


func _shoot(player: PlayerController, c: Vector3) -> void:
	arena.hud.visible = false
	boss.target = player
	boss._cu_room(0.0)
	var wash := boss.wash
	for what: String in moments:
		wash.rest()
		boss.phase2 = what == "plates"
		boss.global_position = Vector3(c.x + 1.0, boss.global_position.y, c.z - 1.0)
		boss.snap_visual()
		player.global_position = c + (Vector3(3.6, 0.1, 1.6) if what == "open" else Vector3(1.5, 0.1, 5.0))
		player.snap_visual()
		match what:
			"warn":
				_drive(wash, Tuning.CU_BOOM_FIRST + 0.8, player)
			"run":
				_drive(wash, Tuning.CU_BOOM_FIRST + Tuning.CU_BOOM_WARN + 1.6, player)
			"plates":
				_drive(wash, 2.6, player)
			"open":
				boss.cu = Custodian.Cu.VENT
				boss.animate("cu_vent", Tuning.CU_VENT)
				boss._cu_call_boom()
				_drive(wash, Tuning.CU_BOOM_WARN + 0.45, player)
		root.disable_3d = false
		for i in 40:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, what])
		print("saved ", what)
		root.disable_3d = true
		boss.cu = Custodian.Cu.NONE
	quit()


func _drive(wash: WashDown, seconds: float, player: PlayerController) -> void:
	for i in roundi(seconds * 60.0):
		wash.run(1.0 / 60.0, boss, player.global_position)
