extends SceneTree
## Regions 1-3's guidance as the player sees it, through the game's own camera and HUD (step 546; region 4's: screenshot_sky_guide).
##   tools/sh/render.sh screenshot_region_guide out.png <spot>
## Region 1: floodgate, spirekey, sparks. Region 2: causeway, idol (just lit), vines, vat, pool, plates, valve (just turned).
## Region 3: relay (just lit), prism, yard (breakers), lift, lift2 (a stage lowered), breakers, crukey, gen (generator 1 just started).

const REGION := {"floodgate": "saltmere", "spirekey": "saltmere", "sparks": "saltmere",
	"causeway": "gloamfen", "idol": "gloamfen", "vines": "gloamfen", "vat": "gloamfen", "pool": "gloamfen", "plates": "gloamfen", "valve": "gloamfen",
	"relay": "aetherworks", "prism": "aetherworks", "yard": "aetherworks", "lift": "aetherworks", "lift2": "aetherworks", "breakers": "aetherworks", "crukey": "aetherworks", "gen": "aetherworks"}
const FIELD := ["causeway", "idol", "relay", "prism", "yard"]
var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://region_guide.png"
var what := "vat"
var entered := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out_path = args[0]
	if args.size() > 1: what = args[1]
	GameSettings.ensure_loaded()   # TEXT_SIZE=0|1|2 renders that Text size (never saved)
	if OS.get_environment("TEXT_SIZE") != "":
		GameSettings.set_value("text_size", int(OS.get_environment("TEXT_SIZE")))
	var scratch := "user://region_guide_%d.json" % OS.get_process_id()
	var key: String = REGION[what]
	var fixture: String = RegionDef.by_key("gloamfen" if key == "saltmere" else key).entry_fixture()
	SaveService.save(SaveService.load_progress(fixture), scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	var p: PlayerController = arena.player
	if p == null or time > 200.0:
		return time > 200.0
	p.hp = p.max_hp
	if not entered:
		if frames < 3:
			return false
		arena.travel_to_region(p, RegionDef.by_key(REGION[what]).id)
		if not what in FIELD:
			arena.enter_dungeon(p)
		entered = arena.dungeon != null or what in FIELD
		frames = 0
		return false
	if frames == 5:
		p.global_position = _spot() + Vector3(0, 0.1, 0)
		p.rotation.y = 0.0
		p.snap_visual()
	if frames >= 5 and frames < 58:
		for e in get_nodes_in_group("enemies"):
			if e.global_position.distance_to(p.global_position) < 34.0:
				e.queue_free()
	if frames == 30:
		match what:
			"idol": arena.field.idols[0].light()
			"relay":
				arena.field.puzzles.relays[0].is_lit = true
				arena.field.puzzles.relays[0].lit.emit(arena.field.puzzles.relays[0])
			"valve": arena.dungeon.valves[0].finish_turn()
			"lift2": arena.dungeon._start_generator(0, true)
			"gen": arena.dungeon.generators[0].finish_turn()
	if frames == 60:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path)
		return true
	return false


func _spot() -> Vector3:
	if what in FIELD:
		var f: FieldArea = arena.field
		match what:
			"causeway": return f.global_position + f.layout.center_v(f.layout.find("k")[-1]) + Vector3(0, 0, 6.0)
			"idol": return f.idols[0].global_position + Vector3(0, 0, 3.4)
			"relay": return f.puzzles.relays[0].global_position + Vector3(1.0, 0, 3.0)
			"prism": return f.puzzles._c(Vector2i(11, 20)) + Vector3(-2.0, 0, 3.0)
			"yard": return f.puzzles.breakers.global_position + Vector3(0.8, 0, 1.5)
	var d: DungeonBase = arena.dungeon
	var at := Vector3.ZERO
	match what:
		"floodgate": at = d.floodgate.position + Vector3(0, 0, 2.2)
		"spirekey", "crukey": at = d.key_door.position + (Vector3(0, 0, 2.4) if what == "spirekey" else Vector3(-2.4, 0, 0))
		"sparks": at = d.layout.center(d.layout.room_rect("g").position.x, d.layout.room_rect("g").position.y) + Vector3(1, 0, 1)
		"vines": at = d.layout.center(11, 22) + Vector3(2.0, 0, 0)
		"vat": at = d.layout.center(19, 27)
		"pool": at = d.layout.center(19, 14) + Vector3(0, 0, 1)
		"plates": at = d.layout.center(26, 22)
		"valve": at = d.valves[0].position + Vector3(1.6, 0, 1.0)
		"lift2": at = d.layout.center(25, 27)
		"lift": at = d.layout.center(25, 28)
		"breakers": at = d.breakers.position + Vector3(0.8, 0, 1.3)
		"gen": at = d.generators[0].position + Vector3(0, 0, 1.8)
	return d.global_position + at
