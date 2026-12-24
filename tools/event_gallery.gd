extends SceneTree
## A gallery of the dungeon events (step 134; GDD 09 "Dungeon events"): one event at a time, standing
## at a spot in the Spire's room C (the approved DUNGEON_LOOK) and seen from the game camera. The
## Spire's own events stay where they are: the host is added at run time with a hand-placed event.
##   tools/sh/render.sh event_gallery out.png <clutch|bloom|cocoon|tide|stumps|hermit|runaway|motes|wager|altar|jaws|bound|...> [start|live] [saltmere|gloamfen|aetherworks|skyreach]
## "start": the event as it waits. "live": fired and advanced to its showiest moment (eggs pulsing,
## a spore pulse's red disc, the flood's warning then the pool, ...). Enemies are not spawned.
## Step 264: `sealed` shows Blightroot Hollow's first sealed room (GDD 09 Hidden-room events) instead:
##   tools/sh/render.sh event_gallery out.png sealed [cache|vault|hoard|sands|den] [start|tell|open|collapse|sink|wake]
##   (hoard, step 267: start/open inside the room with every tell caught mid-move; wake: a mimic opened)
##   (den, step 272: `open` shows the Elite, its sac, a vent mid-warning and the pool's next ring)
## Step 534: a fifth argument picks the dungeon: spire|hollow (default)|crucible|sun|moon|star|citadel; `whirl` after it stands beside the plinth.
## "start" the plain wall from its alcove, "tell" mid-tell (dust, a crack of light), "open" the wall
## down and the player in the mouth with the room's event inside (default `cache`, HR-0's chest).
## Step 266: `vault` (the cave-in vault, its chests), and "collapse": the first chest opened and the
## collapse run to ~20 s (rubble piles grown in the mouth, red rock circles closing).
## Step 271: `rift` (the rift pocket), state "open" (the rift's blue edges and the course from the mouth),
## "closing" (30 s in: the edges narrowed and red, the first pads gone).

var arena
var frames := 0
var time := 0.0
var out_path := "user://event_gallery.png"
var kind := &"tide"
var set_key := ""   # DungeonEvents.set_key (a fourth argument): whose foes and which flood
var state := "live"
## The sealed view's room kind (step 266): `cache` (HR-0), `vault`, and the later rooms (`hoard`, step 267).
var sealed_kind := &"cache"
## The sealed view's dungeon (step 534): its region, and Skyreach's sanctum.
var place := "hollow"
const PLACES := {"spire": ["saltmere", ""], "hollow": ["gloamfen", ""], "crucible": ["aetherworks", ""],
	"sun": ["skyreach", "sun"], "moon": ["skyreach", "moon"], "star": ["skyreach", "star"], "citadel": ["skyreach", "citadel"]}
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
	if args.size() > 3:
		set_key = args[3]
	if kind == &"sealed" and args.size() > 2 and (DungeonEventKit.SEALED_KINDS.has(StringName(args[2])) or args[2] == "cache"):
		sealed_kind = StringName(args[2])
		state = args[3] if args.size() > 3 else "open"
		place = args[4] if args.size() > 4 else "hollow"
	arena = load("res://scenes/test_arena.tscn").instantiate()
	if kind == &"sealed":
		var scratch := "user://sealed_gallery_%d.json" % OS.get_process_id()
		SaveService.save(SaveService.load_progress("res://tests/fixtures/spire_entry.json" if place == "spire" else RegionDef.by_key(PLACES[place][0]).entry_fixture()), scratch)
		arena.save_path = scratch
	else:
		arena.use_save = false
	root.add_child(arena)


var entered := false


## The sealed-room view (Blightroot Hollow, or `place`): forced open by hand, stepped on the events' own clock.
func _sealed(player: PlayerController) -> bool:
	if not entered:
		if frames < 3:
			return false
		if place != "spire":
			arena.travel_to_region(player, RegionDef.by_key(PLACES[place][0]).id)
		if PLACES[place][1] != "":
			arena.dungeon_key = PLACES[place][1]
		if arena.dungeon == null or PLACES[place][1] != "":
			arena.build_dungeon()
		arena.enter_dungeon(player)
		entered = arena.dungeon is DungeonBase
		frames = 0
		return time > 90.0
	var d := arena.dungeon as DungeonBase
	var room: Dictionary = d.events.sealed[0]
	if frames >= 5:
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(player.global_position) < 30.0 and not e.has_meta(&"den"):
				e.queue_free()
	if frames == 5:
		d.events.set_process(false)
		room.kind = sealed_kind
		room.rolled = true
		var front: Vector3 = d.layout.center_v(room.front)
		var dir := Vector3(room.dir.x, 0, room.dir.y)
		var inside_view := state == "open" or state == "collapse" or state == "sink" or state == "closing" or sealed_kind == &"hoard"
		player.global_position = front + dir * 1.5 + Vector3(0, 0.1, 0) if not inside_view else front + Vector3(0, 0.1, 0)
		player.snap_visual()
		# Looking at the wall's face (start, tell); side-on once it is down, so the room shows beside you.
		arena.rig.yaw = atan2(dir.x, dir.z) + (PI * 0.5 if inside_view else 0.0)
		for ch in d.events.get_children():   # the alcove's own event (random) stays out of the picture
			if ch is Node3D and not ch is SealedWall and (ch as Node3D).global_position.distance_to(front) < 9.0:
				ch.queue_free()
		if state != "start" or sealed_kind == &"hoard":
			d.events.advance(0.1)
			d.events.advance(Tuning.SEALED_TELL * (0.6 if state == "tell" else 1.2))
	if state == "tell" and frames > 5 and frames < 60:
		room.wall.tell_left = Tuning.SEALED_TELL * 0.4   # hold the tell's middle while the dust rises
		room.wall.advance(0.0)
	if sealed_kind == &"rift" and state == "closing" and frames == 41 and room.has("rift"):
		player.global_position = room.rift.origin + room.rift.course.platforms[0].position + Vector3(0, 0.1, 0)
		player.snap_visual()
		var t := 0.0
		while t < Tuning.RIFT_TIME * 0.5:
			d.events.advance(0.1)
			player.hp = player.max_hp
			t += 0.1
		# Jump to the red stretch without a burst of tick sounds in one frame (it crashed the renderer).
		room.rift.t = Tuning.RIFT_TIME - 6.0
		room.rift.tick = 6
		d.events.advance(0.1)
	if (state == "open" or state == "collapse" or state == "sink" or state == "closing" or sealed_kind == &"hoard") and frames == 40:
		player.global_position = d.layout.center_v(room.mouth).lerp(room.at, 0.4) + Vector3(0, 0.1, 0)
		player.snap_visual()
	if state == "collapse" and frames == 41 and room.has("vault"):
		room.vault.chests[0].interact(player)
		var t := 0.0
		while t < Tuning.VAULT_COLLAPSE * 0.8:
			d.events.advance(0.1)
			player.hp = player.max_hp
			t += 0.1
	if state == "collapse" and frames > 41 and frames < 140 and room.has("vault"):
		player.hp = player.max_hp
		if room.vault.rocks.is_empty():   # keep a red circle closing in the shot
			room.vault.rock_t = Tuning.VAULT_ROCK_EVERY
			d.events.advance(0.02)
			d.events.advance(Tuning.VAULT_ROCK_WARN * 0.5)   # caught half-closed
	if sealed_kind == &"den" and (state == "open" or state == "collapse") and room.has("den") and frames > 41:
		# Step 272 (HR-5): hold a vent mid-warning and the pool's next ring, the Elite held in view.
		player.hp = player.max_hp
		var den: Dictionary = room.den
		if frames == 42:
			var e := BeastsDen.elite_of(room)
			if e:
				e.global_position = room.at + Vector3(0, 0.1, 0)
				e.set_physics_process(false)
			for v in den.vents:
				v.t = Tuning.DEN_VENT_REST
			den.pool_t = Tuning.DEN_POOL_STEP
			if den.beam != null:   # step 534: the Crucible's arc beam, caught mid-turn
				den.beam.state = &"rest"
				den.beam.t = Tuning.DEN_BEAM_REST
				d.events.advance(0.01)
				den.beam.t = Tuning.DEN_VENT_WARN
			player.global_position = room.at.lerp(d.layout.center_v(room.mouth), 0.35) + Vector3(0, 0.1, 0)
			player.snap_visual()
		if frames < 100:
			d.events.advance(0.02)
			for v in den.vents:
				if v.warn != null:
					v.t = minf(v.t, Tuning.DEN_VENT_WARN * 0.6)
			den.pool_t = minf(den.pool_t, Tuning.DEN_VENT_WARN * 0.5)
			if den.beam != null:
				den.beam.t = minf(den.beam.t, Tuning.DEN_BEAM_SWEEP * 0.35)
	# Step 270: the sands' view: wading in the middle of the sand with the meter at about 0.7 and the
	# vortex's red lip showing round the plinth.
	if state == "sink" and room.has("sands") and frames > 40 and frames < 140:
		player.hp = player.max_hp
		if frames == 41:
			room.sands.t = Tuning.SAND_VORTEX_AFTER
			room.sands.started = true
			d.events.advance(0.02)
			var cr: Array = room.sands.slabs.filter(func(sl): return sl.cracked)
			if not cr.is_empty():
				cr[0].state = &"shaking"
				cr[0].t = 0.2
			var spot: Vector3 = room.sands.slabs[room.sands.slabs.size() - 1].at + Vector3(1.6, 0, 1.4)
			if OS.get_cmdline_user_args().has("whirl"):   # step 534: from beside the plinth, over the whirl
				spot = room.plinth_at.lerp(room.at, 0.45)
			player.global_position = spot + Vector3(0, 0.1, 0)
			player.snap_visual()
		player.global_position = room.sands.slabs[0].at.lerp(room.plinth_at, 0.8) + Vector3(0, 0.1, 0) if OS.get_cmdline_user_args().has("whirl") else player.global_position
		for hz in room.sands.hazards:
			hz._sink[player.get_instance_id()] = 0.7
			hz._animate_sand(0.05)
	if sealed_kind == &"hoard" and room.has("hoard"):
		_pose_hoard(d, room, player)
	if frames == 140:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		print("saved ", out_path, " room ", room.mouth, " state ", room.wall.state, " chests ", d.events.chests.size())
		return true
	return time > 150.0


## Step 267: the mimic hoard. start / open: the room as you walk in, every tell caught mid-move
## (glints flashing, drool stretched, a lid lifted); wake: the nearest mimic opened, its red circle
## half-closed and its lid chattering.
func _pose_hoard(d: DungeonBase, room: Dictionary, player: PlayerController) -> void:
	var v: Dictionary = room.hoard
	player.hp = player.max_hp
	if state == "wake" and frames == 41:
		var near: Dictionary = v.mimics[0]
		for rec in v.mimics:
			if rec.at.distance_to(player.global_position) < near.at.distance_to(player.global_position):
				near = rec
		MimicHoard.open_mimic(d.events, room, near)
		MimicHoard.tick(d.events, room, 0.4)
	# Only the hoard's clock: the alcove's own event (its props cleared above) stays still.
	if frames > 41 and frames < 139 and state != "wake":   # (wake: held mid-tell)
		MimicHoard.tick(d.events, room, 1.0 / 60.0)
	if frames == 139:
		for g in v.glints:
			g.t = 0.17   # mid-flash
		for rec in v.mimics:
			rec.breath_t = PI * 0.5 / 1.4 if rec.tell == &"breath" else Tuning.HOARD_DROOL_EVERY * 0.62
		MimicHoard.tick(d.events, room, 0.0)
		print("hoard: ", v.chests.size(), " chests, mimics ", v.mimics.map(func(r): return [r.tell, r.state]))


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	if kind == &"sealed":
		return _sealed(arena.player) if arena.player else time > 90.0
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
		if kind != &"bound":   # its champion is the picture
			host.make_enemy = func(_k, _v, _a): return null
		if set_key != "":
			host.set_key = set_key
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
		&"stumps":   # two of them half way round each other
			for i in int((DungeonEventKit.STUMP_SHOW + 1.0) / 0.05):
				host.advance(0.05)
		&"runaway":
			ev.node.wake()
			for i in 30:
				host.advance(0.1)
		&"motes":
			for i in 55:
				host.advance(0.1)
		&"wager":
			WanderEvents.wager_raise(host, ev)
			host.advance(0.1)
			WanderEvents.wager_raise(host, ev)
			host.advance(0.1)
		&"altar":
			WanderEvents.bargain(host, ev, player, "blood")
		&"jaws":
			player.global_position = ev.reach_at
			player.snap_visual()
			for i in 33:
				host.advance(0.1)
		&"clutch":
			for cl in ev.clusters:
				cl.advance(Tuning.DEVENT_CLUTCH_SECONDS * 0.5)
