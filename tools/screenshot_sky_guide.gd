extends SceneTree
## Region 4's guidance as the player sees it, through the game's own camera and HUD (step 532).
##   tools/sh/render.sh screenshot_sky_guide out.png <lens|chasm|edge|aim|plate|crater|glass|board>
## lens: the Dawn Sanctum a moment after the Sunlens is won (message, tool line). chasm: the Moonwell's ledge (mural, ghost anchor).
## edge: the same from the brink with the Starhook out; aim: with the Sunlens held.
## plate: the moon-phase plate and its mural. crater: the Starfall's first islet. glass: its thornglass. board: just solved.

const KEY := {"lens": "sun", "chasm": "moon", "edge": "moon", "aim": "moon", "plate": "moon", "crater": "star", "glass": "star", "board": "star"}
var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://sky_guide.png"
var what := "chasm"
var entered := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_path = args[0]
	if args.size() > 1: what = args[1]
	GameSettings.ensure_loaded()   # TEXT_SIZE=0|1|2 renders that Text size (never saved)
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.set_value("text_size", int(OS.get_environment("TEXT_SIZE")))
	var scratch := "user://sky_guide_%d.json" % OS.get_process_id()
	SaveService.save(SaveService.load_progress(RegionDef.by_key("skyreach").entry_fixture()), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	arena.tool_films = false
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	var p: PlayerController = arena.player
	if p == null or time > 120.0:
		return time > 120.0
	p.hp = p.max_hp
	if not entered:
		if frames < 3:
			return false
		p.progress.grant_tool(ToolItem.STARHOOK)
		if what != "lens":
			p.progress.grant_tool(ToolItem.SUNLENS)
		arena.travel_to_region(p, RegionDef.by_key("skyreach").id)
		arena.dungeon_key = KEY[what]
		arena.build_dungeon()
		arena.enter_dungeon(p)
		entered = arena.dungeon != null
		frames = 0
		return false
	var d: DungeonBase = arena.dungeon
	if frames == 5:
		p.global_position = d.global_position + _spot(d) + Vector3(0, 0.1, 0)
		p.rotation.y = 0.0
		p.snap_visual()
	if what == "aim" and frames > 60:
		p.progress.tool_selected = ToolItem.SUNLENS
		p.rotation.y = 0.0
		Input.action_press(PlayerInput.action(p.player_id, "tool"))
	if frames == 120 and what == "lens":
		(d as DawnSanctum).debug_grant_sunlens(p)
		print("tool in hand: ", p.progress.tool_selected)
	if frames == 120 and what == "board":
		var b: ConstellationBoard = (d as StarfallSanctum).board
		for i in b.order:
			b.hook(i)
	if frames == 200:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return false


func _spot(d: DungeonBase) -> Vector3:
	match what:
		"lens": return d.layout.room_center("L") + DawnSanctum.LENS_STAND
		"chasm": return d.layout.center(15, 26)
		"edge", "aim":
			var m := d as MoonwellSanctum
			return m.chasm.position + Vector3(0, 0, m.chasm.size.y * 0.5 + 1.2)
		"plate": return (d as MoonwellSanctum).plate.position + Vector3(2.0, 0, 1.0)
		"crater": return d.layout.center(28, 17)
		"glass": return (d as StarfallSanctum).lens_front()
	return d.layout.room_center("K") + Vector3(-10.0, 0, 3.0)
