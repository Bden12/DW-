extends SceneTree
## Step 179 (docs/PLAN-vfx.md): a filmstrip of the build-system effects, so each look can be judged
## frame by frame and old against new. Each effect plays on dummy enemies in a Spire room, seen from
## the game camera; a few frames after it starts are cropped and stitched into one row per effect.
##   tools/sh/render.sh fx_gallery out.png [reactions] [frame times in ms, comma-separated]
## Sets: "reactions" (shatter, conduct, blight, sunder, arc_bleed), "statuses" (the nine StatusFx
## looks on the big dummy) and "procs" (surge, mend, mana, echo on the big dummy; the barrier on the
## player, breaking at 450 ms). A reaction's own name, "shatter" (step 565), "conduct", "blight", "sunder",
## "arc_bleed" or "overload" (step 569), runs the whole reaction through Reactions.run, a row each for one enemy,
## a kill, three splashed (with a red tell under one, which must stay readable), a mini-boss and, for sunder and
## overload, a plated robot. "ground" runs the two field reactions (flashfire, with a kill, and steam); "primed"
## the pulse on enemies the player could combo.
## Enemies are frozen (process off) so
## only the effect moves. Game time runs at TIME_SCALE while effects play, so the frame times land
## close to what was asked even when the software renderer is slow.

## Step 569: the sets that film a real reaction with the camera held over the dummies, a row per case.
const COMBOS := {"shatter": [&"normal", &"kill", &"splash", &"boss"], "conduct": [&"normal", &"kill", &"splash", &"boss"],
	"blight": [&"normal", &"kill", &"splash", &"boss"], "sunder": [&"normal", &"kill", &"splash", &"boss", &"robot"],
	"arc_bleed": [&"normal", &"kill", &"splash", &"boss"], "overload": [&"normal", &"kill", &"splash", &"boss", &"robot"],
	"cauterize": [&"normal", &"kill", &"splash", &"boss"], "septic": [&"normal", &"kill", &"splash", &"boss"],
	"rupture": [&"normal", &"kill", &"splash", &"boss"], "immolate": [&"normal", &"kill", &"splash", &"boss"],
	"frostbite": [&"normal", &"kill", &"splash", &"boss"], "exsanguinate": [&"normal", &"kill", &"splash", &"boss"],
	"slag": [&"normal", &"kill", &"splash", &"boss"], "black_ice": [&"normal", &"kill", &"splash", &"boss"],
	"deep_freeze": [&"normal", &"kill", &"splash", &"boss"], "brittle": [&"normal", &"kill", &"reeling", &"boss"],
	"neurotoxin": [&"normal", &"kill", &"splash", &"boss"], "short_out": [&"normal", &"kill", &"splash", &"boss"],
	"lightning_rod": [&"normal", &"kill", &"splash", &"boss"], "wither": [&"normal", &"kill", &"splash", &"boss"],
	"blister": [&"normal", &"kill", &"splash", &"boss"],
	"ground": [&"flashfire", &"steam"], "primed": [&"primed"]}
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
	"procs": [60, 180, 360, 600], "distort": [300, 900, 1500, 2100], "curse": [300, 900, 1500, 2100],
	"shatter": [40, 100, 180, 320, 600, 1100, 1900], "conduct": [50, 100, 180, 300, 500, 900, 1600],
	"blight": [80, 200, 320, 500, 800, 1300, 2000], "sunder": [50, 110, 200, 350, 600, 1100, 1800],
	"arc_bleed": [70, 180, 300, 420, 620, 1000, 1700], "overload": [80, 170, 240, 360, 600, 1100, 1800],
	"cauterize": [80, 200, 280, 400, 650, 1000, 1700], "septic": [40, 180, 360, 500, 700, 1100, 1800],
	"rupture": [80, 180, 240, 330, 550, 900, 1600], "immolate": [60, 180, 280, 420, 650, 950, 1500],
	"frostbite": [100, 240, 330, 600, 1200, 1900, 2150], "exsanguinate": [80, 200, 300, 400, 500, 700, 1100],
	"slag": [120, 240, 360, 520, 750, 1100, 1700], "black_ice": [100, 200, 280, 380, 600, 1000, 1500],
	"deep_freeze": [100, 220, 320, 450, 650, 1000, 1600], "brittle": [60, 140, 240, 340, 500, 750, 1200],
	"neurotoxin": [40, 130, 250, 340, 430, 560, 1000], "short_out": [30, 120, 220, 340, 520, 800, 1300],
	"lightning_rod": [80, 190, 240, 330, 450, 600, 900], "wither": [80, 180, 280, 480, 700, 950, 1300],
	"blister": [100, 200, 280, 340, 470, 640, 900], "ground": [500, 850, 950, 1100, 1350, 1800, 2600], "primed": [200, 450, 700, 950, 1200]}
const CROP := Rect2i(460, 0, 680, 476)   # the part of the 1600x900 frame around the dummies
const CELL := Vector2i(400, 280)           # each frame is scaled to this in the strip
const CLOSE := Rect2i(440, 150, 720, 504)  # the COMBOS sets: the camera is held over the dummies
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
var live_tells: Array = []
var combo := false      # a COMBOS set
var fire_in := 0        # COMBOS: frames until the row's reaction, so the dummies have settled in
var fire_base := 1.0
var rest_counts := Vector2i.ZERO   # COMBOS: draw calls and triangles with the row standing still
var peak := Vector2i.ZERO          # ... and the most the reaction added over that


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		set_name = args[1]
	if args.size() > 2:
		shots_ms = Array(args[2].split(",")).map(func(s): return int(s))
	combo = COMBOS.has(set_name)
	ids = COMBOS.get(set_name, [&"normal", &"splash"]) if combo else SETS[set_name]
	if shots_ms.is_empty():
		shots_ms = DEFAULT_MS.get(set_name, [100, 200, 350, 600, 1100])
	strip = Image.create(CELL.x * shots_ms.size(), CELL.y * ids.size(), false, Image.FORMAT_RGB8)
	# Whoever is typing at this PC must not drive the game while it films.
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	root.gui_disable_input = true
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
	if frames == 20 and not combo:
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
		if combo:
			Engine.time_scale = 1.0   # its mark stays 2 s
		return false
	if fire_in > 0:
		fire_in -= 1
		Engine.time_scale = 1.0
		if fire_in == 0:
			rest_counts = _counts()
			peak = Vector2i.ZERO
			_fire(player, ids[idx])
		return false
	t_fx += delta
	if combo:
		peak = peak.max(_counts() - rest_counts)
	if set_name == "procs" and ids[idx] == &"barrier" and t_fx >= 0.45:
		player.barrier = 0.0
	if t_fx * 1000.0 >= float(shots_ms[shot]):
		_grab(shot, idx)
		print("%s frame %d at %d ms" % [ids[idx], shot, roundi(t_fx * 1000.0)])
		shot += 1
		if shot >= shots_ms.size():
			wait = 70
			if combo:
				print("%s: at its peak +%d draw calls, +%d triangles" % [ids[idx], peak.x, peak.y])
	return time > 300.0


func _start(d: Node, player: PlayerController, id) -> void:
	if live != null and is_instance_valid(live):
		live.queue_free()
	if d is DrownedSpire:
		d.distortion = null
	player.global_position = c + Vector3(0, 0.1, 4.2)
	if combo:
		_row(d, player, id)
		return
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


## One row of a COMBOS set: fresh enemies, then the real reaction (damage, burst and all).
func _row(d: Node, player: PlayerController, id: StringName) -> void:
	player.process_mode = Node.PROCESS_MODE_DISABLED
	# Held still over the dummies: a stick's drift or a mouse must not turn it, and the HUD is not the subject.
	arena.rig.process_mode = Node.PROCESS_MODE_DISABLED
	arena.rig.yaw = 0.0
	arena.rig.rotation.y = 0.0
	arena.rig.global_position = c
	for h in arena.find_children("*", "CanvasLayer", true, false):
		h.visible = false
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.global_position.distance_to(c) < 16.0:
			e.remove_from_group("enemies")   # gone at the end of the frame, but no longer "near"
			e.queue_free()
	for n in arena.find_children("*", "Node3D", true, false):
		if n is Pickup or n is FieldEffect or n.has_meta(&"model"):   # last row's loot, fields and corpses
			n.queue_free()
	for t in live_tells:
		if is_instance_valid(t):
			t.queue_free()
	live_tells.clear()
	d.set("distortion", null)
	var kind := "Gloomtoad"
	if id == &"boss":
		kind = "Thornwarden"
	elif id == &"robot":
		kind = "Bulwark"
	target = _dummy(kind, c + Vector3(0, 0, -0.5))
	fire_base = 1.0
	fire_in = 45
	linked = []
	match id:
		&"kill":
			target.hp = 1.0
			fire_base = 20.0
		&"reeling":   # Brittle hits harder on it
			target.stun(4.0, "")
		&"splash":
			for off in [Vector3(-2.2, 0, 0.6), Vector3(2.2, 0, 0.5), Vector3(0.4, 0, -2.3)]:
				linked.append(_dummy("Gristlehop", target.global_position + off))
			live_tells.append(AttackTelegraph.circle(arena, target.global_position + Vector3(-2.2, 0, 0.6), 1.5, 30.0))
		&"flashfire", &"steam":
			linked = [_dummy("Gristlehop", c + Vector3(1.9, 0, -0.3))]
			if id == &"flashfire":
				linked[0].hp = 1.0
			var other := Enums.Status.POISON if id == &"flashfire" else Enums.Status.CHILL
			for k in 2:
				var f := FieldEffect.place(d, null, target.global_position + Vector3(-1.2 + 2.4 * k, 0, 0),
					Enums.Status.BURN if k == 0 else other, 2.2, 1.0, 10.0, 4.0)
				live_tells.append(f)
		&"primed":
			player.weapon = player.weapon.duplicate()   # a burning blade: it would Shatter the Chilled
			player.weapon.status = Enums.Status.BURN
			player.weapon.status_chance = 0.3
			for i in 4:
				linked.append(_dummy("Gristlehop", c + Vector3(-4.0 + 2.6 * i, 0, 1.6 - absf(i - 1.5) * 0.8)))
	if id in [&"boss", &"normal", &"robot", &"reeling"]:
		linked = [_dummy("Gristlehop", c + Vector3(-3.6, 0, 1.0))]   # beyond the splash, inside the burst
	if set_name == "conduct":
		for e: Enemy in linked:   # Conduct runs to the Chilled
			e.apply_status(Enums.Status.CHILL)
			e._sync_status_fx()


## The row's moment.
func _fire(player: PlayerController, id: StringName) -> void:
	if id == &"flashfire" or id == &"steam":
		var fields: Array = live_tells.filter(func(n): return is_instance_valid(n) and n is FieldEffect)
		var t := GroupTactics.react(String(id), fields[0], fields[1])
		if t != null:
			live_tells.append(t)
		return
	if id == &"primed":
		for e: Enemy in linked + [target]:
			e.apply_status(Enums.Status.CHILL)
			e._sync_status_fx()
		var status_fx: GDScript = load("res://scripts/visuals/status_fx.gd")
		status_fx.set("_looked", -INF)   # one look once all five are Chilled
		status_fx.call("sync_primed", arena.get_tree())
		return
	Reactions.run(player, target, StringName(set_name), fire_base)


## Draw calls and triangles in the last frame drawn.
func _counts() -> Vector2i:
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _dummy(kind: String, at: Vector3) -> Enemy:
	var e: Enemy = arena.spawn_test_enemy(kind, 0)
	e.global_position = at
	e.rotation.y = 0.0
	e.process_mode = Node.PROCESS_MODE_DISABLED
	return e


func _grab(col: int, row: int) -> void:
	var img := root.get_viewport().get_texture().get_image()
	var part := img.get_region(CLOSE if combo else CROP)
	part.convert(Image.FORMAT_RGB8)
	part.resize(CELL.x, CELL.y, Image.INTERPOLATE_BILINEAR)
	strip.blit_rect(part, Rect2i(Vector2i.ZERO, CELL), Vector2i(col * CELL.x, row * CELL.y))
