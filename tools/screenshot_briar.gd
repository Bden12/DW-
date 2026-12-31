extends SceneTree
## Shoots the Thornwarden in his own room through the game's own camera (step 680): what the room does, one picture a moment.
##   tools/sh/render.sh screenshot_briar <dir> [moment ...]
## Moments: warn (a briar's strip), run (its front on the way to you), hedge (past half health), kneel (his bark rotted, a briar through him).
## Everything is driven by hand and then frozen, so a picture is the same moment every time.

const MOMENTS := ["warn", "run", "hedge", "kneel"]

var arena: Node
var out_dir := "user://"
var moments: Array = MOMENTS
var frames := 0
var entered := false
var boss: Thornwarden
var clock := 0.0
var _busy := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	if args.size() > 1:
		moments = Array(args.slice(1))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var scratch := "user://briar_shot_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("gloamfen").entry_fixture()), scratch)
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
		arena.travel_to_region(player, RegionDef.by_key("gloamfen").id)
		arena.enter_dungeon(player)
		entered = arena.dungeon is BlightrootHollow
		frames = 0
		return false
	if frames == 5:
		player.global_position = arena.dungeon.layout.room_center("B") + Vector3(1.5, 0.1, 5.0)
		player.snap_visual()
	for e in get_nodes_in_group("enemies"):
		if e is Thornwarden and boss == null:
			boss = e
			boss.called = true
			boss.set_physics_process(false)
	if boss == null or not arena.rig._framing or absf(arena.rig._current_distance - arena.rig.frame_distance) > 0.3:
		return false
	_busy = true
	_shoot(player, arena.dungeon.layout.room_center("B"))
	return false


func _shoot(player: PlayerController, c: Vector3) -> void:
	arena.hud.visible = false
	boss.target = player
	boss._tw_room(0.0)
	var bed := boss.bed
	for what: String in moments:
		bed.rest()
		boss.global_position = Vector3(c.x - 3.0, boss.global_position.y, c.z - 1.0)
		boss.snap_visual()
		var you := c + Vector3(1.5, 0.1, 5.0)
		if what == "kneel":
			you = boss.global_position + Vector3(2.4, 0.1, 0.6)
		player.global_position = you
		player.snap_visual()
		match what:
			"warn":
				bed._send(false, you, 1.0, false)
				_drive(bed, 0.75)
			"run":
				bed._send(false, you, 1.0, false)
				_drive(bed, Tuning.TW_BRIAR_WARN + 1.0)
			"hedge":
				boss.grown = true
				bed._send(false, c + Vector3(0, 0, -7.0), 1.0, true)
				_drive(bed, 4.2)
				bed._send(true, c + Vector3(8.0, 0, 0), 1.0, true)
				_drive(bed, 2.0)
			"kneel":
				bed.bulbs[0].global_position = boss.global_position + Vector3(-2.6, 0, 1.0)
				bed.bulbs[0].strike()
				bed.bulbs[0].burst([])
				_drive(bed, Tuning.TW_BRIAR_WARN + 0.85)
		root.disable_3d = false
		for i in 40:
			await process_frame
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, what])
		print("saved ", what)
		root.disable_3d = true
	quit()


func _drive(bed: BriarBed, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		bed._move(1.0 / 60.0, boss)
		bed._wither(1.0 / 60.0)
