extends SceneTree
## Renders a second floor (step 427, docs/PLAN-knellborn.md) from the game camera, several views in one run:
##   tools/sh/render.sh screenshot_under <out_dir> <region key> <view>[,<view>...]
##   view: a room's letter on the floor's map (Q H P C ...), `X+dx+dz` off its middle, `stair` (the way down in the boss hall above),
##   `locks` / `lockslow` (the Belfry's tides), `boss` (the Knellborn waking), `knell` (mid-Knell).
##   `face` / `side` / `back` (the Knellborn held still in idle, turned).
##   `open` (left open in phase 2, its room still running),
##   `shut` / `tuck` (Vesper held still with its wings folded: the Knell's fold, the dive's).
##   `flock` / `lamps` / `ways` (the Barrow's three puzzles, awake); `circuit` / `belts` / `hammers` (the Strike Floor's); `glass` / `folded` / `rings` / `eclipse` (the Nadir's).
##   T=60 takes the shot after that many frames. DISTORT=darkness,hazard_mix renders the floor Distorted. DIST=26 PITCH=50 pull the camera back. Enemies are kept out of every view but the boss's.

var arena: Node
var out_dir := ""
var region := "saltmere"
var views: PackedStringArray = []
var at_view := -1
var t := 0
var ready_ := false
var boss: Knellborn
var waited := 0
const STAGED := ["knell", "open", "drive", "cross", "crossing", "hammerfall", "sweep", "vents", "live", "resound", "again", "cut", "starfall", "shut", "tuck", "face", "side", "back"]   # Bellwether's Drive with its ghost at a run, the flock's lanes marked, the flock crossing
const BOSS_VIEWS := ["boss", "shut", "tuck", "knell", "drive", "cross", "crossing", "hammerfall", "sweep", "vents", "live", "resound", "again", "cut", "starfall", "open", "face", "side", "back"]
const YAW := {"face": Vector3.BACK, "side": Vector3.RIGHT, "back": Vector3.FORWARD}   # held still, turned: towards the camera, across it, away
const KLAXON := {"resound": "resound", "again": "resound", "cut": "cut", "starfall": "starfall", "hammerfall": "hammerfall", "sweep": "sweep", "vents": "vents", "live": "rails"}   # view -> the move; "live" in phase 2
const AT := {"resound": 2.4, "again": 4.4, "cut": 0.6, "starfall": 2.4}   # view -> seconds into the move
const PUZZLES := ["flock", "lamps", "ways", "circuit", "belts", "hammers", "glass", "folded", "rings", "eclipse"]
var _shown := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	region = args[1] if args.size() > 1 else region
	views = (args[2] if args.size() > 2 else "Q").split(",")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var p := SaveService.load_progress("res://tests/fixtures/%s_entry.json" % ("spire" if region == "saltmere" else region))
	p.modes_unlocked.append(Enums.Mode.HARD)
	p.mode = Enums.Mode.HARD
	p.level = 58
	var scratch := "user://under_shot_%d.json" % OS.get_process_id()
	SaveService.save(p, scratch)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = scratch
	root.add_child(arena)


func _process(_delta: float) -> bool:
	var player: PlayerController = arena.player
	t += 1
	if player == null or t < 3:
		return t > 5000
	player.max_hp = maxf(player.max_hp, 1.0e7)
	player.hp = player.max_hp * (0.62 if views[maxi(at_view, 0)] == "knell" else 1.0)
	if not ready_:
		ready_ = true
		arena.travel_to_region(player, RegionDef.by_key(region).id)
		SmokeUnder.above(arena, player)
		arena.enter_dungeon(player)
		arena.dungeon.run.start()
		arena.dungeon.open_portal()
		var s := UnderTrip.open_stair(arena)
		if views[0] == "stair":
			at_view = 0
			t = 10
			_put(player, s.global_position + Vector3(3.0, 0, 5.0))
			return false
		if OS.get_environment("DISTORT") != "":   # the floor as a Distorted run meets it
			var d := Distortion.new()
			d.dungeon_id = arena.dungeon.dungeon_id
			d.mode = arena.dungeon.mode
			for m in OS.get_environment("DISTORT").split(","):
				d.mods.append(StringName(m))
			arena.dungeon.distortion = d
		UnderTrip.go_down(arena, player)
		_next(player)
		return false
	var v := views[at_view]
	if v not in BOSS_VIEWS:
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(player.global_position) < 40.0:
				e.queue_free()
	elif boss == null:
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if e is Knellborn:
				boss = e
		t = mini(t, 10) if boss == null and waited < 900 else t   # the clock starts when it stands there, however slow the frames
		waited += 1
	if v in STAGED and boss != null and t < 90:   # nothing of its own first: a charge would leave it off the picture
		boss.hold = true
		boss.global_position = (arena.dungeon as UnderFloor).boss_centre() + Vector3(0, 0, 2)
		_put(player, (arena.dungeon as UnderFloor).boss_centre() + Vector3(0, 0, 8.5))
	if v in YAW and boss != null and t >= 90:
		if t == 90:
			arena.rig.frame_room(arena.dungeon.boss_centre(), arena.dungeon.boss_half() * 2.0, arena.dungeon.room_frame)
			arena.rig._current_distance = arena.rig.frame_distance
			boss.moves.cancel_all()
		boss.face(YAW[v], 1.0, 100.0)
	if v in ["shut", "tuck"] and boss != null and t == 90:   # held, so it stays in the picture: the pose and nothing else
		arena.rig.frame_room(arena.dungeon.boss_centre(), arena.dungeon.boss_half() * 2.0, arena.dungeon.room_frame)
		arena.rig._current_distance = arena.rig.frame_distance
		boss.moves.cancel_all()
		boss.animate("vs_fold" if v == "shut" else "vs_tuck", 4.0)
	if v in ["shut", "tuck"] and boss != null and t > 90:   # held at its end pose every frame: a slow frame outlasts the clip
		boss.model._action = "vs_fold" if v == "shut" else "vs_tuck"
		boss.model._action_len = 4.0
		boss.model._action_t = 3.6
	elif v in STAGED and v not in YAW and boss != null and t == 90:
		boss.hold = false
		if v != "knell":   # as a sealed boss room is framed (TestArena)
			arena.rig.frame_room(arena.dungeon.boss_centre(), arena.dungeon.boss_half() * 2.0, arena.dungeon.room_frame)
			arena.rig._current_distance = arena.rig.frame_distance
	if v in STAGED and v not in ["shut", "tuck"] and v not in YAW and boss != null and t == 90:   # straight into it, with a wound to show on the HP bar
		if v == "knell":
			boss._begin_knell()
		elif v == "open":   # left open in phase 2 with its room running (step 663)
			boss.phase = 2
			boss._phase_began()
			var m := PatternMove.new("snap" if boss is Klaxon else "cut")
			m.opening = 6.0
			boss.moves.start(m, boss, player, 1.0, true)
			boss._cur = m
			boss._enter(Knellborn.Stage.MOVE, 0.0)
		else:
			boss.phase = 2 if v == "drive" else 3
			boss.moves.cancel_all()
			if v in KLAXON:
				boss.phase = 2 if v == "live" else 1
				boss.use(KLAXON[v])
				if v == "live" or boss is Vesper and v != "cut":
					boss.phase = 2
					boss._phase_began()
			else:
				boss.use("drive" if v == "drive" else "flock")
	if v == "knell" and boss != null and t == 118:
		BellWound.add(player, player.max_hp * 0.2)
	var wait := 28
	if v == "boss":
		wait = 190
	elif v in ["shut", "tuck"] or v in YAW:
		wait = 150
	elif v == "knell":
		wait = 124
	elif v in PUZZLES:
		wait = 150
	elif v == "open":
		wait = 100
		var near_it: bool = t > 90 and boss.is_open() and boss._cur.opening_left < 6.0 - 1.4 and (boss is Vesper or boss.panels.any(func(h): return h.look() == "live"))
		if not near_it and t < 700:
			return false
	elif v in STAGED:
		wait = 94 if v in KLAXON else 100
		var m = boss._cur if boss != null and t >= 90 else null
		var ready_now: bool = m != null and (v not in KLAXON or m.id == KLAXON[v]) and (m.beat == BossMove.Beat.TELL if v in ["cross", "vents", "hammerfall", "live", "resound", "cut", "starfall"] else (m.beat == BossMove.Beat.ACTIVE and (v != "drive" or m.running)))
		_shown = _shown + 1 if ready_now else 0
		if v in AT:   # by the move's own clock
			_shown = 99 if m is PatternMove and m.id == KLAXON[v] and m._t >= AT[v] else 0
		if _shown < (6 if v == "drive" else 4 if v in KLAXON else 12) and t < 700:
			return false
	if OS.get_environment("T") != "":
		wait = int(OS.get_environment("T"))
	if t < wait:
		return false
	if v == "lamps" and t < 1500:   # while the way is lit: it lasts a couple of seconds, however slow the frames
		var g = arena.dungeon.graves
		if g._glow.size() < 4:
			g.light(1)
			return false
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, v])
	print("saved %s at %s" % [v, player.global_position])
	if v in ["shut", "tuck"]:
		print("  pose %s, fold %.2f" % [boss.model._action, boss.model._ch("fold")])
	if v in PUZZLES:
		print("  frame %s, on %s, rig framing %s at %.1f m" % [arena.dungeon.puzzle_frame(player.global_position), arena.dungeon._framed, arena.rig._framing, arena.rig.frame_distance])
	if at_view + 1 >= views.size():
		return true
	if v == "stair":
		UnderTrip.go_down(arena, player)
	_next(player)
	return false


func _put(player: PlayerController, at: Vector3) -> void:
	player.global_position = at + Vector3(0, 0.1, 0)
	player.snap_visual()
	arena.rig.clear_frame()
	arena.rig.global_position = player.global_position
	if OS.get_environment("DIST") != "":
		arena.rig.distance = float(OS.get_environment("DIST"))
		arena.rig.pitch_degrees = float(OS.get_environment("PITCH")) if OS.get_environment("PITCH") != "" else 45.0


func _next(player: PlayerController) -> void:
	at_view += 1
	t = 3
	var v := views[at_view]
	var f: UnderFloor = arena.dungeon
	match v:
		_ when v in BOSS_VIEWS:
			_put(player, f.boss_centre() + Vector3(0, 0, 9))
		"locks", "lockslow":
			if v == "lockslow":
				f.locks.turn()
			_put(player, f.locks.global_position + TideLocks.ISLES["middle" if v == "locks" else "south"] + Vector3(0, 0, 1))
		"flock":
			f.flock.wake()
			_put(player, f.flock.global_position + Vector3(1.5, 0, 1))
		"lamps":
			_put(player, f.graves.global_position + GraveLanterns.lamp_point(1) + Vector3(0, 0, 1.6))
			f.graves.light(1)
		"ways":
			f.ways.wake()
			f.ways.open_tap()
			_put(player, f.ways.global_position + Vector3(0, 0, 3))
		"glass", "folded":
			var leg := 0 if v == "glass" else 2
			_put(player, f.bridge.global_position + UnseenBridge.ledge(leg) + Vector3(2.4, 0, 0))
			f.bridge._echo = {}
			f.bridge.ring(leg)
			f.bridge.set_physics_process(false)   # held as the echo nears the far side
			for i in (30 if leg == 0 else 34):
				f.bridge.advance(0.05, [])
		"rings":
			f.rings.wake()
			_put(player, f.rings.global_position + Vector3(-3, 0, 6))
		"eclipse":
			_put(player, f.walk.global_position + EclipseWalk.at_u(26.0))
		"circuit":
			f.circuit.wake()
			var fed := 0
			for cell in f.circuit.board.answer:   # half solved
				fed += 1
				while fed % 3 != 0 and f.circuit.plates[cell].turned != f.circuit.board.answer[cell]:
					f.circuit.plates[cell].interact(player)
			_put(player, f.circuit.global_position + Vector3(2.3, 0, 2.3))
		"belts":
			f.belts.wake()
			_put(player, f.belts.global_position + Vector3(0, 0, 3))
		"hammers":
			_put(player, f.hammers.global_position + HammerLine.at_u(34.0, 0))
		_:
			var parts := v.split("+")
			_put(player, f.layout.room_center(parts[0]) + (Vector3(float(parts[1]), 0, float(parts[2])) if parts.size() > 2 else Vector3(0, 0, 3)))
