extends SceneTree
## Step 179 (docs/PLAN-vfx.md): a filmstrip of the build-system effects, so each look can be judged
## frame by frame and old against new. Each effect plays on dummy enemies in a Spire room, seen from
## the game camera; a few frames after it starts are cropped and stitched into one row per effect.
##   tools/sh/render.sh fx_gallery out.png [reactions] [frame times in ms, comma-separated]
## Sets: "reactions" (shatter, conduct, blight, sunder, arc_bleed), "statuses" (the nine StatusFx
## looks on the big dummy) and "procs" (surge, mend, mana, echo on the big dummy; the barrier on the
## player, breaking at 450 ms). Enemies are frozen (process off) so
## only the effect moves. Game time runs at TIME_SCALE while effects play, so the frame times land
## close to what was asked even when the software renderer is slow.

const SETS := {"reactions": [&"shatter", &"conduct", &"blight", &"sunder", &"arc_bleed"],
	"statuses": [Enums.Status.BLEED, Enums.Status.BIND, Enums.Status.BLIND, Enums.Status.WEAKEN,
		Enums.Status.EXPOSED, Enums.Status.RALLIED, Enums.Status.FORTIFIED, Enums.Status.HASTENED,
		Enums.Status.SUNDERED],
	"loops": [Enums.Status.BURN, Enums.Status.SHOCK, Enums.Status.CHILL, Enums.Status.NUMB, Enums.Status.POISON],
	"elements": [&"pyre", &"tide", &"storm", &"maw", &"quake"],
	"procs": [&"surge", &"mend", &"mana", &"echo", &"barrier"],
	"distort": [&"engine", &"core", &"curse"], "curse": [&"curse"]}
## Frame times per set when none are given (statuses loop, so they are spread wider).
const DEFAULT_MS := {"reactions": [60, 180, 360, 600], "statuses": [250, 650, 1050, 1450],
	"loops": [250, 650, 1050, 1450], "elements": [60, 180, 360, 600],
	"procs": [60, 180, 360, 600], "distort": [300, 900, 1500, 2100], "curse": [300, 900, 1500, 2100]}
const CROP := Rect2i(460, 0, 680, 476)   # the part of the 1600x900 frame around the dummies
const CELL := Vector2i(400, 280)           # each frame is scaled to this in the strip
const TIME_SCALE := 0.15

var arena
var frames := 0
var time := 0.0
var out_path := "user://fx_gallery.png"
var set_name := "reactions"
var shots_ms: Array = []
var live: Node3D   # the status effect playing (freed before the next)
var ids: Array = []
var idx := -1          # the effect playing
var t_fx := 0.0        # seconds since it started
var shot := 0
var target: Enemy
var linked: Array = []
var strip: Image
var c := Vector3.ZERO
var wait := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		set_name = args[1]
	if args.size() > 2:
		shots_ms = Array(args[2].split(",")).map(func(s): return int(s))
	ids = SETS[set_name]
	if shots_ms.is_empty():
		shots_ms = DEFAULT_MS[set_name]
	strip = Image.create(CELL.x * shots_ms.size(), CELL.y * ids.size(), false, Image.FORMAT_RGB8)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	if arena.dungeon == null:
		if arena.player:
			arena.travel_to_region(arena.player, SaltmereFlats.ID)
		frames = 0
		return time > 90.0
	var d: DrownedSpire = arena.dungeon
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if frames == 3:
		c = d.layout.room_center("C")
		for r in d.rooms:
			r.process_mode = Node.PROCESS_MODE_DISABLED
		for h in arena.get_tree().get_nodes_in_group("hazards"):
			if h.global_position.distance_to(c) < 16.0:
				h.queue_free()
		player.global_position = c + Vector3(0, 0.1, 4.2)
		player.rotation.y = 0.0
		arena.rig.yaw = 0.0
	if frames == 20:
		target = _dummy("Gloomtoad", c + Vector3(0, 0, -0.5))
		linked = [_dummy("Gristlehop", c + Vector3(-3.0, 0, 1.2)), _dummy("Gristlehop", c + Vector3(3.0, 0, 1.2))]
	if frames < 80:
		return false
	Engine.time_scale = TIME_SCALE
	if idx < 0 or (shot >= shots_ms.size() and wait <= 0):
		idx += 1
		if idx >= ids.size():
			strip.save_png(out_path)
			print("saved ", out_path)
			return true
		shot = 0
		t_fx = 0.0
		_start(d, player, ids[idx])
		return false
	if shot >= shots_ms.size():
		wait -= 1   # let the last effect clear before the next one
		return false
	t_fx += delta
	if set_name == "procs" and ids[idx] == &"barrier" and t_fx >= 0.45:
		player.barrier = 0.0
	if t_fx * 1000.0 >= float(shots_ms[shot]):
		_grab(shot, idx)
		print("%s frame %d at %d ms" % [ids[idx], shot, roundi(t_fx * 1000.0)])
		shot += 1
		if shot >= shots_ms.size():
			wait = 70
	return time > 300.0


func _start(d: Node, player: PlayerController, id) -> void:
	if live != null and is_instance_valid(live):
		live.queue_free()
	if d is DrownedSpire:
		d.distortion = null
	player.global_position = c + Vector3(0, 0.1, 4.2)
	match set_name:
		"reactions":
			var links := linked if id in [&"conduct", &"arc_bleed", &"shatter", &"blight"] else []
			ReactionFx.play(d, id, target.global_position, links, target)
		"elements":
			ElementFx.play(d, id, target.global_position, linked, 5.0)
		"statuses", "loops":
			var body := FxKit.body_of(target)
			live = StatusFx.make(id, body.x, body.y)
			d.add_child(live)
			live.global_position = target.global_position
		"distort", "curse":
			match id:
				&"engine":
					var eng := DistortionEngine.new()
					d.add_child(eng)
					eng.global_position = c + Vector3(0, 0, 1.8)
					live = eng
				&"core":
					var pk := Pickup.spawn(d, c + Vector3(0, 0, 1.8), Pickup.Kind.ITEM, 1, {"type": "material",
						"item": Distortion.core_id(Enums.Element.WATER), "name": "Aether Core", "color": Color(0.55, 0.8, 1.0)},
						func(_p): return false, RandomNumberGenerator.new())
					pk.set_physics_process(false)
					pk.global_position = c + Vector3(0, 0.6, 1.8)
					live = pk
				&"curse":
					var dis := Distortion.new()
					dis.curses.append(&"dim_mind")
					dis.curses.append(&"lasting_weaken")
					d.distortion = dis   # the arena hands a dungeon's distortion to the player each frame
					player.global_position = c + Vector3(0, 0.1, 2.4)   # nearer, so the sign is in frame
		"procs":
			match id:
				&"surge": ProcFx.surge(target)
				&"mend": ProcFx.mend(target)
				&"mana": ProcFx.mend(target, true)
				&"echo": ProcFx.echo(target)
				&"barrier": player.barrier = player.max_hp * 0.3


func _dummy(kind: String, at: Vector3) -> Enemy:
	var e: Enemy = arena.spawn_test_enemy(kind, 0)
	e.global_position = at
	e.rotation.y = 0.0
	e.process_mode = Node.PROCESS_MODE_DISABLED
	return e


func _grab(col: int, row: int) -> void:
	var img := root.get_viewport().get_texture().get_image()
	var part := img.get_region(CROP)
	part.convert(Image.FORMAT_RGB8)
	part.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	strip.blit_rect(part, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, row * CELL.y))
