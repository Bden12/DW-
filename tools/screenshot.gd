extends SceneTree
## Renders a Drowned Spire room mid-fight and saves a PNG. The player is dropped just inside the
## room's south door (the gates seal and the enemies drop in), then the scene's signature
## attack is forced so its telegraph shows up in the picture.
## "wall" and "hidden" switch to Hard first: the cracked wall in the chest room, and the hidden
## Elite room behind it.
## "map" opens the full map with the whole Spire revealed; "maze" stands at a corridor bend
## by the first floodgate lever (mire on the way to Ambush B); "shock" stands on the corridor
## north of the hub and waits for a panel to go live; "poison" drops a spore trap (not in the
## Spire: it's for swamp dungeons, GDD 14) on the entrance path and steps on it. "secret" stands at
## the nook's secret wall after one hit; "sparks" opens the Trial of Sparks and looks in;
## "trial" starts the Trial of the Tide; "fog" shows the full map partway through a run. "urns"
## (step 40) wakes the Tidepot among the chest room's urns and catches it rearing for a jet.
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot.gd -- out.png [ambush|sluice|boss|storm|stranded|wall|hidden|map|maze|shock|poison|secret|sparks|trial|fog|urns]

const ROOM_INDEX := {"ambush": 1, "sluice": 2, "boss": 4, "storm": 4, "stranded": 4, "pipes": 4, "beam": 4, "pups": 4, "splash": 4, "blob": 4, "death": 4, "deathcrash": 4, "wall": 0, "hidden": 6, "map": 0, "maze": 0, "shock": 0, "poison": 0, "secret": 0, "sparks": 0, "trial": 0, "fog": 0, "urns": 0,
	"hall": 0, "wildlife": 0, "hall_before": 0, "vault": 0, "vault_before": 0, "shrine": 0, "shrine_before": 0}

var arena: Node
var frames := 0
var time := 0.0
var out_path := "user://arena.png"
var shot := "ambush"
var spawned_at := -1.0
var specials_done := false
var room: AmbushRoom


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_path = args[0]
	if args.size() > 1:
		shot = args[1]
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	root.add_child(arena)


func _process(delta: float) -> bool:
	frames += 1
	time += delta
	if arena.dungeon == null:
		# The camp is its own area: go through the Realm Portal so the region (field + Spire) is loaded.
		if arena.player:
			arena.travel_to_region(arena.player, SaltmereFlats.ID)
		frames = 0   # the region (field + Spire) loads a few frames after the portal; count from then
		return time > 60.0
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	if OS.get_environment("CAPSULE") != "":   # store-art drafts: no HUD
		arena.hud.visible = false
		if frames >= 3:   # reframe (degrees), held every frame: the dungeon camera sets its own
			if OS.get_environment("CAM_DIST") != "":
				arena.rig.distance = float(OS.get_environment("CAM_DIST"))
				arena.rig._current_distance = arena.rig.distance
			if OS.get_environment("CAM_PITCH") != "":
				arena.rig.pitch_degrees = float(OS.get_environment("CAM_PITCH"))
			if OS.get_environment("CAM_YAW") != "":
				arena.rig.yaw = deg_to_rad(float(OS.get_environment("CAM_YAW")))
	if frames == 1 and shot in ["wall", "hidden"]:
		arena.progress.record_clear(DrownedSpire.ID, 700.0, Enums.Mode.NORMAL)
		arena.set_mode(Enums.Mode.HARD)
	room = arena.dungeon.rooms[ROOM_INDEX[shot]]
	if shot in ["secret", "sparks", "trial", "fog"]:
		var d: DrownedSpire = arena.dungeon
		if frames == 3:
			match shot:
				"secret":
					player.global_position = d.secret_front("Y") + Vector3(0, 0.1, 0)
					player.rotation.y = PI / 2
					d.secret_walls["Y"].strike()
				"sparks":
					for i in BreakableWall.HITS_TO_BREAK:
						d.secret_walls["X"].strike()
					player.global_position = d.layout.center(26, 10) + Vector3(0, 0.1, 0)
					player.rotation.y = PI
				"trial":
					for i in BreakableWall.HITS_TO_BREAK:
						d.secret_walls["V"].strike()
					player.global_position = d.trial.position + Vector3(0, 0.1, 4)
				"fog":
					# Walk the first stretch of a run: the nook, Ambush A, the chest room, the east branch.
					d.secret_walls["Y"].strike(); d.secret_walls["Y"].strike(); d.secret_walls["Y"].strike()
					var stops := [d.layout.room_center("n"), d.layout.room_center("A"), d.layout.room_center("c"),
						d.layout.room_center("B")]
					var at := d.layout.center_v(d.layout.find("E")[0])
					for goal in stops:
						for p in d.nav_path(at, goal):
							arena.hud.minimap.reveal_around(Vector2(p.x, p.z))
						at = goal
					player.global_position = at + Vector3(0, 0.1, 0)
					arena.hud.minimap.set_expanded(true)
		var ready := frames == 90
		if shot == "trial":
			ready = d.trial.state == Trial.State.RUNNING and d.trial.time_left < DrownedSpire.TRIAL_TIME - 3.0
			for e in arena.get_tree().get_nodes_in_group("enemies"):
				var to: Vector3 = e.global_position - player.global_position
				player.rotation.y = atan2(-to.x, -to.z)
				break
		if ready or time > 25.0:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			print("saved ", out_path)
			return true
		return false
	if shot.begins_with("hall") or shot.begins_with("vault") or shot.begins_with("shrine"):
		# GDD 21 E3: a room theme from the game camera, with ("hall") or without ("hall_before")
		# the wall kit's pieces; the rooms sit still so nothing seals or spawns.
		var d: DrownedSpire = arena.dungeon
		var ch: String = {"hall": "A", "vault": "c", "shrine": "r"}[shot.split("_")[0]]
		if frames == 1:
			for r in d.rooms:
				r.set_physics_process(false)
		if frames == 3:
			# Stand a few metres inside from the kit piece with the most neighbours (kit pieces
			# are in the "kit_*" batches, hidden for the "before" shot after the pick).
			var c := d.layout.room_center(ch)
			var pts: Array[Vector3] = []
			for n in d.dressing.get_children():
				if n is MultiMeshInstance3D and n.name.begins_with("kit_"):
					for i in n.multimesh.instance_count:
						var o: Vector3 = n.multimesh.get_instance_transform(i).origin
						if absf(o.x - c.x) < 14.0 and absf(o.z - c.z) < 14.0:
							pts.append(o)
			var best := c
			var best_n := -1
			for a in pts:
				var k := pts.filter(func(b): return a.distance_to(b) < 9.0).size()
				if k > best_n:
					best_n = k
					best = a
			var inward := (c - best)
			inward.y = 0
			player.global_position = best + inward.normalized() * 3.2 + Vector3(0, 0.1, 0)
			player.rotation.y = atan2(-inward.x, -inward.z) + PI
			if shot.ends_with("_before"):
				for n in d.dressing.get_children():
					if n.name.begins_with("kit_"):
						n.visible = false
		if frames > 40:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			print("saved ", out_path)
			return true
		return time > 60.0
	if shot == "wildlife":
		# GDD 21 E4: drips, ripples and motes near a cluster of puddles; four frames, because a
		# drip is only in the air for about a second of its cycle.
		var d: DrownedSpire = arena.dungeon
		if frames == 1:
			for r in d.rooms:
				r.set_physics_process(false)
		if frames == 3:
			var pts: Array[Vector3] = d.dressing.puddle_points
			var best := pts[0]
			var best_n := -1
			for a in pts:
				var k := pts.filter(func(b): return a.distance_to(b) < 9.0).size()
				if k > best_n:
					best_n = k
					best = a
			player.global_position = best + Vector3(0, 0.1, 2.5)
		if frames >= 40 and (frames - 40) % 5 == 0:
			var n := (frames - 40) / 5
			root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%d.png" % n))
			if n >= 3:
				print("saved ", out_path)
				return true
		return time > 90.0
	if shot == "urns":
		var d: DrownedSpire = arena.dungeon
		if frames == 3:
			player.global_position = d.layout.room_center("c") + Vector3(1.4, 0.1, 0.6)
			player.rotation.y = PI * 0.25
			d.mimics[0].strike()
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			if e.kind != "Tidepot" or e.is_dead() or e.is_emerging():
				continue
			if spawned_at < 0.0:
				spawned_at = time
				e.target = player
				e._start_special()
			elif time - spawned_at > 0.45 or time > 40.0:
				root.get_viewport().get_texture().get_image().save_png(out_path)
				print("saved ", out_path)
				return true
		return time > 60.0
	if shot == "poison":
		var d: DrownedSpire = arena.dungeon
		var at := d.layout.center_v(Vector2i(14, 33))
		if frames == 3:
			var trap := FloorHazard.make(FloorHazard.Kind.POISON, at)
			trap.name = "SporeTrap"
			d.add_child(trap)
			player.global_position = at + Vector3(0, 0.1, 0)
		var t: FloorHazard = d.get_node_or_null("SporeTrap")
		if t and t.trap == FloorHazard.Trap.HISSING:
			player.global_position = at + Vector3(1.6, 0.1, 1.2)   # stepping off as it hisses
		if t and t.trap == FloorHazard.Trap.CLOUD and t._trap_t > 0.8:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			print("saved ", out_path, " poisoned=", player.statuses.has(Enums.Status.POISON))
			return true
		return time > 20.0
	if shot == "shock":
		var d: DrownedSpire = arena.dungeon
		if frames == 3:
			player.global_position = d.layout.center_v(Vector2i(20, 18)) + Vector3(0, 0.1, 0)
			player.rotation.y = -PI / 2
		if frames > 60:
			var live := 0
			var warn := 0
			for h in d.hazards:
				if h.kind == FloorHazard.Kind.SHOCK and h.global_position.distance_to(player.global_position) < 22.0:
					live += int(h.phase() == FloorHazard.Phase.LIVE)
					warn += int(h.phase() == FloorHazard.Phase.WARN)
			if (live > 0 and warn > 0) or frames > 600:
				root.get_viewport().get_texture().get_image().save_png(out_path)
				print("saved ", out_path, " live=", live, " warn=", warn)
				return true
		return false
	if shot in ["map", "maze"]:
		var d: DrownedSpire = arena.dungeon
		if frames == 3:
			if shot == "map":
				player.global_position = d.layout.room_center("r") + Vector3(0, 0.1, 3)
				arena.hud.minimap.reveal_all()
				arena.hud.minimap.set_expanded(true)
			else:
				# The bend on the east branch, looking up the corridor to Ambush B.
				player.global_position = d.layout.center_v(Vector2i(21, 30)) + Vector3(0, 0.1, 0)
				player.rotation.y = PI
		if frames == 60:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			print("saved ", out_path)
			return true
		return false
	if shot == "wall":
		if frames == 3:
			player.global_position = arena.dungeon.hidden_wall.global_position + Vector3(3.0, 0.1, 0)
			player.rotation.y = PI / 2
			arena.rig.yaw = PI / 2   # look west, at the wall
			arena.dungeon.hidden_wall.strike()   # one crack so it reads as damaged
		if frames == 90:
			var img := root.get_viewport().get_texture().get_image()
			img.save_png(out_path)
			print("saved ", out_path)
			return true
		return false
	if shot == "hidden" and frames == 2:
		for i in BreakableWall.HITS_TO_BREAK:
			arena.dungeon.hidden_wall.strike()
	if frames == 3:
		player.global_position = room.global_position + Vector3(0, 0.1, room.size.y / 2.0 - 3.0)
		if shot in ["boss", "stranded", "storm", "pipes", "beam", "pups", "splash", "blob", "death", "deathcrash"]:
			player.global_position = room.global_position + Vector3(3.0, 0.1, 5.0)   # in the open, east of the near-left well
		for g in player.progress.inventory.weapons():
			if g.weapon.family == "Double-Head Axe":
				player.equip_weapon(g)
				break
	# The room's own group: a submerged Leviathan is out of "enemies" (GDD 18).
	var enemies := arena.get_tree().get_nodes_in_group(room.group_name()).filter(func(e): return e is Enemy)
	if spawned_at < 0.0 and room.is_sealed() and enemies.size() > 0:
		spawned_at = time
	if spawned_at >= 0.0 and not specials_done and time - spawned_at > 1.5:
		specials_done = true
		_force_specials(player, enemies)
	# Face the nearest enemy and swing now and then so arcs show up.
	var nearest: Node3D = null
	for e in enemies:
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	if nearest:
		var to: Vector3 = nearest.global_position - player.global_position
		to.y = 0
		player.rotation.y = atan2(-to.x, -to.z)
		if to.length() < 2.2 and player._swing_cd <= 0.0 and time - spawned_at > 1.9:
			player.attack_once()
	var telegraph := false
	for n in _all_telegraphs():
		if n.color != AttackTelegraph.SPAWN:
			telegraph = true
	var ready := specials_done and time - spawned_at > 2.3 and telegraph
	if shot == "beam":
		ready = specials_done and time - spawned_at > 1.5 + 1.35 + 0.12
	if shot == "death":
		ready = specials_done and time - spawned_at > 1.5 + 1.9
	if shot == "deathcrash":
		ready = specials_done and time - spawned_at > 1.5 + 3.0
	if shot == "splash":
		ready = specials_done and time - spawned_at > 1.5 + 0.35
	if shot == "blob":
		ready = specials_done and time - spawned_at > 1.5 + 3.2
	if shot == "pups":
		ready = specials_done and time - spawned_at > 1.5 + 3.8
	if shot == "stranded":
		ready = false
		for e in enemies:
			if e is SpireLeviathan and e.stage == SpireLeviathan.Stage.STRANDED and e._stage_t < 2.2:
				ready = true
	if ready or time > 25.0:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out_path)
		print("saved ", out_path, " ", img.get_size(), " telegraph=", telegraph, " t=", snappedf(time, 0.1))
		return true
	return false


func _force_specials(player: PlayerController, enemies: Array) -> void:
	for e in enemies:
		if e is SpireLeviathan:
			# boss: up at its well, rearing for a lunge (the line); storm: the grid; stranded:
			# the lunge lands and it lies on the stones.
			e.target = player
			e._come_out()
			if shot == "storm":
				e.phase = 2
				e._lightning()
			elif shot == "pipes" or shot == "beam":
				# the wall pipes: two charge at once (phase 3); "beam" waits for the blast itself
				e.phase = 3
				e._attack_timer = 99.0
				var pts := SpireLeviathan.pipe_points(e.obelisk)
				e._pipe_beam(1, pts[1])
				e._pipe_beam(2, pts[2])
			elif shot == "death" or shot == "deathcrash":
				e._attack_timer = 99.0
				e.hp = 0.0
				e._on_died()
				e.add_to_group("enemies")   # keeps the room from clearing (the camera would push in)
				arena.rig.shake_scale = 0.0   # no camera push or shake in the still
			elif shot == "splash":
				e._attack_timer = 99.0
				WaterSplash.splash(arena, player.global_position + Vector3(2.5, 0, -1.5), 2.4)
				WaterSplash.splash(arena, player.global_position + Vector3(-3.5, 0, 2.5), 2.4)
			elif shot == "blob":
				e._attack_timer = 99.0
				WaterSplash.blob(arena, e.global_position + Vector3(-4, 3.5, -3), player.global_position, 6.0)
				WaterSplash.blob(arena, e.global_position + Vector3(2, 3.5, -5), player.global_position + Vector3(3, 0, 0), 6.0)
			elif shot == "pups":
				e.phase = 2
				e._attack_timer = 99.0
				e.hp = e.max_hp * 0.55
				e._check_pups()
			else:
				e._string_left = 0
				e._attack_timer = 0.3
		elif e is Sluiceguard:
			e.target = player
			e._start_special()
		elif e.kind == "Gristlehop":
			e.target = player
			e._start_special()


func _all_telegraphs() -> Array:
	var out: Array = []
	var stack: Array = [arena]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is AttackTelegraph:
			out.append(n)
		stack.append_array(n.get_children())
	return out
