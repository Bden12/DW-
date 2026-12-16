extends SceneTree
## A gallery of the dungeon events (step 134; GDD 09 "Dungeon events"): one event at a time, standing
## at a spot in the Spire's room C (the approved DUNGEON_LOOK) and seen from the game camera. The
## Spire's map gets no event spots: the host is added at run time with a hand-placed event.
##   tools/sh/render.sh event_gallery out.png <clutch|bloom|cocoon|tide|stumps|hermit> [start|live]
## "start": the event as it waits. "live": fired and advanced to its showiest moment (eggs pulsing,
## a spore pulse's red disc, the flood's warning then the pool, ...). Enemies are not spawned.

var arena
var frames := 0
var time := 0.0
var out_path := "user://event_gallery.png"
var kind := &"tide"
var state := "live"
var host: DungeonEvents
var ev: Dictionary


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		kind = StringName(args[1])
	if args.size() > 2:
		state = args[2]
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
		return time > 60.0
	var d: DrownedSpire = arena.dungeon
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	var c := d.layout.room_center("C")
	if frames == 3:
		for r in d.rooms:
			r.process_mode = Node.PROCESS_MODE_DISABLED
		for h in arena.get_tree().get_nodes_in_group("hazards"):
			if h.global_position.distance_to(c) < 16.0:
				h.queue_free()
		player.global_position = c + Vector3(0, 0.1, 5.5)
		player.rotation.y = 0.0
		arena.rig.yaw = 0.0
	if frames == 20 and host == null:
		host = DungeonEvents.new()
		host.make_enemy = func(_k, _v, _a): return null
		d.add_child(host)
		host.set_process(false)   # frozen: only _go() steps it, so the picture is the moment chosen
		ev = host.add_event(kind, c + Vector3(0, 0, 1.0))
		if state == "live":
			_go(player)
	if frames == 20 + 90:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path, " t=", ev.get("pulse_t"), " held=", ev.get("held"), " pulses=", ev.get("pulses", []).size(), " clouds=", ev.get("clouds", []).size())
		return true
	return time > 120.0


## Fires the event and moves it on to its showiest moment.
func _go(player: PlayerController) -> void:
	host.fire_event(ev)
	match kind:
		&"bloom":
			for i in 51:   # a spore pulse's red disc is up (small steps: its warning ticks on the delta)
				host.advance(0.1)
		&"tide":
			for i in int((Tuning.DEVENT_TIDE_WARN + 0.5) / 0.1):   # the pool has just filled
				host.advance(0.1)
			player.global_position = ev.top + Vector3(0, 0.2, 0)
			player.snap_visual()
		&"clutch":
			for cl in ev.clusters:
				cl.advance(Tuning.DEVENT_CLUTCH_SECONDS * 0.5)
