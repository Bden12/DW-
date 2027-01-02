extends Node3D
## The slice (steps 5–7): the Frontier Camp (shops + Shardkeeper) and the Drowned Spire dungeon.
## Step 15 adds a field area in front of the Spire: Saltmere Flats (packs, a river and bridge,
## chests, aether blooms, a scout, the gate's waystone), with the Spire's gate at its north end.
## The camp is the hub, a standalone area: only one of {the camp, a region (its field and the
## dungeons you walk into from it)} is in the tree at a time. The camp's Realm Portal lists the
## regions (and, once attuned, a field's gate waystone as an arrival point); the region is built
## fresh on the way in and freed on the way home. Dungeons are never on the portal: you walk
## into them from their field. Entering the Spire starts the run timer; the Spire Leviathan's
## return portal ends the run, records the time and sends you home.
## A knock-out costs 10% of carried shards and sends you to the last shrine you touched
## (or back to camp, which ends the run).
## Step 8 adds the Forge (Prime upgrades) and the Evolution Shrine to camp; the dungeon shrine
## can evolve you too once you've rested at it. Step 9 adds the Mode Stone (Normal / Hard),
## the Hard-only hidden room, and saving: the game loads your save on start and autosaves
## whenever you're back in camp, close a menu in camp, rest at a shrine or change mode.
##   I / Start: bag · F / A: talk / open / use · Dev keys F1–F4: spawn a Normal / Rare /
##   Elite / Super Elite of a random kind next to you · R: restart everything

const ENEMY_KINDS := ["Gristlehop", "Rustcarapace", "Mirebulb", "Stormwing", "Hexlantern"]
## The camp is its own area (FrontierCamp), far from any region's ground.
const CAMP_SPAWN := FrontierCamp.SPAWN
const CAMP_RECT := FrontierCamp.RECT
## The regions the Realm Portal can take you to: each a field area (and the dungeons reached
## through it). "gate_stone" is the attunement that lets you arrive at its dungeon gate's
## waystone instead of the portal home.
const RESPAWN_DELAY := 2.5

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := Sim.dice()
var loot := LootRoller.new()
var progress := PlayerProgress.new()
var player: PlayerController
var rig: CameraRig
var hud: Hud
var menu: MenuScreen
var dungeon: DungeonBase
var field: FieldArea
## The hub, built once; out of the tree while you're in a region.
var camp: FrontierCamp
## The region you're in (its id), or &"" in camp.
var region: StringName = &""
## The Gate Disk's return point (D1): the field and dungeon parked out of the tree while you're in
## camp, and the blue portal that leads back. progress.gate_return is the saved record of it.
var _parked_field: FieldArea
var _parked_dungeon: DungeonBase
var gate_portal: ReturnPortal
## Tests and the bot: the field's events, one kind per event spot (empty: roll them each trip).
var forced_field_events: Array = []
var forced_field_waysides: Array = []   # step 568: the same for FieldArea.forced_waysides
## Passed to the field (FieldArea.forced_hunt): -1 rolls, 0 never, 1 always.
var forced_field_hunt := -1
## Passed to the field (FieldArea.forced_bounty): -1 offers the post on trips without a hunt, 0 never, 1 always.
var forced_field_bounty := -1
## Where the player is: "camp", "field" or "dungeon" (drives the lighting and area banners).
var zone := "camp"
## 1 = outdoor light (camp, field), 0 = the Spire's gloom; eased toward the zone's value.
var outdoor := 1.0
var _env: Environment
var _sun: DirectionalLight3D
var vendors: Array[Vendor] = []
var shops: Dictionary = {}
## Stats for tests and the end-of-run summary.
var wave: int = 0
var kinds_seen: Dictionary = {}
var _met_t := 0.0
## disk_used counter when the dungeon was entered (for "beat the Leviathan without a disk").
var _disk_base := -1
var runs_finished: int = 0
## Urns smashed in the Spire (step 40; the bot run reports it).
var urns_smashed: int = 0
var last_result: Dictionary = {}
var _respawning := false
var evolutions: Array = SliceContent.evolutions()
## Forms we've already told the player they can evolve into.
var _evo_hinted: Dictionary = {}
var _evo_check := 0.0
## Saving (set these before the scene enters the tree; tests point them at a scratch file).
var save_path := SaveService.DEFAULT_PATH
var use_save := true
## Step 545 (GDD 24): runs the creature's Challenge Run; null in the story.
var director: ChallengeDirector
var saves_written := 0
var loaded_from_save := false


func _ready() -> void:
	# Nearly everything in the world is animated every rendered frame or not at all, so physics interpolation is off
	# unless a node asks for it: what a physics tick moves (Combatant, Projectile, Pickup, JumpPlatform) does.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Sim.reseed(rng)
	add_to_group("surface_provider")
	EventStage.remember = true   # events you met lately come up last (step 514)
	SfxSynth.prewarm()   # load every sound now, not on the first hit (no cost after the title screen: they're cached)
	_build_environment()
	var fresh_run: ChallengeRun = null
	if ChallengeRun.entering:   # step 545: the run's own save, never the story's
		ChallengeRun.entering = false
		fresh_run = ChallengeRun.launch
		ChallengeRun.launch = null
		if save_path == SaveService.DEFAULT_PATH:
			save_path = ChallengeRun.SAVE
		IntroSequence.pending = false   # straight into camp
	if use_save and save_path == SaveService.DEFAULT_PATH:   # step 537: started past the title screen
		OldSave.bring()
	var saved: PlayerProgress = SaveService.load_progress(save_path) if use_save and fresh_run == null else null
	# Step 486: a save that is there but can't be read is never written over; the title screen offers its backup.
	var locked := use_save and saved == null and fresh_run == null and SaveService.state(save_path) != SaveService.State.NONE
	if locked:
		use_save = false
	if saved:
		progress = saved
		loaded_from_save = true
	else:
		progress.form_id = &"cindrel"
		SliceContent.starter_kit(progress)
		if fresh_run != null:
			fresh_run.outfit(progress)
	progress.player_id = 0
	ChallengeRun.current = progress.challenge
	mode = progress.mode if progress.mode_unlocked(progress.mode) else Enums.Mode.NORMAL
	_build_camp()
	add_child(camp)
	ShadowShape.build(camp)
	_start_music()
	_start_ambience()
	_start_score()
	player = PlayerController.new()
	player.setup(progress, SliceContent.form(progress.form_id))
	player.refresh_relics()
	add_child(player)
	player.global_position = CAMP_SPAWN
	player.snap_visual()
	player.died.connect(_on_player_died)
	player.menu_requested.connect(_on_menu_requested)
	player.interact_requested.connect(_on_interact)
	player.gate_requested.connect(_on_gate_requested)
	player.throw_requested.connect(_on_throw_requested)
	player.evolved.connect(_on_evolved)
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	rig.global_position = player.global_position
	player.camera_rig = rig
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	if locked:
		hud.message("Your save can't be read, so nothing will be saved now. Quit to title to see what can be done.", 15.0, true)
	hud.minimap.player = player
	hud.minimap.rig = rig
	hud.minimap.milestone_reached.connect(_on_milestone)
	player.notify.connect(func(t): hud.message(t, Hud.read_time(t, 5.0)))
	hud.prompt_source = _prompt
	hud.timer_source = _timer_text
	menu = MenuScreen.new()
	add_child(menu)
	menu.closed.connect(func(): if _in_camp(): autosave())
	menu.visibility_changed.connect(func(): hud.visible = not menu.visible)
	later_cards = LaterCards.new()   # step 481
	later_cards.evolutions = evolutions
	later_cards.hushed = func(): return in_dell() or in_wager() or progress.challenge != null
	later_cards.in_camp = _in_camp
	later_cards.setup(player, hud)
	add_child(later_cards)
	var away := AwayPause.new()   # step 485
	away.held = func(): return menu.visible
	add_child(away)
	if FightLog.wanted(self):   # step 603: how fights go, in a file on this computer
		var fights := FightLog.new()
		add_child(fights)
		fights.start(self)
	hud.minimap.rects = FrontierCamp.map_rects()
	_refresh_gate_portal()
	var settled := progress.settle_wager()   # step 397: a wager left at a break was cashed out
	if IntroSequence.pending and not loaded_from_save:
		IntroSequence.pending = false
		enter_dell()   # step 455: a new game begins where its star lands
	elif IntroSequence.pending:
		IntroSequence.start(self, rig, player, hud, "FRONTIER CAMP", "The last light before the wilds")
	if progress.challenge != null:
		_begin_run(fresh_run != null)
	elif loaded_from_save:
		hud.message("Welcome back, %s (Lv %d, %s mode). Your save is loaded." % [player.form.display_name,
			progress.level, Enums.MODE_NAMES[mode]], 8.0)
		if settled > 0:
			hud.message("The Long Wager paid out the pot you left: %s Wagermarks." % WagerRun.marks(settled), 8.0)
			autosave()
	elif not in_dell():
		_first_arrival()


## Step 545 (GDD 24): a Challenge Run begins, or goes on after a break.
func _begin_run(fresh: bool) -> void:
	var run := progress.challenge
	director = ChallengeDirector.new()
	director.setup(run, self)
	add_child(director)
	if fresh:
		ChallengeRecords.begin(run)
		progress.quests_done[Goals.FIRST_CAMP] = true
		hud.message("%s. Beat %s to win." % [run.title(), ChallengeRules.FINISH[run.finish].boss], 10.0, true)
	else:
		run.sittings += 1
		hud.message("%s goes on. %s on the clock." % [run.title(), ChallengeRun.clock(run.time)], 8.0)
	for line in run.lines():
		hud.message(line + ".", 10.0)
	autosave()


## The same challenge again, from the start.
func restart_run() -> void:
	var run := progress.challenge
	if run == null:
		return
	director.give_up()
	ChallengeRun.launch = run.again()
	ChallengeRun.entering = true
	get_tree().paused = false
	get_tree().reload_current_scene()


## Gives the run up and goes back to the title. The story save was never part of it.
func abandon_run() -> void:
	if director != null:
		director.give_up()
	quit_to_title()


func _exit_tree() -> void:
	if ChallengeRun.current == progress.challenge:
		ChallengeRun.current = null
	ScreenTransition.covering = false


func _process(delta: float) -> void:
	if OS.is_debug_build() and Input.is_physical_key_pressed(KEY_R) and not menu.is_open() and not in_dell() and progress.challenge == null:   # a developer's key
		get_tree().reload_current_scene()   # back to the last save
	_update_zone(delta)
	_met_t += delta
	if _met_t >= 0.5 and is_instance_valid(player):
		_met_t = 0.0
		Records.scan(progress, get_tree(), player.global_position)   # the Compendium's met lists
	_evo_check += delta
	if _evo_check >= 1.0:
		_evo_check = 0.0
		_hint_evolution()


## Tells the player once per form when an evolution becomes available.
func _hint_evolution() -> void:
	if not is_instance_valid(player):
		return
	for evo in EvolutionService.options(evolutions, progress):
		if not _evo_hinted.has(evo.to_form) and EvolutionService.can_evolve(evo, progress, player.stats):
			_evo_hinted[evo.to_form] = true
			hud.message("%s can evolve into %s! Visit the Evolution Shrine in camp (or a dungeon shrine)." % [
				player.form.display_name, SliceContent.form(evo.to_form).display_name], 8.0)
			player.popup_text("EVOLUTION READY", Color(1.0, 0.85, 0.4))


func _on_evolved(p: PlayerController, from_form: CreatureFormDef, to_form: CreatureFormDef) -> void:
	hud.banner("%s evolved into %s!" % [from_form.display_name, to_form.display_name])
	if menu.is_open():   # chosen at a shrine: the film plays first (it has its own music), then the light in the world
		menu.closed.connect(_evolution_light.bind(p), CONNECT_ONE_SHOT)
	else:
		_stinger(&"evolution")
		_evolution_light(p)
	hud.message("You are %s now. Specialty: %s (their tech grows faster). Spells: %s. Your old spells are still yours, on the bag's Spells page." % [to_form.display_name,
		to_form.arms_name,
		", ".join(to_form.spells.map(func(id): return SliceContent.spell(id).display_name))], 8.0)
	get_tree().create_timer(4.0, false).timeout.connect(func(): hud.banner(""))
	p.hp = p.max_hp


func _evolution_light(p: PlayerController) -> void:
	if is_instance_valid(p):
		RewardFx.evolution(self, p.global_position)
		rig.push_in()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo:   # developers only (step 455)
		var k: int = event.physical_keycode
		if k >= KEY_F1 and k <= KEY_F4:
			spawn_test_enemy(ENEMY_KINDS[rng.randi() % ENEMY_KINDS.size()], k - KEY_F1)
		elif k == KEY_F6 and not menu.is_open():
			drop_test_mythics()


## Dev helper: drops one enemy of a given rank near the player.
func spawn_test_enemy(kind: String, v: int) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, Difficulty.enemy_level(zone_band().x, zone_band().y, progress.level, mode), v, 0, mode)
	add_child(e)
	var ang := rng.randf() * TAU
	e.global_position = player.global_position + Vector3(cos(ang), 0, sin(ang)) * 5.0
	_track_enemy(e)
	return e


## Dev helper (step 735): every boss Mythic at your feet, each at the best grade you can use, to try them without the hunt. Counts as no find.
func drop_test_mythics() -> void:
	var i := 0
	for id: StringName in BossMythics.ROWS:
		var drop := BossMythics.roll_drop(rng, progress.level, Enums.Mode.HARD, 0)
		var g: GearItem
		for grade in range(Enums.Grade.OMEGA, -1, -1):
			drop.grade = grade
			g = BossMythics.make(rng, id, drop)
			if Equipment.blocker(g, progress) == "":
				break
		drop_item(player.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / BossMythics.ROWS.size()) * 2.0,
			{"type": "gear", "item": g, "name": g.full_name(), "color": LootFactory.RARITY_COLORS[g.rarity]})
		i += 1


## Camp music: skipped headless (bot runs and tests have no audio device).
var music: MusicPlayer


func _start_music() -> void:
	if DisplayServer.get_name() == "headless":
		return
	music = MusicPlayer.new()
	add_child(music)
	music.play(MusicPlayer.CAMP, 4.0)


## The area beds and stingers (AmbiencePlayer). Headless runs keep the log but make no sound.
var ambience: AmbiencePlayer


func _start_ambience() -> void:
	ambience = AmbiencePlayer.new()
	ambience.audible = DisplayServer.get_name() != "headless"
	ambience.listener = func(): return player.global_position if is_instance_valid(player) else Vector3.ZERO
	ambience.water_probe = func(p: Vector3) -> float:
		return 1.0 if is_instance_valid(field) and zone == "field" and field.surface_at(p) == "water" else 0.0
	ambience.portal_at = FrontierCamp.PORTAL_AT
	add_child(ambience)
	ambience.set_area(&"camp")


## The adaptive score for the field and the dungeon (ScorePlayer). The camp keeps its own track.
var score: ScorePlayer
var _score_clock := 0.0


func _start_score() -> void:
	score = ScorePlayer.new()
	score.audible = DisplayServer.get_name() != "headless"
	add_child(score)


func _stinger(nm: StringName) -> void:
	if ambience:
		ambience.stinger(nm)


# --- Camp ------------------------------------------------------------------------------------

func _build_camp() -> void:
	refresh_shops()
	camp = FrontierCamp.new()
	camp.progress = progress
	vendors = camp.vendors
	camp.folk_spoke.connect(func(text): hud.message(text, 7.0))
	camp.woke.connect(func(names): hud.message("Awake in camp: %s." % ", ".join(names), 8.0))
	camp.engine.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_distorter(menu, p, self))
	camp.blightwell.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_corruption(menu, p, self))
	camp.wager.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_wager(menu, p, self))
	camp.fault_gate.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_fault(menu, p, self))
	camp.plaque.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_records(menu, p))
	camp.trophy.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_trophies(menu, p, camp.trophy, autosave))
	camp.jobs.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_jobs(menu, p, camp.jobs, autosave))
	camp.shaft.used.connect(func(p):
		if not menu.is_open() and not p.is_dead():
			GameMenus.open_chart(menu, p, self))


## Shops stock a tier higher once Hard is unlocked (GDD 10).
func refresh_shops() -> void:
	var hard := progress.mode_unlocked(Enums.Mode.HARD)
	shops = {&"disk_shop": Shop.disk_shop(), &"chip_shop": Shop.chip_shop(hard, progress.lab_open(), SkyLoot.shop_chips(progress)),
		&"armory": Shop.armory(hard, ArmorPool.open(progress)), &"arms_dealer": Shop.arms_dealer(hard),
		&"curio": Shop.curio(progress)}


func _in_camp() -> bool:
	return region == &""


## The Realm Portal's list: one entry per RegionDef (regions only; dungeons are reached on foot).
func regions() -> Array:
	var out: Array = []
	for d in RegionDef.all():
		if d.listed:
			out.append(d.portal_entry())
	return out


func region_info(id: StringName) -> Dictionary:
	var d := RegionDef.by_id(id)
	return d.portal_entry() if d != null else {}


## The def of the region you're in; in camp (no region) the first one, never null.
func current_def() -> RegionDef:
	var d := RegionDef.by_id(region)
	return d if d != null else RegionDef.all()[0]


## The enemy level band of the dungeon of the region you're in (camp: the first region's).
func zone_band(m: int = -1) -> Vector2i:
	var dd := current_dungeon_def()
	if dd != null:
		return current_def().dungeon_band_for_key(dd.key, mode if m < 0 else m)
	return current_def().dungeon_band_for(mode if m < 0 else m)


## A region with several dungeons (region 4, step 324): which one is built next (`DungeonDef.key`: sun, moon, star,
## citadel). Set it before `build_dungeon` / `travel_to_region`; "" means the region's one dungeon (regions 1-3).
var dungeon_key := ""
## The entry level a second floor takes over from the one above (step 427, UnderTrip); 0: the player's own.
var carry_level := 0


## The DungeonDef the key names in the current region (null for a one-dungeon region or no key).
func current_dungeon_def() -> DungeonDef:
	var def := current_def()
	return def.dungeon(dungeon_key) if def != null and dungeon_key != "" else null


## The script `build_dungeon` instances: the keyed sanctum's, else the region's own (null = not built yet).
func current_dungeon_script() -> Script:
	var dd := current_dungeon_def()
	return dd.dungeon_script if dd != null else current_def().dungeon_script


## The level the field's chests and rewards pay at: its enemies' (locked at arrival from Hard up); on
## Normal your level now, within the band.
func field_level() -> int:
	return Difficulty.enemy_level(field.zone_min, field.zone_max,
		progress.level if mode == Enums.Mode.NORMAL else field.entry_level, mode)


## The same for the dungeon, as mode `m` meets it.
func dungeon_level(m: Enums.Mode) -> int:
	var band := zone_band(m)
	var locked := m != Enums.Mode.NORMAL and is_instance_valid(dungeon) and dungeon.mode == m
	return Difficulty.enemy_level(band.x, band.y, dungeon.entry_level if locked else progress.level, m)


## Whether the Realm Portal opens a region yet (RegionDef.is_open: region 2 after the Spire's clear).
func region_open(id: StringName) -> bool:
	var d := RegionDef.by_id(id)
	return d != null and d.is_open(progress)


## Whether the Realm Portal can set you down at a region's gate waystone.
func gate_attuned(id: StringName) -> bool:
	return progress.quests_done.has(region_info(id).get("gate_stone", &"__none"))


## The Realm Portal: leaves camp for a region's field, built fresh for this trip. `at` is
## &"portal" (the field's portal home) or &"gate" (its gate waystone, once attuned).
func travel_to_region(p: PlayerController, id: StringName, at: StringName = &"portal") -> bool:
	if region != &"" or not region_open(id) or (at == &"gate" and not gate_attuned(id)):
		return false
	if menu.is_open():
		menu.close()
	if camp.is_inside_tree():
		remove_child(camp)
	if music:
		music.stop()
	_clear_loose()
	drop_gate_return()   # a new trip out: the old run's return point is gone
	region = id
	zone = "field"
	progress.quests_done[Goals.FIRST_PORTAL] = true
	var seen := RegionDef.by_id(id).seen_flag
	if seen != &"":   # step 550: the camp's portal stops calling
		progress.quests_done[seen] = true
	build_dungeon()
	var info := region_info(id)
	if at == &"gate":
		_place(p, field.waystone.global_position + Vector3(0, 0.1, 2.6))
		hud.message("The portal's light folds around you... %s, by %s." % [info.name, info.gate_name], 5.0)
		if field.gate_chest != null:   # step 722: the lamps are for the walk
			field.gate_chest.skipped = true
			field.gate_chest.refresh()
			hud.message("The gate chest's lamps stay dark: they light for those who walk here from the portal.", 7.0)
	else:
		_place(p, field.arrival_point())
		hud.message("%s. %s" % [info.name, info.desc], 6.0)
	return true


## Home to camp behind the iris cover (real play); headless runs go at once.
func _home_with_cover(p: PlayerController, line: String, seconds: float, keep_run := false) -> void:
	ScreenTransition.run(self, p, "Frontier Camp", func():
		go_to_hub(p, keep_run)
		hud.message(line, seconds))


## Home to camp: the region (field, dungeon, anything left lying in it) is freed, and a run in
## progress is over.
func go_to_hub(p: PlayerController, keep_run := false) -> void:
	if keep_run and is_instance_valid(dungeon) and is_instance_valid(field):
		# The Gate Disk: the place waits, parked, exactly as it is.
		remove_child(dungeon)
		remove_child(field)
		_parked_dungeon = dungeon
		_parked_field = field
	else:
		drop_gate_return()
		if is_instance_valid(dungeon):
			dungeon.run.abandon()
			dungeon.queue_free()
		if is_instance_valid(field):
			field.queue_free()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.remove_from_group("enemies")
	dungeon = null
	field = null
	_clear_loose()
	if region != &"":   # step 165 (B10): every return to camp restocks the Curio Trader on a new theme
		progress.curio_visit += 1
		progress.curio_sold.clear()
		refresh_shops()
	region = &""
	dungeon_key = ""
	zone = "camp"
	if not camp.is_inside_tree():
		add_child(camp)
	if music:
		music.play(MusicPlayer.CAMP)
	hud.minimap.rects = FrontierCamp.map_rects()
	_frame_map()
	hud.boss = null
	_place(p, CAMP_SPAWN)
	_refresh_gate_portal()
	autosave()


## Frees what was dropped or spawned straight into the scene (pickups, dev-key enemies): it
## belongs to the area you're leaving.
func _clear_loose() -> void:
	for n in get_children():
		if (n is Pickup or n is Enemy) and not n.is_queued_for_deletion():
			if n is Enemy:
				n.remove_from_group("enemies")
			n.queue_free()


## Places parked out of the tree go with the arena (left behind, they leak and can crash the exit).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n in [camp, _parked_field, _parked_dungeon]:
			if is_instance_valid(n) and n.get_parent() == null:
				n.free()


## Writes the save (no-op when saving is off). Never mid-menu: a menu might be half done.
func autosave() -> bool:
	if not use_save or in_dell():   # the opening isn't saved: a new game that is left there starts again
		return false
	progress.mode = mode
	if SaveService.save(progress, save_path):
		saves_written += 1
		return true
	if is_instance_valid(hud):
		hud.message("Couldn't save. Your last save is still safe. Is the disk full?", 8.0, true)
	return false


## Switches story mode at the Mode Stone: regions are built for the new mode (one you're
## standing in is rebuilt at once).
func set_mode(m: Enums.Mode) -> bool:
	if not progress.mode_unlocked(m):
		return false
	mode = m
	progress.mode = m
	drop_gate_return()   # the parked run was built for the old mode
	if region != &"":
		build_dungeon()
	autosave()
	hud.message("The Drowned Spire shifts. %s mode: enemies %s.%s" % [Enums.MODE_NAMES[m],
		Difficulty.level_text(zone_band().x, zone_band().y, m),
		"  Rumor says a cracked wall hides something." if m == Enums.Mode.HARD else ""], 8.0)
	return true


## Back to the title screen (the bag's Quit to title): saves first, then fades to the menu.
func quit_to_title() -> void:
	autosave()
	get_tree().paused = false
	TitleScreen.skip_attract = true
	get_tree().change_scene_to_file(TitleScreen.TITLE_SCENE)


## A fresh start: erases the save and reloads the scene.
func new_game() -> void:
	SaveService.erase(save_path)
	get_tree().paused = false
	IntroSequence.pending = true   # with the opening, as from the title
	get_tree().reload_current_scene()


func _nearest_interactable(p: Node3D) -> Interactable:
	var best: Interactable = null
	for n in get_tree().get_nodes_in_group("interactables"):
		var i := n as Interactable
		if i and i.in_range(p) and (best == null or
				i.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = i
	return best


func _prompt() -> String:
	if menu.is_open() or not is_instance_valid(player) or player.is_dead():
		return ""
	var i := _nearest_interactable(player)
	if i == null or i.prompt() == "":
		return ""
	var text := i.prompt()
	return text if text.begins_with("Locked") or not i.needs_button() else "F / A: " + text


func _on_menu_requested(p: PlayerController) -> void:
	if not menu.is_open() and not p.is_dead():
		GameMenus.open_bag(menu, p, self)


func _on_interact(p: PlayerController) -> void:
	if menu.is_open() or p.is_dead():
		return
	var i := _nearest_interactable(p)
	if i == null:
		return
	if i.asleep():
		return
	if i is Vendor:
		if i.vendor_id == &"shardkeeper":
			var shop := func(): GameMenus.open_shardkeeper(menu, p, self)
			if not _tell("keeper", "Shardkeeper", Vendor.KEEPERS[&"shardkeeper"], shop):
				shop.call()
		elif i.vendor_id == &"forge":
			GameMenus.open_forge(menu, p)
		elif i.vendor_id == &"evolution":
			GameMenus.open_evolution(menu, p, evolutions)
		elif i.vendor_id == &"modes":
			GameMenus.open_modes(menu, p, self)
		else:
			GameMenus.open_shop(menu, p, shops[i.vendor_id])
	elif i is RealmPortal and not i.home:
		GameMenus.open_realm_portal(menu, p, self)
	elif i is Npc and QuestLog.SCOUTS.has(i.display_name) and _tell(QuestLog.SCOUTS[i.display_name], i.display_name, i.model_id, func(): pass):
		pass   # step 458: news first, directions after
	else:
		i.interact(p)


## A step of the story that only the field can see, once.
func _quest_done(flag: StringName) -> void:
	if not progress.quests_done.has(flag):
		progress.quests_done[flag] = true
		autosave()


## Step 458 (QuestLog): if `who` has something new to say, they say it, then `after` runs. False = nothing new.
func _tell(who: String, title: String, model: StringName, after: Callable) -> bool:
	var beat := QuestLog.beat(progress, who)
	if beat.is_empty():
		return false
	if progress.challenge != null:   # step 545: heard already; the pay is the same and nobody stops the clock's owner to talk
		var heard := QuestLog.hear(progress, beat.flag)
		if heard > 0:
			hud.message("The Shardkeeper banks %d shards for you." % heard, 6.0)
		return false
	GameMenus.talk(menu, title, model, beat, func():
		var paid := QuestLog.hear(progress, beat.flag)
		if paid > 0:
			hud.message("The Shardkeeper banks %d shards for you." % paid, 6.0)
		autosave()
		if beat.get("end", false):   # step 479: no shop on top of the last words
			_story_told()
		else:
			after.call())
	return true


## Step 479: the story is over; the game isn't.
func _story_told() -> void:
	_stinger(&"cleared")
	hud.banner("The sky is still")
	hud.message("Your story is told. The camp, the Lantern Deep and the harder modes are here whenever you want them.", 10.0)
	get_tree().create_timer(6.0, false).timeout.connect(func(): hud.banner(""))


## A glowseed or blast cap (step 409): they only wake in the Lantern Deep.
func _on_throw_requested(p: PlayerController, id: StringName) -> void:
	if not in_deep():
		hud.message("%s only works in the Lantern Deep." % p.progress.inventory.disk_defs[id].display_name, 3.0)
		return
	p.progress.inventory.take_disk(id)
	(dungeon as DeepDungeon).throw(p, id)


func _on_gate_requested(p: PlayerController) -> void:
	if in_dell():
		hud.message("The Gate Disk has nowhere to go yet. Follow the lanterns.", 4.0)
		return
	if in_wager():
		hud.message("The Gate Disk can't open here. Cash out between waves instead.", 4.0)
		return
	if in_ordeal():
		hud.message("The Gate Disk can't open here. Leave from the menu: it costs nothing.", 4.0)
		return
	if in_deep():
		hud.message("The Gate Disk can't open here. Climb out by the way up, or leave from the menu.", 4.0)
		return
	if in_fault():
		hud.message("The Gate Disk can't open here. Leave through the way out, or from the menu.", 4.0)
		return
	if is_instance_valid(dungeon) and dungeon is UnderFloor:
		hud.message("The Gate Disk can't open this deep. The way out leads to camp.", 4.0)
		return
	if region == &"" or not is_instance_valid(dungeon):
		hud.message("You're already in camp.", 3.0)
		return
	var rooms: Array = dungeon.rooms.duplicate()
	if is_instance_valid(field):
		rooms.append_array(field.triggers)
	for r in rooms:
		if r.is_sealed():
			hud.message("The ambush seal blocks the Gate Disk!", 3.0)
			return
	if (is_instance_valid(hud.boss) and not hud.boss.is_dead()) or dungeon.in_boss_arena(p.global_position):
		hud.message("The Gate Disk can't open in a boss fight!", 3.0)
		return
	p.progress.inventory.take_disk(&"gate_disk")
	p.start_disk_cooldown(&"gate_disk")
	progress.gate_return = GateReturn.make(region, p.global_position, dungeon.run)
	_home_with_cover(p, "The Gate Disk opens a way to camp. Step through the blue portal to return to where you left off.", 6.0, true)


## (Re)places the blue portal in camp for a stored return point; none when there isn't one.
func _refresh_gate_portal() -> void:
	if is_instance_valid(gate_portal):
		gate_portal.queue_free()
	gate_portal = null
	var d := progress.gate_return
	if d.is_empty() or region_info(GateReturn.region(d)).is_empty() or not is_instance_valid(camp):
		return
	gate_portal = ReturnPortal.new()
	gate_portal.title = "Back to your run"
	gate_portal.prompt_text = "go back through the Gate"
	gate_portal.tint = UiStyle.AQUA
	camp.add_child(gate_portal)
	gate_portal.position = CAMP_SPAWN + Vector3(7.5, 0.0, 0.0)   # clear of the stair, the portal and the shaft
	gate_portal.used.connect(_on_gate_portal_used)


## Forgets the return point (and its portal): the run is over for good.
func drop_gate_return() -> void:
	progress.gate_return = {}
	for n in [_parked_field, _parked_dungeon]:
		if is_instance_valid(n):
			n.queue_free()
	_parked_field = null
	_parked_dungeon = null
	if is_instance_valid(gate_portal):
		gate_portal.queue_free()
	gate_portal = null


## Through the blue portal: back to the exact spot, the run as you left it. It closes behind you.
func _on_gate_portal_used(p: PlayerController) -> void:
	var d := progress.gate_return
	if d.is_empty() or region != &"":
		return
	ScreenTransition.run(self, p, region_info(GateReturn.region(d)).name, func(): _return_through_gate(p))


func _return_through_gate(p: PlayerController) -> void:
	var d := progress.gate_return
	if d.is_empty() or region != &"":
		return
	if menu.is_open():
		menu.close()
	if camp.is_inside_tree():
		remove_child(camp)
	if music:
		music.stop()
	_clear_loose()
	region = GateReturn.region(d)
	if is_instance_valid(_parked_field) and is_instance_valid(_parked_dungeon):
		field = _parked_field
		dungeon = _parked_dungeon
		add_child(field)
		add_child(dungeon)
		hud.minimap.rects = field.map_rects + dungeon.map_rects
		hud.minimap.event_marks = field.events
		hud.siege = field.siege
		_frame_map()
		hud.boss = null
	else:   # a quit in between: the region is built again and the saved run laid back on it
		var was: Dictionary = d.get("run", {})
		if int(was.get("overload", 0)) > 0:
			overload_armed = {"id": StringName(was.get("dungeon", "")), "level": int(was.overload)}
		build_dungeon()
		GateReturn.apply_run(d, dungeon.run)
		dungeon.restore_run()
	_parked_field = null
	_parked_dungeon = null
	progress.gate_return = {}
	if is_instance_valid(gate_portal):
		gate_portal.queue_free()
	gate_portal = null
	_place(p, GateReturn.position(d))
	zone = zone_at(p.global_position)
	_snap_zone()
	_frame_map()
	hud.message("The Gate closes behind you.", 4.0)
	autosave()


func _place(p: PlayerController, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.snap_visual()
	rig.clear_frame()
	rig.global_position = at
	_snap_zone()


# --- Ordeals (step 571, GDD 09 "Ordeals") --------------------------------------------------------

func in_ordeal() -> bool:
	return is_instance_valid(field) and field.ordeal != null and field.ordeal.running()


func _wire_ordeal() -> void:
	hud.ordeal_panel.ordeal = field.ordeal
	if field.ordeal == null:
		return
	field.ordeal.asked.connect(ask_ordeal)
	field.ordeal.leave_asked.connect(func(_p):
		if not menu.is_open():
			menu.ask("Leave the Ordeal?", "You stand at its door again, just as you went in. It costs nothing.", "Yes, leave", "No, stay",
				leave_ordeal))
	field.ordeal.said.connect(func(text, seconds): hud.message(text, seconds, true))
	field.ordeal.looked.connect(_frame_ordeal)
	field.ordeal.won.connect(_on_ordeal_won)
	field.ordeal.over.connect(_on_ordeal_over)


## The door: what it tests, what it pays, and that losing is free. `why`: how the last try ended, when it is asked again.
func ask_ordeal(p: PlayerController, why := "") -> void:
	if menu.is_open() or p.is_dead() or in_ordeal():
		return
	if field.siege != null and field.siege.active():
		hud.message("Not while the siege is on. The Ordeal will wait.", 4.0)
		return
	var o := field.ordeal
	var called: String = o.row().name + (" (Hard)" if o.is_hard() else "")
	menu.footer = Callable()
	if why == "":
		menu.ask("Ordeal: %s" % called, o.ask_text(progress), "Yes, go in", "No, not yet", func(): enter_ordeal(p))
	else:
		menu.ask("%s. Go again?" % why, "You lost nothing. %s" % o.row().how, "Again", "Not now", func(): enter_ordeal(p, false))


## `cover`: the first way in goes through the loading picture; a try again is instant.
func enter_ordeal(p: PlayerController, cover := true) -> void:
	var go := func():
		if not is_instance_valid(field) or field.ordeal == null or in_ordeal():
			return
		var o := field.ordeal
		o.enter(p)
		hud.minimap.rects = o.map_rects()
		_place(p, o.arrival())
		rig.yaw = 0.0   # every ring is built to be seen from the south
		_frame_ordeal(o.view())
		_frame_map()
		_brief_banner(String(o.row().name))
	if cover:
		ScreenTransition.run(self, p, String(field.ordeal.row().name), go)
	else:
		go.call()


func _frame_ordeal(v: Dictionary) -> void:
	rig.frame_room(v.at, Vector2.ONE * float(v.wide), Tuning.ORDEAL_FRAME, v.pitch)


func leave_ordeal() -> void:
	if in_ordeal():
		field.ordeal.finish(false, "")


func _on_ordeal_won() -> void:
	var o := field.ordeal
	var first := not Ordeals.keystones_open(progress)
	var points := Ordeals.win(progress, o.id, o.is_hard())
	autosave()
	_stinger(&"cleared")
	var cry: String = o.row().get("cry", "%s answers" % o.row().name)
	hud.banner(cry)
	var view := o.win_view()
	if not view.is_empty():
		rig.frame_room(view[0], Vector2.ONE * o.ring_radius() * 2.0, Tuning.ORDEAL_FRAME, view[1])
	get_tree().create_timer(Tuning.ORDEAL_WIN_SHOW, false).timeout.connect(func(): if hud._center.text == cry: hud.banner(""))
	var got: Array[String] = []
	if first:
		got.append("The keystones of your passive trees are open")
	if points > 0:
		got.append("+%d ascendancy point%s" % [points, "" if points == 1 else "s"])
	hud.message("Ordeal won. %s." % (". ".join(got) if not got.is_empty() else "It has nothing more to give you, but it knew you all the same"), 9.0, true)


## Out again: at the door with what you came with. A lost try asks at once whether you go again.
func _on_ordeal_over(did_win: bool, why: String) -> void:
	hud.minimap.rects = field.map_rects + (dungeon.map_rects if is_instance_valid(dungeon) else [])
	_place(player, field.ordeal.door_step())
	field.ordeal.door.disarm()
	_frame_map()
	if not did_win and why != "":
		ask_ordeal(player, why)


# --- Dungeon ----------------------------------------------------------------------------------

## Step 227 (R3-09): the Grounds' terminals (studies, schematics), alarm HUD and Proving Range best.
func _wire_grounds(f: AetherworksField) -> void:
	var gp := f.puzzles
	gp.lab_log.connect(func(entry):
		hud.message(LabTerminal.apply(progress, entry), 10.0)
		autosave())
	gp.alarm.changed.connect(func(_p, _l): hud.set_alarm(gp.alarm.hud_text()))
	gp.alarm.lockdown_ended.connect(func(_e): hud.set_alarm(""))
	f.runs.load_progress(progress)   # step 300 (R3-23): laser run bests, first Golds
	f.runs.run_done.connect(func(i, grade, _s):
		hud.grade_banner(f.runs.runs[i].banner_text(), grade)
		autosave())
	f.runs.first_gold.connect(_on_run_first_gold)
	gp.proving.best = progress.proving_best
	gp.proving_done.connect(func(grade, secs):
		if grade != ProvingRange.Grade.NONE and (progress.proving_best <= 0.0 or secs < progress.proving_best):
			progress.proving_best = secs
			autosave())


## A laser run's first Gold: a schematic you lack (half the time), else a drop from the chest table.
func _on_run_first_gold(_i: int, at: Vector3) -> void:
	var lacking := Schematics.ids().filter(func(id): return not Schematics.known(progress, id))
	if not lacking.is_empty() and rng.randf() < Tuning.LASER_RUN_FIRST_GOLD_SCHEMATIC:
		var id: StringName = lacking[rng.randi() % lacking.size()]
		Schematics.unlock(progress, id)
		hud.message("Gold! Schematic found: %s. The Forge can make it now." % Schematics.display_name(id), 8.0)
		return
	for d in loot.roll_drops(rng, "chest", field_level(), mode):
		drop_item(at, _make_loot(d, mode))
		break
	hud.message("Gold! The run's first Gold pays a find.", 6.0)


## (Re)builds Saltmere Flats: packs, chests and blooms come back each trip out of camp.
func build_field() -> void:
	if is_instance_valid(field):
		field.queue_free()
	field = current_def().field_script.new()
	field.mode = mode
	field.def = current_def()
	field.zone_min = current_def().field_band_for(mode).x
	field.zone_max = current_def().field_band_for(mode).y
	field.entry_level = Difficulty.entry_level(progress.level, mode)
	field.rng.seed = rng.randi()
	field.forced_events = forced_field_events
	field.forced_waysides = forced_field_waysides
	field.forced_hunt = forced_field_hunt
	field.forced_bounty = forced_field_bounty
	add_child(field)
	ShadowShape.build(field)
	field.enemy_spawned.connect(_track_enemy)
	field.chest_opened.connect(_on_chest_opened)
	field.room_sealed.connect(_on_room_sealed)
	field.room_cleared.connect(_on_room_cleared)
	for t in field.triggers + field.event_triggers + field.trip_zones:
		t.wave_started.connect(_on_wave_started)
	field.field_event.connect(func(_k, text, _at): hud.message(text, Hud.read_time(text, 6.0)))
	field.bloom_harvested.connect(func(b, _p, n):
		_drop_currency(b.global_position + Vector3(0, 0.5, 0.8), n, 0, true)
		_drop_moss(b.global_position + Vector3(0, 0.5, 0.8), Tuning.DEEP_MOSS.bloom))
	field.npc_spoke.connect(func(_n, text): hud.message(text, 7.0))
	field.event_completed.connect(_on_event_completed)
	field.event_reward.connect(func(sh, gold, at): _drop_currency(at, field.worth(sh) if sh > 0 else 0, gold, true))
	field.reveal_requested.connect(func(at): hud.minimap.reveal_around(Vector2(at.x, at.z)))
	field.explored = hud.minimap._revealed   # step 568: a chain's light only leads to ground the map hasn't uncovered
	field.choice_requested.connect(_on_field_choice)
	if field.gate_chest != null:
		field.gate_chest.used.connect(func(p): _on_chest_opened(field.gate_chest, p))
	field.trade_requested.connect(_on_field_trade)
	_wire_ordeal()
	if not field is SkyreachField:
		field.gate_door.used.connect(ask_enter_dungeon)
	if field is SkyreachField:   # step 321 (R4-13): three sanctum doors, the trial's flag and the veils' memory
		var sky := field as SkyreachField
		sky.bind_progress(progress)
		sky.door_used.connect(_on_sanctum_door)   # step 332 (R4-14): each door opens its own sanctum
		sky.trial_won.connect(func(_p): autosave())
		sky.altar.taken.connect(func(_p): _show_tool_film(ToolItem.STARHOOK, 0.2))   # it is only taken once
		sky.mural_read.connect(_on_mural_read)   # step 346: the field's star murals
		sky.citadel_ready.connect(_open_citadel)
	LabStudy.bind(progress)   # step 227 (R3-09): the kinds a lab terminal has taught you take +10%
	if field is AetherworksField:
		_wire_grounds(field)
	var gate_stone := current_def().gate_stone
	field.waystone.is_attuned = func() -> bool: return progress.quests_done.has(gate_stone)
	var records_id := current_def().records_id
	var lower := current_def().lower   # step 427: the floor under it, once you have cleared that too
	field.waystone.plaque = func() -> String: return Records.line(progress, records_id) + ("\n%s: %s" % [lower.name, Records.line(progress, lower.records_id)]
		if lower != null and progress.dungeon_records.has(lower.records_id) else "")
	field.waystone.refresh()
	for w in field.extra_waystones:
		var stone := w
		stone.is_attuned = func() -> bool: return progress.quests_done.has(stone.stone_id)
		stone.refresh()
	if field is GloamfenField:   # step 476
		field.idol_lit.connect(func(_i, lit):
			if lit == field.idols.size():
				_quest_done(QuestLog.IDOLS))
	elif field is AetherworksField:   # step 478
		field.puzzles.relay_lit.connect(func(_i):
			if field.puzzles.relays_lit() == field.puzzles.relays.size():
				_quest_done(QuestLog.RELAYS))
	if field.siege == null:   # a region whose siege is not built yet: its gate stays shut
		hud.siege = null
		field.waystone.attuned_menu = _on_attuned_stone
		field.waystone_attuned.connect(func(_s, _p): autosave())
		field.waystone_travel.connect(func(_s, p): _home_with_cover(p, "The waystone carries you back to camp.", 4.0))
		field.portal_home.connect(func(p): _home_with_cover(p, "Back at the Frontier Camp. Your crossing: %s." % trip_line(), 6.0))
		return
	# The Gate Siege (GDD 19): a save that has won it (or that predates it) opens the gate.
	field.siege.wins_before = int(progress.kills.get(_siege_wins_key(), 0))
	if progress.quests_done.has(field.siege.flag):
		field.siege.wins_before = maxi(field.siege.wins_before, 1)   # a save from before counts once
		field.siege.apply_won()
	hud.siege = field.siege
	field.siege.cache_spawned.connect(func(c: RotCache): c.used.connect(func(p): _on_chest_opened(c, p)))
	field.waystone.attuned_menu = _on_attuned_stone
	field.siege.menu_open = func(title: String, items: Callable, sub: String) -> void:
		if not menu.is_open():
			menu.footer = Callable()
			menu.open(title, items, sub)
	field.siege.menu_close = func() -> void: menu.close()
	field.siege.won.connect(_on_siege_won)
	field.siege.lost.connect(func():
		hud.message("The Wardheart shatters and the %s regrows. Touch the stone to try again." % _rot_name(), 8.0))
	field.siege.wave_started.connect(func(n, total):
		_stinger(&"boss_phase")
		hud.message("Wave %d of %d: the %s's maws open." % [n, total, _rot_name()], 5.0))
	field.siege.called_early.connect(func(n):
		hud.message("You call the next wave early.%s" % (" +%d sap" % n if n > 0 else ""), 3.0))
	field.siege.bounty_spawned.connect(func(e: Enemy, lane: int):
		hud.message("A sap-swollen %s walks lane %d, glowing green. Slay it before it reaches the Wardheart for sap and a richer cache." % [e.kind, lane + 1], 7.0))
	field.siege.bounty_slain.connect(func(lane: int):
		hud.message("The sap-swollen walker bursts. Lane %d's cache will be richer." % (lane + 1), 4.0))
	field.siege.offer_opened.connect(func():
		hud.message("The Wardheart offers a deal: a boon with a drawback. Go to the stone to hear it, or leave it be.", 6.0))
	field.siege.deal_taken.connect(func(id: StringName):
		hud.message("%s, until the siege ends. %s %s" % [SiegeOffers.deal_name(id), field.siege.offers.boon_text(id) if id != &"mended" else "The Wardheart mends.",
			field.siege.offers.price_text(id)], 6.0))
	field.siege.state_changed.connect(func(s):
		if s == GateSiege.State.BREATHER and field.siege.wave == 0 and field.siege.core():
			hud.message("The Lockdown wakes. The station's robots march down the amber lanes to the Wardheart, and drop pods land more mid-lane from wave 4. A switch beside each lane raises a fence that holds walkers for %d s." % int(LaneFence.HOLD_TIME), 10.0)
		elif s == GateSiege.State.BREATHER and field.siege.wave == 0:
			if QuestLog.GATES.has(region):
				progress.quests_done[QuestLog.GATES[region]] = true   # step 458
			hud.message("The %s wakes. Rot-touched creatures will march down the red lanes to the Wardheart. Keep it alive through every wave.%s" % [
				_rot_name(), " One lane floods each wave from the third: venom walkers leak harder." if field.siege.flood_lanes else ""], 9.0))
	field.siege.heart_risen.connect(func(_h):
		_stinger(&"boss_phase")
		hud.banner(field.siege.order_banner())
		get_tree().create_timer(3.0, false).timeout.connect(func(): hud.banner(""))
		if field.siege.core():
			hud.message("The Door Core rises at the largest maw. Break its capacitors to open it, step out of the sweeper beams, and from phase 2 break the relay coil before the Reboot pulse lands.", 10.0)
			return
		hud.message("The %s's heart rises at the largest maw. Break its spore sacs to open it, then strike.%s" % [
			_rot_name(), " From phase 2 it tethers a ward: hit the knot on the red line to cut it." if field.siege.blight() else " Runners keep coming."], 9.0))
	field.siege.heart_leaked.connect(func(_n): hud.breach(field.siege))   # step 649: the band across the screen
	field.waystone_attuned.connect(func(_s, _p):
		autosave()
		hud.message("The waystone wakes with a hum. The Realm Portal in camp can set you down here now.", 6.0))
	field.waystone_travel.connect(func(_s, p):
		_home_with_cover(p, "The waystone carries you back to camp.", 4.0))
	field.portal_home.connect(func(p):
		var go := func(): _home_with_cover(p, "Back at the Frontier Camp. Your crossing: %s." % trip_line(), 6.0)
		if lamps_lost_line() != "" and not menu.is_open():   # step 722: say what leaving costs before it does
			menu.footer = Callable()
			menu.ask("Leave for the Frontier Camp?", lamps_lost_line().strip_edges(), "Yes, go home", "No, stay", go)
		else:
			go.call())


## (Re)builds the region you're in: the Drowned Spire for a fresh run, and the field with it.
func build_dungeon() -> void:
	if is_instance_valid(dungeon):
		dungeon.run.abandon()
		dungeon.queue_free()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.remove_from_group("enemies")
	if dungeon_key == UnderTrip.KEY:
		dungeon_key = ""   # a rebuilt region starts at its upper floor
	build_field()
	if current_dungeon_script() == null:   # a region whose dungeon is not built yet (field only)
		dungeon = null
		hud.minimap.rects = field.map_rects
		hud.minimap.start_trip(field.layout.bounds())
		hud.minimap.event_marks = field.events
		_frame_map()
		hud.boss = null
		return
	_make_dungeon()
	hud.minimap.rects = field.map_rects + dungeon.map_rects
	hud.minimap.start_trip(field.layout.bounds())
	_mark_events()
	_frame_map()
	hud.boss = null


## Builds the current (keyed) dungeon beside the field you stand in; `build_dungeon` and the sanctum doors share it.
func _make_dungeon() -> void:
	dungeon = current_dungeon_script().new()
	dungeon.mode = mode
	if distortion and distortion.place() == dungeon_records_id():
		# An armed distortion (GDD 22): only the dungeon takes its mode; the field keeps story mode.
		dungeon.mode = distortion.mode
		dungeon.distortion = distortion
		distortion = null
	if int(overload_armed.get("level", 0)) > 0 and overload_armed.id == dungeon_records_id():
		dungeon.mode = OverloadLadder.BASE_MODE   # step 400: the same, for an armed Overload level
		dungeon.overload = int(overload_armed.level)
		overload_armed = {}
	# The band as this run's mode meets it (RegionDef.level_bonus), before the rooms are built.
	var built_band := current_def().dungeon_band_for_key(dungeon_key, dungeon.mode)
	dungeon.zone_min = built_band.x
	dungeon.zone_max = built_band.y
	dungeon.entry_level = carry_level if carry_level > 0 else Difficulty.entry_level(progress.level, dungeon.mode)
	carry_level = 0
	dungeon.rng.seed = rng.randi()
	add_child(dungeon)
	ShadowShape.build(dungeon)
	if dungeon is UnderFloor:
		UnderTrip.made(self, dungeon)
	dungeon.room_sealed.connect(_on_room_sealed)
	dungeon.room_cleared.connect(_on_room_cleared)
	dungeon.enemy_spawned.connect(_track_enemy)
	dungeon.chest_opened.connect(_on_chest_opened)
	if dungeon is Crucible:   # step 233: the safe room's terminal log (studies, as the Grounds')
		(dungeon as Crucible).lab_log.connect(func(entry):
			hud.message(LabTerminal.apply(progress, entry), 10.0)
			autosave())
		(dungeon as Crucible).alarm_said.connect(func(text): if is_instance_valid(hud): hud.message(text, 6.0))   # step 411
		(dungeon as Crucible).alarm_text.connect(func(text): if is_instance_valid(hud): hud.set_alarm(text))
	dungeon.mural_read.connect(_on_mural_read)   # step 346: a sanctum's star murals
	dungeon.treasure_dropped.connect(_on_treasure_dropped)
	dungeon.evolve_requested.connect(func(p): if not menu.is_open(): GameMenus.open_evolution(menu, p, evolutions))
	dungeon.shrine_used.connect(func(_p):
		autosave()
		hud.message("The shrine restores you and saves your progress. You'll return here if you fall.", 5.0))
	dungeon.secret_found.connect(func(m, found, total):
		progress.kills[Goals.secret_key(String(m))] = 1
		hud.message("The wall crumbles: a hidden passage! Secrets found: %d / %d" % [found, total], 5.0))
	if dungeon.trial:
		var trial := dungeon.trial
		trial.started.connect(func():
			hud.message("%s: clear every wave in %d seconds!" % [trial.title, int(trial.time_limit)], 4.0))
	dungeon.trial_finished.connect(func(won):
		hud.message("Trial cleared in time! A rich chest rises." if won else dungeon.trial_lost_line, 5.0))
	dungeon.door_opened.connect(func(): hud.message(dungeon.key_line, 4.0))
	dungeon.key_dropped.connect(func(at: Vector3, item: StringName, key_name: String):
		drop_item(at, {"type": "key", "item": item, "name": key_name, "color": Color(0.75, 0.9, 0.45)}))
	dungeon.lever_pulled.connect(func(l):
		if dungeon is DrownedSpire and l == (dungeon as DrownedSpire).floodgate_lever:
			hud.message("The floodgate grinds open, back to the west: the way north from the first hall.", 5.0)
		else:
			hud.message("The shortcut gate rises. The shrine is just below.", 5.0))
	dungeon.run_started.connect(func(): hud.message("You enter the %s. The clock is running." % dungeon_title(), 4.0))
	if dungeon is DawnSanctum:   # step 322 (R4-15): the Solarch's fall (R4-16) hands over the Sunlens; the debug grant does the same
		(dungeon as DawnSanctum).lens_granted.connect(func(_p):
			if not progress.owns_tool(ToolItem.SUNLENS):
				_show_tool_film(ToolItem.SUNLENS, LENS_FILM_WAIT)
			progress.grant_tool(ToolItem.SUNLENS)
			progress.tool_selected = ToolItem.SUNLENS   # step 532: in hand at once (the Starhook stayed selected, so the button it names did nothing)
			hud.message("The Sunlens is yours, and in your hand. Hold %s to aim its light. %s swaps between it and the Starhook." % [
				PlayerInput.prompt("tool"), PlayerInput.prompt("tool_next")], 9.0))
		_wire_flare_run((dungeon as DawnSanctum).flare_run)
	if dungeon is Crucible:   # step 678
		_wire_trial((dungeon as Crucible).grid)
		_wire_trial((dungeon as Crucible).swarm)
	if dungeon is OrreryCitadel:   # step 333 (R4-21): the waystone at the orrery's door (plan D11): attune it, and it puts you back here
		var oc := dungeon as OrreryCitadel
		var attuned := func() -> bool: return progress.quests_done.has(OrreryCitadel.ORREY_STONE)
		oc.stone_attuned = attuned
		oc.waystone.is_attuned = attuned
		oc.waystone.attuned_menu = ask_leave_dungeon
		oc.waystone.attuned.connect(func(_s, _p):
			autosave()
			hud.message("The waystone wakes. Come back through the citadel's door and you will stand here, before the orrery.", 7.0))
	dungeon.portal_used.connect(_on_portal_used)
	dungeon.shaft_used.connect(ask_descend)
	dungeon.travel_requested.connect(func(p, at, question):
		if menu.is_open() or p.is_dead():
			return
		menu.footer = Callable()
		menu.ask(question, "", "Yes", "Not yet", func(): _place(p, at)))
	dungeon.exit_requested.connect(func(p): UnderTrip.ask_leave(self, p) if dungeon is UnderFloor else ask_leave_dungeon(p))
	if dungeon.events:
		var ev_host := dungeon.events
		ev_host.event_started.connect(func(_k, text, _at): hud.message(text, 6.0))
		ev_host.message.connect(func(text): hud.message(text, 5.0))
		ev_host.event_completed.connect(func(ev): _say_event_over(ev, DungeonEventKit.title_of(ev.kind)))
		ev_host.event_reward.connect(func(sh, gold, at): _drop_currency(at, sh, gold, true))
		ev_host.choice_requested.connect(_on_field_choice)
		ev_host.shop_requested.connect(func(ev, p):
			if menu.is_open():
				return
			ev_host.finish_event(ev, p)   # a visit to the hermit counts; his shop stays open to you
			GameMenus.open_shop(menu, p, ev.shop))
	for r in dungeon.rooms + dungeon.triggers + dungeon.secret_rooms:
		r.wave_started.connect(_on_wave_started)
	hud.minimap.rects = field.map_rects + dungeon.map_rects


func _mark_events() -> void:
	var marks: Array = field.events.duplicate()
	if dungeon.events:
		marks.append_array(dungeon.events.events)
	hud.minimap.event_marks = marks


## A Skyreach door was used (step 332, R4-14): shut doors say why, the citadel is not dug yet, otherwise that
## door's sanctum is built beside the field (the one you left is dropped) and the usual question asked.
func _on_sanctum_door(key: String, p: PlayerController) -> void:
	if menu.is_open() or p.is_dead() or not is_instance_valid(field):
		return
	var dd := current_def().dungeon(key)
	if dd == null:
		return
	if not dd.is_open(progress):
		hud.message(dd.shut_text, 5.0)
		return
	if dd.dungeon_script == null:
		hud.message("The way down is open, but the dungeon below is not dug yet.", 5.0)
		return
	if not is_instance_valid(dungeon) or dungeon_key != key:
		if is_instance_valid(dungeon):
			dungeon.run.abandon()
			dungeon.queue_free()
			for e in get_tree().get_nodes_in_group("enemies"):
				if e is Enemy and dungeon.is_ancestor_of(e):
					e.remove_from_group("enemies")
		dungeon_key = key
		_make_dungeon()
		_mark_events()
	ask_enter_dungeon(p)


## Step 346 (R4-25 placement): reading a star mural studies its kind (LabTerminal.apply).
func _on_mural_read(entry: Dictionary) -> void:
	hud.message(LabTerminal.apply(progress, entry), 10.0)
	autosave()


# --- Going in and out: the dungeon is its own place --------------------------------------------

## Walking into the gate's door: asks first, and only "yes" takes you in.
## The Rotbloom withers: the gate opens and the waystone attunes (saved).
func _on_siege_won() -> void:
	var def := current_def()
	progress.quests_done[def.siege_flag] = true
	progress.quests_done[def.gate_stone] = true
	progress.add_kill(_siege_wins_key())
	var s := field.siege if is_instance_valid(field) else null
	var rw: Dictionary = {} if s == null else s.reward
	var first: bool = rw.get("first", true)
	if s:
		s.wins_before = int(progress.kills.get(_siege_wins_key(), 0))   # the next replay is one harder
	if is_instance_valid(field) and field.waystone:
		field.waystone.refresh()
		var at: Vector3 = field.waystone.global_position
		var lvl := field_level()
		if first:
			# The first win (GDD 19): a guaranteed chest's worth of loot, and XP and shards about equal
			# to one ambush room.
			_drop_currency(at + Vector3(0, 0.5, 2.0), 80 + 12 * lvl, 0)
			_award_xp(50 * lvl)
			for d in loot.roll_drops(rng, "boss", lvl, mode):
				drop_item(at + Vector3(2.0, 0, 2.0), _make_loot(d, mode))
		else:
			_drop_currency(at + Vector3(0, 0.5, 2.0), 20 + 6 * lvl, 0)
	var stones := int(rw.get("stones", 0))
	if stones > 0:
		Sapstones.add(progress, stones)
		hud.message("%s (you have %d). They reroll gear at the Forge and stir it at the Blightwell." % [
			Materials.amount(Sapstones.ID, stones), Sapstones.count(progress)], 9.0)
	hud.banner("SIEGE WON")
	_stinger(&"cleared")
	get_tree().create_timer(5.0, false).timeout.connect(func(): hud.banner(""))
	hud.message("Siege won: the %s withers and the gate opens.%s" % [_rot_name(), (
		"" if s == null else (" A clean hold: no leaks." if s.leaks == 0 else " The Wardheart took %d leak%s." % [s.leaks, "" if s.leaks == 1 else "s"]))], 8.0)
	if is_instance_valid(field) and field.waystone:
		if first:
			field.waystone_attuned.emit(field.waystone, null)   # saves, and says the Portal reaches it
		else:
			autosave()
		hud.message("Rot caches have grown at the maws; the clean lanes hold the richer ones.", 7.0)


## The save counter of a region's siege wins: region 1 keeps its old key.
func _siege_wins_key() -> StringName:
	var d := current_def()
	return &"siege_wins" if d.id == SaltmereFlats.ID else StringName("siege_wins_" + d.key)


## What the region's siege calls its growth: the Rotbloom (region 1) or the Blight (region 2).
func _rot_name() -> String:
	if is_instance_valid(field) and field.siege != null and field.siege.core():
		return "Lockdown"
	return "Blight" if is_instance_valid(field) and field.siege != null and field.siege.blight() else "Rotbloom"


## Touching an attuned waystone: the way back to camp, and (once the siege has been won) the siege again.
func _on_attuned_stone(p: PlayerController) -> void:
	if menu.is_open() or p.is_dead() or not is_instance_valid(field):
		return
	var s := field.siege
	var build := func() -> Array:
		var items: Array = [{"text": "Travel back to camp", "desc": "The waystone carries you home." + lamps_lost_line(),
			"action": func():
				menu.close()
				field.waystone_travel.emit(field.waystone, p)}]
		if s != null and s.can_replay():
			items.append({"text": "Wake the %s again (replay %d)" % [_rot_name(), s.wins_before],
				"desc": "Harder each time: %d waves, elites among the walkers. Pays sapstones. Your wards stay standing; the dungeon door stays open." %
					s.total_waves(),
				"action": func():
					menu.close()
					if s.start_replay():
						hud.message("The %s stirs again. Replay %d: build, then hold the Wardheart." % [_rot_name(), s.wins_before], 8.0)})
		items.append({"text": "Not now", "desc": "", "action": func(): menu.close()})
		return items
	menu.footer = Callable()
	if s == null:   # a region without a siege (or not built yet): the stone is only the way home
		menu.open("The Waystone", build, "")
		return
	menu.open("The Wardheart", build,
		"Siege won %d time%s." % [s.wins_before, "" if s.wins_before == 1 else "s"])


## Your best time for the door's question ("" before the first clear). Step 719: it asked for "best", which no save has.
static func best_time_line(rec: Dictionary) -> String:
	var t: float = rec.get("best_time", INF)
	return " Best time: %s." % DungeonRun.format_time(t) if is_finite(t) else ""


func ask_enter_dungeon(p: PlayerController) -> void:
	if menu.is_open() or p.is_dead():
		return
	if current_dungeon_script() == null:   # the region's dungeon is not built yet (PLAN-region2 rows 134-138)
		hud.message("The way down is open, but the dungeon below is not dug yet.", 5.0)
		return
	var rec: Dictionary = progress.dungeon_records.get(dungeon_records_id(), {})
	var m := _run_mode()
	var lo := dungeon_level(m)
	var sub := "%s · enemies from Lv %d. The clock starts as you step in." % [_run_mode_name(), lo]
	if is_instance_valid(dungeon) and dungeon.overload > 0:
		sub += "\n" + OverloadLadder.describe(dungeon.overload)
	sub += best_time_line(rec)
	if is_instance_valid(field) and not field.events.is_empty():
		sub += "\nYour crossing: %s." % trip_line()
	if is_instance_valid(dungeon) and dungeon.distortion:
		sub += "\nDISTORTED (%d): %s" % [dungeon.distortion.value(), "  ·  ".join(dungeon.distortion.lines())]
	menu.footer = Callable()
	menu.ask("Enter the %s?" % dungeon_title(), sub, "Yes, go in", "No, not yet",
		func(): enter_dungeon(p))


## Walking into the Spire's way out: asks first. The run carries on (the clock too) and the Spire
## stays as you left it; come back through the gate to pick it up again.
func ask_leave_dungeon(p: PlayerController) -> void:
	if menu.is_open() or p.is_dead():
		return
	for r in dungeon.rooms:
		if r.is_sealed():
			return
	menu.footer = Callable()
	menu.ask("Leave the %s?" % dungeon_title(),
		"Back out to %s. The %s stays as you left it, and the clock keeps running." % [current_def().name, dungeon_title()],
		"Yes, leave", "No, stay", func(): leave_dungeon(p))


func enter_dungeon(p: PlayerController) -> void:
	_disk_base = int(progress.kills.get(&"disk_used", 0))
	_place(p, dungeon.arrival_point())
	dungeon.exit_door.disarm()
	Sfx.play("void_pass", p.global_position, 0.0, 1.0, true)   # through the void and in


func leave_dungeon(p: PlayerController) -> void:
	if field is SkyreachField and dungeon_key != "":
		_place(p, (field as SkyreachField).return_point_for(dungeon_key))
		(field as SkyreachField).sanctum_doors[dungeon_key].disarm()
	else:
		_place(p, field.return_point())
		field.gate_door.disarm()
	Sfx.play("void_pass", p.global_position, -1.0, 1.12, true)   # the same passage, lighter: back out


## After a jump between places the light and map switch at once (no slow fade across the gap).
func _snap_zone() -> void:
	if not is_instance_valid(player) or _env == null:
		return
	_update_zone(0.0)
	outdoor = 0.0 if zone == "dungeon" else 1.0
	apply_look(outdoor)
	Sfx.set_indoor(1.0 - outdoor)


## The full map shows only the place you're in: the camp, the field or the Spire.
func _frame_map() -> void:
	if not is_instance_valid(hud):
		return
	if zone == "camp":
		hud.minimap.area = CAMP_RECT.grow(20.0)
	elif in_wager():
		hud.minimap.area = wager.bounds().grow(4.0)
	elif zone == "dungeon" and is_instance_valid(dungeon):
		hud.minimap.area = dungeon.layout.bounds().grow(40.0)
	elif in_ordeal():
		var o := field.ordeal
		hud.minimap.area = Rect2(o.arena_at.x, o.arena_at.z, 0, 0).grow(o.ring_radius() + 4.0)
	elif is_instance_valid(field):
		hud.minimap.area = field.layout.bounds().grow(30.0)


# --- Distorted dungeons (GDD 22, plan row B13) ---------------------------------------------------

## The roll the camp's Distortion Engine armed, waiting for its dungeon to be built (not saved).
var distortion: Distortion


## The mode the dungeon in play runs on: a Distorted one's own, else story mode.
func _run_mode() -> Enums.Mode:
	return dungeon.mode if is_instance_valid(dungeon) else mode


## The run's difficulty in words: "Hard mode", or "Overload 5".
func _run_mode_name() -> String:
	if is_instance_valid(dungeon) and dungeon.overload > 0:
		return "Overload %d" % dungeon.overload
	return "%s mode" % Enums.MODE_NAMES[_run_mode()]


## The Overload level armed at the Mode Stone (step 400): {"id": dungeon records id, "level": N}, waiting for that
## dungeon to be built; empty when none. Not saved, like an armed distortion.
var overload_armed: Dictionary = {}


## Arms Overload `n` for one run of a cleared dungeon. It and a distortion replace each other.
func arm_overload(id: StringName, n: int) -> bool:
	if not progress.overload_open or n < 1 or n > OverloadLadder.top_pick(progress):
		return false
	var title := ""
	for e in OverloadLadder.dungeons(progress):
		if e.id == id:
			title = e.name
	if title == "":
		return false
	overload_armed = {"id": id, "level": n}
	distortion = null
	drop_gate_return()
	hud.message("Overload %d is set. Walk to the %s through its field: it waits for you." % [n, title], 8.0)
	return true


## An Overload clear: the dungeon's best level, and the Mythic caches it reached for the first time.
func _overload_clear(id: StringName, n: int) -> void:
	var was := OverloadLadder.best(progress, id)
	var line := "Overload %d cleared." % n
	if FaultRun.give_key(progress, n):   # step 401
		line += " Your Fault Key is tier %d now." % n
	for at in OverloadLadder.record_clear(progress, id, n):
		var g := _overload_cache(n)
		progress.inventory.gear.append(g)   # straight in, over the limit if need be: a full bag never costs you a cache
		g.is_new = true
		line += " First clear past %d: %s!" % [at, g.full_name()]
	line += " New best here!" if n > was else " Best here: %d." % was
	get_tree().create_timer(5.0, false).timeout.connect(func(): hud.message(line, 10.0))


## A cache's Mythic: always gear, rolled as this dungeon's boss would.
func _overload_cache(n: int) -> GearItem:
	while true:
		var drops := loot.roll_drops(rng, "boss", dungeon_level(_run_mode()), _run_mode(), n)
		if drops.is_empty():
			continue
		var made := _make_loot(LootRoller.bump(rng, drops[0], Enums.Rarity.MYTHIC), _run_mode())
		if made.type == "gear":
			return made.item
	return null


## Dungeons the engine can distort: ones you have cleared, with their titles.
func distortable() -> Array:
	var out: Array = []
	for def in RegionDef.all():
		if def.listed and def.dungeon_script != null and progress.dungeon_records.has(def.records_id) \
				and Distortion.DUNGEONS.has(def.records_id):
			out.append({"id": def.records_id, "name": def.dungeon_name if def.dungeon_name != "" else DrownedSpire.NAME,
				"region": def.id})
	return out


## Arms a roll: the next build of its dungeon is Distorted. Any parked run is dropped (it was
## built without it).
func arm_distortion(d: Distortion) -> void:
	distortion = d
	overload_armed = {}
	drop_gate_return()
	hud.message("The Engine hums. Walk to the %s through its field: it waits Distorted (%s)." % [
		_dungeon_name_of(d.dungeon_id), Enums.MODE_NAMES[d.mode]], 8.0)


func _dungeon_name_of(id: StringName) -> String:
	for e in distortable():
		if e.id == id:
			return e.name
	return String(id)


## A Distorted boss's Aether Core (the element trees' material, GDD 22): a rare chance that the
## distortion value raises.
func _distorted_boss_core(d: Distortion, at: Vector3) -> void:
	if rng.randf() >= d.core_chance():
		return
	var el := d.core_element()
	drop_item(at, {"type": "material", "item": Distortion.core_id(el), "name": Distortion.core_name(el),
		"color": Color(0.55, 0.8, 1.0)})


## A Distorted clear: the ascendancy feat (B7 reads it) and the best value per dungeon.
func _distorted_clear(d: Distortion) -> void:
	progress.add_kill(Distortion.feat_key(d.place()))
	var best := Distortion.best_key(d.place())
	if d.value() > int(progress.kills.get(best, 0)):
		progress.kills[best] = d.value()
	var key := FaultRun.distorted_key(d)   # step 401
	var key_line := " Your Fault Key is tier %d now." % key if FaultRun.give_key(progress, key) else ""
	get_tree().create_timer(5.0, false).timeout.connect(func():
		hud.message("Distortion %d cleared. Best on this dungeon: %d.%s" % [d.value(), int(progress.kills.get(best, 0)), key_line], 8.0))


## The current region's dungeon name and records id (the camp and region 1: the Drowned Spire).
func dungeon_title() -> String:
	var dd := current_dungeon_def()
	if dd != null:
		return dd.name
	var def := RegionDef.by_id(region) if region != &"" else null
	return def.dungeon_name if def and def.dungeon_name != "" else DrownedSpire.NAME


func dungeon_records_id() -> StringName:
	var dd := current_dungeon_def()
	if dd != null:
		return dd.records_id
	var def := RegionDef.by_id(region) if region != &"" else null
	return def.records_id if def else DrownedSpire.ID


## Step 672 (playtest 6 row R): the Dawn Sanctum's flare run: its lines, grade banner, kept best time and pay.
func _wire_flare_run(fr: FlareRun) -> void:
	fr.best = float(progress.laser_run_best.get(String(FlareRun.ID), 0.0))
	fr.said.connect(func(text): hud.message(text, 5.0))
	fr.finished.connect(func(grade, secs, _clean):
		hud.grade_banner(fr.banner_text(), grade)
		if LaserRun.record(progress, FlareRun.ID, grade, secs).record:
			fr.best = secs
		var pay := fr.take_pay()
		if pay > 0:
			_drop_currency(fr.to_global(Vector3(FlareRun.FINISH_X + 0.8, 0.5, 2.5)), pay, pay)
		autosave())


## Step 678 (playtest 6 row T): the Crucible's two trials: their lines, grade banner, pay, and the Swarm's best time.
func _wire_trial(t: CrucibleTrial) -> void:
	var timed := t is SwarmTrial
	t.best = float(progress.laser_run_best.get(SwarmTrial.ID, 0.0)) if timed else 0.0
	t.said.connect(func(text): hud.message(text, 5.0))
	t.finished.connect(func(grade, secs):
		hud.grade_banner(t.banner_text(), grade)
		if timed and grade >= 2 and LaserRun.record(progress, StringName(SwarmTrial.ID), grade, secs).record:
			t.best = secs
		var pay := t.take_pay()
		if pay > 0:
			_drop_currency(t.to_global(t.chest_at + Vector3(0, 0.5, -2.2)), pay, pay)
		autosave())


## Step 721: in a field the panel is about the crossing, not the dungeon's record: what you have won and seen this trip.
## Counts only; it never says where anything is.
func trip_text() -> String:
	return "%s\n%s" % [current_def().name, trip_line("\n" if field.gate_chest != null else "  ·  ")]


## " Your 3 gate lamps go out." while a trip has lamps to lose, else "".
func lamps_lost_line() -> String:
	var n: int = field.gate_chest.at_stake() if is_instance_valid(field) and field.gate_chest != null else 0
	return "" if n == 0 else " Your %d gate lamp%s go%s out." % [n, "" if n == 1 else "s", "es" if n == 1 else ""]


func trip_line(between := "  ·  ") -> String:
	var won := field.events_won()
	if field.gate_chest != null and not field.gate_chest.skipped:
		return "%s%sexplored %d%%" % [field.gate_chest.panel_line(), between, floori(hud.minimap.trip_share() * 100.0 + 0.05)]
	return "events %d of %d%sexplored %d%%" % [won[0], won[1], between, floori(hud.minimap.trip_share() * 100.0 + 0.05)]


func _timer_text() -> String:
	if in_dell():
		return ""
	if in_wager():
		return wager.panel_text()
	if in_fault():
		return (dungeon as FaultDungeon).fault.panel_text()
	if in_deep():
		return (dungeon as DeepDungeon).panel_text()
	if is_instance_valid(field) and field is AetherworksField and (field as AetherworksField).runs != null:
		var run_line: String = (field as AetherworksField).runs.timer_text()
		if run_line != "":
			return run_line
	if is_instance_valid(dungeon) and dungeon is DawnSanctum and (dungeon as DawnSanctum).flare_run.timer_text() != "":
		return (dungeon as DawnSanctum).flare_run.timer_text()
	if is_instance_valid(dungeon) and dungeon is Crucible:
		for t: CrucibleTrial in [(dungeon as Crucible).grid, (dungeon as Crucible).swarm]:
			if t.timer_text() != "":
				return t.timer_text()
	if zone == "field" and is_instance_valid(field) and progress.challenge == null:
		return trip_text()
	var rec: Dictionary = progress.dungeon_records.get(dungeon_records_id(), {})
	var best := DungeonRun.format_time(rec.get("best_time", INF))
	var title := dungeon_title()
	var m := _run_mode() if is_instance_valid(dungeon) else mode
	var heading := title if m == Enums.Mode.NORMAL else "%s (%s)" % [title, Enums.MODE_NAMES[m]]
	if is_instance_valid(dungeon) and dungeon.overload > 0:
		heading = "%s (Overload %d)" % [title, dungeon.overload]
	if is_instance_valid(dungeon) and dungeon.run.state == DungeonRun.State.RUNNING:
		var line := "%s\n%s  ·  best %s" % [heading, DungeonRun.format_time(dungeon.run.elapsed), best]
		if dungeon is UnderFloor and (dungeon as UnderFloor).status_text() != "":
			line += "\n" + (dungeon as UnderFloor).status_text()
		if dungeon.distortion:
			line += "\n" + dungeon.distortion.short_line()
		return line
	return "%s  ·  best %s" % [heading, best] if progress.challenge == null else ""   # step 545: a run has its own clock above


func _on_room_sealed(r: AmbushRoom) -> void:
	if not r.seals:
		if r.room_id == &"boss":   # step 330: the Lunarch's open isles (no gates, no camera frame)
			hud.banner(dungeon.boss_title)
			get_tree().create_timer(2.0, false).timeout.connect(func(): hud.banner(""))
			return
		if in_deep():
			hud.message("The walls wake! Fight in the light.", 3.0)
			_stinger(&"ambush")
			return
		hud.message("The vat's brood rises!" if r.room_id == &"brood" else "Enemies drop from above!", 3.0)
		return
	match r.room_id:
		&"sluice":
			hud.banner("Sluiceguard")
		&"thornwarden":
			hud.banner("Thornwarden")
		&"patient9":
			hud.banner("Patient Nine")
		&"custodian":
			hud.banner("Custodian")
		&"boss":
			hud.banner(dungeon.boss_title)
		_:
			hud.banner("Ambush!")
			hud.message("The gates slam shut!", 3.0)
	_stinger(&"ambush")
	rig.frame_room(r.global_position, r.size, dungeon.room_frame if dungeon else Tuning.CAMERA_ROOM_FRAME)
	get_tree().create_timer(2.0, false).timeout.connect(func(): hud.banner(""))


func _on_wave_started(r: AmbushRoom, i: int, total: int) -> void:
	wave += 1
	if r.seals and total > 1:
		hud.message("Wave %d / %d" % [i + 1, total], 3.0)


func _on_room_cleared(r: AmbushRoom) -> void:
	if FirstPair.owed(progress, zone == "field" and field is SaltmereFlats):   # step 561
		FirstPair.drop(self, player.global_position + Vector3(0, 0.5, 1.2), func(t): hud.message(t, 6.0))
	progress.quests_done[Goals.FIRST_PACK] = true
	if r.seals:
		# Step 391: a boss that dies in a scene of its own keeps the room in the picture until it is over.
		var hold := 0.0
		for e in get_tree().get_nodes_in_group(r.group_name()):
			if e.has_method("death_scene_left"):
				hold = maxf(hold, e.death_scene_left())
		var framed := rig.frame_center
		if hold > 0.0:
			get_tree().create_timer(hold, false).timeout.connect(func():
				if rig.frame_center == framed:
					rig.clear_frame())
		else:
			rig.clear_frame()
		hud.message("Room cleared. The gates open.", 4.0)
		_stinger(&"cleared")


## Step 68: a field event is done: a check mark on the map (it reads `done`), a toast and a chime.
func _on_event_completed(ev: Dictionary) -> void:
	var lamp := ""
	if field.gate_chest != null:
		field.gate_chest.refresh()
		lamp = field.gate_chest.lamp_line(ev)
	_say_event_over(ev, FieldEventKit.title_of(ev.kind), FieldEventKit.claim_line(ev) + lamp)


## Step 719: one that got away has already said so; it gets neither the toast nor the chime.
func _say_event_over(ev: Dictionary, title: String, claim := "") -> void:
	if ev.get("failed", false):
		Sfx.ui("ui_back", -4.0)
		return
	var line := "Event complete: %s.%s" % [title, claim]
	hud.message(line, Hud.read_time(line, 5.0))
	Sfx.ui("ui_confirm", -2.0)


## The aether well's three gifts (and any other choice an event puts to you).
func _on_field_choice(title: String, subtitle: String, options: Array) -> void:
	if menu.is_open():
		return
	var build := func() -> Array:
		var items: Array = []
		for o in options:
			items.append({"text": o.text, "desc": o.desc, "action": func():
				menu.close()
				o.action.call()})
		items.append({"text": "Not now", "desc": "", "action": func(): menu.close()})
		return items
	menu.open(title, build, subtitle)


## The wandering trader's three bargains: one of them is yours.
func _on_field_trade(ev: Dictionary, p: PlayerController) -> void:
	if menu.is_open() or ev.done:
		return
	var opts: Array = []
	for o in ev.offers:
		opts.append({"text": "%s: %d gold" % [o.name, o.price], "desc": "Usually %d. %s" % [o.was, o.get("desc", "")], "action": func():
			ev.offer = o
			var why := field.trade_buy(ev, p)
			hud.message(why if why != "" else "Bought %s." % o.name, 4.0)})
	_on_field_choice("Wandering Trader", "Take one, at half price. You have %d gold." % progress.gold, opts)


## Step 68: crossing 25 / 50 / 75 / 100% of the field's map pays a little and says so.
func _on_milestone(i: int) -> void:
	if zone != "field" or in_dell() or not is_instance_valid(field):
		return
	_drop_currency(player.global_position + Vector3(0, 0.5, 1.2), field.worth(ExploreMilestones.SHARDS[i]), ExploreMilestones.GOLD[i])
	hud.message(ExploreMilestones.toast(i, field.worth(ExploreMilestones.SHARDS[i])), 6.0)
	Sfx.ui("ui_confirm", -3.0)
	if i == ExploreMilestones.THRESHOLDS.size() - 1:
		field.place_home_chest()


func _on_chest_opened(chest: Chest, _p: PlayerController) -> void:
	progress.add_kill(&"chest")
	if chest is GateChest:
		var n := (chest as GateChest).lit()
		hud.message("The gate chest opens, %d lamp%s strong." % [n, "" if n == 1 else "s"], 5.0)
	else:
		hud.message("The chest creaks open.", 3.0)
	_stinger(&"chest")
	var in_field := is_instance_valid(field) and (chest.get_parent() == field or chest.get_parent() == field.siege)
	var lvl := field_level() if in_field else (deep_level() if in_deep() else dungeon_level(_run_mode()))
	var best := 0
	var best_color: Color = LootFactory.RARITY_COLORS[0]
	var kind := chest_kind(chest)
	for d in loot.roll_drops(rng, chest.loot_table, lvl, _run_mode(), 0 if in_field else dungeon.overload):
		var made := _make_loot(d, _run_mode(), Enums.Element.NEUTRAL, false, kind[0], kind[1])
		var r := RewardFx.loot_rarity(made)
		if r > best or (r == best and best == 0):
			best = r
			best_color = made.color if r > 0 else best_color
		drop_item(chest.global_position + Vector3(1.2, 0, 0), made)
	if not in_field:   # step 336 (R4-25): a sanctum's chests may hold its element's resistance chip
		var sky := SkyLoot.chest_chip(rng, dungeon_records_id(), _run_mode())
		if not sky.is_empty():
			drop_item(chest.global_position + Vector3(1.2, 0, 1.0), sky)
	if in_deep() and not in_field:
		_deep_find(&"stead" if chest == (dungeon as DeepDungeon).chest else &"cache", chest.global_position + Vector3(-1.2, 0, 0.4))
	if not in_field:
		_drop_moss(chest.global_position + Vector3(0, 0.5, 1.0), Tuning.DEEP_MOSS.chest)
	chest.burst(best, best_color)


## A smashed urn's coins (and now and then an item), or what a Tidepot hid instead of a chest.
func _on_treasure_dropped(at: Vector3, table: String) -> void:
	var lvl := dungeon_level(_run_mode())
	if table == "urn":
		var gold := rng.randi_range(2, 6) + lvl
		Pickup.spawn(self, at, Pickup.Kind.GOLD, gold, {}, func(p): return _collect_gold(p, gold), rng)
		urns_smashed += 1
	else:
		hud.message("The Tidepot drops what it was hiding.", 3.0)
	for d in loot.roll_drops(rng, table, lvl, _run_mode(), dungeon.overload):
		drop_item(at + Vector3(0.8, 0, 0), _make_loot(d, _run_mode()))


## Step 341 (R4-26): a mode the Zenith Sovereign just opened (`PlayerProgress.unlock_after_master`; -1 = none): the
## banner, the shops' new tier on Hard, and the bag that grew with it.
func announce_mode_unlock(m: int) -> void:
	if m <= Enums.Mode.NORMAL or m >= Enums.MODE_NAMES.size():
		return
	var mname: String = Enums.MODE_NAMES[m]
	var line := "%s is open at the Mode Stone in camp." % mname
	if m == Enums.Mode.HARD:
		refresh_shops()
		line += " The shops now stock Beta chips and Gamma gear."
	var slots := progress.inventory.capacity
	get_tree().create_timer(4.5, false).timeout.connect(func():
		hud.banner("%s mode unlocked" % mname)
		hud.message(line, 10.0)
		get_tree().create_timer(4.0, false).timeout.connect(func():
			hud.banner("")
			hud.message("Bag expanded to %d slots" % slots, 6.0)))


func _announce_overload() -> void:
	get_tree().create_timer(4.5, false).timeout.connect(func():
		hud.banner("Overload unlocked")
		hud.message("The Mode Stone in camp now opens Overload: any dungeon you have cleared, harder at every level, with no end.", 10.0)
		get_tree().create_timer(4.0, false).timeout.connect(func(): hud.banner("")))


func _on_portal_used(p: PlayerController) -> void:
	# Whatever still lies in the Spire comes with you (you can step in before you've looted).
	var left := Pickup.sweep(get_children(), p, dungeon.layout.bounds())
	if not left.is_empty():
		hud.message("Bag full: left behind %s." % ", ".join(left), 8.0, true)
	if in_fault():
		_leave_place(_fault_line())
		return
	if in_deep():
		_leave_place(_bank_deep(1.0))
		return
	_finish_dungeon()
	if _shows_glimpse():
		GloamfenGlimpse.play(self, go_to_hub.bind(p))
	else:
		go_to_hub.call_deferred(p)


## Step 550: the first way home from the Spire shows Gloamfen (real play only; a Challenge Run's clock waits for nothing).
func _shows_glimpse() -> bool:
	return DisplayServer.get_name() != "headless" and progress.challenge == null and dungeon.dungeon_id == DrownedSpire.ID \
		and last_result.first_clear


var tool_films := Engine.get_main_loop().get_script() == null   # films of tools and felled bosses: the game itself only, never a tool that plays or pictures it
const LENS_FILM_WAIT := 2.2    # s: the Solarch goes down first, and what it drops lands


## Step 673: you are back on the isles with all three Royal seals: the citadel opens before you, once a save. Asked again every half second,
## so a menu, a jump, a door's cover or another film only puts it off.
func _open_citadel() -> void:
	if zone != "field" or in_ordeal() or ScreenTransition.covering or menu.is_open() or get_tree().paused \
			or not is_instance_valid(player) or player.is_dead() or not player.is_on_floor():
		return
	var sky := field as SkyreachField
	sky.open_citadel()
	autosave()
	if _shows_tool_film():
		CitadelFilmPlayer.play(self, player).finished.connect(_citadel_marked)
	else:
		_citadel_marked()


func _citadel_marked() -> void:
	hud.message("The Orrery Citadel is open, on the hub's north rim. It is marked on your map.", 8.0)


## Step 558: the film of a tool, the first time you win it (real play only, as the glimpse: a Challenge Run's clock waits for nothing).
func _shows_tool_film() -> bool:
	return tool_films and DisplayServer.get_name() != "headless" and progress.challenge == null


func _show_tool_film(tool: StringName, wait: float) -> void:
	if not _shows_tool_film():
		return
	await get_tree().create_timer(wait, false).timeout
	while is_inside_tree() and get_tree().paused:   # a menu was opened meanwhile
		await get_tree().process_frame
	if is_inside_tree() and is_instance_valid(player) and not player.is_dead():
		ToolFilmPlayer.play(self, tool, player)


const FINISH_WAIT := 0.3       # s: the killing blow lands in the world before the film takes it up


## Step 586: a boss (never a mini-boss) falls: your creature's finisher film, by the Boss finishers option. Real play only, never on a
## Challenge Run's clock, and not if you fell with it.
func _shows_finish(e: Enemy) -> bool:
	return e.boss_rank == "boss" and _shows_tool_film() and BossFinishPlayer.wanted(Bestiary.defeated(progress, e.kind) + 1)


func _show_finish(kind: String) -> void:
	await get_tree().create_timer(FINISH_WAIT, false, false, true).timeout
	while is_inside_tree() and (get_tree().paused or Engine.time_scale < 1.0):   # a menu, or the blow's own hitstop
		await get_tree().process_frame
	if is_inside_tree() and is_instance_valid(player) and not player.is_dead():
		BossFinishPlayer.play(self, player, kind)


## Writes the clear of the dungeon in play: records, the Distorted or Overload result, what it opens, and the banner.
func _finish_dungeon() -> void:
	var bag_before := progress.inventory.capacity
	last_result = dungeon.run.finish(progress)
	if dungeon.distortion:
		_distorted_clear(dungeon.distortion)
	if dungeon.overload > 0:
		_overload_clear(dungeon.dungeon_id, dungeon.overload)
	if is_instance_valid(field) and field.waystone:
		field.waystone.refresh()
	if is_instance_valid(camp):
		camp.apply_progress(progress)
	if progress.inventory.capacity > bag_before:
		var slots := progress.inventory.capacity
		get_tree().create_timer(9.0, false).timeout.connect(func(): hud.message("Bag expanded to %d slots" % slots, 6.0))
	if last_result.get("first_clear", false) and SpellGrants.LEARNED.has(dungeon.run.dungeon_id):   # step 548
		var names: Array = SpellGrants.LEARNED[dungeon.run.dungeon_id].map(func(id): return SliceContent.spell(id).display_name)
		get_tree().create_timer(15.0, false).timeout.connect(func():
			hud.message("You learned %s for good. Put them in a spell slot: Equipment, Spells." % " and ".join(names), 10.0))
	runs_finished += 1
	var line :="%s cleared in %s" % [dungeon_title(), DungeonRun.format_time(last_result.time)]
	if last_result.first_clear:
		line += "  ·  first clear!"
	elif last_result.new_best:
		line += "  ·  new best! (was %s)" % DungeonRun.format_time(last_result.previous_best)
	hud.banner(line)
	line += "  ·  secrets %d / %d" % [dungeon.secrets_found, dungeon.secrets_total()]
	hud.message(line, 10.0)
	get_tree().create_timer(4.0, false).timeout.connect(func(): hud.banner(""))


# --- Rewards ----------------------------------------------------------------------------------

func _track_enemy(e: Enemy) -> void:
	kinds_seen[e.kind] = true
	if director != null:
		director.on_track(e)
	if not e.died.is_connected(_on_enemy_died):
		e.died.connect(_on_enemy_died)
	if not e.summoned.is_connected(_track_enemy):
		e.summoned.connect(_track_enemy)
	if e.boss_rank != "":
		hud.boss = e
		if e is Knellborn:
			UnderTrip.track(self, e)
		elif e is LodeWarden:
			_track_warden(e)
		elif e is Wickgulper:
			_track_gulper(e)
		elif e is SpireLeviathan:
			e.phase_changed.connect(func(ph):
				_stinger(&"boss_phase")
				hud.message(
				["", "", "The pylon wakes, and its crown will light. When the storm comes, find the blue tiles!",
					"The water rises along the walls. Keep to the middle!"][ph], 5.0))
			e.crown_shattered.connect(func(): hud.message("The crown shatters! The storm loses its grip.", 5.0))
		elif e is GloamMatriarch:
			e.phase_changed.connect(func(ph):
				_stinger(&"boss_phase")
				hud.message(["", "", "The mere rises and the gloom spreads. Burn it before the bog floods, and run from the wake!",
					"The rot tide rises and feeds the gloom! Turn a side's valve, or let the fire run back to it. Count her leaps: three."][ph], 5.0))
			e.gloom_shown.connect(func(): hud.message("Her gloom creeps and joins up. Strike an ember bloom (blue ring) to throw fire into it, and catch her in the blaze!", 7.0))
			e.crushed_now.connect(func(): hud.message("She pulled the pillar down on herself! Each one falls only once.", 4.0))
			e.sac_burst.connect(func(): hud.message("The venom sac bursts! Her rain thins, and no more brood.", 5.0))
		elif e is Solarch:   # step 329 (R4-16)
			e.phase_changed.connect(func(ph):
				_stinger(&"boss_phase")
				hud.message(["", "", "The mirrors begin to turn on their own, and a sun-eye opens on the rim. Read where the light will bounce!",
					"High noon! The pillars crack and fall one by one. Keep a shadow within reach."][ph], 5.0))
			e.mane_broke.connect(func(): hud.message("The corona shatters! No more bounces, and Glare weakens.", 5.0))
			e.pillar_fell.connect(func(_i): hud.message("A pillar falls! One less place in the shade.", 3.0))
		elif e is Astrarch:   # step 331 (R4-20)
			e.phase_changed.connect(func(ph):
				_stinger(&"boss_phase")
				hud.message(["", "", "The stars circle the hall and fire two lines at a time. A tall line can't be jumped: step off it!",
					"Stars never stop falling, and the lines cross where you stand. Pull a burning star into its crown."][ph], 5.0))
			e.sky.woke.connect(func(): hud.message("The stars on the walls fire across the floor. Hook a lit one to break its line and drop it on the Astrarch.", 6.0))
			e.crown_shattered.connect(func(): hud.message("The antler crown shatters! The lines come two at a time.", 5.0))
			e.toppled_now.connect(func(): hud.message("The Astrarch topples! Strike its crown.", 4.0))
			e.star_pulled.connect(func(): hud.message("A burning star flies to its crown!", 3.0))
			e.nodes_moved.connect(func(a):
				if is_instance_valid(dungeon) and dungeon.has_method("set_arena_angle"):
					dungeon.set_arena_angle(a))
		elif e is ZenithSovereign:   # step 334 (R4-22); step 342 (R4-23): the phase 2-3 messages, the isles, the echoes, the shield
			if dungeon is OrreryCitadel:   # step 339: the arena's contract (centre and radius) from the citadel
				e.set_arena((dungeon as OrreryCitadel).arena_center(), OrreryCitadel.ARENA_RADIUS)
				var oc := dungeon as OrreryCitadel
				e.shattered_now.connect(oc.shatter)
				e.mended.connect(oc.mend)
			e.phase_changed.connect(func(ph):
				_stinger(&"boss_phase")
				hud.message(["", "", "Conjunction! Two rings align at once: read both, and the nearer one locks.",
					"The orrery breaks! Cross the isles by bridge or Starhook; reflect sunlight off the Sun isle's mirror."][ph], 5.0))
			e.echo_called.connect(func(r): hud.message("An echo of the %s! Strike it down before it casts." % RoyalEcho.KINDS[r], 4.0))
			e.shield_broken.connect(func(): hud.message("The last shield breaks! The Sovereign staggers.", 4.0))
			e.ring_aligned.connect(func(r): hud.message("The %s ring aligns." % ZenithSovereign.RING_NAMES[r], 1.5))
			e.gem_broken.connect(func(r): hud.message("The %s gem shatters! The %s's moves leave its rotation." % [
				ZenithSovereign.RING_NAMES[r], ["Solarch", "Lunarch", "Astrarch"][r]], 5.0))
			e.toppled_now.connect(func(): hud.message("The Sovereign topples! Strike the core.", 4.0))
		elif e is Lunarch:   # step 330 (R4-18)
			e.phase_changed.connect(func(ph):
				_stinger(&"boss_phase")
				hud.message(["", "", "The bridges fade sooner and it flies between the isles. Watch the shadow: the copies have none!",
					"Low gravity over the whole sanctum: jumps float, and two tide rings come at once."][ph], 5.0))
			e.disk_shattered.connect(func(): hud.message("The moon-disk shatters! No more copies.", 5.0))
		elif e is SpecimenZero:   # step 247 (R3-16)
			e.phase_changed.connect(func(ph):
				_stinger(&"boss_phase")
				hud.message(["", "", "The harness cracks and coolant floods the floor! Turn the prisms so its sweep reaches the receiver.",
					"Meltdown! It tears free: lasers cross the floor and the belts drag toward the coolant. Keep moving!"][ph], 5.0))
			e.drones_called.connect(func(): hud.message("Repair drones! Break them before they reseal the harness.", 4.0))
			e.array_broken.connect(func(): hud.message("The emitter array shatters! No more full sweeps.", 5.0))
			e.receiver_hit.connect(func(): hud.message("The beam reaches the receiver: coolant floods the harness!", 4.0))
	elif e.variant != Enums.Variant.NORMAL or e.affinity != Affinity.Kind.NONE:
		var traits := "" if e.traits.is_empty() else " (%s)" % EliteTraits.describe(e.traits)
		var n := e.display_name()
		hud.message("%s %s appears!%s" % ["An" if n[0] in "AEIOU" else "A", n, traits], 5.0)


func _award_xp(xp: int) -> void:
	var st := {"level": progress.level, "xp": progress.xp}
	var ups := Leveling.add_xp(st, xp)
	progress.level = st.level
	progress.xp = st.xp
	if ups > 0:
		player.recompute_stats(true)
		hud.message("Level up! Lv %d" % progress.level, 4.0)
		player.popup_text("LEVEL UP", Color(0.5, 1.0, 0.5))
		_stinger(&"level_up")
		RewardFx.level_up(self, player.global_position)
		rig.push_in()


## Step 435: what the fight under the Drowned Gate says as it turns.
func _track_warden(w: LodeWarden) -> void:
	w.caught_fast.connect(func(_i): hud.message("The iron post holds it by the back! Strike while it hangs there.", 5.0), CONNECT_ONE_SHOT)
	w.lamp_broke.connect(func(left):
		if left == LodeWarden.LAMPS - 1:
			hud.message("A great lamp rolls free. It holds off the Hush where it lies, and the Pull is weaker.", 6.0)
		elif left == 0:
			hud.message("Its back is bare: every lamp is free.", 4.0))
	w.phase_changed.connect(func(ph):
		_stinger(&"boss_phase")
		hud.message("It pulls, and it hunts the lamps! What crawls in after one dies carries a light: kill it and stand where it falls." if ph == 2
			else "It drinks every light. Kill what carries a lamp and stay by what it drops, or by a lamp you broke free: the Hush has the rest.", 7.0))


## Step 474: and what the colossus's does.
func _track_gulper(w: Wickgulper) -> void:
	hud.message("It lies in the dark behind a lamp of its own. It wants the lights: leave the one it goes for, and strike while it chokes.", 7.0)
	w.fed_on.connect(func(seed: bool): hud.message("Your glowseed is stuck in its throat! Strike." if seed
		else "It has a light stuck in its throat! Strike, and stand close: it shines through.", 5.0), CONNECT_ONE_SHOT)
	w.lure_broke.connect(func(): hud.message("Its lure is broken: hardly a false lamp left in it.", 4.0))
	w.phase_changed.connect(func(_ph):
		_stinger(&"boss_phase")
		hud.message("It drinks the Glimmerwick's lamp, and the cave wakes. Topple it, and it will cough the light up again.", 6.0))


## Step 457: the kill counters, and a word when this one opens a line of the bestiary.
func _count_kill(e: Enemy) -> void:
	var line := Bestiary.count_kill(progress, e.kind, e.variant)
	if line > 0:
		hud.message(Bestiary.toast(e.kind, line))


func _on_enemy_died(who: Combatant) -> void:
	var e := who as Enemy
	if director != null:
		director.on_kill(e)
	if _shows_finish(e):
		_show_finish(e.kind)
	var xp := roundi(Tuning.ENEMY_XP_PER_LEVEL * e.level * e.reward_mult * Difficulty.overload_xp_mult(e.overload))
	if in_wager():   # step 397: everything it pays is in the pot; only the XP lands at once
		_award_xp(xp)
		_count_kill(e)
		return
	var pay := e.reward_mult * Difficulty.overload_shard_mult(e.overload)   # step 400: the enemy's own level, never a field's
	_drop_currency(e.global_position, roundi(Tuning.ENEMY_SHARDS_PER_LEVEL * e.level * pay),
		roundi(Tuning.ENEMY_GOLD_PER_LEVEL * e.level * pay))
	_award_xp(xp)
	if e.reward_mult > 0.0:
		_drop_moss(e.global_position, Tuning.DEEP_MOSS.kill[mini(e.variant, 3)])
	_count_kill(e)
	var table := e.boss_rank if e.boss_rank != "" else VariantRoller.drop_key(e.variant)
	if e.has_meta(&"den"):
		table = "super_elite"   # step 272 (HR-5): a Beast's den Elite pays one tier up
	# Adds that pay nothing (the Matriarch's brood) drop nothing either: no farming a boss's clutches.
	var drops: Array = [] if e.reward_mult <= 0.0 else loot.roll_drops(rng, table, e.level, _run_mode(), e.overload)
	# The Leviathan may die over its well: its drops land on the floor in front of it.
	if e.module_broken and e.reward_mult > 0.0 and not e.has_meta(&"den"):   # step 225: a Prototype Elite's broken module pays one more roll
		drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
	if e.has_meta(&"den") and e.module_broken:   # the burst sac: a trophy
		drop_item(e.global_position, {"type": "material", "item": Tuning.DEN_TROPHY, "name": "Den trophy",
			"color": Color(0.75, 0.5, 0.25)})
	var at: Vector3 = (e as Knellborn).drop_point() if e is Knellborn else (e as SpireLeviathan).drop_point() if e is SpireLeviathan else (e as LodeWarden).drop_point() if e is LodeWarden else (e as Wickgulper).drop_point() if e is Wickgulper else (
		(e as GloamMatriarch).drop_point() if e is GloamMatriarch else (
		(e as SpecimenZero).drop_point() if e is SpecimenZero else (
		(e as Solarch).drop_point() if e is Solarch else (
		(e as Astrarch).drop_point() if e is Astrarch else (
		(e as Lunarch).drop_point() if e is Lunarch else (
		(e as ZenithSovereign).drop_point() if e is ZenithSovereign else e.global_position))))))
	if in_fault() and e.boss_rank == "boss":
		_pay_warden(e, at, drops)
	else:
		_pay_story(e, at, drops)
		_deep_kill(e, at)   # step 676
		UnderTrip.after_kill(self, e, drops, at)   # step 427: a Knellborn's purse; the stair to the second floor
	if e.boss_rank == "boss" and is_instance_valid(dungeon) and dungeon.distortion:
		_distorted_boss_core(dungeon.distortion, at)
	# Step 206 (grind pass): a boss's own unique relics, rare, with a pity; never from a kill that pays nothing.
	var ub := BossUniques.boss_for_kind(e.kind)
	if ub != &"" and e.reward_mult > 0.0:
		var found := BossUniques.roll(rng, progress, ub, _run_mode(), e.boss_rank != "boss")
		if found != null:
			hud.message("Unique relic: %s! %s. Equip it in relic slot 2." % [found.display_name, found.description], 10.0)
	if e.boss_rank == "boss" and e.reward_mult > 0.0:
		_boss_mythic(ub, e, at)
		_take_home(ub, e)
	# Step 340 (R4-24, GDD 11): a boss's Blightseed, from its own pool, on Hard+ at level 50+; no pity.
	if ub != &"" and e.boss_rank == "boss" and e.reward_mult > 0.0:
		var seed_type := BlightSeeds.roll(rng, ub, e.level, _run_mode(), e.overload)
		if seed_type != &"":
			var seed_name := BlightSeeds.name_of(seed_type)
			drop_item(at, {"type": "material", "item": BlightSeeds.material_id(seed_type), "name": seed_name,
				"color": Color(0.7, 0.85, 0.35)})
			hud.message("%s!" % seed_name, 8.0)
	var lab := RobotRules.is_robot(e) or RobotRules.is_experiment(e)   # step 223: the lab band's drops
	for d in drops:
		drop_item(at, _make_loot(d, _run_mode(), Affinity.lean_element(e.affinity), lab))
	if RobotRules.is_robot(e) and e.reward_mult > 0.0 and rng.randf() < Tuning.LAB_SCRAP_CHANCE:
		drop_item(at, {"type": "material", "item": Tuning.LAB_SCRAP, "name": "Lab Scrap", "color": Color(1.0, 0.72, 0.25)})


## Step 425: what a boss or mini-boss pays in its own dungeon: its counters, seals, first-clear loot and way out. Its uniques,
## seeds and `drops` follow in `_on_enemy_died`.
func _pay_story(e: Enemy, at: Vector3, drops: Array) -> void:
	match e.kind:
		"Custodian":
			progress.add_kill(&"custodian")   # step 249: its gantry's clearing leaves generator 3 free (Crucible)
		"Thornwarden":
			progress.add_kill(&"thornwarden")   # its room's clearing drops the Rot Key (BlightrootHollow)
		"Patient Nine":
			progress.add_kill(&"patient_nine")   # step 246: its pen's clearing drops the Override Key (Crucible)
		"Sluiceguard":
			progress.add_kill(&"sluiceguard")
			drop_item(e.global_position, {"type": "key", "item": &"spire_key", "name": "Spire Key",
				"color": Color(0.6, 0.7, 1.0)})
			hud.message("The Sluiceguard falls. Something glints where it stood.", 5.0)
		"Gloam Matriarch":
			# Step 157 (GDD 18), as the Leviathan: her kill and sac counters, an Epic or better on the
			# first clear, a Prime Heart (pay_heart), and one more roll for a burst sac.
			var gm := e as GloamMatriarch
			progress.add_kill(&"gloam_matriarch")
			if gm.sac_broken:
				progress.add_kill(&"sac_burst")
			if DungeonRun.is_first_clear(progress, BlightrootHollow.ID) and not drops.is_empty():
				drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
			var heart := pay_heart(at, &"gloam_matriarch", gm.sac_broken)
			if gm.sac_broken:
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			dungeon.open_portal()
			hud.boss = null
			hud.message("The Gloam Matriarch sinks into the mud. A portal opens." + heart, 6.0)
		"Solarch":
			# Step 329 (R4-16), as the Matriarch: the kill and mane counters, an Epic or better on the sanctum's first
			# clear, the Sun seal (the citadel's door counts three), the Sunlens, and one more roll for a broken corona.
			# (Its two uniques roll below, as every boss's.)
			var so := e as Solarch
			progress.add_kill(&"solarch")
			if DungeonRun.is_first_clear(progress, DawnSanctum.ID) and not drops.is_empty():
				drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
			if so.is_mane_broken:
				progress.add_kill(&"mane_broken")
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			drop_item(at, {"type": "material", "item": Tuning.SUN_SEAL, "name": "Sun Seal", "color": Color(1.0, 0.8, 0.35)})
			var heart := pay_heart(at, &"solarch", so.is_mane_broken)
			var sun_def := current_def().dungeon("sun")
			if sun_def != null and sun_def.seal_flag != &"":
				progress.quests_done[sun_def.seal_flag] = true
			hud.boss = null
			hud.message("The Solarch's corona gutters out. The Sun seal is yours." + heart, 6.0)
			if dungeon is DawnSanctum:
				(dungeon as DawnSanctum).grant_sunlens(player)
		"Specimen Zero":
			# Step 247 (R3-16) and 258 (R3-17), as the Matriarch: the kill and array counters, an Epic or better on
			# the Crucible's first clear, a Prime Heart (pay_heart), and one more roll for a broken array.
			# (Uniques roll below, as every boss's; records and goals read the counters and the clear.)
			var sz := e as SpecimenZero
			progress.add_kill(&"specimen_zero")
			if DungeonRun.is_first_clear(progress, AetherworksField.CRUCIBLE_ID) and not drops.is_empty():
				drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
			var heart := pay_heart(at, &"specimen_zero", sz.is_array_broken)
			if sz.is_array_broken:
				progress.add_kill(&"array_broken")
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			dungeon.open_portal()
			hud.boss = null
			hud.message("Specimen Zero collapses in its harness. A portal opens." + heart, 6.0)
		"Astrarch":
			# Step 331 (R4-20), as Specimen Zero: the kill and crown counters, the Star seal (the Starfall Sanctum's
			# `quests_done` flag, which opens the citadel's door with the other two), an Epic or better on the first clear,
			# and a Prime Heart (pay_heart; one more roll for a broken crown). Its uniques roll below.
			var ar := e as Astrarch
			progress.add_kill(&"astrarch")
			if DungeonRun.is_first_clear(progress, SkyreachField.STARFALL_ID) and not drops.is_empty():
				drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
			progress.quests_done[SkyreachField.SEAL_STARFALL] = true
			drop_item(at, {"type": "material", "item": Tuning.STAR_SEAL, "name": "Star Seal", "color": Color(1.0, 0.9, 0.6)})
			var heart := pay_heart(at, &"astrarch", ar.crown_broken)
			if ar.crown_broken:
				progress.add_kill(&"astrarch_crown")
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			dungeon.open_portal()
			hud.boss = null
			hud.message("The Astrarch falls, and the Star seal is yours. A portal opens." + heart, 6.0)
		"Zenith Sovereign":
			# Step 334 (R4-22) the kill and gem counters; step 340 (R4-24) the rewards, as the Royals': an Epic or better on
			# the citadel's first clear, a Prime Heart (pay_heart; one more roll for the crown broken, all three gems).
			# Its uniques and Blightseeds roll below. The mode chain is R4-26's.
			var zs := e as ZenithSovereign
			progress.add_kill(&"zenith_sovereign")
			announce_mode_unlock(progress.unlock_after_master(_run_mode()))   # step 341 (R4-26): the mode chain
			if progress.unlock_overload(_run_mode()):   # step 400: past Nightmare, the endless ladder
				_announce_overload()
			var crownless := zs.gems_broken() >= 3
			if crownless:
				progress.add_kill(&"sovereign_crownless")
			if DungeonRun.is_first_clear(progress, SkyreachField.CITADEL_ID) and not drops.is_empty():
				drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
			var heart := pay_heart(at, &"zenith_sovereign", crownless)
			if crownless:
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			if dungeon != null and dungeon.has_method("open_portal"):
				dungeon.open_portal()
			hud.boss = null
			hud.message("The Zenith Sovereign falls, and the orrery stills." + heart, 6.0)
		"Lunarch":
			# Step 330 (R4-18), as the Royals: its kill and disk counters, the Moon seal (the citadel reads the three),
			# an Epic or better on the first clear, and one more roll for a broken moon-disk.
			var lu := e as Lunarch
			progress.add_kill(&"lunarch")
			if lu.disk_broken:
				progress.add_kill(&"disk_broken")
			if DungeonRun.is_first_clear(progress, MoonwellSanctum.ID) and not drops.is_empty():
				drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
			progress.quests_done[SkyreachField.SEAL_MOONWELL] = true
			drop_item(at, {"type": "material", "item": Tuning.MOON_SEAL, "name": "Moon Seal",
				"color": Color(0.7, 0.8, 1.0)})
			var heart := pay_heart(at, &"lunarch", lu.disk_broken)
			if lu.disk_broken:
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			dungeon.open_portal()
			hud.boss = null
			hud.message("The Lunarch folds its wings and fades. The Moon Seal is yours. A portal opens." + heart, 6.0)
		"Lode Warden":   # step 435: the Deep's own stand pays the glass, the chest and the way up (DeepDungeon._win)
			progress.add_kill(&"lode_warden")
			if (e as LodeWarden).lamps < LodeWarden.LAMPS:
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			if (e as LodeWarden).lamps <= 0:
				progress.add_kill(&"lode_lamps")
			hud.boss = null
			hud.message("The Lode Warden is down, and the lamps it ate burn again.", 6.0)
		"Wickgulper":   # step 474: the glass, the chests and the way up are the Deep's (DeepDungeon._win), the Fault Key _on_deep_held's
			progress.add_kill(&"wickgulper")
			if (e as Wickgulper).lure_broken:
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			hud.boss = null
			hud.message("The Wickgulper is down, and every light it ate gets out.", 6.0)
		"Spire Leviathan":
			progress.add_kill(&"spire_leviathan")
			if (e as SpireLeviathan).crown_broken:
				progress.add_kill(&"crown_broken")
			if _disk_base >= 0 and int(progress.kills.get(&"disk_used", 0)) == _disk_base:
				progress.add_kill(&"leviathan_no_disk")
			# The first clear always gives an Epic or better, plus a Prime of the weapon you hold.
			if DungeonRun.is_first_clear(progress, DrownedSpire.ID):
				if not drops.is_empty():
					drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
				var pl := SliceContent.first_prime(progress)
				drop_item(at, {"type": "gear", "item": pl, "name": pl.full_name(),
					"color": Color(1.0, 0.85, 0.3)})
			var heart := pay_heart(at, &"spire_leviathan", (e as SpireLeviathan).crown_broken)
			# Its crown broken (GDD 18): one more roll.
			if (e as SpireLeviathan).crown_broken:
				drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
			dungeon.open_portal()
			hud.boss = null
			hud.message("The Spire Leviathan sinks into the dark water. A portal opens." + heart, 6.0)


## Drops a main boss's Prime Heart if this kill earns one (`Materials.heart_due`); otherwise returns what its message adds.
func pay_heart(at: Vector3, boss: StringName, part_broken: bool) -> String:
	if not Materials.heart_due(progress, boss, part_broken):
		return Materials.no_heart_text(boss)
	drop_item(at, Materials.heart_drop())
	return ""


## Step 425 (GDD 11): the same boss as an Aether Fault's Warden: its counters and cores, one more roll for its broken part, and
## the way home. Nothing of its own dungeon's story.
func _pay_warden(e: Enemy, at: Vector3, drops: Array) -> void:
	var w := (dungeon as FaultDungeon).warden()
	var key := BossUniques.boss_for_kind(e.kind)
	# Step 452: a Knellborn met first in a weekly Fault still has to be felled on its own floor (its echo, The Whole Bell, your own Faults).
	var counts := not e is Knellborn or int(progress.kills.get(key, 0)) > 0
	if counts:
		progress.add_kill(key)
	var broken: bool = e.get(w.part) == true
	var heart := ""
	if e is Knellborn:
		for i in 2 if broken else 1:
			drop_item(at, UnderTrip.shard(e.level))
	else:
		heart = pay_heart(at, key, broken)
	if broken:
		if counts:
			progress.add_kill(w.counter)
		drops.append_array(loot.roll_drops(rng, "chest", e.level, _run_mode(), e.overload).slice(0, 1))
	dungeon.open_portal()
	hud.boss = null
	hud.message("%s A portal opens.%s" % [w.falls, heart], 6.0)


## Shards split into a few crystals; gold is one coin pile. A `spill` (an event's pay, step 721) is a heap you can see: more
## crystals the more plain kills it is worth, and coins instead of one pile.
func _drop_currency(at: Vector3, shards: int, gold: int, spill := false) -> void:
	@warning_ignore("integer_division")
	var pieces := clampi(shards / 6 + 1, 1, 6)
	if spill and shards >= 6:
		var kills := shards / float(Tuning.ENEMY_SHARDS_PER_LEVEL * maxi(1, field_level() if is_instance_valid(field) else progress.level))
		pieces = clampi(maxi(pieces if shards < 36 else 3, roundi(kills * 4.0)), 1, 12)
	for i in pieces:
		@warning_ignore("integer_division")
		var n := shards / pieces + (1 if i < shards % pieces else 0)
		Pickup.spawn(self, at, Pickup.Kind.SHARDS, n, {}, func(p): return _collect_shards(p, n), rng)
	@warning_ignore("integer_division")
	var coins := clampi(gold / 7, 1, 9) if spill else 1
	for i in coins if gold > 0 else 0:
		@warning_ignore("integer_division")
		var g := gold / coins + (1 if i < gold % coins else 0)
		Pickup.spawn(self, at, Pickup.Kind.GOLD, g, {}, func(p): return _collect_gold(p, g), rng)


## Step 413 (GDD 20): glowmoss, the Glimmerwick's food. Region 1 gives it, once you have been down the Deep.
func _drop_moss(at: Vector3, n: int) -> void:
	if n <= 0 or not progress.deep_open or region != SaltmereFlats.ID:
		return
	Pickup.spawn(self, at, Pickup.Kind.MOSS, n, {}, func(_p): return _collect_moss(n), rng)


func _collect_moss(n: int) -> bool:
	var got := DeepChart.gather(progress, n)
	hud.message("+%d glowmoss (%d of %d)" % [got, progress.deep_moss, DeepShop.moss_cap(progress)] if got > 0
		else "Your moss pack is full (%d). Marrow sells a bigger one." % progress.deep_moss, 3.0)
	return true


func _collect_gold(p: PlayerController, n: int) -> bool:
	p.progress.gold += n
	return true


func _collect_shards(p: PlayerController, n: int) -> bool:
	p.progress.shards_carried += n
	return true


## A drop roll made into an item, with the armor this save and region can give (ArmorPool, step 510).
func _make_loot(d: Dictionary, m: Enums.Mode, lean: Enums.Element = Enums.Element.NEUTRAL, lab := false, want := "", family := "") -> Dictionary:
	return LootFactory.make(rng, d, m, lean, lab, ArmorPool.weights(progress, current_def()), want, family)


## What a chest's pieces must be: "gear" for an event's prize and the gate's (they promise a piece of gear), else anything.
static func chest_kind(chest: Chest) -> Array[String]:
	var table := String(chest.loot_table)
	if chest is GateChest:
		match (chest as GateChest).pick:
			"armor": return ["armor", ""]
			"weapon": return ["weapon", ""]
			"family": return ["weapon", (chest as GateChest).pick_family]
	return ["gear" if table in ["event", "event_rich", "wayside_tall"] or table.begins_with("gate") else "", ""]


## Drops an item (from LootFactory.make, or a key / material) on the floor.
func drop_item(at: Vector3, item: Dictionary) -> Pickup:
	return Pickup.spawn(self, at, Pickup.Kind.ITEM, 1, item, func(p): return _collect_item(p, item), rng)


func _collect_item(p: PlayerController, item: Dictionary) -> bool:
	var inv := p.progress.inventory
	match item.type:
		"gear":
			if LootFilter.matches(p.progress, item.item):
				hud.message(LootFilter.hud_line(item.item, LootFilter.salvage(p.progress, item.item, rng)), 4.0)
				return true
			if not inv.add_loot(item.item):
				hud.message("Bag full! (%d / %d) Sell something at camp." % [inv.gear.size(), inv.capacity], 3.0, true)
				return false
			var g: GearItem = item.item
			hud.message("Picked up %s  [%d chip slots%s]" % [g.full_name(), g.chip_slots, SocketMods.pickup_text(g)], 6.0)
		"chip":
			inv.add_chip(item.item)
			hud.message("Picked up %s" % item.name, 5.0)
		"disk":
			inv.add_disk(item.item)
			hud.message("Picked up %s" % item.name, 4.0)
		"key":
			if is_instance_valid(dungeon):
				dungeon.run.add_key(item.item)
			hud.message("Got the %s!" % item.name, 5.0)
		"bell_shard":
			UnderTrip.take_shard(self, p, item)
		"material":
			inv.add_material(item.item)
			hud.message(Materials.pickup_text(p.progress, item.item, item.name), 6.0)
	return true


# --- The Long Wager (step 397, GDD 23) ----------------------------------------------------------

var wager: WagerArena


func in_wager() -> bool:
	return is_instance_valid(wager)


## Into the arena from the camp's table. The camp waits out of the tree, as on any trip; a run parked by
## a Gate Disk keeps waiting too. Returns false when it isn't open to this player on this mode.
func enter_wager(p: PlayerController, m: Enums.Mode) -> bool:
	if region != &"" or in_wager() or not progress.wager_open() or not progress.mode_unlocked(m):
		return false
	if menu.is_open():
		menu.close()
	if camp.is_inside_tree():
		remove_child(camp)
	if music:
		music.stop()
	_clear_loose()
	region = &"wager"
	wager = WagerArena.new()
	wager.run = WagerRun.new(m)
	wager.player = p
	wager.position = WagerArena.CENTER
	wager.enemy_spawned.connect(_track_enemy)
	wager.said.connect(func(text, seconds): hud.message(text, seconds, true))
	wager.wave_started.connect(_on_wager_wave)
	wager.wave_cleared.connect(_on_wager_cleared)
	add_child(wager)
	wager.table.used.connect(func(pc):
		if not menu.is_open() and not pc.is_dead() and wager.run.state == WagerRun.State.BREAK:
			GameMenus.open_wager_break(menu, pc, self))
	hud.minimap.rects = wager.map_rects()
	_place(p, WagerArena.CENTER + WagerArena.ARRIVAL)
	_frame_map()
	rig.frame_room(WagerArena.CENTER, Vector2.ONE * WagerArena.HALF * 2.0, Tuning.WAGER_FRAME)
	wager.begin()
	return true


func push_wager(id: StringName) -> void:
	if in_wager():
		wager.push(id)


func _on_wager_wave(n: int) -> void:
	progress.wager_pending = {}   # from here the pot is at risk: the save must not hold it
	autosave()
	_stinger(&"ambush")
	_brief_banner("Wave %d" % n)


func _on_wager_cleared(paid: int) -> void:
	var run := wager.run
	progress.wager_best[run.mode] = maxi(progress.wager_best[run.mode], run.cleared)
	progress.wager_pending = run.pending()
	autosave()
	_stinger(&"cleared")
	_brief_banner("Wave %d cleared" % run.wave)
	hud.message("+%s marks. The pot holds %s. Go to the table to push on or cash out." % [WagerRun.marks(paid),
		WagerRun.marks(run.pot)], 8.0, true)


func _brief_banner(text: String) -> void:
	hud.banner(text)
	get_tree().create_timer(2.0, false).timeout.connect(func(): if hud._center.text == text: hud.banner(""))


func cash_out_wager() -> void:
	if not in_wager():
		return
	var paid := wager.run.cash_out()
	if paid <= 0:
		return
	progress.wagermarks += paid
	progress.wager_pending = {}
	_stinger(&"cleared")
	_leave_wager("You cash out after wave %d with %s Wagermarks." % [wager.run.wave, WagerRun.marks(paid)])


## Knocked out inside: the pot is gone, but no shards are. (At a break it is paid: a last bolt can't take it.)
func _fall_in_wager() -> void:
	var lost := wager.run.pot
	var paid := wager.run.fall()
	progress.wagermarks += paid
	progress.wager_pending = {}
	var line := "You wake in camp. The pot of %s marks is lost." % WagerRun.marks(lost)
	if paid > 0:
		line = "You wake in camp with the pot: %s Wagermarks." % WagerRun.marks(paid)
	elif lost == 0:
		line = "You wake in camp. The pot was still empty."
	hud.banner("Knocked out on wave %d" % wager.run.wave if paid > 0 or lost == 0
		else "Knocked out on wave %d\n%s marks lost" % [wager.run.wave, WagerRun.marks(lost)])
	get_tree().create_timer(RESPAWN_DELAY, false).timeout.connect(func():
		_respawning = false
		hud.banner("")
		player.revive()
		_leave_wager(line))


## Back to camp by any way out.
func _leave_wager(line: String) -> void:
	wager.release()
	_leave_place(line)


## Back to camp from a place the camp itself opens (the Wager's arena, an Aether Fault): no field, no parked run.
func _leave_place(line: String) -> void:
	ScreenTransition.run(self, player, "Frontier Camp", func():
		var place: Node3D = wager if in_wager() else (dungeon if in_fault() or in_deep() else null)
		if place == null:
			return
		if place == dungeon:
			dungeon.run.abandon()
		DeepShop.unequip(progress)
		remove_child(place)
		place.queue_free()
		wager = null
		dungeon = null
		_clear_loose()
		region = &""
		zone = "camp"
		if not camp.is_inside_tree():
			add_child(camp)
		if music:
			music.play(MusicPlayer.CAMP)
		hud.minimap.rects = FrontierCamp.map_rects()
		_frame_map()
		hud.boss = null
		_place(player, CAMP_SPAWN)
		autosave()
		hud.message(line, 8.0))


# --- The opening (step 455; docs/PLAN-first-ten.md) ---------------------------------------------------

## The first minutes of a new game, while they play (null once you have reached the camp).
var opening: Opening
var later_cards: LaterCards


func in_dell() -> bool:
	return is_instance_valid(opening)


## A new game starts in Firstlight Dell: the camp waits out of the tree, and nothing is saved until you reach it.
func enter_dell() -> void:
	if camp.is_inside_tree():
		remove_child(camp)
	if music:
		music.stop()
	region = FirstlightDell.ID
	var dell := FirstlightDell.new()
	field = dell
	opening = Opening.new()
	opening.menu = menu
	add_child(dell)
	add_child(opening)
	hud.minimap.rects = dell.map_rects
	_place(player, dell.arrival_point())
	_frame_map()
	opening.road_reached.connect(leave_dell)
	opening.start(rig, player, hud, dell)
	if use_save:   # step 488: notes for the watch test, in a file on this computer
		var notes := FirstTenLog.new()
		add_child(notes)
		notes.start(self)


## Down the road (or skipped): the camp, with the first core and board on, and the game's first save.
func leave_dell() -> void:
	if menu.is_open():
		menu.close()
	ScreenTransition.run(self, player, "Frontier Camp", func():
		if not in_dell():
			return
		opening.queue_free()
		opening = null
		remove_child(field)
		field.queue_free()
		field = null
		_clear_loose()
		WorldLook.leave_dell(_sun)
		region = &""
		zone = "camp"
		add_child(camp)
		if music:
			music.play(MusicPlayer.CAMP)
		hud.minimap.rects = FrontierCamp.map_rects()
		_frame_map()
		rig.set_process(true)
		player.visible = true
		player.set_physics_process(true)
		hud.visible = true
		Opening.grant_armor(progress)
		player.recompute_stats(true)
		player.revive()
		_place(player, CAMP_SPAWN)
		_first_arrival()
		GameSettings.set_value("opening_seen", true)
		if use_save:
			GameSettings.save_to()
		autosave())


## A new creature's first moment in camp, by the road or straight there (bots, tools).
func _first_arrival() -> void:
	progress.quests_done[Goals.FIRST_CAMP] = true
	hud.message("Welcome to the Frontier Camp. The lit portal ahead leads to Saltmere Flats.", 8.0)


## Nobody is lost here: you wake where the star did.
func _fall_in_dell() -> void:
	opening.lessons.fallen()
	hud.banner("Not yet.")
	get_tree().create_timer(RESPAWN_DELAY, false).timeout.connect(func():
		_respawning = false
		hud.banner("")
		player.revive()
		if in_dell():
			_place(player, (field as FirstlightDell).arrival_point()))


# --- Aether Faults (step 401; GDD 11) ---------------------------------------------------------

## For tests and tools: the next Fault is drawn from this seed (0 = a fresh one).
var forced_fault_seed := 0
## And its Warden is this FaultWardens row (&"" = drawn).
var forced_warden := &""


func in_fault() -> bool:
	return is_instance_valid(dungeon) and dungeon is FaultDungeon


## Into a Fault of tier `tier` from the camp's gate, as the Wager: the camp waits out of the tree and a run parked by a
## Gate Disk keeps waiting. The key is never spent, so leaving or quitting costs only the run.
## `week`: the weekly Fault of that week (step 439), the same for everyone, so drawn from every dungeon.
func enter_fault(p: PlayerController, tier: int, week: int = FaultWeekly.NONE) -> bool:
	var weekly := week != FaultWeekly.NONE
	var from := FaultWeekly.sources() if weekly else FaultRooms.open_for(progress)
	if region != &"" or in_fault() or tier < 1 or tier > FaultRun.key_of(progress) or from.is_empty():
		return false
	if menu.is_open():
		menu.close()
	if camp.is_inside_tree():
		remove_child(camp)
	if music:
		music.stop()
	_clear_loose()
	region = &"fault"
	_disk_base = -1
	var f := FaultDungeon.new()
	if weekly:
		f.prepare(tier, FaultWeekly.seed_of(week), from, FaultWardens.all(), week)
	else:
		f.prepare(tier, forced_fault_seed if forced_fault_seed != 0 else rng.randi(), from,
			[forced_warden] as Array[StringName] if forced_warden != &"" else FaultWardens.pool(from + FaultWardens.felled(progress), progress.fault_warden))
	progress.fault_warden = f.plan.warden
	f.entry_level = Difficulty.entry_level(progress.level, f.mode)
	dungeon = f
	add_child(f)
	f.room_sealed.connect(_on_room_sealed)
	f.room_cleared.connect(_on_room_cleared)
	f.enemy_spawned.connect(_track_enemy)
	f.portal_used.connect(_on_portal_used)
	f.exit_requested.connect(ask_leave_fault)
	f.meter_changed.connect(_on_fault_meter)
	f.closed.connect(_on_fault_closed)
	f.said.connect(func(text): hud.message(text, 7.0, true))
	f.run_started.connect(func(): hud.message("The clock is running. Clear rooms to fill the meter and wake the Warden: %s." % f.warden().title, 6.0))
	for r in f.rooms:
		r.wave_started.connect(_on_wave_started)
	hud.minimap.rects = f.map_rects
	hud.minimap.start_trip(f.layout.bounds())
	hud.minimap.event_marks = []
	hud.siege = null
	hud.boss = null
	_place(p, f.arrival_point())
	_frame_map()
	f.exit_door.disarm()
	Sfx.play("void_pass", p.global_position, 0.0, 1.0, true)
	return true


func _on_fault_meter(full: bool) -> void:
	if full:
		hud.message("The meter is full. The Warden's gate opens to the north!", 7.0, true)
	else:
		hud.message("Room cleared. The meter stands at %d%%." % roundi((dungeon as FaultDungeon).fault.meter() * 100.0), 5.0)


## The Warden fell: the key and the records are written at once (nothing after this can lose them), and tiers gained
## pay a chest's worth of loot each.
func _on_fault_closed(tiers: int) -> void:
	var f := dungeon as FaultDungeon
	var best := f.fault.settle(progress, rng)
	for i in tiers:
		for d in loot.roll_drops(rng, "chest", dungeon_level_here(f), f.mode, f.overload):
			drop_item(f.portal.global_position + Vector3(2.0 * (i - 1), 0, 2.0), _make_loot(d, f.mode))
	autosave()
	_stinger(&"cleared")
	hud.banner("Fault closed\n%s" % ("Out of time" if tiers == 0 else "Your key: tier %d" % FaultRun.key_of(progress)))
	# Written now: the Fault may be left, and gone, before it is said (step 596).
	var line := _fault_line() + (" New best!" if best else (" Your best this week: the Fault gate has its code to share." if f.fault.week_best else ""))
	var here := f.get_instance_id()
	get_tree().create_timer(5.0, false).timeout.connect(func():
		hud.banner("")
		if in_fault() and dungeon.get_instance_id() == here:
			hud.message(line, 10.0, true))


## The level a Fault's enemies stand at.
func dungeon_level_here(d: DungeonBase) -> int:
	return Difficulty.enemy_level(d.zone_min, d.zone_max, d.entry_level, d.mode)


func _fault_line() -> String:
	var f := (dungeon as FaultDungeon).fault
	if f.climbed > 0:
		return "Tier %d closed in %s: your key climbs %d, to tier %d." % [f.tier, FaultRun.clock(f.used()), f.climbed,
			FaultRun.key_of(progress)] + f.chase_text()
	if f.gained > 0:
		return "Tier %d closed in %s. Your key is already past it, at tier %d." % [f.tier, FaultRun.clock(f.used()),
			FaultRun.key_of(progress)] + f.chase_text()
	return "Tier %d closed, past the clock: your key stays at tier %d." % [f.tier, FaultRun.key_of(progress)]


## Walking out early, by the door or the menu.
func ask_leave_fault(p: PlayerController) -> void:
	if not in_fault() or menu.is_open() or p.is_dead():
		return
	menu.footer = Callable()
	menu.ask("Leave the Fault?", "The run ends here. Your key keeps its tier, and you keep what you picked up.",
		"Yes, leave", "No, stay", func():
			if in_fault() and not player.is_dead():
				_leave_place("You leave the Fault. Your key stays at tier %d." % FaultRun.key_of(progress)))


## A fall costs time, more each time, and nothing else: back to the last room you cleared.
func _fall_in_fault() -> void:
	var cost := (dungeon as FaultDungeon).fault.fall()
	hud.banner("Knocked out!" + ("\n%d seconds lost" % roundi(cost) if cost > 0.0 else ""))
	get_tree().create_timer(RESPAWN_DELAY, false).timeout.connect(func(): _respawn(true))


# --- The Lantern Deep (step 404; GDD 20) ---------------------------------------------------------

var _deep_look := &""      # the biome whose air is up (DeepBiome), none out of the Deep
## Tools: the seed of the next trip (0: your first is the hand-made cave, the rest are rolled).
var forced_deep_seed := 0


func in_deep() -> bool:
	return is_instance_valid(dungeon) and dungeon is DeepDungeon


## The Spire's shaft: going down ends the Spire run as its portal does (loot swept up, the clear written).
func ask_descend(p: PlayerController) -> void:
	if menu.is_open() or p.is_dead() or not is_instance_valid(dungeon) or dungeon.portal == null:
		return
	if not progress.deep_held.is_empty() or progress.deep_best > 0:      # step 413: you have a chart to choose from
		GameMenus.open_chart(menu, p, self, 0, _leave_spire_downward)
		return
	menu.footer = Callable()
	menu.ask("Climb down into the Lantern Deep?", "The Spire counts as cleared, and what still lies here comes with you. Below is an old mine, and the dark in it hurts: stay by the Glimmerwick's lamp. Afterwards the Realm Portal in camp takes you back down.",
		"Yes, go down", "Not yet", func():
			if not is_instance_valid(dungeon) or player.is_dead():
				return
			ScreenTransition.run(self, player, DeepDungeon.NAME, func():
				_leave_spire_downward()
				enter_deep(player)))


## The Spire's clear, on the way down its shaft: loot swept up, the record written, and through the camp.
func _leave_spire_downward() -> void:
	var left := Pickup.sweep(get_children(), player, dungeon.layout.bounds())
	_finish_dungeon()
	hud.banner("")
	if not left.is_empty():
		hud.message("Bag full: left behind %s." % ", ".join(left), 8.0, true)
	go_to_hub(player)


## A trip to a cave on the chart (step 413): feeds the beetle, then goes. `from`: the cave you have just held, or 0 from
## camp. `before` runs first (the Spire's clear, coming down its shaft).
func travel_deep(id: int, from := 0, before := Callable()) -> bool:
	if DeepChart.blocker(progress, id, from) != "" or player.is_dead() or (from != 0) != in_deep():
		return false
	if from != 0 and not (dungeon as DeepDungeon).done:
		return false
	menu.close()
	ScreenTransition.run(self, player, DeepDungeon.NAME, func():
		if player.is_dead() or not DeepChart.pay(progress, id, from):
			return
		if before.is_valid():
			before.call()
		var line := _go_on() if from != 0 else ""
		enter_deep(player, id)
		if line != "":
			hud.message(line, 6.0))
	return true


## Leaves a held cave for the next: what lies there comes along and its deepglass is safe. Returns the line to say.
func _go_on() -> String:
	var left := Pickup.sweep(get_children(), player, dungeon.layout.bounds())
	var d := dungeon as DeepDungeon
	var kept := d.glass
	d.glass = 0
	progress.deepglass += kept
	d.run.abandon()
	remove_child(d)
	d.queue_free()
	dungeon = null
	region = &""
	return "%d deepglass sent up the line.%s" % [kept, "" if left.is_empty() else " Bag full: left behind %s." % ", ".join(left)]


## Down into the Deep from camp, as into a Fault: the camp waits out of the tree. `id`: the cave on the chart.
func enter_deep(p: PlayerController, id := DeepChart.FIRST) -> bool:
	if region != &"" or in_deep() or in_fault() or in_wager():
		return false
	if menu.is_open():
		menu.close()
	if camp.is_inside_tree():
		remove_child(camp)
	if music:
		music.stop()
	_clear_loose()
	region = &"deep"
	_disk_base = -1
	if not progress.deep_open:
		progress.deep_open = true
		DeepChart.gather(progress, Tuning.DEEP_MOSS.start)
	var on_chart: Dictionary = DeepChart.of(progress)[id]
	var d := DeepDungeon.new()
	d.cave = id
	d.prepare(on_chart.depth, mode, forced_deep_seed if forced_deep_seed != 0 else DeepChart.cave_seed(progress, id),
		id == DeepChart.FIRST and forced_deep_seed == 0, on_chart.kind, DeepBiome.at(on_chart.depth, progress.deep_seed))
	d.entry_level = Difficulty.entry_level(progress.level, mode)
	dungeon = d
	add_child(d)
	d.apply_ranks(progress)
	DeepShop.equip(progress)
	d.marrow.used.connect(_on_marrow)
	d.room_sealed.connect(_on_room_sealed)
	d.room_cleared.connect(_on_room_cleared)
	d.enemy_spawned.connect(_track_enemy)
	d.chest_opened.connect(_on_chest_opened)
	d.portal_used.connect(_on_portal_used)
	d.exit_requested.connect(ask_leave_deep)
	d.said.connect(func(text): hud.message(text, 6.0))
	d.glass_found.connect(func(n, total): hud.message("+%d deepglass (%d this trip)" % [n, total], 3.0))
	d.finished.connect(_on_deep_held)
	d.onward_requested.connect(func(q: PlayerController):
		if not menu.is_open() and not q.is_dead():
			GameMenus.open_chart(menu, q, self, d.cave))
	d.run_started.connect(func(): hud.message("The Glimmerwick sets off. Keep to its light: the dark here is the Hush, and it hurts.", 7.0, true))
	for r in d.rooms + d.triggers:
		r.wave_started.connect(_on_wave_started)
	hud.minimap.rects = d.map_rects
	hud.minimap.start_trip(d.layout.bounds())
	hud.minimap.event_marks = []
	hud.siege = null
	hud.boss = null
	_place(p, d.arrival_point())
	_frame_map()
	d.exit_door.disarm()
	Sfx.play("void_pass", p.global_position, 0.0, 0.9, true)
	return true


func _on_marrow(p: PlayerController) -> void:
	if menu.is_open() or p.is_dead():
		return
	var gift := DeepShop.meet(progress)
	if gift:
		autosave()
	GameMenus.open_marrow(menu, p, self, gift)


## After a purchase: the trip you are on feels it at once, and it is saved.
func deep_bought(upgrade: bool) -> void:
	if in_deep() and upgrade:
		(dungeon as DeepDungeon).apply_ranks(progress, true)
	autosave()


## The level the Deep's enemies stand at (and its chests roll at).
func deep_level() -> int:
	var d := dungeon as DeepDungeon
	return Difficulty.enemy_level(d.zone_min, d.zone_max,
		progress.level if d.mode == Enums.Mode.NORMAL else d.entry_level, d.mode)


func _on_deep_held() -> void:
	var d := dungeon as DeepDungeon
	var fresh := DeepChart.hold(progress, d.cave)
	progress.deep_dry += 1   # step 676: this trip counts until a piece of Deep gear drops
	var deepest := DeepChart.record(progress, d.cave, player.form.display_name, player.weapon_item.display_name() if player.weapon_item != null else "bare claws")
	var key := ""
	if d.kind == DeepChart.COLOSSUS:      # step 474; before the save, and on every win: it only ever raises yours
		var tier := FaultRun.colossus_key(d.depth, d.mode)
		if tier > 0 and FaultRun.give_key(progress, tier):
			key = " Your Fault Key is tier %d now." % tier
	autosave()
	_stinger(&"cleared")
	if d.hall != null:
		_brief_banner("The great lamps are home")
		hud.message("The Lode Warden is down, and the tunnel goes on past any map Marrow has. Climb out here, or feed the Glimmerwick and go on. Past the lamps the Hush still hurts, at half strength.", 9.0, true)
		return
	_brief_banner("A great lamp is lit" if d.kind == DeepChart.LAMP else "The lampstead is lit")
	if deepest:
		hud.message("Depth %d: no lampstead this deep has been lit before. Climb out here, or feed the Glimmerwick and go on. Past the lamps the Hush still hurts, at half strength.%s" % [d.depth, key], 9.0, true)
		return
	hud.message("%s Climb out here, or feed the Glimmerwick and go on. Past the lamps the Hush still hurts, at half strength.%s" % [
		"The Glimmerwick can start from this lamp from now on." if fresh and d.kind == DeepChart.LAMP else "You held the light.", key], 9.0, true)


## Step 676 (DeepGear): gear found only down here, and this is the one place that makes it. `source`: a key of DEEP_GEAR_DROP.odds.
func _deep_find(source: StringName, at: Vector3) -> GearItem:
	if not in_deep():
		return null
	var d := dungeon as DeepDungeon
	if rng.randf() >= DeepGear.chance(source, d.depth, progress.deep_dry):
		return null
	var g := DeepGear.make(rng, DeepGear.pick(rng, progress), DeepGear.roll_drop(rng, loot, deep_level(), _run_mode(), d.overload))
	progress.deep_dry = 0
	drop_item(at, {"type": "gear", "item": g, "name": g.full_name(), "color": LootFactory.RARITY_COLORS[g.rarity]})
	hud.message("Something only the Lantern Deep gives: %s!" % g.base_name(), 7.0, true)
	return g


## Step 735 (BossMythics): a boss's own Mythic gear, rare, on Hard and up, and this is the one place that makes it.
func _boss_mythic(boss: StringName, e: Enemy, at: Vector3) -> GearItem:
	var id := BossMythics.roll(rng, progress, boss, _run_mode(), FaultWardens.part_broken(e), in_fault())
	if id == &"":
		return null
	var g := BossMythics.make(rng, id, BossMythics.roll_drop(rng, e.level, _run_mode(), e.overload))
	drop_item(at, {"type": "gear", "item": g, "name": g.full_name(), "color": LootFactory.RARITY_COLORS[g.rarity]})
	hud.message("Only the %s gives this: %s! %s: %s" % [e.kind, g.base_name(), g.perk_name(), g.perk_text()], 12.0, true)
	return g


## Step 741: the pieces of this boss you beat it with rise to the mode's best grade, now or once you can use them at it.
func _take_home(boss: StringName, e: Enemy) -> void:
	BossMythics.owe(progress, boss, _run_mode(), e.overload)
	player.myth.settle()
	for g: GearItem in BossMythics.worn(progress):
		if BossMythics.ROWS[g.perk].boss == boss and progress.mythic_rises.has(g.perk):
			hud.message("%s is owed %s: it rises as soon as you can use it. It %s." % [BossMythics.piece_name(g.perk),
				Enums.GRADE_NAMES[int(progress.mythic_rises[g.perk])], Equipment.blocker(BossMythics._base(g, int(g.grade()) + 1), progress)], 9.0)


## What a kill down here may leave. The Lode Warden's light bearers pay nothing and keep coming, so one a fight is rolled for.
func _deep_kill(e: Enemy, at: Vector3) -> void:
	if not in_deep():
		return
	var d := dungeon as DeepDungeon
	if e.reward_mult <= 0.0:
		if d.hall != null and e.kind == Tuning.LW_BEARER_KIND and not d.bearer_rolled:
			d.bearer_rolled = true
			_deep_find(&"bearer", at)
	elif e is LodeWarden:
		_deep_find(&"warden", at)
	elif e is Wickgulper:
		_deep_find(&"colossus", at)
	elif e.variant >= Enums.Variant.ELITE:
		_deep_find(&"super" if e.variant >= Enums.Variant.SUPER_ELITE else &"elite", at)


## Banks a share of the trip's deepglass (`_leave_place` then saves). Returns the line to say in camp. Pays once a trip.
func _bank_deep(share: float) -> String:
	var d := dungeon as DeepDungeon
	var kept := floori(d.glass * share)
	var lost := d.glass - kept
	d.glass = 0
	progress.deepglass += kept
	return "Back in camp with %d deepglass%s. You hold %d." % [kept, "" if lost == 0 else " (%d lost to the dark)" % lost,
		progress.deepglass]


func _deep_share() -> float:
	return 1.0 if (dungeon as DeepDungeon).done else Tuning.DEEP_LOST_KEEP


func ask_leave_deep(p: PlayerController) -> void:
	if not in_deep() or menu.is_open() or p.is_dead():
		return
	menu.footer = Callable()
	menu.ask("Leave the Lantern Deep?", "The lampstead is held: you keep all the deepglass from this trip." if _deep_share() >= 1.0
			else "The trip ends here, and you keep half the deepglass from it.",
		"Yes, climb out", "No, stay", func():
			if in_deep() and not player.is_dead():
				_leave_place(_bank_deep(_deep_share())))


## Knocked out below: the beetle carries you home with half the deepglass (all of it once the lampstead is held).
func _fall_in_deep() -> void:
	var line := _bank_deep(_deep_share())
	hud.banner("Knocked out!\nThe Glimmerwick carries you home")
	get_tree().create_timer(RESPAWN_DELAY, false).timeout.connect(func():
		_respawning = false
		hud.banner("")
		player.revive()
		_leave_place(line))


# --- Knock-out --------------------------------------------------------------------------------

func _on_player_died(_who: Combatant) -> void:
	if _respawning:
		return
	_respawning = true
	player.statuses.active.clear()
	if in_dell():
		_fall_in_dell()
		return
	if director != null and director.on_knocked_out():   # step 545: One Life, or the run is already decided
		return
	if in_wager():
		_fall_in_wager()
		return
	if in_fault():
		_fall_in_fault()
		return
	if in_deep():
		_fall_in_deep()
		return
	var lost := Shardkeeper.ko_loss(progress.shards_carried)
	progress.shards_carried -= lost
	var to_shrine := false
	if is_instance_valid(dungeon):
		var cp := dungeon.run.ko_checkpoint(dungeon.in_boss_arena(player.global_position))
		to_shrine = cp != &"camp"
		if to_shrine:
			dungeon.run.checkpoint = cp
	hud.banner("Knocked out!  Lost %d shards.\n%s" % [lost,
		"Back to the shrine..." if to_shrine else ("Back to camp." + lamps_lost_line())])
	get_tree().create_timer(RESPAWN_DELAY, false).timeout.connect(func(): _respawn(to_shrine))


func _respawn(to_shrine: bool) -> void:
	_respawning = false
	hud.banner("")
	player.revive()
	hud.boss = null
	if to_shrine:
		dungeon.reset_unfinished_rooms()
		player.global_position = dungeon.checkpoint_position()
		player.velocity = Vector3.ZERO
		player.snap_visual()
		rig.clear_frame()
		rig.global_position = player.global_position
		_snap_zone()
	else:
		go_to_hub(player)


# --- Look -------------------------------------------------------------------------------------

func _build_environment() -> void:
	var look := WorldLook.build(self)
	_env = look.env
	_sun = look.sun


# --- Zones: camp, field, dungeon ----------------------------------------------------------------

## The approved looks live in WorldLook (shared with the title screen).
const OUTDOOR_LOOK := WorldLook.OUTDOOR_LOOK
const DUNGEON_LOOK := WorldLook.DUNGEON_LOOK


## The ground under a point, for footsteps (step 19): the camp's alloy deck, the field's and
## dungeon's own answer.
func surface_at(p: Vector3) -> String:
	match zone_at(p):
		"camp":
			return "metal"
		"dungeon":
			return dungeon.surface_at(p) if is_instance_valid(dungeon) else "stone"
	if in_ordeal():
		return "stone"
	return field.surface_at(p) if is_instance_valid(field) else "grass"


func zone_at(p: Vector3) -> String:
	if region == &"":
		return "camp"
	if in_wager() or in_fault() or in_deep():
		return "dungeon"   # its light, its sound, its score
	# The Spire lies far north of the field: anything north of halfway between them is the Spire.
	if p.z < (DrownedSpire.ENTRANCE_Z + SaltmereFlats.TOP_Z) * 0.5:
		return "dungeon"
	return "field"


## Tracks which area the player is in: area banners on the way in, and the light eases between
## the open sky and the Spire's gloom.
func _update_zone(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var z := zone_at(player.global_position)
	# A Distorted run's curses hold only inside its dungeon (GDD 22): every way out lifts them.
	player.distortion = dungeon.distortion if z == "dungeon" and is_instance_valid(dungeon) else null
	player.in_dungeon = z == "dungeon"
	if z != zone:
		if z == "field" and zone == "dungeon":
			hud.message("Back out under the open sky: %s." % SaltmereFlats.NAME, 4.0)
		zone = z
		_frame_map()
	outdoor = move_toward(outdoor, 0.0 if z == "dungeon" else 1.0, delta * 0.8)
	apply_look(outdoor)
	Sfx.set_indoor(1.0 - outdoor)   # footsteps and hits ring off the Spire's stone
	var def := RegionDef.by_id(region)   # null in camp, the Wager, a Fault and the Deep: their ambience is the Spire's, their score their own
	var own_sound: Dictionary = def.sound_for(dungeon_key) if def != null else {}
	if ambience:
		ambience.set_area(AmbiencePlayer.area_of(z, own_sound))
	if score:
		score.set_area(ScorePlayer.area_of(z, own_sound, region))
		_score_clock -= delta
		if _score_clock <= 0.0:   # read the fight twice a second
			_score_clock = 0.5
			score.sense(ScorePlayer.state_of(ScorePlayer.entries(get_tree().get_nodes_in_group("enemies"), player.global_position)))


## Blends the environment between the Spire's look (0) and outdoors (1).
func apply_look(t: float) -> void:
	if in_dell():
		WorldLook.apply_dell(_env, _sun, opening.light)
		return
	if in_deep():
		var biome := (dungeon as DeepDungeon).seg.biome
		if _deep_look != biome:
			_deep_look = biome
			WorldLook.apply(_env, _sun, 0.0)
			WorldLook.apply_deep(_env, _sun, biome)
			_lantern_set(false)
		return
	if _deep_look != &"":
		_deep_look = &""
		WorldLook.leave_deep(_env, _sun)
	var def := RegionDef.by_id(region) if region != &"" else null
	WorldLook.apply(_env, _sun, t, def.look if def else {})
	# Lanternlight (Distorted, GDD 22): only the Spire-side light dims; the outdoor look is untouched.
	var dark := (1.0 - t) if _dungeon_dark() and _env and _sun else 0.0
	if is_inside_tree() and _env and _sun:   # step 445: Vesper puts the hall's lights out in its second phase
		for n in get_tree().get_nodes_in_group(&"darkens"):
			dark = maxf(dark, float(n.dark) * (1.0 - t))
	if dark > 0.0:
		var m := lerpf(1.0, Tuning.DISTORT_DARK_LIGHT, dark)
		_env.ambient_light_energy *= m
		_sun.light_energy *= m
	_lantern_set(dark > 0.5)


## Whether the armed dungeon run has Lanternlight (darkness with a lantern radius).
func _dungeon_dark() -> bool:
	return is_instance_valid(dungeon) and dungeon.distortion != null and dungeon.distortion.has(&"darkness")


var _lantern: OmniLight3D


## The player's lantern: a warm light that follows them while a dark Distorted run is on.
func _lantern_set(on: bool) -> void:
	if on and not is_instance_valid(_lantern) and is_instance_valid(player):
		_lantern = OmniLight3D.new()
		_lantern.omni_range = Tuning.DISTORT_LANTERN_RANGE
		_lantern.light_energy = Tuning.DISTORT_LANTERN_ENERGY
		_lantern.light_color = Color(1.0, 0.86, 0.62)
		_lantern.omni_attenuation = 1.2
		_lantern.position = Vector3(0, 2.4, 0)
		player.add_child(_lantern)
	if is_instance_valid(_lantern):
		_lantern.visible = on
