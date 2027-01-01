extends SceneTree
## Renders Saltmere Flats (step 15) and saves a PNG:
##   meadow — the river's south bank, a pack ambling about
##   bridge — the river bridge at the valley's far east end
##   pass   — the narrow pass, Stormwings dropping off the cliffs
##   gate   — the Spire's gate: the towers, braziers and the waystone
##   bloom  — the marsh: an aether bloom among the reed pools
##   chest / chest_open — the first chest, close up, shut and lid up
##   scout  — talking to Scout Tamsin by the portal home
##   vista  — a long, low look north-west over the south meadows and the river
##   chasm  — the first meadow's trestle bridge over a chasm
##   meteor / elite / traveler — the random events (all four are forced on for screenshots)
##   staff  — the staff in play (step 528): five PNGs, <out>_sweep, _plant, _hold (a full hold), _bolt and _flare (both
##            charged). FORM=<id> and GRADE=<0-6> as for combat;
##            STAFF=<one of them> for that one alone (about a minute; all five take three)
##            WEAPON=Wand: the wand's instead (step 535): _flick, _star, _hold, _volley, _cast
##   guard / parry — the shield up against a pack Gristlehop; the moment a parry lands
##   affinities — the four colour variants in a row on the meadow (GDD 17 B), a plain one on the left
##   kinds  — monster models in a row on the meadow in the game's light (KINDS="Gristlehop,Mirebulb", step 319)
##   jobs   — waiting enemies at their own jobs (step 580): `JOBS=Mirebulb,Stormwing`, each with a hurt friend, and a loose shard and an
##            ember to work with; six shots over 3 s, <out>_0.png .. _5.png
##   aerial — the whole field from high above (camera pulled far back); gf_aerial for Gloamfen
##   top    — a straight-down map shot of the whole field (orthographic, no fog/mist, no HUD);
##            gf_top for Gloamfen. TOP_PITCH=60 tilts it; TOP_ZOOM=2 zooms in on the centre
##   map    — the full map after walking the first half of the valley
##   fullmap — the full map with everything revealed: the field and the Spire
##   gate_chest — Saltmere's gate chest (step 722), `LAMPS=<0-5>` lit
##   waystone, waystone_asleep — the Waystone close, awake / asleep (step 77)
##   aw_dock, aw_gardens, aw_dome, aw_range, aw_yard — the Aetherworks Grounds' look (step 229)
##   aqueduct, aqueduct_start, aqueduct_raft, aqueduct_top — Saltmere's jump course (step 567): from the track,
##            by its ramp, on the raft (piers behind you awake) and from the span
##   grove  — the first grove of trees; add the word "collisions" after the PNG path to draw every
##            collision shape (any view): render.sh screenshot_field gate out.png collisions
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/screenshot_field.gd -- <view> out.png

var arena: Node
var frames := 0
var view := "meadow"
var out_path := "user://field.png"


func _initialize() -> void:
	if OS.get_environment("QUALITY") != "":   # step 485: QUALITY=0|1|2 (low, medium, high), SCALE=0.5..1
		GraphicsQuality.use(int(OS.get_environment("QUALITY")))
	if OS.get_environment("SCALE") != "":
		GraphicsQuality.use_scale(float(OS.get_environment("SCALE")))
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out_path = args[1]
	ModelLibrary.ink = "ink" in args      # look prototypes (art README §3)
	ModelLibrary.toon = "toon" in args
	# "collisions": draw every collision shape (set before the field is built, or they are skipped).
	debug_collisions_hint = "collisions" in args
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false   # never touch the player's save
	arena.forced_field_events = [&"meteor", &"elite", &"rockslide", &"traveler"]
	if view == "event":   # step 513: any one kind, `EVENT=<kind>` and `STATE=start|live|done`
		arena.forced_field_events = [StringName(OS.get_environment("EVENT"))]
	arena.forced_field_hunt = 0   # the hunt is its own unit test; keep the run the same each time
	root.add_child(arena)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		# The camp is its own area: go through the Realm Portal so the region (field + Spire) is
		# loaded. On the first frame, once the arena's _ready has built its menus.
		var id: StringName = SkyreachField.ID if view.begins_with("sky_") else AetherworksField.ID if view.begins_with("aw_") else (GloamfenField.ID if _gloamfen() else SaltmereFlats.ID)
		var def := RegionDef.by_id(id)
		if def.unlock_after != &"" and not arena.progress.dungeon_records.has(def.unlock_after):
			arena.progress.dungeon_records[def.unlock_after] = {"best_time": 600.0, "best_mode": 0}   # open the region for the shot (no save)
		arena.travel_to_region(arena.player, id)
		return false
	if not is_instance_valid(arena.field):   # a bigger field may take a few frames to build
		frames = 2
		return false
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	var f = arena.field
	var l: TileLayout = f.layout
	if frames == 3:
		var at := Vector3.ZERO
		match view:
			"meadow": at = l.center(20, 22)
			"bridge": at = l.center(39, 19) + Vector3(0, 0, 1.0)
			"wildlife":   # GDD 21 E4: the river from above its longest run, gulls overhead
				var fp: Vector3 = f.ambient.fish_at[0]
				var rc: Vector2i = f._nearest_walk(fp)
				at = l.center(rc.x, rc.y)
				arena.rig.distance = 34.0
				arena.rig.pitch_degrees = 48.0
				arena.apply_look(1.0)
			"pass": at = l.center(12, 5)
			"gate":
				at = l.center(23, 1) + Vector3(0, 0, 3)
				arena.rig.distance = 30.0
				f.waystone.interact(player)
			"waystone", "waystone_asleep":   # step 77: the Waystone close (asleep = before attuning)
				at = f.waystone.position + Vector3(0, 1.8, 2.0)
				arena.rig.distance = 9.0
				arena.rig.pitch_degrees = 24.0
				arena.apply_look(1.0)
				player.visible = false
				if view == "waystone":
					f.waystone.is_attuned = func() -> bool: return true
			"gate_chest":   # step 722: the gate chest, LAMPS=<0-5> events won on the way (the siege won)
				at = f.gate_chest.position + Vector3(0, 0, 2.4)
				arena.rig.distance = 11.0
				arena.rig.pitch_degrees = 32.0
				arena.apply_look(1.0)
				f.siege.gate_open = true
				var lamps := int(OS.get_environment("LAMPS")) if OS.get_environment("LAMPS") != "" else 4
				for ev in f.events:
					if not ev.kind in GateChest.NO_LAMP and f.gate_chest.lit() < lamps:
						ev.done = true
				f.gate_chest.refresh()
			"gate_open", "gate_side":   # step 76 E2: the way in unlocked (no siege), from the front / the side
				at = l.center(23, 1) + Vector3(0, 8.0, 7)
				arena.rig.distance = 58.0
				arena.rig.pitch_degrees = 30.0
				arena.apply_look(1.0)
				if view == "gate_side":   # from the side and far enough back to see the Spire's tips
					at += Vector3(0, 8.0, 0)
					arena.rig.distance = 70.0
					arena.rig.yaw = deg_to_rad(40.0)
				f.gate_door.set_lock("")
			"siege_offer", "siege_offer_page":   # step 461: the Wardheart with an offer open (and its page)
				at = f.waystone.position + Vector3(0, 0.5, 4.0)
				arena.rig.distance = 20.0
				var sg: GateSiege = f.siege
				sg.start()
				sg.add_sap(60)
				sg.build_ward(0, &"spark")
				sg.heart_hp = 62.0
				sg._launch(2)
				sg.offers.held[&"rich_sap"] = 1
				sg.offers.options = [&"overcharge", &"thrifty", &"mended"] as Array[StringName]
			"grove":   # the first grove of trees, from above and a little south (use with "collisions")
				at = l.center_v(l.find("T")[0]) + Vector3(0, 0, 4.0)
				arena.rig.distance = 16.0
				arena.rig.pitch_degrees = 55.0
			"approach":   # GDD 21 E1: the gate as the track brings you up to it
				at = l.center(21, 4)
				arena.rig.distance = 40.0
				arena.rig.pitch_degrees = 42.0
				arena.apply_look(1.0)
			"bloom": at = l.center(3, 27) + Vector3(1.4, 0, 0)
			"chest", "chest_open":   # step 71: the starfall chest, close (chest_open: lid up)
				var ch: Chest = f.chests[0]
				at = ch.global_position + Vector3(0, 0, 0.6)
				arena.rig.distance = 5.5
				arena.rig.pitch_degrees = 38.0
				player.visible = false
				if view == "chest_open":
					ch.interact(player)
			"killzone":   # step 41: the marsh's Reedlashes over the mire on the track
				at = l.center(9, 24) + Vector3(0, 0, 2.0)
				arena.rig.distance = 18.0
			"scout":
				at = l.center(23, 37) + Vector3(-1.5, 0, 0.5)
				player.rotation.y = -PI / 2
				f.npcs[0].interact(player)
			"aerial", "gf_aerial":
				at = l.center(22, 20) if view == "aerial" else _pin_camera(l)
				arena.rig.distance = 160.0
				arena.rig.pitch_degrees = 62.0
				_clear_sky()
			"top", "gf_top":
				at = _pin_camera(l)
				_clear_sky()
				arena.hud.visible = false
				var pitch := float(OS.get_environment("TOP_PITCH")) if OS.get_environment("TOP_PITCH") != "" else 90.0
				var zoom := maxf(float(OS.get_environment("TOP_ZOOM")), 1.0) if OS.get_environment("TOP_ZOOM") != "" else 1.0
				var w := l.width * TileLayout.CELL
				var h := l.height * TileLayout.CELL
				var vp := Vector2(root.get_viewport().size)
				arena.rig.pitch_degrees = pitch
				arena.rig.distance = 600.0   # well above the tallest cliff; orthographic, so it only clips
				var cam: Camera3D = arena.rig.camera
				cam.projection = Camera3D.PROJECTION_ORTHOGONAL
				cam.size = maxf(h, w * vp.y / vp.x) * 1.04 / zoom   # the whole map, a thin margin
				cam.far = 2000.0
			"debug":
				at = Vector3(float(OS.get_environment("DX")), 0, float(OS.get_environment("DZ")))
				arena.rig.distance = 22.0
				arena.rig.pitch_degrees = 80.0
				player.visible = false
			"chasm":
				at = l.center(15, 31) + Vector3(1.0, 0, 0.5)
				arena.rig.distance = 18.0
				arena.rig.pitch_degrees = 50.0
			"meteor":
				at = l.center(11, 9) + Vector3(0, 0, 2.0)
			"event":
				at = f.events[0].at + Vector3(0, 0, 3.6)
				arena.rig.distance = float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" else 13.0
				player.rotation.y = 0.0
			"elite":
				at = l.center(19, 14)
			"affinities":
				at = l.center(30, 21)
				arena.rig.distance = 16.0
				_affinity_lineup(f, at)
			"warband":
				at = l.center(30, 21)
				arena.rig.distance = 15.0
				_warband(f, at)
			"flock":
				at = l.center(30, 21)
				arena.rig.distance = 13.0
				for e in f.pack_enemies + f.event_enemies:
					if is_instance_valid(e) and e.global_position.distance_to(at) < 45.0:
						e.queue_free()
				_flock(f, at, player)
			"jobs":
				at = l.center(30, 21)
				arena.rig.distance = 13.0
				for e in f.pack_enemies + f.event_enemies:
					if is_instance_valid(e) and e.global_position.distance_to(at) < 45.0:
						e.queue_free()
			"emerge":
				at = l.center(25, 21)
				arena.rig.distance = 13.0
				for e in f.pack_enemies + f.event_enemies:
					if is_instance_valid(e) and e.global_position.distance_to(at) < 45.0:
						e.queue_free()
			"guard", "parry", "aim", "aim_lob", "aim_wall":
				at = l.center(20, 21) + Vector3(-2.5, 0, 0.5)
				arena.rig.distance = 9.0
			"element":   # step 167: a keystone burst (BURST=pyre|tide|storm|maw|quake) in the south bank
				at = l.center(20, 21) + Vector3(-2.5, 0, 0.5)
				arena.rig.distance = 11.0
			"kinds":
				at = l.center(20, 22)
				arena.rig.distance = 8.5
				arena.rig.pitch_degrees = 34.0
				arena.apply_look(1.0)
				player.visible = false
				arena.hud.visible = false
				var env := OS.get_environment("KINDS")
				var row: PackedStringArray = (env if env != "" else "Gristlehop,Rustcarapace,Mirebulb,Hexlantern").split(",")
				for i in row.size():
					var d: Dictionary
					if StringName(row[i].to_snake_case()) in SliceContent.FORM_IDS:   # step 337: the player's forms too
						var fd: CreatureFormDef = SliceContent.form(StringName(row[i].to_snake_case()))
						d = {"color": fd.color, "element": fd.element}
					else:
						d = SliceContent.enemy_data(row[i])
					var m := ModelLibrary.build(StringName(row[i].to_snake_case()), d.color, d.element)
					var hold := Node3D.new()   # the model turns itself, so the holder faces it to the camera
					arena.add_child(hold)
					hold.add_child(m)
					if row[i] == "Spout Pup":   # its own script hangs these (SpoutPup)
						m.visible = false
						var pup := ModelLibrary.pup_parts(Color(0.1, 0.36, 0.38), d.element)
						for joint: String in ["Hips", "Head", "Tail0"]:
							hold.add_child(pup[joint])
							pup[joint].position = Vector3(0, 2.2, 0) + (ModelLibrary.PUP_JAW if joint == "Head" else Vector3.ZERO)
					hold.global_position = at + Vector3((i - (row.size() - 1) / 2.0) * 2.3, 0.75 if m.flyer else 0.0, 0.2)
					hold.rotation.y = PI + 0.45 * (1 if i % 2 else -1)
			"combat", "staff":
				# Into the south bank pack; the shot is taken mid-hitstop (step 18).
				at = l.center(20, 21) + Vector3(-2.5, 0, 0.5)
				arena.rig.distance = 9.0
			"reaction":   # step 561: the south bank pack, from the usual camera
				at = l.center(20, 21) + Vector3(-2.5, 0, 0.5)
			"traveler":
				at = l.center(6, 29) + Vector3(1.2, 0, 0)
				player.rotation.y = PI / 2
			"gloamfen":
				at = l.center(24, 36)
				arena.rig.distance = 42.0
				arena.rig.pitch_degrees = 38.0
				arena.rig.yaw = deg_to_rad(25.0)
				arena.apply_look(1.0)

			"sky_hub", "sky_trial", "sky_aerial", "sky_dawn", "sky_gate", "sky_veil":
				# Step 321 Skyreach views: [col, row, distance, pitch, yaw].
				var sv: Array = {"sky_hub": [40, 38, 34.0, 36.0, 15.0], "sky_trial": [24, 41, 22.0, 34.0, 20.0],
					"sky_aerial": [40, 30, 170.0, 60.0, 0.0], "sky_dawn": [40, 14, 30.0, 32.0, 10.0],
					"sky_gate": [19, 38, 24.0, 34.0, 40.0], "sky_veil": [50, 36, 24.0, 34.0, -40.0]}[view]
				at = l.center(sv[0], sv[1])
				arena.rig.distance = sv[2]
				arena.rig.pitch_degrees = sv[3]
				arena.rig.yaw = deg_to_rad(sv[4])
				arena.apply_look(1.0)
			"sky_citadel", "sky_citadel_open":
				# Step 673: the citadel's gate as you walk up to it, by the game's own camera: two seals won, or all three and open.
				for s in CitadelGate.SEALS.slice(0, 2 if view == "sky_citadel" else 3):
					arena.progress.quests_done[s] = true
				if view == "sky_citadel_open":
					arena.progress.quests_done[SkyreachField.CITADEL_OPENED] = true
				f._refresh_doors()
				at = f.sanctum_doors["citadel"].position + Vector3(0, 0, float(OS.get_environment("BACK")) if OS.get_environment("BACK") != "" else 8.0)
				arena.apply_look(1.0)
			"sky_trail":
				# Step 356 (R1): the star trail across the hub, as it shows once the Starhook trial is won.
				f.trial_done = true
				f._refresh_guide()
				at = l.center(37, 39)
				arena.rig.distance = 30.0
				arena.rig.pitch_degrees = 34.0
				arena.rig.yaw = deg_to_rad(-30.0)
				arena.apply_look(1.0)
			"aw_dock", "aw_gardens", "aw_dome", "aw_range", "aw_yard":
				# Step 229 Grounds look views: [col, row, distance, pitch, yaw].
				var av: Array = {"aw_dock": [16, 45, 22.0, 34.0, 20.0], "aw_gardens": [9, 28, 18.0, 36.0, 15.0],
					"aw_dome": [25, 33, 60.0, 24.0, 0.0], "aw_range": [28, 12, 20.0, 36.0, 15.0],
					"aw_yard": [43, 28, 26.0, 38.0, 20.0]}[view]
				at = l.center(av[0], av[1])
				arena.rig.distance = av[2]
				arena.rig.pitch_degrees = av[3]
				arena.rig.yaw = deg_to_rad(av[4])
				arena.apply_look(1.0)
			"gf_stilthome", "gf_mere", "gf_lily", "gf_tangle", "gf_caps":
				# Step 142 Gloamfen look views: [col, row, distance, pitch, yaw].
				var v: Array = {"gf_stilthome": [20, 35, 15.0, 32.0, 25.0], "gf_mere": [23, 30, 26.0, 30.0, 10.0],
					"gf_lily": [23, 9, 24.0, 40.0, 15.0], "gf_tangle": [10, 14, 14.0, 34.0, 25.0],
					"gf_caps": [41, 18, 22.0, 38.0, 15.0]}[view]
				at = l.center(v[0], v[1])
				arena.rig.distance = v[2]
				arena.rig.pitch_degrees = v[3]
				arena.rig.yaw = deg_to_rad(v[4])
				arena.apply_look(1.0)
			"armory":   # the held weapon close up at the game camera's angle (WEAPON=, GRADE=; step 138)
				at = l.center(12, 5)   # the pass: quiet (the traveler wanders by camp's spot)
				player.rotation.y = -PI / 2
				# DIST=play: the game's own distance (what a shape must still read at; step 625), DIST=<m> any other
				if OS.get_environment("DIST") != "play":
					arena.rig.distance = float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" else 4.2
				if OS.get_environment("FORM") != "":
					player.become(SliceContent.form(StringName(OS.get_environment("FORM"))))
			"aqueduct", "aqueduct_start", "aqueduct_raft", "aqueduct_top":
				var co: JumpCourse = f.course
				var spot: Vector3 = {"aqueduct": Vector3(20, 0, 12.5), "aqueduct_start": SaltmereCourses.RAMP_BASE,
					"aqueduct_raft": co.platforms[6]._home, "aqueduct_top": co.platforms[9]._home + Vector3(0.8, 0, -0.5)}[view]
				at = co.position + spot
				player.rotation.y = 0.0
				if view in ["aqueduct_raft", "aqueduct_top"]:
					for i in co.platforms.size():
						if co.platforms[i].kind == JumpPlatform.Kind.STATIC and (view == "aqueduct_top" or i < 6):
							co.get_children().filter(func(n): return n is SaltmereCourses.Waterway)[0].wake(i)
			"vista":
				at = l.center(30, 21)
				arena.rig.distance = 48.0
				arena.rig.pitch_degrees = 38.0
				arena.rig.yaw = deg_to_rad(25.0)
				arena.apply_look(1.0)
			"fullmap":
				at = l.center(22, 20)
				arena.hud.minimap.reveal_all()
				arena.hud.minimap.set_expanded(true)
			"map":
				var stops := [l.center(22, 39), l.center(9, 31), l.center(7, 22), l.center(30, 21), l.center(39, 15), l.center(30, 13)]
				for i in stops.size() - 1:
					for p in f.nav_path(stops[i], stops[i + 1]):
						arena.hud.minimap.reveal_around(Vector2(p.x, p.z))
				at = stops[-1]
				arena.hud.minimap.set_expanded(true)
		player.global_position = at + Vector3(0, 0.1, 0)
		arena.rig.global_position = player.global_position
		arena.rig._current_distance = arena.rig.distance   # no slow ease out: the shot is framed now
		if is_instance_valid(_pin):
			arena.rig.global_position = _pin.global_position
		if view == "armory" and OS.get_environment("WEAPON") != "":
			for t in player.progress.tech.values:
				player.progress.tech.values[t] = 99999.0
			player.equip_weapon(GearItem.of_weapon(SliceContent.weapon(OS.get_environment("WEAPON").get_slice(",", 0),
				int(OS.get_environment("GRADE")) as Enums.Grade)))
	if view == "pass" and frames == 20:
		player.global_position = f.triggers[0].global_position + Vector3(0, 0.1, 0)
	if view == "traveler" and frames == 30:
		for ev in f.events:
			if ev.kind == &"traveler":
				ev.node.interact(player)
	if view == "event" and frames >= 12:
		player.hp = player.max_hp
		_event_act(f, player)
	if view == "siege_offer_page" and frames == 30:
		f.siege.use_stone()
	if view == "armory" and OS.get_environment("GRADES") != "":
		return _armory_ladder(player)
	# CORE="Bark Plate" (GRADE=0..6): the creature wears it in any view (docs/art/armor.md).
	if frames == 20 and OS.get_environment("CORE") != "":
		var core := GearItem.of_armor(SliceContent.armor(OS.get_environment("CORE"), int(OS.get_environment("GRADE")) as Enums.Grade))
		player.progress.equipment.core = core
		player.recompute_stats()
	if view == "combat":
		return _combat(player, f)
	if view == "staff":
		return _staff(player, f)
	if view in ["guard", "parry"]:
		return _guard(player, f)
	if view in ["aim", "aim_lob", "aim_wall"]:
		return _aim(player, f)
	if view == "warband" and frames == 58:   # late: the software renderer's frames are long
		_warband_act(player)
	if view == "emerge" and frames == 60:
		_emerge_act(f, player)
	if view == "element":
		player.hp = player.max_hp
		if frames == 60:
			Engine.time_scale = 0.12   # the software renderer's frames are long: slow the effect down to catch it mid-air
			var id := StringName(OS.get_environment("BURST") if OS.get_environment("BURST") != "" else "pyre")
			var foes: Array = []
			for e in get_nodes_in_group("enemies"):
				if is_instance_valid(e) and (e as Node3D).global_position.distance_to(player.global_position) < 8.0:
					foes.append(e)
			var cfg: Dictionary = Tuning.ELEMENT_BURSTS[id]
			var foe: Combatant = foes[0] if not foes.is_empty() else null   # the real burst: damage, statuses, sound, effect
			for i in int(cfg.get("heat", 1)):
				ElementBurst.run(player, id, {"enemy": foe, "result": {"damage": 30}})
		if frames == 66:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			return true
		return false
	if view == "reaction":   # step 561: the first Blight Flare, its pair under its name, and the tip card
		player.hp = player.max_hp
		if frames == 58:
			var near: Array = get_nodes_in_group("enemies").filter(func(e): return is_instance_valid(e) and not e.is_dead())
			near.sort_custom(func(a, b): return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
			Engine.time_scale = 0.12
			player.inflict(near[0], Enums.Status.POISON, 30.0)
			player.inflict(near[0], Enums.Status.BURN, 30.0)
			arena.later_cards.show_card("react")
		if frames == 63:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			return true
		return false
	if view == "jobs":
		player.hp = player.max_hp
		if frames == 50:
			_jobs(f, player)
		if frames >= 80 and frames < 90 and not _jb_on:
			_jb_on = true
			_jobs_act(f, player)
		if _jb_on:
			_jb_t += _delta
			if _jb_t > 0.5 * (_jb_n + 1):
				root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%d.png" % _jb_n))
				_jb_n += 1
			return _jb_n >= 6
		return false
	if view == "flock":
		player.hp = player.max_hp
		if frames == 64:   # late and close to the shot: the software renderer's frames are long
			_flock_act()
		if frames == 67:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			return true
		return false
	if view == "wildlife" and frames >= 70 and (frames - 70) % 6 == 0:   # a few frames: things move
		var n := (frames - 70) / 6
		root.get_viewport().get_texture().get_image().save_png(out_path.replace(".png", "_%d.png" % n))
		return n >= 2
	var wait := 150 if view in ["pass", "meteor", "event", "aqueduct", "aqueduct_top"] else 75
	if frames == wait and view != "wildlife":
		root.get_viewport().get_texture().get_image().save_png(out_path)
		return true
	return false


## The event view (step 513): the one forced event, brought to its showiest moment on its own clock.
func _event_act(f: FieldArea, player: PlayerController) -> void:
	var ev: Dictionary = f.events[0]
	var state := OS.get_environment("STATE")
	if frames == 12:
		f.set_process(false)   # only this steps it from here
		for e in f.pack_enemies:
			if is_instance_valid(e) and e.global_position.distance_to(ev.at) < 30.0:
				e.queue_free()
		for e in f.event_enemies:
			if is_instance_valid(e):
				e.set_physics_process(false)
		if state != "start":
			f.fire_event(ev)
	if frames < 30 or state == "start":
		return
	match ev.kind:
		&"satchel":
			var h: HoardRunner = ev.node
			if frames == 30:
				h.wake()
				h.grabs = 2 if state == "live" else 0
			if h.phase == HoardRunner.Phase.RUN or frames < 100:
				h.tick(0.03, [] as Array[Vector3])
				if h.phase == HoardRunner.Phase.PEEK and h._t > 0.5:
					h._t = 0.5
			if state == "done" and h.phase == HoardRunner.Phase.PEEK:
				if h.grabs < 2 or frames == 104:
					h.true_mound().strike()
		&"meteor":
			var s: StarShower = ev.shower
			if state == "live" and frames == 118:   # the heart coming down
				s.tick(StarShower.heart_time() + 0.01, [])
			elif state != "live" and frames < 130:
				s.tick(0.1, [])
			if state == "done" and frames > 131 and s.crust != null and s.crust.live:
				s.crust.strike()
			elif state == "live" and frames > 118:
				s.tick(0.03, [])
		&"wisp":
			var w: WispRun = ev.node
			if frames == 60:
				w.tick(0.01, [w.rings[0]] as Array[Vector3])
				player.global_position = w.rings[0]
				var way: Vector3 = w.rings[2] - w.rings[0]
				arena.rig.yaw = atan2(-way.x, -way.z)
			w.tick(0.001, [] as Array[Vector3])
			w._wisp.position = w.rings[w.next] + Vector3(0, 1.35, 0)
			player.rotation.y = arena.rig.yaw
		&"surge":
			var b: BloomSurge = ev.node
			if frames == 30:
				for i in 22:
					b.tick(1.0, true)
				for e in f.event_enemies:
					e.set_physics_process(false)
			if state == "done" and frames == 125:
				b.tick(60.0, true)
		&"cairns":
			var c: CairnLights = ev.node
			if frames == 40:
				c.light(c.cairns[0])
				c.light(c.cairns[1])
			if state == "done" and frames == 122:
				c.light(c.cairns[2])
		&"rockslide":
			if frames == 90:
				FieldFights.slide(ev)
			if frames > 90:
				FieldFights.slide_tick(f, ev, 0.03, [])
			if state == "done" and frames == 125:
				f.finish_event(ev)
		_:
			FieldEventKit.tick(f, ev, 0.02)
			if state == "live" and ev.kind == &"colour" and frames == 40:
				for i in ev.enemies.size() - 1:
					ev.enemies[i].hp = 0.0
			if state == "done" and frames == 125:
				if ev.kind == &"scout":
					ev.enemies.clear()
					for i in ScoutCage.HITS_TO_BREAK:
						ev.cage.strike()
				else:
					f.finish_event(ev, player)


var _hits := 0
var _shot_at := -1


func _gloamfen() -> bool:
	return view == "gloamfen" or view.begins_with("gf_")


var _pin: Node3D


## Map shots: the camera holds the middle of the field's map (it may be open water or a chasm, so
## the player can't stand there: they wait on the nearest floor, or they'd fall and the camera with
## them). Returns where the player stands.
func _pin_camera(l: TileLayout) -> Vector3:
	_pin = Node3D.new()
	arena.add_child(_pin)
	_pin.global_position = (l.center(0, 0) + l.center(l.width - 1, l.height - 1)) * 0.5
	arena.rig.target = _pin
	return l.center_v(l.nearest_floor(_pin.global_position))


## For shots from high up: the outdoor light with no fog and no region mist (Gloamfen's height mist
## reads as a solid cloud deck from above), and the sun's shadows reaching the whole field.
func _clear_sky() -> void:
	arena.apply_look(1.0)
	arena._env.fog_enabled = false
	arena._env.volumetric_fog_enabled = false
	arena._sun.directional_shadow_max_distance = 700.0


## Plain, Venom, Ember, Frost, Shade: dormant, standing still, facing the camera, in front of the player.
func _affinity_lineup(f: SaltmereFlats, at: Vector3) -> void:
	for e in f.pack_enemies:
		if is_instance_valid(e) and e.global_position.distance_to(at) < 25.0:
			e.queue_free()
	var kinds := ["Gristlehop", "Gristlehop", "Rustcarapace", "Mirebulb", "Hexlantern"]
	var affs := [Affinity.Kind.NONE, Affinity.Kind.VENOM, Affinity.Kind.EMBER, Affinity.Kind.FROST, Affinity.Kind.SHADE]
	var only := OS.get_environment("KIND")
	for i in kinds.size():
		var e := Enemy.new()
		e.setup(only if only != "" else kinds[i], 5, Enums.Variant.NORMAL, 11 + i, Enums.Mode.NORMAL, affs[i])
		e.make_sentry(0.0, 0.01)
		f.add_child(e)
		e.global_position = at + Vector3((i - 2) * 3.6, 0.1, -3.0)
		e.rotation.y = PI   # facing the camera

var _wb: Enemy


## A Warcaller and its squad standing in front of the player (step 35), for the commander shot.
func _warband(f: SaltmereFlats, at: Vector3) -> void:
	for e in f.pack_enemies:
		if is_instance_valid(e) and e.global_position.distance_to(at) < 45.0:
			e.queue_free()
	var kinds := ["Gristlehop", "Gristlehop", "Rustcarapace", "Stormwing"]
	for i in kinds.size():
		var e := Enemy.new()
		e.setup(kinds[i], 5, Enums.Variant.NORMAL, 21 + i)
		e.make_sentry(0.0, 0.01)
		f.add_child(e)
		e.global_position = at + Vector3((i - 1.5) * 2.2, 0.1, -3.5)
		e.rotation.y = PI
	_wb = Enemy.new()
	_wb.setup("Warcaller", 6, Enums.Variant.NORMAL, 31)
	_wb.make_sentry(0.0, 0.01)
	_wb._special_cd = 1e9   # the shot places its banner and sigil itself
	_wb._banner_cd = 1e9
	f.add_child(_wb)
	_wb.global_position = at + Vector3(0.6, 0.1, -6.2)
	_wb.rotation.y = PI


## The squad under an order, its banner planted among it and a Torpor sigil at the player's feet.
## Step 39: a Brinecrab Sentinel in front of the player, claw toward the camera, and a Gullrake
## flock wheeling round; at the shot the crab winds up its slam and one bird rakes.
var _fl: Array = []


func _flock(f: SaltmereFlats, at: Vector3, player: PlayerController) -> void:
	var b := Enemy.new()
	b.setup("Brinecrab Sentinel", 6, Enums.Variant.NORMAL, 7)
	f.add_child(b)
	b.global_position = at + Vector3(-1.2, 0.1, -3.4)
	b.rotation.y = atan2(-(player.global_position.x - b.global_position.x), -(at.z - b.global_position.z))
	b.target = player
	_fl.append(b)
	for i in 5:
		var g := Enemy.new()
		g.setup("Gullrake", 6, Enums.Variant.NORMAL, 20 + i)
		f.add_child(g)
		var a := TAU * i / 5.0 + 0.4
		g.global_position = at + Vector3(cos(a), 0, sin(a)) * 3.6 + Vector3(0, 0.1, 0)
		g.target = player
		_fl.append(g)


var _jb: Array = []
var _jb_on := false
var _jb_t := 0.0
var _jb_n := 0


## The kinds of JOBS in front of the player, a friend beside each; nobody gets a slot, so they only do their jobs.
func _jobs(f: FieldArea, player: PlayerController) -> void:
	GroupTactics.kind_jobs_on = false
	ZoneFence.floor_probe = func(_a: Vector3, _b: Vector3) -> bool: return false   # no fences in the picture
	var kinds := OS.get_environment("JOBS").split(",")
	for i in kinds.size():
		var side := (i - (kinds.size() - 1) / 2.0) * 5.0
		var mate := "Gristlehop" if KindJob.of(kinds[i]).job == "mouthful" else ("Bulwark" if kinds[i] == "Splicerling" else "Rustcarapace")
		var near := SliceContent.make_enemy(mate)
		near.setup(mate, 6, Enums.Variant.NORMAL, 90 + i)
		var who := SliceContent.make_enemy(kinds[i])
		who.setup(kinds[i], 6, Enums.Variant.NORMAL, 40 + i)
		var ahead := 3.0 if KindJob.of(kinds[i]).job in ["dare", "press", "churn", "stare"] else 5.0
		for pair in [[who, Vector3(side, 0.1, -ahead)], [near, Vector3(side + 2.4, 0.1, -3.2)]]:
			var e: Enemy = pair[0]
			f.add_child(e)
			e.global_position = player.global_position + pair[1]
			e.target = player
			e.face(-pair[1], 1.0, 1000.0)
			e._retry_t = 99.0
			e._bolt_cd = 99.0
			e._special_cd = 99.0
		_jb.append([who, near])


func _jobs_act(f: FieldArea, player: PlayerController) -> void:
	for pair in _jb:
		var who: Enemy = pair[0]
		var near: Enemy = pair[1]
		near.hp = near.max_hp * 0.5
		match KindJob.of(who.kind).job:
			"rescue":
				near.stun(3.0)
				who._set_buried(true)
			"churn":
				who._set_buried(true)
			"nurse":
				if RobotRules.is_robot(near):
					RobotRules.break_plates(near, 2)
			"ember":
				KindJob.fallen.append({"at": near.global_position + Vector3(-2.0, 0, 1.0), "t": GroupTactics.now()})
			"snatch":
				var p := Pickup.new()
				p.kind = Pickup.Kind.SHARDS
				f.add_child(p)
				p.global_position = near.global_position + Vector3(0, 0.3, -1.5)
				p._popping = false
		var j := KindJob.make(who)
		print("JOB ", who.kind, " ", who._state, " ", j.ready_to() and who.take_job(j))


func _flock_act() -> void:
	(_fl[0] as Enemy)._special_cd = 0.0
	(_fl[0] as Enemy)._start_special()
	(_fl[2] as Enemy)._start_special()


func _warband_act(player: PlayerController) -> void:
	_wb.squad.muster(_wb.get_tree())
	_wb.squad.start_order("surround", player)
	_wb.set_order_mark("surround")
	_wb._thrown_landed(_wb.squad.middle(), "banner")
	_wb._thrown_landed(player.global_position + Vector3(-2.6, 0, 1.6), "sigil")
	_wb.animate("wc_order", 3.0)


## Step 36: every spawn style's tell, frozen part-way, round the player: a burrow's ripple and
## cracked circle (front left), spines rising (front right), a vent glowing (back), pods (left), a
## breathing mimic chest (right), and a Mirebulb half out of the ground.
func _emerge_act(f: SaltmereFlats, player: PlayerController) -> void:
	var at := player.global_position
	var b := SpawnStyle.start(f, "burrow", at + Vector3(-3.0, 0, -2.6), Callable())
	var r := SpawnStyle.start(f, "rise", at + Vector3(3.0, 0, -2.6), Callable())
	SpawnStyle.vent_prop(f, at + Vector3(0, 0, -6.0))
	var s := SpawnStyle.start(f, "swarm", at + Vector3(0, 0, -6.0), Callable())
	SpawnStyle.lurk(f, "hatch", at + Vector3(-4.6, 0, 0.6))
	var m := SpawnStyle.lurk(f, "unfold", at + Vector3(4.6, 0, 0.6))
	m.rotation.y = PI
	for pair in [[b, 0.55], [r, 0.7], [s, 0.75]]:
		var sp: SpawnStyle = pair[0]
		sp.set_process(false)
		sp._t = pair[1] * sp.tell_time()
		sp._show_tell(pair[1])
	var e := Enemy.new()
	e.setup("Mirebulb", 5, Enums.Variant.NORMAL, 41)
	e.make_sentry(0.0, 0.01)
	f.add_child(e)
	e.global_position = at + Vector3(1.0, 0.1, -4.2)
	e.rotation.y = PI
	e.animate("emerge", 3.0)
	var n: Node3D = e.model if e.model else e.body_mesh
	n.position.y -= e.body_top * 0.4   # part-way out (as Enemy.emerge's rise would have it)


var _struck: Enemy = null   # HIT_KIND's body


## armory with GRADES=1: every grade of each family in WEAPON (comma separated) in one run (step 632), saved as <out>_<family>_<grade>.png.
## ONLY=1,3 takes just those grades (0 Alpha .. 6 Omega), to look again at what changed.
func _armory_ladder(player: PlayerController) -> bool:
	const EVERY := 14   # frames a weapon is up: the arm settles, Omega's motes rise
	player.hp = player.max_hp
	if frames < 60:
		return false
	var families := OS.get_environment("WEAPON").split(",")
	var only := OS.get_environment("ONLY")
	var grades := Array(only.split(",")).map(func(g): return int(g)) if only != "" else range(Enums.GRADE_NAMES.size())
	var i := (frames - 60) / EVERY
	if i >= families.size() * grades.size():
		return true
	var fam := families[i / grades.size()]
	var grade: int = grades[i % grades.size()]
	if (frames - 60) % EVERY == 0:
		player.equip_weapon(GearItem.of_weapon(SliceContent.weapon(fam, grade as Enums.Grade)))
	elif (frames - 60) % EVERY == EVERY - 1:
		root.get_viewport().get_texture().get_image().save_png("%s_%s_%d.png" % [out_path.get_basename(), fam.to_lower().replace(" ", "_"), grade])
	return false


## Swing at one of the pack, held in front of the player on open grass; save the frame a few
## hits in, while the hitstop holds it.
func _combat(player: PlayerController, f: SaltmereFlats) -> bool:
	if frames < 40:
		return false
	if OS.get_environment("SHOT_FX") != "":
		return _shot_fx(player)
	if OS.get_environment("GUN_ROUNDS") != "":
		return _gun_rounds(player)
	var e: Combatant = f.pack_enemies[2]
	if OS.get_environment("HIT_KIND") != "":   # step 613: HIT_KIND=Rustcarapace, who takes the blow (default: one of the pack)
		if _struck == null:
			_struck = SliceContent.make_enemy(OS.get_environment("HIT_KIND"))
			_struck.setup(OS.get_environment("HIT_KIND"), 12, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, 0)
			_struck.can_leash = false
			f.add_child(_struck)
			for p in f.pack_enemies:
				p.global_position.y = -60.0
				p.set_physics_process(false)
		e = _struck
	if frames == 40:
		e.max_hp = 1e6   # keep it standing for the shot
		# WEAPON=<family> fights with that family, FORM=<id> as that form (default: the kit's
		# Longblade, Cindrel). GRADE=<0-6> at that grade (6 = Omega; step 138).
		if OS.get_environment("FORM") != "":
			player.become(SliceContent.form(StringName(OS.get_environment("FORM"))))
		if OS.get_environment("WEAPON") != "":
			for t in player.progress.tech.values:
				player.progress.tech.values[t] = 99999.0   # any grade may be worn for the shot
			player.equip_weapon(GearItem.of_weapon(SliceContent.weapon(OS.get_environment("WEAPON"),
				int(OS.get_environment("GRADE")) as Enums.Grade)))
			player.weapon_hit.connect(func(_t, _r, _g): if _shot_at < 0: _shot_at = frames + 2)
	e.hp = e.max_hp
	if frames == 40 and OS.get_environment("DEMO_FX") != "":
		_demo_fx(player, e)
	# Guns and launchers stand off; melee is toe to toe.
	var off := Vector3(1.7, 0, -0.3) * (3.5 if player.weapon.ranged else 1.0)
	if _struck != null:
		off = off.normalized() * (e.body_hit_radius() + 1.2)
	e.global_position = player.global_position + off
	player.rotation.y = atan2(-off.x, -off.z)
	if player._swing_cd <= 0.0:
		player.attack_once()
	# Ranged hits have no hitstop: take the frame just after one lands (its burst is up).
	if player.weapon.ranged and _shot_at > 0 and frames >= _shot_at:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		return true
	if Engine.time_scale < 0.5:
		_hits += 1
		if _hits == 1 and OS.get_environment("DEMO_FX") != "":
			_demo_numbers(player, e)
		elif _hits == 1 or _hits > 1 and OS.get_environment("DEMO_FX") != "" and _hits == 4:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			Engine.time_scale = 1.0
			return true
	return frames > 900


## The staff's moments, one after the other: [name, game seconds from its start to the picture]. The renderer's frames are long,
## so each plays slowed down.
const STAFF := [["sweep", 0.3], ["plant", 0.46], ["hold", 1.0], ["bolt", 0.07], ["flare", 0.09], ["prime", 0.52], ["pillar", 0.26],
	["maelstrom", 0.16], ["rot_cloud", 1.3], ["chain_spark", 0.1], ["falling_star", 0.8], ["stoneward", 0.2], ["war_chant", 0.14], ["mending_ring", 1.1], ["dread_howl", 0.14]]   # step 548; the spells: from their release
const WAND := [["flick", 0.13], ["star", 0.3], ["hold", 1.0], ["volley", 0.3], ["cast", 0.05], ["prime", 0.36]]   # WEAPON=Wand (step 535); its target stands further off
var _moments: Array = WAND if OS.get_environment("WEAPON") == "Wand" else STAFF
var _staff_i := maxi(_moments.map(func(m): return m[0]).find(OS.get_environment("STAFF").replace("learned", "maelstrom")), 0)   # STAFF=learned: the eight of step 548
var _staff_t := -1.2
var _staff_at := 0.0

func _staff(player: PlayerController, f: SaltmereFlats) -> bool:
	var e: Combatant = f.pack_enemies[2]
	var wand := _moments == WAND
	var learned: bool = StringName(_moments[_staff_i][0]) in SliceContent.LEARNED_SPELLS
	var others: Array = f.pack_enemies.filter(func(x): return is_instance_valid(x) and x != e).slice(0, 2) if learned or wand and _moments[_staff_i][0] == "volley" else []
	for n in get_nodes_in_group("enemies"):   # one target, standing still: nobody else in the picture (three for a volley)
		if n != e and not n in others:
			n.queue_free()
	e.set_physics_process(false)
	for i in others.size():
		others[i].set_physics_process(false)
		others[i].hp = others[i].max_hp
		others[i].global_position = player.global_position + (Vector3(-1.0, 0, -0.35) if learned else Vector3(1.0, 0, -0.5)).normalized().rotated(Vector3.UP, 0.65 * (1 if i == 0 else -1)) * 5.0
	if frames < 40:
		return false
	if frames == 40:
		if OS.get_environment("FORM") != "":
			player.become(SliceContent.form(StringName(OS.get_environment("FORM"))))
		for t in player.progress.tech.values:
			player.progress.tech.values[t] = 99999.0
		player.equip_weapon(GearItem.of_weapon(SliceContent.weapon("Wand" if wand else "Staff", int(OS.get_environment("GRADE")) as Enums.Grade)))
		player.caster.slots.assign([SliceContent.spell(&"ember_bolt"), SliceContent.spell(&"flare_burst")])
	e.max_hp = 1e6
	e.hp = e.max_hp
	player.hp = player.max_hp
	player.caster.mp = player.caster.max_mp
	player._mouse_aim = false
	var name: String = _moments[_staff_i][0]
	var off := Vector3(1.0, 0, -0.5).normalized() * (5.0 if wand or name == "pillar" else 4.2 if name in ["bolt", "flare"] else 2.3)
	if name == "pillar" or learned:   # toward the open side of the screen, clear of the minimap
		off = Vector3(-1.0, 0, -0.35).normalized() * 5.0
	e.global_position = player.global_position + off
	player.rotation.y = atan2(-off.x, -off.z)
	Engine.time_scale = 0.25 if _staff_t > 0.0 else 1.0
	var was := _staff_t
	_staff_t += root.get_process_delta_time()
	var attack := PlayerInput.action(0, "attack")
	if was <= 0.0 and _staff_t > 0.0:
		_staff_t = 0.001
		player.caster._cooldowns.clear()
		match name:
			"sweep":
				player._combo_index = 0
				player.swing()
			"flick":
				player._combo_index = 0
				player.swing()
			"prime":   # step 536: the 4th blow's falling star
				player.weapon_item.prime = true
				player.weapon_item.prime_level = 10
				player._prime_count = 3
				player._combo_index = 0
				player.swing()
			"volley": player.charge_attack()
			"cast": player.cast(player.caster.spell_in(0))
			"plant", "star":
				player._combo_index = player.weapon.combo.size() - 1
				player.swing()
			"hold": Input.action_press(attack)
			"bolt": player.charged_cast(0)
			"flare": player.charged_cast(1)
			"pillar": player.cast(SliceContent.spell(&"inferno_pillar"))   # step 539
			_: player.cast(SliceContent.spell(StringName(name)))   # step 548
	if (learned or name in ["bolt", "flare", "cast", "pillar"]) and was <= 0.0 and _staff_t > 0.0:
		_staff_at = player._cast_lock * CreatureModel.contact_time(player.moves().spell, 1.0)
	elif was <= 0.0:
		_staff_at = 0.0
	if _staff_t >= _moments[_staff_i][1] + _staff_at:
		root.get_viewport().get_texture().get_image().save_png(out_path.get_basename() + "_" + name + ".png")
		Input.action_release(attack)
		player._holding = false   # let go without the blow
		player._hold = 0.0
		_staff_i += 1
		_staff_t = -1.2
		if not OS.get_environment("STAFF") in ["", "learned"]:
			return true
	return _staff_i >= _moments.size()


var _parry_frames := 0


## SHOT_FX=wind_wave:1,gale_line:3,prime_spike:5 (effect:element): the weapon-effect shots side by side
## in front of the player (ShotFx), saved a few frames after launch.
func _shot_fx(player: PlayerController) -> bool:
	if frames == 40:
		var list: PackedStringArray = OS.get_environment("SHOT_FX").split(",")
		for i in list.size():
			var parts := list[i].split(":")
			var dir := Vector3(0, 0, -1)
			var from := player.global_position + Vector3((i - (list.size() - 1) * 0.5) * 2.2, 0.9, -1.0)
			var shot := Projectile.fire(player.get_parent(), from, dir, 4.0, 12.0, func(_t): pass, Color.WHITE, true, 0.3)
			ShotFx.attach(shot, dir, parts[0], int(parts[1]))
	if frames == 52:
		root.get_viewport().get_texture().get_image().save_png(out_path)
		return true
	return false



## DEMO_FX=1: the readability set (GDD 21): three overlapping telegraphs and a charge lane about
## to land, and one of each kind of damage number, so the render shows the hierarchy.
func _demo_numbers(player: PlayerController, e: Combatant) -> void:
	var r := {"damage": 41, "crit": true}
	DamageNumbers.show(e, r, player)
	DamageNumbers.show(e, {"damage": 12, "blocked": true}, player)
	DamageNumbers.show(e, {"damage": 9}, player)
	DamageNumbers.show(e, {"damage": 7}, player)
	DamageNumbers.show(player, {"damage": 18}, e)


func _demo_fx(player: PlayerController, e: Combatant) -> void:
	var at := player.global_position
	var par := e.get_parent()
	for d in [Vector3(-1.2, 0, 0.4), Vector3(0.6, 0, -0.3), Vector3(2.2, 0, 0.5)]:
		AttackTelegraph.circle(par, at + d, 2.2, 4.0)
	AttackTelegraph.line(par, at + Vector3(-5, 0, 2.2), Vector3(1, 0, -0.2), 9.0, 1.6, 4.0)
	AttackTelegraph.circle(par, at + Vector3(0.4, 0, -2.4), 1.8, 0.4)   # about to land: rim flashing

## Gun aim mode (Aim held): "aim" a Rifle's crosshair closing on a Gristlehop, "aim_wall" the same
## with nothing in the line, "aim_lob" a Lobber's ground ring (the Gristlehop in the blast).
func _aim(player: PlayerController, f: SaltmereFlats) -> bool:
	if frames < 40:
		return false
	var e: Enemy = f.pack_enemies[0]
	if frames == 40:
		player.weapon = SliceContent.weapon("Lobber" if view == "aim_lob" else "Rifle")
		player.rotation.y = 0.0
		e.max_hp = 1e6
		var d := 5.0 if view != "aim_lob" else 8.0
		e.global_position = player.global_position + Vector3(0, 0, -d)
		e._home = e.global_position
		Input.action_press(PlayerInput.action(0, "aim"))
	e.hp = e.max_hp
	player._mouse_aim = false   # the real cursor must not aim the shot
	if frames > 40:
		player.aim_yaw = 0.0   # nor a real pad's stick
		if view != "aim_wall":
			e.global_position = player.global_position + Vector3(0, 0, -(5.0 if view == "aim" else 8.0))
			e.velocity = Vector3.ZERO
	if view == "aim_wall" and frames > 40:
		e.global_position = player.global_position + Vector3(30, 0, 0)
	if view == "aim_lob" and frames == 41:
		player.aim_dist = 8.0
	if frames == 140:
		print("AIMDBG pads=", Input.get_connected_joypads(), " stick=", PlayerInput.aim_stick(0), " on=", player.is_aiming(), " aim_yaw=", player.aim_yaw, " rig=", arena.rig.rotation.y, " target=", arena.rig.target == player, " rot=", player.rotation.y, " e=", e.global_position, " p=", player.global_position)
		root.get_viewport().get_texture().get_image().save_png(out_path)
		return true
	return false


## The shield up in front of a Gristlehop; for "parry", raised just as its bite comes and saved
## during the parry's hitstop.
func _guard(player: PlayerController, f: SaltmereFlats) -> bool:
	if frames < 40:
		return false
	var act := PlayerInput.action(0, "block")
	var e: Enemy = null
	for c in f.pack_enemies:
		if is_instance_valid(c) and c.kind == "Gristlehop":
			e = c
	if e == null:
		e = f.pack_enemies[0]
	if frames == 40:
		e.max_hp = 1e6
		e.wake()
		e.global_position = player.global_position + Vector3(1.6, 0, -0.4)
		e._home = e.global_position   # it lives here now (no leash back to its pack)
		player.rotation.y = atan2(-1.6, 0.4)
		if view == "guard":
			Input.action_press(act)
	e.hp = e.max_hp
	if view == "guard":
		if frames == 160:
			root.get_viewport().get_texture().get_image().save_png(out_path)
			return true
		return false
	if not player.guarding and e._state == Enemy.State.WINDUP and e._timer < 0.1:
		player._press_age = 0.0
		player._window_age = 9.0
		Input.action_press(act)
	if player.parries > 0:
		_parry_frames += 1
		if _parry_frames == 2:   # the flash and sparks are up
			root.get_viewport().get_texture().get_image().save_png(out_path)
			Engine.time_scale = 1.0
			return true
	if player.guarding and not player.parry_open() and player.parries == 0:
		Input.action_release(act)
	return frames > 1500


## GUN_ROUNDS=Handcannon,Rifle,... (RoundFx): one slow round per family side by side ahead of the player,
## each in its weapon's colour and fired the way the game fires it (blast families as blast rounds, the
## Scattergun as a 5-pellet spread), saved a few frames after launch. The south bank pack and the HUD are
## cleared first (step 237: they used to swallow the rounds before the shot). Prints one
## "round <family> crop x y w h" line per family, a box round it in the saved image, for per-family crops.
var _rounds: Array = []

func _gun_rounds(player: PlayerController) -> bool:
	if frames == 40:
		for e in root.get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		arena.hud.visible = false
		arena.rig.distance = 11.0
	var list: PackedStringArray = OS.get_environment("GUN_ROUNDS").split(",")
	var gap := 2.6
	# GUN_SPEED=<m/s> fires at that speed from behind the player and saves once the first round has
	# flown GUN_TRAVEL m (default 4.5), so trails (the Launcher's smoke) show at a truer speed.
	var speed := float(OS.get_environment("GUN_SPEED")) if OS.get_environment("GUN_SPEED") != "" else 0.8
	var start_z := 2.0 if OS.get_environment("GUN_SPEED") != "" else -0.5
	if frames == 44:
		_rounds.clear()
		for i in list.size():
			var dir := Vector3(0, 0, -1)
			var from := player.global_position + Vector3((i - (list.size() - 1) * 0.5) * gap, 0.9, start_z)
			var w := SliceContent.weapon(list[i])
			var pellets := 5 if list[i] == "Scattergun" else 1
			for p in pellets:
				var d := dir.rotated(Vector3.UP, deg_to_rad(lerpf(-12.0, 12.0, p / 4.0)) if pellets > 1 else 0.0)
				var shot: Projectile
				if w.blast_radius > 0.0:
					shot = Projectile.fire_blast(player.get_parent(), from, d, speed, 12.0, func(_at): pass,
						w.color, w.lob, 0.24)
					if w.lob:
						shot.show_landing(minf(w.blast_radius, 1.2))
				else:
					shot = Projectile.fire(player.get_parent(), from, d, speed, 12.0, func(_t): pass, w.color, true,
						0.12 if pellets > 1 else 0.18)
				RoundFx.attach(shot, d, list[i])
				_rounds.append(shot)
			RoundFx.muzzle(player.get_parent(), from + dir * 0.5, dir, w.color)
	var travel := float(OS.get_environment("GUN_TRAVEL")) if OS.get_environment("GUN_TRAVEL") != "" else 4.5
	var flown: bool = OS.get_environment("GUN_SPEED") != "" and frames > 44 and \
		(not is_instance_valid(_rounds[0]) or _rounds[0]._travelled >= travel)
	if frames == 58 and OS.get_environment("GUN_SPEED") == "" or flown:
		var cam := root.get_viewport().get_camera_3d()
		for i in list.size():
			var mid := player.global_position + Vector3((i - (list.size() - 1) * 0.5) * gap, 0.9, start_z - 1.0)
			var a := cam.unproject_position(mid + Vector3(-gap * 0.5, 0, -1.6))
			var b := cam.unproject_position(mid + Vector3(gap * 0.5, -0.9, 1.6))
			print("round %s crop %d %d %d %d" % [list[i], minf(a.x, b.x), minf(a.y, b.y),
				absf(b.x - a.x), absf(b.y - a.y)])
		root.get_viewport().get_texture().get_image().save_png(out_path)
		return true
	return false
