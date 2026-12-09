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
const REGIONS := [
	{"id": SaltmereFlats.ID, "name": SaltmereFlats.NAME, "gate_stone": SaltmereFlats.WAYSTONE_ID,
		"gate_name": "the Spire's gate",
		"desc": "A windswept coastal moor. The Drowned Spire stands at the valley's far north end."},
]
const RESPAWN_DELAY := 2.5

var mode: Enums.Mode = Enums.Mode.NORMAL
var rng := RandomNumberGenerator.new()
var loot := LootRoller.new()
var progress := PlayerProgress.new()
var player: PlayerController
var rig: CameraRig
var hud: Hud
var menu: MenuScreen
var dungeon: DrownedSpire
var field: SaltmereFlats
## The hub, built once; out of the tree while you're in a region.
var camp: FrontierCamp
## The region you're in (its id), or &"" in camp.
var region: StringName = &""
## Tests and the bot: the field's events, one kind per event spot (empty: roll them each trip).
var forced_field_events: Array = []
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
var runs_finished: int = 0
var last_result: Dictionary = {}
var _respawning := false
var evolutions: Array = SliceContent.evolutions()
## Forms we've already told the player they can evolve into.
var _evo_hinted: Dictionary = {}
var _evo_check := 0.0
## Saving (set these before the scene enters the tree; tests point them at a scratch file).
var save_path := SaveService.DEFAULT_PATH
var use_save := true
var saves_written := 0
var loaded_from_save := false


func _ready() -> void:
	rng.randomize()
	add_to_group("surface_provider")
	SfxSynth.prewarm()   # build every sound now (~0.3 s), not on the first hit
	_build_environment()
	var saved: PlayerProgress = SaveService.load_progress(save_path) if use_save else null
	if saved:
		progress = saved
		loaded_from_save = true
	else:
		progress.form_id = &"cindrel"
		SliceContent.starter_kit(progress)
	progress.player_id = 0
	mode = progress.mode if progress.mode_unlocked(progress.mode) else Enums.Mode.NORMAL
	_build_camp()
	add_child(camp)
	player = PlayerController.new()
	player.relics = SliceContent.relics()
	player.setup(progress, SliceContent.form(progress.form_id))
	add_child(player)
	player.global_position = CAMP_SPAWN
	player.died.connect(_on_player_died)
	player.menu_requested.connect(_on_menu_requested)
	player.interact_requested.connect(_on_interact)
	player.gate_requested.connect(_on_gate_requested)
	player.evolved.connect(_on_evolved)
	rig = CameraRig.new()
	rig.target = player
	add_child(rig)
	rig.global_position = player.global_position
	player.camera_rig = rig
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	hud.minimap.player = player
	hud.minimap.rig = rig
	player.notify.connect(func(t): hud.message(t, 5.0))
	hud.prompt_source = _prompt
	hud.timer_source = _timer_text
	menu = MenuScreen.new()
	add_child(menu)
	menu.closed.connect(func(): if _in_camp(): autosave())
	hud.minimap.rects = FrontierCamp.map_rects()
	if loaded_from_save:
		hud.message("Welcome back, %s (Lv %d, %s mode). Your save is loaded." % [player.form.display_name,
			progress.level, Enums.MODE_NAMES[mode]], 8.0)
	else:
		hud.message("Frontier Camp. Gear up at the stalls (F), check your bag (I), then step through the Realm Portal to Saltmere Flats and cross it to the Drowned Spire.", 10.0)


func _process(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_R) and not menu.is_open():
		get_tree().reload_current_scene()   # back to the last save
	_update_zone(delta)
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
	hud.message("You are %s now. Specialty: %s. Spells: %s." % [to_form.display_name,
		Enums.WEAPON_TYPE_NAMES[to_form.specialty],
		", ".join(to_form.spells.map(func(id): return SliceContent.spell(id).display_name))], 8.0)
	get_tree().create_timer(4.0, false).timeout.connect(func(): hud.banner(""))
	p.hp = p.max_hp


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if k >= KEY_F1 and k <= KEY_F4:
			spawn_test_enemy(ENEMY_KINDS[rng.randi() % ENEMY_KINDS.size()], k - KEY_F1)


## Dev helper: drops one enemy of a given rank near the player.
func spawn_test_enemy(kind: String, v: int) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, Difficulty.enemy_level(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, progress.level, mode), v)
	add_child(e)
	var ang := rng.randf() * TAU
	e.global_position = player.global_position + Vector3(cos(ang), 0, sin(ang)) * 5.0
	_track_enemy(e)
	return e


# --- Camp ------------------------------------------------------------------------------------

func _build_camp() -> void:
	refresh_shops()
	camp = FrontierCamp.new()
	vendors = camp.vendors


## Shops stock a tier higher once Hard is unlocked (GDD 10).
func refresh_shops() -> void:
	var hard := progress.mode_unlocked(Enums.Mode.HARD)
	shops = {&"disk_shop": Shop.disk_shop(), &"chip_shop": Shop.chip_shop(hard),
		&"armory": Shop.armory(hard), &"arms_dealer": Shop.arms_dealer(hard)}


func _in_camp() -> bool:
	return region == &""


func region_info(id: StringName) -> Dictionary:
	for r in REGIONS:
		if r.id == id:
			return r
	return {}


## Whether the Realm Portal can set you down at a region's gate waystone.
func gate_attuned(id: StringName) -> bool:
	return progress.quests_done.has(region_info(id).get("gate_stone", &"__none"))


## The Realm Portal: leaves camp for a region's field, built fresh for this trip. `at` is
## &"portal" (the field's portal home) or &"gate" (its gate waystone, once attuned).
func travel_to_region(p: PlayerController, id: StringName, at: StringName = &"portal") -> bool:
	if region != &"" or region_info(id).is_empty() or (at == &"gate" and not gate_attuned(id)):
		return false
	if menu.is_open():
		menu.close()
	if camp.is_inside_tree():
		remove_child(camp)
	_clear_loose()
	region = id
	zone = "field"
	build_dungeon()
	var info := region_info(id)
	if at == &"gate":
		_place(p, field.waystone.global_position + Vector3(0, 0.1, 2.6))
		hud.message("The portal's light folds around you... %s, by %s." % [info.name, info.gate_name], 5.0)
	else:
		_place(p, field.arrival_point())
		hud.message("%s. %s" % [info.name, info.desc], 6.0)
	return true


## Home to camp: the region (field, dungeon, anything left lying in it) is freed, and a run in
## progress is over.
func go_to_hub(p: PlayerController) -> void:
	if is_instance_valid(dungeon):
		dungeon.run.abandon()
		dungeon.queue_free()
	if is_instance_valid(field):
		field.queue_free()
	dungeon = null
	field = null
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
	_clear_loose()
	region = &""
	zone = "camp"
	if not camp.is_inside_tree():
		add_child(camp)
	hud.minimap.rects = FrontierCamp.map_rects()
	hud.boss = null
	_place(p, CAMP_SPAWN)
	autosave()


## Frees what was dropped or spawned straight into the scene (pickups, dev-key enemies): it
## belongs to the area you're leaving.
func _clear_loose() -> void:
	for n in get_children():
		if (n is Pickup or n is Enemy) and not n.is_queued_for_deletion():
			if n is Enemy:
				n.remove_from_group("enemies")
			n.queue_free()


## Writes the save (no-op when saving is off). Never mid-menu: a menu might be half done.
func autosave() -> bool:
	if not use_save:
		return false
	progress.mode = mode
	if SaveService.save(progress, save_path):
		saves_written += 1
		return true
	return false


## Switches story mode at the Mode Stone: regions are built for the new mode (one you're
## standing in is rebuilt at once).
func set_mode(m: Enums.Mode) -> bool:
	if not progress.mode_unlocked(m) or m == Enums.Mode.VERY_HARD:
		return false
	mode = m
	progress.mode = m
	if region != &"":
		build_dungeon()
	autosave()
	hud.message("The Drowned Spire shifts. %s mode: enemies Lv %d–%d.%s" % [Enums.MODE_NAMES[m],
		DrownedSpire.ZONE_MIN + Difficulty.mode_shift(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, m),
		DrownedSpire.ZONE_MAX + Difficulty.mode_shift(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, m),
		"  Rumor says a cracked wall hides something." if m == Enums.Mode.HARD else ""], 8.0)
	return true


## A fresh start: erases the save and reloads the scene.
func new_game() -> void:
	SaveService.erase(save_path)
	get_tree().paused = false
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
	if i is Vendor:
		if i.vendor_id == &"shardkeeper":
			GameMenus.open_shardkeeper(menu, p)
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
	else:
		i.interact(p)


func _on_gate_requested(p: PlayerController) -> void:
	if region == &"" or not is_instance_valid(dungeon):
		hud.message("You're already in camp.", 3.0)
		return
	for r in dungeon.rooms:
		if r.is_sealed():
			hud.message("The ambush seal blocks the Gate Disk!", 3.0)
			return
	p.progress.inventory.take_disk(&"gate_disk")
	go_to_hub(p)
	hud.message("The Gate Disk carries you back to camp. (The run is over; the Spire resets.)", 5.0)


func _place(p: PlayerController, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	rig.clear_frame()
	rig.global_position = at


# --- Dungeon ----------------------------------------------------------------------------------

## (Re)builds Saltmere Flats: packs, chests and blooms come back each trip out of camp.
func build_field() -> void:
	if is_instance_valid(field):
		field.queue_free()
	field = SaltmereFlats.new()
	field.mode = mode
	field.rng.seed = rng.randi()
	field.forced_events = forced_field_events
	add_child(field)
	field.enemy_spawned.connect(_track_enemy)
	field.chest_opened.connect(_on_chest_opened)
	field.room_sealed.connect(_on_room_sealed)
	field.room_cleared.connect(_on_room_cleared)
	for t in field.triggers + field.event_triggers:
		t.wave_started.connect(_on_wave_started)
	field.field_event.connect(func(_k, text, _at): hud.message(text, 6.0))
	field.bloom_harvested.connect(func(b, _p, n): _drop_currency(b.global_position + Vector3(0, 0.5, 0.8), n, 0))
	field.npc_spoke.connect(func(_n, text): hud.message(text, 7.0))
	field.waystone.is_attuned = func() -> bool: return progress.quests_done.has(SaltmereFlats.WAYSTONE_ID)
	field.waystone.refresh()
	field.waystone_attuned.connect(func(_s, _p):
		autosave()
		hud.message("The waystone wakes with a hum. The Realm Portal in camp can set you down here now.", 6.0))
	field.waystone_travel.connect(func(_s, p):
		go_to_hub(p)
		hud.message("The waystone carries you back to camp.", 4.0))
	field.portal_home.connect(func(p):
		go_to_hub(p)
		hud.message("The portal carries you back to the Frontier Camp.", 4.0))


## (Re)builds the region you're in: the Drowned Spire for a fresh run, and the field with it.
func build_dungeon() -> void:
	if is_instance_valid(dungeon):
		dungeon.run.abandon()
		dungeon.queue_free()
		for e in get_tree().get_nodes_in_group("enemies"):
			e.remove_from_group("enemies")
	build_field()
	dungeon = DrownedSpire.new()
	dungeon.mode = mode
	dungeon.rng.seed = rng.randi()
	add_child(dungeon)
	dungeon.room_sealed.connect(_on_room_sealed)
	dungeon.room_cleared.connect(_on_room_cleared)
	dungeon.enemy_spawned.connect(_track_enemy)
	dungeon.chest_opened.connect(_on_chest_opened)
	dungeon.evolve_requested.connect(func(p): if not menu.is_open(): GameMenus.open_evolution(menu, p, evolutions))
	dungeon.shrine_used.connect(func(_p):
		autosave()
		hud.message("The shrine restores you and saves your progress. You'll return here if you fall.", 5.0))
	dungeon.secret_found.connect(func(_m, found, total):
		hud.message("The wall crumbles: a hidden passage! Secrets found: %d / %d" % [found, total], 5.0))
	dungeon.trial.started.connect(func():
		hud.message("Trial of the Tide: clear every wave in %d seconds!" % int(DrownedSpire.TRIAL_TIME), 4.0))
	dungeon.trial_finished.connect(func(won):
		hud.message("Trial cleared in time! A rich chest rises." if won else "Too slow. A plain chest is all the tide leaves.", 5.0))
	dungeon.door_opened.connect(func(): hud.message("The Spire Key turns. The way north is open.", 4.0))
	dungeon.lever_pulled.connect(func(l):
		if l == dungeon.floodgate_lever:
			hud.message("Somewhere to the west, the floodgate grinds open.", 5.0)
		else:
			hud.message("The shortcut gate rises. The shrine is just below.", 5.0))
	dungeon.run_started.connect(func(): hud.message("You enter the %s. The clock is running." % DrownedSpire.NAME, 4.0))
	dungeon.portal_used.connect(_on_portal_used)
	for r in dungeon.rooms + dungeon.triggers + dungeon.secret_rooms:
		r.wave_started.connect(_on_wave_started)
	hud.minimap.rects = field.map_rects + dungeon.map_rects
	hud.boss = null


func _timer_text() -> String:
	var rec: Dictionary = progress.dungeon_records.get(DrownedSpire.ID, {})
	var best := DungeonRun.format_time(rec.get("best_time", INF))
	var name := DrownedSpire.NAME if mode == Enums.Mode.NORMAL else "%s (%s)" % [DrownedSpire.NAME, Enums.MODE_NAMES[mode]]
	if is_instance_valid(dungeon) and dungeon.run.state == DungeonRun.State.RUNNING:
		return "%s  %s\nBest %s" % [name, DungeonRun.format_time(dungeon.run.elapsed), best]
	return "%s  ·  best %s" % [name, best]


func _on_room_sealed(r: AmbushRoom) -> void:
	if not r.seals:
		hud.message("Enemies drop from above!", 3.0)
		return
	match r.room_id:
		&"sluice":
			hud.banner("Sluiceguard")
		&"boss":
			hud.banner("The Spire Leviathan")
		_:
			hud.banner("Ambush!")
			hud.message("The gates slam shut!", 3.0)
	rig.frame_room(r.global_position, r.size)
	get_tree().create_timer(2.0, false).timeout.connect(func(): hud.banner(""))


func _on_wave_started(r: AmbushRoom, i: int, total: int) -> void:
	wave += 1
	if r.seals and total > 1:
		hud.message("Wave %d / %d" % [i + 1, total], 3.0)


func _on_room_cleared(r: AmbushRoom) -> void:
	if r.seals:
		rig.clear_frame()
		hud.message("Room cleared. The gates open.", 4.0)


func _on_chest_opened(chest: Chest, _p: PlayerController) -> void:
	hud.message("The chest creaks open.", 3.0)
	var in_field := is_instance_valid(field) and chest.get_parent() == field
	var lvl := Difficulty.enemy_level(field.zone_min, field.zone_max, progress.level, mode) if in_field \
		else Difficulty.enemy_level(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, progress.level, mode)
	for d in loot.roll_drops(rng, chest.loot_table, lvl, mode):
		drop_item(chest.global_position + Vector3(1.2, 0, 0), LootFactory.make(rng, d, mode))


func _on_portal_used(p: PlayerController) -> void:
	# Whatever still lies in the Spire comes with you (you can step in before you've looted).
	var left := Pickup.sweep(get_children(), p, dungeon.layout.bounds())
	if not left.is_empty():
		hud.message("Bag full: left behind %s." % ", ".join(left), 8.0)
	var hard_before := progress.mode_unlocked(Enums.Mode.HARD)
	last_result = dungeon.run.finish(progress)
	if not hard_before and progress.mode_unlocked(Enums.Mode.HARD):
		refresh_shops()
		get_tree().create_timer(4.5, false).timeout.connect(func():
			hud.banner("Hard mode unlocked")
			hud.message("Hard mode is open at the Mode Stone in camp. The shops now stock Beta chips and Gamma gear.", 10.0)
			get_tree().create_timer(4.0, false).timeout.connect(func(): hud.banner("")))
	runs_finished += 1
	var line := "%s cleared in %s" % [DrownedSpire.NAME, DungeonRun.format_time(last_result.time)]
	if last_result.first_clear:
		line += "  ·  first clear!"
	elif last_result.new_best:
		line += "  ·  new best! (was %s)" % DungeonRun.format_time(last_result.previous_best)
	hud.banner(line)
	line += "  ·  secrets %d / %d" % [dungeon.secrets_found, dungeon.secrets_total()]
	hud.message(line, 10.0)
	get_tree().create_timer(4.0, false).timeout.connect(func(): hud.banner(""))
	go_to_hub.call_deferred(p)


# --- Rewards ----------------------------------------------------------------------------------

func _track_enemy(e: Enemy) -> void:
	kinds_seen[e.kind] = true
	if not e.died.is_connected(_on_enemy_died):
		e.died.connect(_on_enemy_died)
	if not e.summoned.is_connected(_track_enemy):
		e.summoned.connect(_track_enemy)
	if e.boss_rank != "":
		hud.boss = e
		if e is SpireLeviathan:
			e.phase_changed.connect(func(ph): hud.message(
				["", "", "The obelisk crackles. Find the blue tiles!", "The Leviathan calls the storm!"][ph], 5.0))
	elif e.variant != Enums.Variant.NORMAL:
		var traits := "" if e.traits.is_empty() else " (%s)" % EliteTraits.describe(e.traits)
		var vname: String = Enums.VARIANT_NAMES[e.variant]
		hud.message("%s %s %s appears!%s" % ["An" if vname[0] in "AEIOU" else "A", vname, e.kind, traits], 5.0)


func _on_enemy_died(who: Combatant) -> void:
	var e := who as Enemy
	var xp := roundi(10 * e.level * e.reward_mult)
	_drop_currency(e.global_position, roundi(4 * e.level * e.reward_mult), roundi(3 * e.level * e.reward_mult))
	var st := {"level": progress.level, "xp": progress.xp}
	var ups := Leveling.add_xp(st, xp)
	progress.level = st.level
	progress.xp = st.xp
	if ups > 0:
		player.recompute_stats(true)
		hud.message("Level up! Lv %d" % progress.level, 4.0)
		player.popup_text("LEVEL UP", Color(0.5, 1.0, 0.5))
	if e.variant >= Enums.Variant.ELITE:
		progress.add_kill(&"elite" if e.variant == Enums.Variant.ELITE else &"super_elite")
	var table := e.boss_rank if e.boss_rank != "" else VariantRoller.drop_key(e.variant)
	var drops := loot.roll_drops(rng, table, e.level, mode)
	match e.kind:
		"Sluiceguard":
			progress.add_kill(&"sluiceguard")
			drop_item(e.global_position, {"type": "key", "item": &"spire_key", "name": "Spire Key",
				"color": Color(0.6, 0.7, 1.0)})
			hud.message("The Sluiceguard falls. Something glints where it stood.", 5.0)
		"Spire Leviathan":
			progress.add_kill(&"spire_leviathan")
			# The first clear always gives an Epic or better, plus the slice's Prime Longblade.
			if DungeonRun.is_first_clear(progress, DrownedSpire.ID):
				if not drops.is_empty():
					drops[0] = LootRoller.bump(rng, drops[0], Enums.Rarity.EPIC)
				var pl := SliceContent.prime_longblade()
				drop_item(e.global_position, {"type": "gear", "item": pl, "name": pl.full_name(),
					"color": Color(1.0, 0.85, 0.3)})
			drop_item(e.global_position, {"type": "material", "item": &"spire_core", "name": "Spire Core",
				"color": Color(0.4, 0.9, 1.0)})
			dungeon.open_portal()
			hud.boss = null
			hud.message("The Spire Leviathan sinks into the dark water. A portal opens.", 6.0)
	for d in drops:
		drop_item(e.global_position, LootFactory.make(rng, d, mode))


## Shards split into a few crystals; gold is one coin pile.
func _drop_currency(at: Vector3, shards: int, gold: int) -> void:
	var pieces := clampi(shards / 6 + 1, 1, 6)
	for i in pieces:
		var n := shards / pieces + (1 if i < shards % pieces else 0)
		Pickup.spawn(self, at, Pickup.Kind.SHARDS, n, {}, func(p): return _collect_shards(p, n), rng)
	if gold > 0:
		Pickup.spawn(self, at, Pickup.Kind.GOLD, gold, {}, func(p): return _collect_gold(p, gold), rng)


func _collect_gold(p: PlayerController, n: int) -> bool:
	p.progress.gold += n
	return true


func _collect_shards(p: PlayerController, n: int) -> bool:
	p.progress.shards_carried += n
	return true


## Drops an item (from LootFactory.make, or a key / material) on the floor.
func drop_item(at: Vector3, item: Dictionary) -> Pickup:
	return Pickup.spawn(self, at, Pickup.Kind.ITEM, 1, item, func(p): return _collect_item(p, item), rng)


func _collect_item(p: PlayerController, item: Dictionary) -> bool:
	var inv := p.progress.inventory
	match item.type:
		"gear":
			if not inv.add_gear(item.item):
				hud.message("Bag full! (%d / %d) Sell something at camp." % [inv.gear.size(), Tuning.BAG_SIZE], 3.0)
				return false
			var g: GearItem = item.item
			hud.message("Picked up %s  [%d chip slots]" % [g.full_name(), g.chip_slots], 6.0)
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
		"material":
			inv.add_material(item.item)
			hud.message("Got a %s (boss material)." % item.name, 6.0)
	return true


# --- Knock-out --------------------------------------------------------------------------------

func _on_player_died(_who: Combatant) -> void:
	if _respawning:
		return
	_respawning = true
	player.statuses.active.clear()
	var lost := Shardkeeper.ko_loss(progress.shards_carried)
	progress.shards_carried -= lost
	var to_shrine := is_instance_valid(dungeon) and dungeon.run.state == DungeonRun.State.RUNNING \
		and dungeon.run.checkpoint != &"camp"
	hud.banner("Knocked out!  Lost %d shards.\n%s" % [lost,
		"Back to the shrine..." if to_shrine else "Back to camp."])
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
		rig.clear_frame()
		rig.global_position = player.global_position
	else:
		go_to_hub(player)


# --- Look -------------------------------------------------------------------------------------

func _build_environment() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.08, 0.11)
	# Ambient light comes from a sky (never drawn: the camera never sees the horizon), so faces
	# turned up get the cool sky and faces turned down a dim, warm bounce off the ground, which
	# gives shapes form even in shade. Indoors it fades to a flat colour (apply_look).
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.42, 0.58, 0.8)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.84)
	sky_mat.ground_horizon_color = Color(0.5, 0.5, 0.42)
	sky_mat.ground_bottom_color = Color(0.24, 0.24, 0.18)
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_color = Color(0.55, 0.6, 0.7)
	e.ambient_light_energy = 0.6
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	# ACES with a little extra contrast and colour: deeper shadows, brighter sunlit tops.
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 1.0
	e.tonemap_white = 6.0
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.12
	e.adjustment_saturation = 1.06
	# Contact shading: creatures, props and the feet of cliffs sit in the ground (Forward+).
	e.ssao_enabled = true
	e.ssao_radius = 1.4
	e.ssao_intensity = 2.2
	e.ssao_power = 1.6
	e.ssao_detail = 0.6
	e.ssao_light_affect = 0.15
	# Step 13: a haze so the far spire fades into the water, and a soft glow on emissive aether
	# (crystals, runes, veins). Glow needs the Forward+ / Mobile renderer.
	e.fog_enabled = true
	e.fog_light_color = Color(0.07, 0.13, 0.17)
	e.fog_density = 0.006
	e.fog_sky_affect = 0.0
	e.fog_aerial_perspective = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.4   # aether glows; sunlit white flowers and sand don't
	env.environment = e
	add_child(env)
	_env = e
	# The sun: low enough for shadows you can read (about 48° up), from the south-west, so
	# shadows fall north-east, away from the camera and across the ground.
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)


# --- Zones: camp, field, dungeon ----------------------------------------------------------------

## Outdoor light (camp and field) and the Spire's gloom, as [background, ambient colour, ambient
## energy, fog colour, fog density, sun colour, sun energy, sky share of the ambient, contrast].
## Outdoors: a warm, strong sun over cool sky light, so sunlit ground is bright and shade
## reads blue; only a light haze. The Spire: flat cool ambient and teal fog, lit by its lamps.
const OUTDOOR_LOOK := [Color(0.5, 0.58, 0.64), Color(0.62, 0.68, 0.78), 0.5, Color(0.62, 0.7, 0.78), 0.0016,
	Color(1.0, 0.9, 0.74), 1.75, 1.0, 1.12]
const DUNGEON_LOOK := [Color(0.05, 0.08, 0.11), Color(0.55, 0.6, 0.7), 0.6, Color(0.07, 0.13, 0.17), 0.006,
	Color(1.0, 1.0, 1.0), 1.1, 0.0, 1.06]


## The ground under a point, for footsteps (step 19): the camp's packed earth, the field's and
## dungeon's own answer.
func surface_at(p: Vector3) -> String:
	match zone_at(p):
		"camp":
			return "dirt"
		"dungeon":
			return dungeon.surface_at(p) if is_instance_valid(dungeon) else "stone"
	return field.surface_at(p) if is_instance_valid(field) else "grass"


func zone_at(p: Vector3) -> String:
	if region == &"":
		return "camp"
	if p.z < DrownedSpire.ENTRANCE_Z:
		return "dungeon"
	return "field"


## Tracks which area the player is in: area banners on the way in, and the light eases between
## the open sky and the Spire's gloom.
func _update_zone(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var z := zone_at(player.global_position)
	if z != zone:
		if z == "field" and zone == "dungeon":
			hud.message("Back out under the open sky: %s." % SaltmereFlats.NAME, 4.0)
		zone = z
	outdoor = move_toward(outdoor, 0.0 if z == "dungeon" else 1.0, delta * 0.8)
	apply_look(outdoor)
	Sfx.set_indoor(1.0 - outdoor)   # footsteps and hits ring off the Spire's stone


## Blends the environment between the Spire's look (0) and outdoors (1).
func apply_look(t: float) -> void:
	if _env == null:
		return
	var a := DUNGEON_LOOK
	var b := OUTDOOR_LOOK
	var k := smoothstep(0.0, 1.0, t)
	_env.background_color = (a[0] as Color).lerp(b[0], k)
	_env.ambient_light_color = (a[1] as Color).lerp(b[1], k)
	_env.ambient_light_energy = lerpf(a[2], b[2], k)
	_env.fog_light_color = (a[3] as Color).lerp(b[3], k)
	_env.fog_density = lerpf(a[4], b[4], k)
	_sun.light_color = (a[5] as Color).lerp(b[5], k)
	_sun.light_energy = lerpf(a[6], b[6], k)
	_env.ambient_light_sky_contribution = lerpf(a[7], b[7], k)
	_env.adjustment_contrast = lerpf(a[8], b[8], k)
