extends SceneTree
## Records one shot of the gameplay trailer with Godot's Movie Maker (tools/sh/trailer.sh runs
## every shot and cuts them together). The player is driven by a small autopilot: run to the
## nearest enemy, swing, cast now and then; HP is kept full so the shot never ends in a KO.
## The camera is directed: every shot has a keyframed move (`_cam`: position, yaw, pitch, distance
## and field of view, Catmull-Rom between keys) instead of the game's follow camera, and a few
## shots run in slow motion (`Engine.time_scale`, clean at a fixed frame rate).
##   vista   — a crane move up over the south meadows and the river
##   gate    — the Drowned Spire's gate and cliffs, a slow push toward the landmark
##   camp    — the Frontier Camp: a dolly from the arrival plaza to the Realm Portal
##   chasm   — running the trestle bridge, a jump over the gap, low side camera
##   meteor  — a field event: a shard meteor falls and lands as a bloom
##   fight   — an Elite-led pack: combos, spells with the new trails and status effects
##   parry   — a Gristlehop's bite parried in slow motion, then the counter
##   weapons — four weapon families in four quick cuts
##   reward  — a chest bursting, loot beams, a level-up column
##   evolve  — the evolution sequence at the camp shrine
##   ambush  — the Drowned Spire's first ambush room sealing and its wave (wall kit, on-death bursts)
##   shock   — the shock panels flickering through their warning
##   geyser  — a geyser vent erupting
##   storm   — the Spire Leviathan's lightning storm, then its topple
##   crown   — the crown breaks and the arena floods (phase 3)
##   lab     — region 3: a crane move over the Aetherworks Grounds, the lab dome and the campus ring (R3-20)
##   fen     — region 2: a slow slide over Gloamfen's mere, the stilts and the mist
##   siege   — the Blight Siege: wards round the Wardheart, a wave walking the lanes at it
##   matriarch — the Gloam Matriarch: her leaps, then phase 3's Rot Tide rising along the walls
##   robots  — an Aetherworks security squad (Overseer, Bulwark, Sentries) against a Warhammer
##   climb   — the Crucible's Reactor Climb: jumps over the coolant pit (the bots' JumpBot drives)
##   zero    — Specimen Zero: its beam sweep, then the Breach (phase 2) changing the arena
##   rise    — the cold open: the Leviathan comes up out of its well
##   portal  — the evolved hero walks into the Realm Portal
##   leviathan — the finale: the storm, the topple and the crown breaking, in one take
##   title   — the title screen's logo over the live backdrop (the end card)
## Usage (Movie Maker, Vulkan, xvfb): see tools/sh/trailer.sh.
##   godot --path . --write-movie out.avi --fixed-fps 30 --script res://tools/trailer.gd -- <shot> <seconds>
## Prints "REC <frame>" for the frame the shot starts on: the frames before it are the load.

const FPS := 60   # trailer.sh records at the same rate (--fixed-fps): times below are seconds, never frame counts
const LEAD := 90   # frames between the setup and the start of the shot (things settle)
const CAMP_SHOTS := ["camp", "evolve", "portal"]
const BOSS_SHOTS := ["rise", "storm", "crown", "leviathan", "matriarch", "zero", "sovereign"]
## Region 2 and 3 shots load that region's entry fixture into a scratch save (as tools/screenshot_zero.gd):
## the player arrives at the region's level, never with the player's own save.
const REGION_SHOTS := {"fen": "gloamfen", "siege": "gloamfen", "matriarch": "gloamfen",
	"lab": "aetherworks", "robots": "aetherworks", "climb": "aetherworks", "zero": "aetherworks",
	"sovereign": "skyreach"}
## Fight sounds in the trailer: dB off each kind (anything not named: SFX_OTHER), and the least seconds
## between two swings or two blows heard. The autopilot never stops swinging, so at game level the
## attacks bury the music.
const SFX_TRIM := {"swing": -26.0, "whoosh": -24.0, "hit": -20.0, "impact": -20.0, "mat": -26.0, "crit": -18.0,
	"finish": -16.0, "kill": -14.0, "block": -12.0, "hurt": -20.0, "blast": -14.0, "fire": -14.0, "status": -20.0, "step": -10.0,
	"lev": 0.0, "crystal": -4.0}
const SFX_OTHER := -8.0
const SFX_GAP := {"swing": 1.0, "hit": 0.7, "impact": 0.7, "mat": 0.7, "crit": 0.7, "hurt": 1.5, "status": 1.0}
## Step 588: short staged fights, one move each (skill `trailer`, "Play shots"). The hero runs in along `yaw` from `run` metres to a
## spot the camera already looks at, so the camera only ever drifts: it never follows, and nothing jerks.
##   region; at [column, row], or a field pack's index; form; weapon; foes [kind, metres ahead, metres aside, HP multiplier];
##   does [[seconds, "hit" (keep swinging) | "charge" | "cast:<spell>" | "burst" (the parry chain's Counterburst) | "stop"]];
##   cam [yaw from the hero's side, pitch, distance, fov] at the start and the end.
const PLAY := {
	"p_cleave": {"region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Greatblade", "run": 5.0,
		"foes": [["Gristlehop", 0.0, -1.0, 0.45], ["Gristlehop", 0.5, 1.2, 0.45], ["Gristlehop", 1.9, 0.2, 0.45], ["Rustcarapace", 3.6, -1.6, 0.4], ["Gristlehop", 3.4, 1.4, 0.5]],
		"does": [[0.0, "hit"]], "cam": [[-38, 32, 6.6, 38], [-4, 26, 4.9, 36]]},
	"p_twin": {"region": "gloamfen", "at": 1, "form": "pyrefang", "weapon": "Twinblades", "run": 5.0,
		"foes": [["Brinecrab Sentinel", 0.8, 0.0, 0.7], ["Gloomtoad", 3.4, -1.8, 0.5]],
		"does": [[0.0, "hit"]], "cam": [[30, 31, 6.0, 38], [-6, 26, 4.7, 36]]},
	"p_spear": {"region": "saltmere", "at": [20, 22], "form": "cindrel", "weapon": "Spear", "run": 5.0,
		"foes": [["Rustcarapace", 0.8, 0.0, 0.7], ["Gristlehop", 2.2, 1.5, 0.5], ["Gristlehop", 2.8, -1.5, 0.5], ["Gristlehop", 4.2, 0.2, 0.5]],
		"does": [[0.0, "hit"]], "cam": [[-34, 31, 6.2, 38], [4, 26, 4.8, 36]]},
	"p_quake": {"region": "aetherworks", "at": [25, 42], "form": "magmaul", "weapon": "Warhammer", "run": 5.0,
		"foes": [["Bulwark", 1.2, 0.0, 0.5], ["Voltoad", 3.4, -2.4, 0.5], ["Voltoad", 4.2, 1.2, 0.5]],
		"does": [[0.0, "hit"], [1.5, "charge"], [2.4, "hit"]], "cam": [[-34, 31, 7.6, 38], [4, 25, 5.9, 36]]},
	"p_shells": {"region": "gloamfen", "at": 0, "form": "flarelock", "weapon": "Launcher", "run": 2.0,
		"foes": [["Gloomtoad", 6.0, 0.0, 0.4], ["Gloomtoad", 7.0, -2.2, 0.4], ["Gloomtoad", 7.2, 2.0, 0.4], ["Bogmarshal", 9.0, 0.4, 0.5]],
		"does": [[0.0, "hit"], [1.6, "cast:inferno_pillar"], [2.6, "hit"]], "cam": [[-58, 33, 8.8, 40], [-36, 29, 7.4, 38]]},
	"p_burst": {"region": "saltmere", "at": [25, 21], "form": "pyrefang", "weapon": "Longblade", "run": 0.0,
		"foes": [["Gristlehop", 1.5, 0.0, 1.0], ["Gristlehop", 0.4, 1.9, 1.0], ["Gristlehop", 0.4, -1.9, 1.0], ["Rustcarapace", -1.8, 1.4, 1.0], ["Gristlehop", -1.6, -1.6, 1.0], ["Stormwing", 2.8, 1.8, 1.0]],
		"does": [[1.4, "burst"], [2.2, "hit"]], "cam": [[-24, 36, 7.4, 38], [14, 30, 5.7, 36]]},
	"p_scatter": {"region": "aetherworks", "at": 1, "form": "flarelock", "weapon": "Scattergun", "run": 2.6, "mid": -0.2,
		"foes": [["Voltoad", 1.6, 0.0, 0.5], ["Cablestalker", 3.4, 1.4, 0.4], ["Voltoad", 3.6, -2.0, 0.4]],
		"does": [[0.0, "hit"], [1.8, "charge"], [2.6, "hit"]], "cam": [[-42, 32, 6.6, 38], [-14, 27, 5.2, 36]]},
}
const DUNGEON_SHOTS := ["matriarch", "climb", "zero", "sovereign"]

var plays: Dictionary = PLAY   # tools/trailer_combat.gd brings its own
var arena: Node
var title: TitleScreen
var shot := "vista"
var seconds := 5.0
var frames := 0          # sixtieths of a second, whatever the recording's own rate
var _drawn := 0
## Pictures drawn per sixtieth (RATE=480 records 8, which tools/sh/trailer_blur.sh blends into one with real motion blur).
var _fine := maxi(int(OS.get_environment("RATE")) / FPS, 1)
var setup_at := -1
var rec_at := -1
var _cast_hold := 0
var _cast_odds := 0.04


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		shot = args[0]
	if args.size() > 1:
		seconds = float(args[1])
	if shot == "title":
		title = load("res://scenes/title.tscn").instantiate()
		title.save_path = "user://trailer_no_save.json"
		title.live = false
		root.add_child(title)
		return
	GameSettings.ensure_loaded()
	GameSettings.values["numbers"] = 2   # the player's own option: off (in memory, never saved)
	GameSettings.values["overhead_hp"] = 2
	node_added.connect(_on_node)
	RenderingServer.frame_pre_draw.connect(_tame)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	if _region_key() != "":
		var scratch := "user://trailer_%s_%d.json" % [shot, OS.get_process_id()]
		var prog := SaveService.load_progress(RegionDef.by_key(_region_key()).entry_fixture())
		if shot == "sovereign":   # step 344 (R4-28): the citadel's door open and its waystone attuned, as tools/screenshot_orrery.gd
			prog.quests_done[OrreryCitadel.ORREY_STONE] = true
			prog.quests_done[SkyreachField.TRIAL_FLAG] = true
			for seal in [SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL]:
				prog.quests_done[seal] = true
		SaveService.save(prog, scratch)
		arena.save_path = scratch
	else:
		arena.use_save = false   # never touch the player's save
	arena.forced_field_hunt = 0
	arena.forced_field_events = []
	if shot == "meteor":
		arena.forced_field_events = [&"meteor"]
	elif shot == "fight":
		arena.forced_field_events = [&"elite"]
	root.add_child(arena)
	# The bed is cut in later: the game's own music stays out of the clips (ambience and effects stay).
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, true)


## The later region a shot is in, "" for region 1 and the camp.
func _region_key() -> String:
	var key: String = plays[shot].region if plays.has(shot) else REGION_SHOTS.get(shot, "")
	return "" if key == "saltmere" else key


func _process(delta: float) -> bool:
	_drawn += 1
	@warning_ignore("integer_division")
	frames = _drawn / _fine
	if shot == "title":
		if frames == 2:
			rec_at = 80
			print("REC ", rec_at)
		return frames >= 80 + int(seconds * FPS)
	var in_camp: bool = shot in CAMP_SHOTS
	if not _travelled and not in_camp:
		if arena.player == null or frames < 3:
			return false
		_travelled = true
		if _region_key() != "":
			arena.travel_to_region(arena.player, RegionDef.by_key(_region_key()).id)
			if shot == "sovereign":
				arena.dungeon_key = "citadel"
				arena.build_dungeon()
			if shot in DUNGEON_SHOTS:
				arena.enter_dungeon(arena.player)
		else:
			arena.travel_to_region(arena.player, SaltmereFlats.ID)
		return false
	if in_camp:
		if arena.camp == null or not arena.camp.is_inside_tree():
			return frames > 6000
	elif arena.field == null or (arena.dungeon == null and not plays.has(shot)) or (shot in DUNGEON_SHOTS and arena.zone != "dungeon"):
		return frames > 6000
	var player: PlayerController = arena.player
	player.hp = player.max_hp
	arena.hud.visible = false   # menus and messages bring it back; the trailer carries the words itself
	if setup_at < 0:
		setup_at = frames
		_unplug()
		_setup(player)
		if not shot in BOSS_SHOTS and shot != "siege":
			rec_at = setup_at + LEAD
			print("REC ", rec_at)
	var t := float(frames - setup_at) / FPS
	if rec_at < 0 and _boss_up():
		rec_at = frames + (1 if shot == "rise" else 20)
		print("REC ", rec_at)
	var tc := maxf((float(_drawn) / _fine - rec_at) / FPS, 0.0) if rec_at > 0 else 0.0   # seconds into the shot proper
	_act(player, t, tc, delta)
	if rec_at > 0 and frames >= rec_at + int(seconds * FPS) or frames > 6000:
		Engine.time_scale = 1.0
		print("SFX ", Sfx.played)   # what sounded, to tune SFX_TRIM
		return true
	return false


## A gamepad left plugged in sends its stick's noise all the time, and each piece of it wipes what the autopilot presses on that
## axis (step 594: the hero kept stopping dead). While filming, no real pad, key or mouse button does anything.
func _unplug() -> void:
	for a in InputMap.get_actions():
		InputMap.action_erase_events(a)


## The boss shots start once the Leviathan has risen (the region bosses: once they are posed), the
## siege once its wave is well down the long lanes.
func _boss_up() -> bool:
	if shot == "rise":   # it is up before anyone looks: send it under once, and open as it starts back
		if _lev == null:
			_lev = _leviathan()
		if _lev and not _did.has("down") and _lev.stage == SpireLeviathan.Stage.SURFACED:
			_did["down"] = true
			_lev._go_down()
			var wells := _lev.well_centers(_lev.obelisk)
			for i in wells.size():   # always the well in front of the pylon, on the camera's side
				if wells[i].x > _lev.obelisk.x and wells[i].z > _lev.obelisk.z:
					_lev.well = i
		return _did.has("down") and _lev._stage_t < 1.5
	if shot == "siege":
		for e in _siege.walkers:
			if is_instance_valid(e) and e.global_position.x < _siege.heart.x - 12.0 and e.global_position.x > _siege.heart.x - 24.0:
				return true
		return false
	if shot in ["matriarch", "zero", "sovereign"]:
		return _did.has("posed")
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is SpireLeviathan and e.stage == SpireLeviathan.Stage.SURFACED:
			return true
	return false


func _since(key: String) -> float:
	return float(frames - _did[key]) / FPS


## No floating words in the trailer: name plates, popups and loot labels (the camp keeps its signs).
func _on_node(n: Node) -> void:
	if n is Pickup:   # what falls out of them floats in front of the fight
		n.visible = false
	if n is Label3D and not shot in CAMP_SHOTS:
		n.layers = 0
		_hide_plate.call_deferred(n)


func _hide_plate(n: Variant) -> void:
	if is_instance_valid(n):
		for c in n.find_children("*", "VisualInstance3D", true, false):
			c.layers = 0


var _heard := {}
var _gap_at := {}


## Just before each frame is drawn and mixed: the HUD stays off, hit flashes are cut to a blink, and
## each new fight sound is turned down (SFX_TRIM), with those closer than SFX_GAP left out.
func _tame() -> void:
	if arena == null or not arena.is_inside_tree():
		return
	if arena.hud:
		arena.hud.visible = false
	for e in arena.get_tree().get_nodes_in_group("enemies") + [arena.player]:
		if e is Combatant and e.model:   # hitstop holds the white flash for its whole pause: off, the pose carries the hit
			e._flash_timer = 0.0
			e.model.flash(false)
	var fx := Sfx.instance()
	if fx == null:
		return
	var now := float(frames) / FPS
	for i in fx._info.size():
		var info: Dictionary = fx._info[i]
		if info.name == "" or _heard.get(i) == info.started:
			continue
		_heard[i] = info.started
		var g := Sfx.group_of(info.name)
		fx._voices[i].volume_db += SFX_TRIM.get(g, SFX_OTHER)
		if SFX_GAP.has(g):
			var kind := "swing" if g == "swing" else ("blow" if SFX_GAP[g] == 0.7 else g)
			if now - _gap_at.get(kind, -9.0) < SFX_GAP[g]:
				fx._voices[i].volume_db = -80.0
			else:
				_gap_at[kind] = now


func _leviathan() -> SpireLeviathan:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is SpireLeviathan:
			return e
	return null


func _equip(player: PlayerController, family: String, rarity := Enums.Rarity.EPIC) -> void:
	player.equip_weapon(GearItem.of_weapon(SliceContent.weapon(family), rarity, 3))


func _setup(player: PlayerController) -> void:
	var rig: CameraRig = arena.rig
	arena.hud.visible = false
	if shot in CAMP_SHOTS:
		_setup_camp(player)
		return
	if not _region_key() != "":   # seasoned: no level-up column in the middle of a fight
		player.progress.level = 15
		player.recompute_stats(true)
	if plays.has(shot):
		_setup_play(player)
		return
	var l: TileLayout = arena.field.layout
	var f = arena.field
	var at := Vector3.ZERO
	match shot:
		"fen":
			at = l.center(24, 33)   # tools/benchmark.gd's `gloamfen` view: the mere and Stilthome
		"siege":
			f.skip_to_siege()
			_siege = f.siege
			_siege.start()
			_siege.sap = 9999
			var near: Array = []
			for i in _siege.plinths.size():
				near.append([_siege.plinths[i].distance_to(_siege.heart), i])
			near.sort()
			var picks := [&"ember", &"spark", &"ember", &"spark", &"ember", &"spark"]   # no frost: the column has to keep walking
			for k in mini(6, near.size()):
				_siege.build_ward(near[k][1], picks[k])
			at = _siege.heart + Vector3(-9.0, 0, 3.0)
			player.rotation.y = PI / 2   # facing west, down the two long lanes
			_equip(player, "Greatblade", Enums.Rarity.LEGENDARY)
		"robots":
			at = l.center(25, 42) + Vector3(-4.0, 0, 4.0)
			_equip(player, "Warhammer", Enums.Rarity.LEGENDARY)
			_cast_odds = 0.05
		"matriarch":
			_room_c = (arena.dungeon as BlightrootHollow).layout.room_center("M")
			at = _room_c + Vector3(1.5, 0, 8.0)
			_equip(player, "Greatblade", Enums.Rarity.LEGENDARY)
		"zero":
			_room_c = (arena.dungeon as Crucible).layout.room_center("M")
			at = _room_c + Vector3(2.0, 0, -9.0)
			_equip(player, "Longblade", Enums.Rarity.LEGENDARY)
		"sovereign":   # the Orrery Citadel's arena: the player on the Moon ring so the room seals (screenshot_orrery.gd)
			_room_c = (arena.dungeon as OrreryCitadel).arena_center()
			at = _room_c + Vector3(0, 0, OrreryCitadel.RING_RADII[1] + 6.0)
			_equip(player, "Longblade", Enums.Rarity.LEGENDARY)
		"climb":
			_climb = (arena.dungeon as Crucible).courses.climb
			_wps = _climb.bot_waypoints()
			var first: Vector3 = _wps[0].at
			var last: Vector3 = _wps[_wps.size() - 1].to
			var dir := last - first
			dir.y = 0.0
			_climb_yaw = rad_to_deg(atan2(-dir.x, -dir.z)) + 70.0
			at = first + (first - _wps[0].to).normalized() * 3.0
			at.y = first.y
			_clear_enemies(first, 60.0)   # the climb alone: its sweepers and gates are the threat
		"lab":
			at = l.center(25, 42)   # the Cargo Dock's track, the dome ahead (tools/benchmark.gd's `aetherworks` view)
		"vista":
			at = l.center(30, 21)
			arena.apply_look(1.0)
		"gate":
			_gate = l.center_v(l.find("E")[0])
			at = _gate + Vector3(9.0, 0, 16.0)   # well clear of the door: walking into it asks "Enter?"
		"chasm":
			_route = f.nav_path(l.center(22, 39), l.center(9, 31))
			var best := 0
			for i in _route.size():
				if _route[i].distance_to(l.center(15, 31)) < _route[best].distance_to(l.center(15, 31)):
					best = i
			# Start a few metres back from the bridge.
			_ri = best
			while _ri > 0 and _route[_ri].distance_to(_route[best]) < 12.0:
				_ri -= 1
			at = _route[_ri]
		"meteor":
			var ev := _event(f, &"meteor")
			_ev = ev
			_ev.fired = true   # or the player standing near sets it off before the shot starts
			at = ev.at + Vector3(-7.0, 0, 7.0)
			player.rotation.y = atan2(7.0, -7.0)
		"fight":
			var ev := _event(f, &"elite")
			_ev = ev
			at = ev.at + Vector3(-4.5, 0, 2.0)
			_equip(player, "Longblade", Enums.Rarity.LEGENDARY)
			_cast_odds = 0.035
			_clear_enemies(ev.at, 60.0)
			player.global_position = at
			if ev.has("banner"):   # the camp's war banner stood between the camera and the last blow
				ev.banner.live = false
			for n in f.find_children("*", "Node3D", true, false):
				if n is StrikeProp and n.global_position.distance_to(ev.at) < 8.0:
					n.visible = false
			_squad(player, [["Gristlehop", V(4.5, 0, -1.2), 1.0], ["Gristlehop", V(5.2, 0, 1.4), 1.0], ["Rustcarapace", V(8.5, 0, -0.4), 0.42, Enums.Variant.ELITE], ["Stormwing", V(9.0, 0, 3.0), 1.0], ["Gristlehop", V(7.0, 0, -3.0), 1.4]])
		"parry":
			at = l.center(30, 21) + Vector3(-11.0, 0, 2.5)
			_clear_enemies(at, 60.0)
			_equip(player, "Longblade", Enums.Rarity.LEGENDARY)
		"weapons":
			at = l.center(30, 21) + Vector3(-3.5, 0, 2.0)
			_cast_odds = 0.0   # the weapons alone
			_clear_enemies(at, 70.0)
		"reward":
			var c: Chest = f.chests[0]
			_chest = c
			at = c.global_position + Vector3(0, 0, 2.6)
			player.rotation.y = 0.0
		"ambush":
			var room: AmbushRoom = arena.dungeon.rooms[1]
			at = room.global_position + Vector3(0, 0, room.size.y / 2.0 - 3.0)
			_axe(player)
		"rise", "storm", "crown", "leviathan":
			var room: AmbushRoom = arena.dungeon.rooms[4]
			at = room.global_position + Vector3(0, 0, 2.5)   # in close: the south door is behind the arena's big pipes
			_axe(player)
			player.max_hp = 1e6   # the boss shots are about the boss, not a level-1 KO
		"shock":
			at = arena.dungeon.layout.center_v(Vector2i(20, 18))
			player.rotation.y = -PI / 2
		"geyser":
			for h in arena.dungeon.hazards:
				if h.kind == FloorHazard.Kind.GEYSER:
					_geyser = h
					break
			at = _geyser.global_position + Vector3(-6.0, 0, 4.0)
	player.global_position = at + Vector3(0, 0.1, 0)
	player.snap_visual()
	_anchor = player.global_position
	rig.global_position = player.global_position
	rig.clear_frame()
	rig.target = null


## Takes the enemies round a spot out of the shot (hidden, stopped and out of the autopilot's reach).
func _clear_enemies(at: Vector3, radius: float) -> void:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.global_position.distance_to(at) < radius:
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.visible = false
			e.remove_from_group("enemies")


## A shield is a blue ball round the whole body: on film it hides who is being fought.
func _no_bubble(e: Enemy) -> void:
	e.shield = 0.0
	if e._shield_mesh:
		e._shield_mesh.queue_free()
		e._shield_mesh = null


## Signs and prompts near a fight: with the floating words off they are blank boards.
func _hide_signs(at: Vector3, radius: float) -> void:
	for n in arena.find_children("*", "Node3D", true, false):
		var on: bool = n is Interactable or String(n.name).to_lower().contains("sign")
		if on and n.global_position.distance_to(at) < radius:
			n.visible = false


func _axe(player: PlayerController) -> void:
	for g in player.progress.inventory.weapons():
		if g.weapon.family == "Double-Head Axe":
			player.equip_weapon(g)
			break


func _event(f: SaltmereFlats, kind: StringName) -> Dictionary:
	for ev in f.events:
		if ev.kind == kind:
			return ev
	return f.events[0]


func _setup_camp(player: PlayerController) -> void:
	var rig: CameraRig = arena.rig
	player.global_position = FrontierCamp.SPAWN
	player.rotation.y = 0.0
	rig.clear_frame()
	rig.target = null
	if shot == "portal":
		_grow(player)
		player.evolve(EvolutionService.options(arena.evolutions, player.progress)[0], arena.evolutions)   # the new body walks on
		player.global_position = Vector3(0.5, 0.1, FrontierCamp.PORTAL_AT.z + 15.0)   # on the walkway, below the stair
		player.snap_visual()
	if shot == "evolve":
		player.global_position = FrontierCamp.ORIGIN + Vector3(20.5, 0.1, 5.0)
		player.rotation.y = PI / 2
		_anchor = FrontierCamp.ORIGIN + Vector3(22.0, 0.0, 5.0)
		_grow(player)


## What the Evolution Shrine asks for (as tools/screenshot_camp.gd evolve).
func _grow(player: PlayerController) -> void:
	var p: PlayerProgress = player.progress
	p.level = 15
	p.tech.values[Enums.WeaponType.SLASH] = 312.0
	p.tech.values[Enums.WeaponType.BLUNT] = 140.0
	p.record_clear(DrownedSpire.ID, 803.0, Enums.Mode.NORMAL)
	player.recompute_stats(true)


var _route: Array[Vector3] = []
var _ri := 0
var _parry_enemy: Enemy
var _parried_at := -1.0
var _parried_frame := -1
var _anchor := Vector3.ZERO
var _ev: Dictionary = {}
var _chest: Chest
var _geyser: FloorHazard
var _did := {}
var _travelled := false
var _lev: SpireLeviathan
var _siege: GateSiege
var _room_c := Vector3.ZERO
var _climb: JumpCourse
var _climb_yaw := 0.0
var _wps: Array = []
var _wpi := 0
var _jump := JumpBot.new()


## Places enemies at offsets from the player, awake: [kind, offset, HP multiplier, variant].
func _squad(player: PlayerController, list: Array) -> void:
	for sp in list:
		var e: Enemy = arena.spawn_test_enemy(sp[0], sp[3] if sp.size() > 3 else Enums.Variant.NORMAL)
		for i in 20:   # an Elite rolls its traits: never the barrier, it hides the beast and it won't fall in time
			if not e.has_trait(EliteTraits.Trait.WARDED):
				break
			e.remove_from_group("enemies")
			e.queue_free()
			e = arena.spawn_test_enemy(sp[0], sp[3])
		e.global_position = player.global_position + sp[1]
		e.max_hp *= sp[2]
		e.hp = e.max_hp
		e.wake()


# --- The camera -----------------------------------------------------------------------------------

## Directs the camera. keys: [time, offset from the anchor (or world position if anchor is ZERO),
## yaw°, pitch°, distance, fov]. The path through the keys is Catmull-Rom, eased at both ends.
func _cam(t: float, keys: Array, anchor: Vector3, yaw_deg := NAN) -> void:
	var rig: CameraRig = arena.rig
	rig.clear_frame()
	rig.target = null
	var n := keys.size()
	var total: float = keys[n - 1][0]
	var u := clampf(t / maxf(total, 0.01), 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u) * 0.6 + u * 0.4   # a gentle ease: slow start and stop, never a hard halt
	var te := u * total
	var i := 0
	while i < n - 2 and te >= keys[i + 1][0]:
		i += 1
	var a: Array = keys[i]
	var b: Array = keys[i + 1]
	var k := clampf((te - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
	var p0: Array = keys[maxi(i - 1, 0)]
	var p3: Array = keys[mini(i + 2, n - 1)]
	var off := Vector3(_cr(p0[1].x, a[1].x, b[1].x, p3[1].x, k), _cr(p0[1].y, a[1].y, b[1].y, p3[1].y, k), _cr(p0[1].z, a[1].z, b[1].z, p3[1].z, k))
	rig.global_position = anchor + off
	rig.yaw = deg_to_rad(_cr(p0[2], a[2], b[2], p3[2], k) if is_nan(yaw_deg) else yaw_deg)
	rig.rotation.y = rig.yaw
	rig.pitch_degrees = _cr(p0[3], a[3], b[3], p3[3], k)
	var d := _cr(p0[4], a[4], b[4], p3[4], k)
	rig.distance = d
	rig._current_distance = d
	rig.camera.fov = _cr(p0[5], a[5], b[5], p3[5], k)


static func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


static func _cr(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)


func _act(player: PlayerController, t: float, tc: float, delta: float) -> void:
	var rig: CameraRig = arena.rig
	if plays.has(shot):
		_act_play(player, tc, delta)
		return
	match shot:
		"lab":
			_cam(tc, [[0.0, V(-10, 3, 12), 20, 12, 24, 52], [7.0, V(2, 8, -8), 34, 38, 56, 42]], _anchor)
		"vista":
			_cam(tc, [[0.0, V(-9, 2, 9), 22, 11, 22, 52], [7.0, V(0, 6, -4), 30, 40, 54, 42]], _anchor)
		"gate":
			_cam(tc, [[0.0, V(-6, 3, 4), -30, 9, 26, 50], [5.0, V(0, 5, 0), -4, 14, 17, 42]], _gate)
		"camp":
			var o := FrontierCamp.ORIGIN
			_cam(tc, [[0.0, o + V(3, 2.2, 6), 8, 10, 5, 50], [3.5, o + V(0, 1.8, 4), -8, 13, 9, 46],
				[6.5, o + V(2.5, 3.0, 1), 20, 17, 12, 44], [9.4, o + V(4.5, 5.0, -2), 52, 24, 17, 40]], Vector3.ZERO)
			if tc > 0.2 and tc < 6.0 and player.global_position.distance_to(FrontierCamp.PORTAL_AT) > 3.8:
				_steer(player, FrontierCamp.PORTAL_AT - player.global_position)
			else:
				_steer(player, Vector3.ZERO)
		"chasm":
			while _ri < _route.size() - 1 and Vector2(_route[_ri].x - player.global_position.x, _route[_ri].z - player.global_position.z).length() < 1.2:
				_ri += 1
			_steer(player, _route[_ri] - player.global_position)
			if tc > 1.2 and not _did.has("jump"):
				_did["jump"] = true
				Input.action_press(PlayerInput.action(0, "jump"))
			elif tc > 1.35 and _did.has("jump") and not _did.has("unjump"):
				_did["unjump"] = true
				Input.action_release(PlayerInput.action(0, "jump"))
			var d := _route[_ri] - player.global_position
			d.y = 0.0
			if d.length() > 0.1:
				_heading = d.normalized()
			var side := deg_to_rad(125.0 - tc * 8.0)
			var h := (-_heading).rotated(Vector3.UP, side)
			_cam(tc, [[0.0, V(0, 1.1, 0), 0, 15, 8.0, 42], [5.0, V(0, 1.3, 0), 0, 21, 10.5, 38]], player.global_position + _heading * 1.6, rad_to_deg(atan2(h.x, h.z)))
		"meteor":
			if tc > 0.2 and not _did.has("fire"):
				_did["fire"] = true
				_did["fire_f"] = frames
				_ev.fired = false
				arena.field.fire_event(_ev)
				_ev.shower._sent = StarShower.SMALL   # step 513: straight to the heart of the shower
				_ev.shower.t = StarShower.heart_time()
			# The fall is slow motion, the camera riding it down to the landing.
			var slow := 1.0
			if _did.has("fire_f") and _since("fire_f") < 2.8:
				slow = 0.7
			Engine.time_scale = slow
			var want: Vector3 = _ev.at + V(0, 14, 0)
			if _did.has("fire") and _ev.has("node") and is_instance_valid(_ev.node):
				want = _ev.node.global_position + V(0, 1.0, 0)
			_boss_focus = _boss_focus.lerp(want, 0.095) if _boss_focus != Vector3.ZERO else want
			_cam(tc, [[0.0, V(0, 0, 0), 128, 5, 20, 54], [4.0, V(0, 0, 0), 142, 9, 15, 44]], _boss_focus)
		"fight":
			for e in arena.get_tree().get_nodes_in_group("enemies"):
				if e is Enemy and e.variant == Enums.Variant.ELITE:
					_no_bubble(e)
			if tc > 5.7:   # the last one standing falls on the next blow: the shot ends on it
				for e in arena.get_tree().get_nodes_in_group("enemies"):
					if e is Enemy and e.variant == Enums.Variant.ELITE:
						e.hp = minf(e.hp, 1.0)
			if t > 0.8:   # already running in when the shot opens
				_autopilot(player)
			_track(player)
			_cam(tc, [[0.0, V(0, 1.2, 0), -30, 20, 12, 44], [8.0, V(0, 1.2, 0), 26, 17, 9.0, 40]], _boss_focus)
		"parry":
			_parry(player, tc)
			var s := 0.0 if _parried_frame < 0 else clampf(float(frames - _parried_frame) / FPS / 1.3, 0.0, 1.0)
			_cam(tc, [[0.0, V(1.2, 1.2, 0), -8, 15, 9.0, 42], [5.0, V(1.2, 1.2, 0), 24, 12, 6.8, 38]], player.global_position)
		"weapons":
			if tc > 0.1:
				_autopilot(player)
			var fams := ["Greatblade", "Twinblades", "Warhammer"]
			var six := 6.0 * 60.0 / 117.5   # three weapons, six beats each (trailer_cut.py BPM)
			var cuts := [[0.0, 0], [six, 1], [six * 2.0, 2]]
			var idx := 0
			for c in cuts:
				if tc >= c[0]:
					idx = c[1]
			if not _did.has("w%d" % idx):
				_did["w%d" % idx] = true
				_equip(player, fams[idx], Enums.Rarity.LEGENDARY if idx == 2 else Enums.Rarity.EPIC)
				_clear_enemies(player.global_position, 70.0)
				# Each weapon gets the foes that show it: a crowd to cleave, one beast to cut up, a line to break.
				_squad(player, [["Gristlehop", V(3, 0, -1), 1.5], ["Gristlehop", V(3.4, 0, 1.2), 1.5], ["Gristlehop", V(4.6, 0, 0), 2.0], ["Gristlehop", V(5.6, 0, 1.6), 2.0]] if idx == 0
					else ([["Rustcarapace", V(3.2, 0, 0), 3.0]] if idx == 1
					else [["Rustcarapace", V(3.2, 0, -0.8), 1.2], ["Rustcarapace", V(5.0, 0, 1.2), 1.6], ["Gristlehop", V(3.4, 0, 1.6), 1.2]]))
			_track(player)
			var angles := [[-12, 17, 9.5, 42], [-40, 14, 8.5, 40], [8, 18, 10.0, 42]]
			var an: Array = angles[idx]
			var lt: float = tc - float(cuts[idx][0])
			_cam(lt, [[0.0, V(0, 1.4, 0), an[0], an[1], an[2], an[3]], [3.1, V(0, 1.2, 0), an[0] + 16.0, an[1] - 2.0, an[2] - 1.5, an[3] - 2.0]], _boss_focus)
		"reward":
			if tc > 1.0 and not _did.has("chest"):
				_did["chest"] = true
				_chest.interact(player)
			if tc > 3.0 and not _did.has("lvl"):
				_did["lvl"] = true
				RewardFx.level_up(arena, player.global_position)
				rig.push_in()
				player.popup_text("LEVEL UP", Color(0.5, 1.0, 0.5))
			_cam(tc, [[0.0, V(0.3, 1.0, 1.4), -38, 14, 10, 46], [6.0, V(0.3, 2.2, 1.0), -10, 19, 13, 40]], _chest.global_position)
		"evolve":
			# In the world, without the menu's card: the body changes on camera.
			if tc > 1.02 and not _did.has("evo"):   # on the shot's second beat
				_did["evo"] = true
				var all: Array = arena.evolutions
				player.evolve(EvolutionService.options(all, player.progress)[0], all)
			_cam(tc, [[0.0, V(0, 0.9, 0), 205, 14, 6.5, 44], [5.0, V(0, 1.2, 0), 250, 9, 5.0, 40]], player.global_position)
		"portal":
			# From behind, low, into the light: the white flash carries it to the next realm.
			_steer(player, FrontierCamp.PORTAL_AT - player.global_position if player.global_position.distance_to(FrontierCamp.PORTAL_AT) > 1.2 else Vector3.ZERO)
			_cam(tc, [[0.0, V(0.8, 1.6, 0), 16, 11, 8.5, 46], [4.0, V(0, 1.8, 0), 0, 5, 4.2, 40]], player.global_position)
		"ambush":
			if tc > 0.6:
				_autopilot(player)
			_cam(tc, [[0.0, V(-2, 1.8, 5), 18, 33, 15, 44], [6.0, V(2, 1.5, -2), -22, 38, 17, 40]], player.global_position)
		"shock":
			if tc > 1.0:
				_steer(player, V(-1, 0, 0) if fmod(tc, 4.0) < 2.0 else V(1, 0, 0))
			_cam(tc, [[0.0, V(0, 0.8, 0), 20, 40, 12, 44], [4.0, V(0, 0.8, 0), 42, 34, 10, 40]], player.global_position)
		"geyser":
			_cam(tc, [[0.0, V(-1, 0.5, 1), 35, 36, 12, 46], [4.0, V(0, 1.0, 0), 15, 40, 13, 42]], _geyser.global_position)
			if tc > 0.6:
				_steer(player, Vector3.ZERO)
		"rise":
			var lev := _lev
			if lev:
				if rec_at > 0 and lev.stage == SpireLeviathan.Stage.SURFACED:
					lev._attack_timer = 9.0   # it rises and looks; the fight is for later
				var w: Vector3 = lev.well_centers(lev.obelisk)[lev.well]
				player.rotation.y = atan2(-(w - player.global_position).x, -(w - player.global_position).z)
				_cam(tc, [[0.0, V(0, 1.0, 0), -38, 24, 13, 48], [4.4, V(0, 2.4, 0), -22, 17, 11, 44]], w)
		"storm", "crown", "leviathan":
			_act_boss(player, t, tc, delta)
		"fen":
			_cam(tc, [[0.0, V(-12, 2, 6), -32, 21, 24, 50], [7.0, V(4, 5, -3), 6, 30, 46, 42]], _anchor)
		"siege":
			# The fifth wave (every lane) starts off camera; the shot opens once it is well down the lanes.
			if not _did.has("wave"):
				_did["wave"] = true
				_siege.wave = 4
				_siege.timer = 0.01
			_siege.heart_hp = GateSiege.HEART_MAX
			for e in _siege.walkers:
				if is_instance_valid(e) and not e.has_meta(&"tough"):
					e.set_meta(&"tough", true)
					e.max_hp *= 2.6   # the wards would thin the wave out before it is seen
					e.hp = e.max_hp
					e.move_speed = minf(e.move_speed, 3.2)   # one pace, so the lanes fill with columns
			if tc > 1.2:
				_autopilot(player)
			_track(player)
			# From the south across the two long lanes, the gate behind them, the Wardheart on the right.
			_cam(tc, [[0.0, V(-4, 1, 0), 24, 23, 15, 46], [8.5, V(-0.5, 1, 0), 2, 19, 9.5, 42]], _boss_focus)
		"robots":
			if not _did.has("squad"):
				_did["squad"] = true
				_hide_signs(player.global_position, 14.0)
				_clear_enemies(player.global_position, 70.0)   # the squad alone: the local wildlife crowds it
				for sp in [["Overseer", V(0, 0, -9)], ["Bulwark", V(-2, 0, -5)], ["Sentry", V(-7, 0, -6)], ["Sentry", V(6, 0, -7)], ["Guard Drone", V(3.5, 0, -4.5)]]:
					var e: Enemy = arena.spawn_test_enemy(sp[0], Enums.Variant.NORMAL)
					e.global_position = player.global_position + sp[1]
					e.max_hp *= 0.5 if sp[0] == "Bulwark" else 0.8   # they break on camera
					e.hp = e.max_hp
			if t > 0.8 and not _did.has("signs"):   # again: an event sets its terminal down late
				_did["signs"] = true
				_hide_signs(player.global_position, 14.0)
			if tc > 0.4:
				_autopilot(player)
			_track(player)
			_cam(tc, [[0.0, V(0, 1.4, -2.5), 22, 16, 11.5, 44], [7.5, V(0, 1.3, -1), -16, 17, 8.5, 40]], _boss_focus)
		"climb":
			_act_climb(player, tc, delta)
		"matriarch", "zero", "sovereign":
			_act_region_boss(player, tc)


## Both boss shots frame the player and the Leviathan together from a high angle, from
## inside the arena (its wall pipes blocked the old low angle from the south door).
func _act_boss(player: PlayerController, t: float, tc: float, delta: float) -> void:
	var rig: CameraRig = arena.rig
	var lev := _leviathan()
	var focus := player.global_position
	if lev:
		focus = player.global_position.lerp(lev.global_position, 0.45)
	var slow := 1.0
	if rec_at > 0 and lev:
		if shot == "storm":
			if tc > 0.5 and not _did.has("bolt"):
				_did["bolt"] = true
				lev.target = player
				lev._lightning()
			if tc > 4.2 and not _did.has("top") and lev.stage == SpireLeviathan.Stage.SURFACED:
				_did["top"] = true
				_did["top_f"] = frames
				lev._topple()
			if _did.has("top_f") and _since("top_f") < 0.9:
				slow = 0.3
			_cam_boss(focus, tc, [[0.0, -14.0, 58.0, 16.5, 42.0], [5.0, -4.0, 54.0, 15.5, 40.0], [10.0, 6.0, 50.0, 14.5, 38.0]])
		elif shot == "leviathan":
			if tc > 0.3 and not _did.has("bolt"):
				_did["bolt"] = true
				lev.target = player
				lev._lightning()
			if tc > 3.7 and not _did.has("top") and lev.stage == SpireLeviathan.Stage.SURFACED:
				_did["top"] = true
				_did["top_f"] = frames
				lev._topple()
			if _did.has("top_f") and _since("top_f") > 1.5 and not _did.has("crown"):
				_did["crown"] = true
				_did["crown_f"] = frames
				lev._break_crown()
			if (_did.has("top_f") and _since("top_f") < 0.8) or (_did.has("crown_f") and _since("crown_f") < 1.2):
				slow = 0.3
			_cam_boss(focus + V(0, 1.2, 0), tc, [[0.0, -30.0, 33.0, 14.5, 48.0], [5.0, -18.0, 29.0, 11.5, 46.0], [10.0, -6.0, 26.0, 9.5, 44.0]])
		else:
			if tc > 0.3 and not _did.has("phase"):
				_did["phase"] = true
				lev.hp = lev.max_hp * (SpireLeviathan.PHASE_HP[2] - 0.02)
				lev._check_phase()
			if tc > 2.6 and not _did.has("top") and lev.stage == SpireLeviathan.Stage.SURFACED:
				_did["top"] = true
				lev._topple()
			if tc > 3.4 and _did.has("top") and not _did.has("crown"):
				_did["crown"] = true
				_did["crown_f"] = frames
				lev._break_crown()
			if _did.has("crown_f") and _since("crown_f") < 1.0:
				slow = 0.3
			_cam_boss(focus, tc, [[0.0, -12.0, 58.0, 16.5, 44.0], [5.0, -2.0, 54.0, 15.5, 40.0], [10.0, 8.0, 50.0, 14.5, 38.0]])
		_autopilot(player)
	Engine.time_scale = slow
	if OS.get_environment("TRAILER_DEBUG") != "" and frames % FPS == 0:
		print("DBG player ", player.global_position, " focus ", focus, " stage ", lev.stage if lev else -1)


func _cam_boss(focus: Vector3, tc: float, keys: Array) -> void:
	var rig: CameraRig = arena.rig
	var ks: Array = []
	for k in keys:
		ks.append([k[0], Vector3(0, 0, 0), k[1], k[2], k[3], k[4]])
	_boss_focus = _boss_focus.lerp(focus, 0.062) if _boss_focus != Vector3.ZERO else focus
	_cam(tc, ks, _boss_focus)


## The camera's point: follows the player softly, so a lunge or a knockback never jerks the frame.
func _track(player: PlayerController) -> void:
	_boss_focus = _boss_focus.lerp(player.global_position, 0.07) if _boss_focus != Vector3.ZERO else player.global_position


var _boss_focus := Vector3.ZERO
var _heading := Vector3.RIGHT
var _gate := Vector3.ZERO


## Hold the move actions so the player heads along a world direction (relative to the camera).
func _steer(player: PlayerController, world: Vector3) -> void:
	world.y = 0.0
	var v := Vector2.ZERO
	if world.length() > 0.05:
		var local := world.normalized().rotated(Vector3.UP, -arena.rig.rotation.y)
		v = Vector2(local.x, local.z)
	for pair in [["left", -v.x], ["right", v.x], ["up", -v.y], ["down", v.y]]:
		var a := PlayerInput.action(0, pair[0])
		if pair[1] > 0.0:
			Input.action_press(a, pair[1])
		else:
			Input.action_release(a)


## Run at the nearest enemy, swing when in reach, cast when a few steps away.
func _autopilot(player: PlayerController) -> void:
	var spell := PlayerInput.action(0, "spell")
	if _cast_hold > 0:
		_cast_hold -= 1
		if _cast_hold == 0:
			Input.action_release(spell)
	var nearest: Enemy = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not (e is Enemy) or e.is_dead() or e.is_emerging():
			continue
		if nearest == null or e.global_position.distance_to(player.global_position) < nearest.global_position.distance_to(player.global_position):
			nearest = e
	if nearest == null:
		_steer(player, Vector3.ZERO)
		return
	if nearest.global_position.distance_to(player.global_position) < 14.0:
		nearest.wake()   # does nothing once it is awake
	var to := nearest.global_position - player.global_position
	to.y = 0.0
	var reach := 2.0
	if nearest is SpireLeviathan:
		reach = 5.0
	elif nearest is GloamMatriarch or nearest is SpecimenZero:
		reach = 3.5
	if to.length() > 5.5 and to.length() < 12.0 and _cast_hold == 0 and player.caster.slots.size() > 0 and randf() < _cast_odds:
		player.rotation.y = atan2(-to.x, -to.z)
		Input.action_press(spell)
		_cast_hold = 2
	if to.length() > reach:
		_steer(player, to)
	else:
		_steer(player, Vector3.ZERO)
		player.rotation.y = atan2(-to.x, -to.z)
		if player._swing_cd <= 0.0:
			player.attack_once()


func _parry(player: PlayerController, t: float) -> void:
	var f: SaltmereFlats = arena.field
	var act := PlayerInput.action(0, "block")
	if _parry_enemy == null:
		_parry_enemy = arena.spawn_test_enemy("Rustcarapace", Enums.Variant.NORMAL)
		_parry_enemy.max_hp = 1e6
		_parry_enemy.wake()
		_parry_enemy.global_position = player.global_position + Vector3(2.4, 0, -0.6)
		_parry_enemy._home = _parry_enemy.global_position
		player.rotation.y = atan2(-1.6, 0.4)
	var e := _parry_enemy
	if _parried_at < 0.0:
		e.hp = e.max_hp
		if not player.guarding and e._state == Enemy.State.WINDUP and e._timer < 0.1:
			player._press_age = 0.0
			player._window_age = 9.0
			Input.action_press(act)
		if player.parries > 0:
			_parried_at = t
			_parried_frame = frames
		elif player.guarding and not player.parry_open():
			Input.action_release(act)
	else:
		Input.action_release(act)
		# The parry itself in slow motion, then back to speed for the counter.
		Engine.time_scale = 0.28 if float(frames - _parried_frame) / FPS < 0.7 else 1.0
		if t - _parried_at > 0.3:
			e.max_hp = 400.0
			e.hp = minf(e.hp, 400.0)
			var to := e.global_position - player.global_position
			player.rotation.y = atan2(-to.x, -to.z)
			if player._swing_cd <= 0.0 and not e.is_dead():
				player.attack_once()


# --- Region 2 and 3 shots ---------------------------------------------------------------------------

## The Reactor Climb: the bots' JumpBot runs the course; the camera tracks from the side.
func _act_climb(player: PlayerController, tc: float, delta: float) -> void:
	if tc > 0.3 and _wpi < _wps.size():
		if _jump.step(player, _wps[_wpi], delta, _walk):
			_wpi += 1
		if _jump.rewind:
			_jump.rewind = false
			_wpi = JumpBot.resume_index(_wps, _climb, player)
	_boss_focus = _boss_focus.lerp(player.global_position, 0.052) if _boss_focus != Vector3.ZERO else player.global_position
	_cam(tc, [[0.0, V(0, 1.0, 0), 0, 26, 10.5, 46], [9.0, V(0, 1.2, 0), 0, 32, 13, 42]], _boss_focus, _climb_yaw - tc * 2.5)


## As tools/jump_gallery.gd: a step at the player's real speed.
func _walk(player: PlayerController, p: Vector3) -> void:
	var to := p - player.global_position
	to.y = 0
	if to.length() > 0.01:
		var dt := 1.0 / Engine.physics_ticks_per_second
		var step := to.normalized() * minf(player.move_speed() * dt, to.length())
		player.global_position += step
		player.velocity.x = step.x / dt
		player.velocity.z = step.z / dt


func _region_boss() -> Enemy:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if (shot == "matriarch" and e is GloamMatriarch) or (shot == "zero" and e is SpecimenZero) or (shot == "sovereign" and e is ZenithSovereign):
			return e
	return null


## The Gloam Matriarch and Specimen Zero (staged as tools/screenshot_matriarch.gd / screenshot_zero.gd):
## the player walks in so the arena seals, the boss is held until it has come, then the shot starts on
## its first move; partway the boss is brought to its next phase so the arena changes on camera.
func _act_region_boss(player: PlayerController, tc: float) -> void:
	var b := _region_boss()
	if b == null:
		return
	var focus := player.global_position.lerp(b.global_position, 0.45)
	focus += V(0, 3.0 if shot == "sovereign" else (1.8 if shot != "zero" else (4.4 if (b as SpecimenZero).phase > 1 else 2.8)), 0)   # both are tall: the head clears the letterbox
	if not _did.has("posed"):
		b.set("_attack_timer", 99.0)
		var to := b.global_position - player.global_position
		player.rotation.y = atan2(-to.x, -to.z)
		if frames - setup_at < 240:
			return
		_did["posed"] = true
		b.target = player
		if shot == "sovereign":
			(b as ZenithSovereign)._attack_timer = 0.4
		elif shot == "matriarch":
			var gm := b as GloamMatriarch
			gm.hp = gm.max_hp * 0.5   # phase 2 off camera (the mere), the tide comes on camera
			gm._check_phase()
			gm._enter(GloamMatriarch.Stage.IDLE, 0.0)
			gm._attack_timer = 0.5
		else:
			var sz := b as SpecimenZero
			sz._attack_timer = 0.4
			sz._move_index = 0   # the sweep first
		_boss_focus = focus
		return
	if b.gated():   # a phase shield hides the whole boss, and the autopilot never clears its elites: the shot goes on without them
		b.gate_adds.dismiss()
		b._end_elite_gate()
	_no_bubble(b)
	if rec_at < 0 or frames < rec_at - 20:
		return
	if shot == "sovereign":   # phase 1 at the rings, then the master is sent to phase 3 and the orrery shatters on camera
		var zs := b as ZenithSovereign
		if tc < 1.5:
			zs.hp = maxf(zs.hp, zs.max_hp * 0.9)
		elif zs.phase < 2:
			zs.hp = zs.max_hp * 0.29
			zs.phase = 2
			zs.echoes_called.assign([0])
			zs._advance_phase()
		_cam_boss(focus, tc, [[0.0, -20.0, 44.0, 24.0, 46.0], [6.0, -4.0, 40.0, 26.0, 44.0], [12.0, 12.0, 38.0, 28.0, 42.0]])
	elif shot == "matriarch":
		var gm := b as GloamMatriarch
		if tc < 2.8:
			gm.hp = maxf(gm.hp, gm.max_hp * 0.4)
		elif gm.phase < 3:
			gm.hp = minf(gm.hp, gm.max_hp * 0.25)
			gm._check_phase()   # waits for the move in hand, then roars and raises the tide
		else:
			gm.hp = maxf(gm.hp, gm.max_hp * 0.12)
		_cam_boss(focus, tc, [[0.0, -18.0, 32.0, 19.0, 46.0], [5.0, -4.0, 28.0, 17.0, 44.0], [10.0, 10.0, 25.0, 15.0, 42.0]])
	else:
		var sz := b as SpecimenZero
		if tc < 3.6:
			sz.hp = maxf(sz.hp, sz.max_hp * 0.75)
		elif sz.phase < 2:
			sz.hp = minf(sz.hp, sz.max_hp * 0.6)
			sz._check_phase()   # finishes the sweep, then roars and breaches
		else:
			sz.hp = maxf(sz.hp, sz.max_hp * 0.4)
		_cam_boss(focus, tc, [[0.0, 162.0, 32.0, 17.0, 46.0], [5.0, 180.0, 28.0, 15.0, 44.0], [10.0, 196.0, 25.0, 13.5, 42.0]])
	_autopilot(player)


# --- Play shots (step 588) ----------------------------------------------------------------------------

var _foes: Array[Enemy] = []
var _ahead := Vector3.RIGHT


func _setup_play(player: PlayerController) -> void:
	var p: Dictionary = plays[shot]
	var f = arena.field
	var at: Vector3
	if p.at is Array:
		at = f.layout.center(p.at[0], p.at[1])
	else:   # a pack stands on open ground: any region has some
		var spots: Array[Vector3] = []
		for e in f.pack_enemies:
			if is_instance_valid(e) and spots.all(func(s): return s.distance_to(e.global_position) > 14.0):
				spots.append(e.global_position)
		at = spots[p.at % spots.size()]
	_hide_signs(at, 14.0)
	_clear_enemies(at, 90.0)
	player.become(SliceContent.form(StringName(p.form)))
	_equip(player, p.weapon, Enums.Rarity.RARE)   # a legendary's own effects cloud the picture
	player.global_position = at - _ahead * p.run + Vector3(0, 0.1, 0)
	player.rotation.y = -PI / 2
	player.snap_visual()
	_anchor = at
	arena.rig.global_position = at
	arena.rig.clear_frame()
	arena.rig.target = null


var _play_focus := Vector3.INF

func _act_play(player: PlayerController, tc: float, delta: float) -> void:
	var p: Dictionary = plays[shot]
	if rec_at > 0 and frames >= rec_at - 24 and _foes.is_empty():
		for sp in p.foes:
			var e: Enemy = arena.spawn_test_enemy(sp[0], Enums.Variant.NORMAL)
			e.global_position = _anchor + Vector3(sp[1], 0.1, sp[2])
			e.rotation.y = PI / 2
			e.max_hp *= sp[3]
			e.hp = e.max_hp
			e.move_speed *= p.get("pace", 0.7)
			e.wake()
			_foes.append(e)
	for e in _foes:
		if is_instance_valid(e) and not e.is_dead():
			_no_bubble(e)
	player.caster.mp = player.caster.max_mp
	var c0: Array = p.cam[0]
	var c1: Array = p.cam[1]
	# The camera is above the fight and close, so the ground fills the picture, and it rides along with a soft lag: on the
	# player, leaning toward whoever is being fought.
	var want := player.drawn().global_position
	var other := _near_foe(player)
	if other and other.global_position.distance_to(want) < 7.0:
		want = want.lerp(other.global_position, 0.38)
	_play_focus = want if _play_focus == Vector3.INF else _play_focus.lerp(want, MoveFeel.smooth(3.2, delta))
	var up := Vector3(0, 0.9, 0)
	_cam(tc, [[0.0, up, c0[0], c0[1], c0[2], c0[3]], [seconds, up, c1[0], c1[1], c1[2], c1[3]]], _play_focus)
	if rec_at < 0 or frames < rec_at - 12:
		return
	var doing := ""
	for i in p.does.size():
		if tc < p.does[i][0]:
			break
		doing = p.does[i][1]
		if doing == "hit" or doing == "stop" or _did.has("do%d" % i):
			continue
		var foe := _near_foe(player)
		if foe:
			_look_at(player, foe.global_position)
		if doing == "burst":
			_did["do%d" % i] = true
			player._chain = Tuning.PARRY_CHAIN_BURST - 1
			player._chain_t = 1.0
			player._window_caught = false
			player._parry(foe)
		elif doing == "charge":
			if player._swing_cd <= 0.0:
				_did["do%d" % i] = true
				player.charge_attack()
		elif player.cast(SliceContent.spell(StringName(doing.get_slice(":", 1)))):
			_did["do%d" % i] = true
	var near := _near_foe(player)
	if near == null:
		_steer(player, Vector3.ZERO)
		return
	var to := near.global_position - player.global_position
	to.y = 0.0
	var reach := 9.0 if player.weapon.ranged else 2.1
	if to.length() > reach:
		_steer(player, to)
		return
	_steer(player, Vector3.ZERO)
	if doing == "hit" and player._swing_cd <= 0.0 and player._cast_lock <= 0.0:
		_look_at(player, near.global_position)
		player.attack_once()


func _look_at(player: PlayerController, at: Vector3) -> void:
	var to := at - player.global_position
	player.rotation.y = atan2(-to.x, -to.z)


func _near_foe(player: PlayerController) -> Enemy:
	var best: Enemy = null
	for e in _foes:
		if is_instance_valid(e) and not e.is_dead() and (best == null
				or e.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = e
	return best
