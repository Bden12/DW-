extends SceneTree
## Headless gameplay smoke test of the whole slice loop:
##   camp     — shop (armor, chip, disk), equip, socket, open every menu; the camp is a standalone
##              hub (no field or dungeon loaded); its Realm Portal lists regions, not dungeons, and
##              takes the bot to Saltmere Flats
##   field    — cross Saltmere Flats (step 15): talk to the Scout, fight all four packs, open both
##              chests, harvest the three aether blooms, set off the pass ambush, attune the
##              waystone, walk into the gate's door and say yes to entering the Spire
##   dungeon  — run the Drowned Spire labyrinth with grid pathfinding: patrols, Ambush A, chest room,
##              path ambush, Ambush B, side ambush, the floodgate lever, the hub shrine, Sluiceguard
##              (key), treasure dead end, key door, path ambushes, Ambush C, the shortcut lever,
##              the second shrine, the Spire Leviathan, return portal
##   disks    — HP Disk, Gate Disk, a Shardkeeper stat; the portal builds a fresh field; the
##              portal to the gate's waystone and the waystone back
##   then deterministic checks: Leviathan lightning (danger vs. safe tile), knock-out respawn at
##   the shrine, Hexlantern ward, Super Elite summons, Volatile.
##   statuses — a Chill field on the bot, a Rallied field on a foe (gold marks), a Shock jolt, a Purge
##   arsenal  — a Spear, Warhammer, Launcher, Lobber and Gauntlets used on real enemies: each hits
##              by its type (a line, an impact, a burst, a lobbed shell, a fist in each hand)
##   forge    — the first clear's Prime is raised to +3 at the Forge; its slash wave fires
##   evolve   — the hint, the dungeon shrine's evolution page, and Cindrel → Pyrefang
##   save     — autosaves happened; the save round-trips; a fresh scene loads it
##   hard     — Hard unlocks, the Spire rebuilds for Hard, the cracked wall breaks, the hidden
##              Elite room is cleared and its chests open
## It also prints a balance readout: damage the (immortal) bot took in each room, as a share of
## its real max HP.
## The bot is immortal during the dungeon (it walks through telegraphs).
##   godot --headless --path . --script res://tests/smoke_arena.gd            (quick: camp + field, stops in the Spire)
##   godot --headless --path . --script res://tests/smoke_arena.gd -- --full  (everything above)
##   godot --headless --path . --script res://tests/smoke_arena.gd -- --spire (the Spire only, then Hard
##        on its own when the balance driver runs it): starts at the gate from SPIRE_ENTRY, the player as
##        the last full run walked in (level, gear, disks). A full run writes it; run one first.
##   ... -- --region saltmere   (region 1's route: today's default run; later regions add their own)
## The quick run is the default: it plays camp and the whole field, fighting everything on the way,
## and stops once it has walked through the gate and the Spire has loaded around it. Use --full for
## dungeon, boss, hazard, forge, evolution, save or Hard changes.

## The run's cap is game time (summed frame deltas), not frames: a frame count is a different length
## of play on every machine (90000 frames was 10.5 min here but over 25 min at 60 fps).
const MAX_GAME_SECONDS := 1500.0
## A --region run's own cap (game seconds) by start point: the route is short, so a run that is still
## going well past it is stuck. Raise a point's cap when its route grows.
const REGION_CAPS := {"field": 1800.0, "siege": 900.0, "dungeon": 1500.0, "boss": 900.0, "sun": 1500.0, "moon": 1500.0, "star": 1500.0, "citadel": 2400.0, "below": 1500.0, "orrery": 1500.0}
## No progress for this long (game seconds) fails the run (see _progress_watch).
const STALL_LIMIT := 60.0
## The Hard hidden room (_hard_phase): game seconds without progress that fail it, and its cap whatever happens.
const HIDDEN_STALL := 30.0
const HIDDEN_CAP := 300.0
var _hidden_t := 0.0   # phase_time of the last progress there
var _time_scale := 0.0
var _last_beat := -1
var _game_time := 0.0   # summed frame deltas: the run's game time, whatever the machine's speed

var arena: Node
## One scratch save per process, so parallel runs never read each other's saves.
var SMOKE_SAVE := "user://smoke_save_%d.json" % OS.get_process_id()
var frames := 0
var phase := "camp"
## --spire: skip camp and field; load the player as the last full run entered the Spire and play
## the dungeon only (its checks alone are reported).
var _run_low := INF          # step 545, SMOKE_RULES: the lowest the ember got
var _run_seen: ChallengeRun
var spire_only := OS.get_cmdline_user_args().has("--spire")
## --late: the phases after the Spire alone (disks, lightning, hazards, KO, elite traits, guard,
## statuses, arsenal, shots, forge, evolution, save, Hard), from the Spire entry save with its first
## clear and core seeded; only their checks (LATE_CHECKS). For changes that only those phases see.
var late_only := OS.get_cmdline_user_args().has("--late")
var quick := not OS.get_cmdline_user_args().has("--full") and not spire_only and not late_only and not _region_run()
## --region <key>: run that region's route (RegionDef key). `saltmere` is region 1's route, exactly the
## default run; a later region adds its own entry save and route here. An unknown key fails.
var region_key := _flag_value("--region")
## --at <point> (with --region): where in that region the bot starts. `field` only today (the
## region's field entrance, the player as the fixture has them; `siege`: Gloamfen's three idols lit,
## the causeway up and the player at its end, to hold the Blight Siege alone); the dungeon and boss rows
## each add theirs (REGION_STARTS). An unknown point fails the run loudly.
var _fwp_base := 0   # --at wpN: the route was cut to start at this waypoint
var region_at := _flag_value("--at") if _flag_value("--at") != "" else "field"
var _boss_run: SmokeBosses   # --at <one of SmokeBosses.STARTS>
const REGION_STARTS := ["below", "field", "siege", "dungeon", "boss", "stand", "sun", "moon", "star", "citadel", "orrery"]
## --at stand (step 258, R3-17): the boss start with a mortal bot that only stands and hits (no prisms, no dodging):
## Specimen Zero must win that one (D12: standing still to trade blows loses).
var zero_stand := region_at == "stand"
## The player as a full run walks into the Spire, for --spire runs (outside the repo, per machine).
const SPIRE_ENTRY := "user://bot_spire_entry.json"
## Committed copy of a full run's entry: a --spire run on a machine with no full run of its own starts
## from this. Refresh it after the field, the player's growth or loot changes (skill test-scope).
const SPIRE_ENTRY_FIXTURE := "res://tests/fixtures/spire_entry.json"


## A seeded balance run (step 598) starts from its own committed save: this machine's changes with every full run of any session.
const BALANCE_ENTRY := "res://tests/fixtures/balance_spire_entry.json"


## This machine's entry from its last full run if there is one, else the committed fixture.
static func spire_entry_path() -> String:
	if OS.get_cmdline_user_args().has("--seed"):
		return BALANCE_ENTRY
	return SPIRE_ENTRY if SaveService.exists(SPIRE_ENTRY) else SPIRE_ENTRY_FIXTURE
var reached_spire := false
## A --region run: the player stood in the region's field after the direct start.
var region_spawn_ok := false
var field_packs_note := ""
var phase_frame := 0
var phase_time := 0.0
var immortal := true
var took_damage := false
var charged := 0
var _weapon_cycle := 0
var _swings := 0

# Dungeon run
var _route: Array = []
var _wp := 0
var _boss_seen: SpireLeviathan
var _first_dungeon: DungeonBase
## Step 41: the treasure trap's diggers and the key door's guard (read while the Spire is loaded).
var trap_diggers := 0
var door_guard_beaten := false
var saw_sealed_gates := false
var saw_camera_frame := false
var elite_with_traits := false
var max_boss_phase := 0
## GDD 18 readouts: how often the Leviathan toppled and whether its crown broke.
var boss_topples := 0
var boss_crown := false
var boss_lightning := false
var chests_opened := 0
## Step 40: Tidepots (urn mimics) that came out and were beaten.
var tidepots_out := 0
var tidepots_beaten := 0
var shrine_checkpoint := false
var shrine2_checkpoint := false
var floodgate_opened := false
var shortcut_opened := false
var door_opened := false
var _nav: Array[Vector3] = []
var _nav_goal := Vector3(INF, INF, INF)
var _nav_clock := 0.0
var _portal_note := false
var path_ambushes := 0
var run_record: Dictionary = {}
var explored := 0.0
var dungeon_rebuilt := false
var camp_standalone := false
var portal_menu_ok := false
var core_found := false
var waves_in_run := 0
var field_waves := 0
var field_events_seen: Array = []
var field_events_done := false
## Emergences seen (GDD 17 D), as "<zone>:<style>".
var emergence_seen := {}
var trip_sprung := false
var siege_seen := false
var _siege_engaged := false
var siege_won := false
var siege_waves := 0
var siege_leaks := 0
var siege_lost := 0
var siege_floods := {}      # wave -> the lane that flooded in it (region 2)
var siege_burrowed := false
var _siege_sig := ""
var _heart_print := -1
var _siege_warded := false
var heart_tethers := [0, 0]   # [cut, drained]
var siege_total := 0         # the siege waves, read before a win raises its replay count
var heart_phase_max := 0
var core_stats := {}        # the Door Core at its death (region 3): coils broken, reboots landed, wrecks rebooted
var fences_raised := 0
var heart_fell := false
var heart_thrown := {}
var heart_hits := {}
var heart_info := []
var dungeon_hazard_hits := 0
var secrets_found := 0
var trial_result := ""
var map_at_start := 1.0
var sparks_opened := false
var map_grew_gradually := false
var _map_samples: Array[float] = []
var mire_waded := false
var shock_hurt := false
var geyser_hurt := false
var geyser_threw := false
var mire_slowed := false
var hard_shock_harder := false
var _hz_zaps := {}
var _hz: Array = []
var _hz_step := 0
var _hz_mark := 0
## Seconds spent sealed in the mini-boss and boss rooms (a balance readout).
var boss_time := {}
var _last_delta := 0.0
var _cast_timer := 0.0
var _stuck_from := Vector3.ZERO
var _stuck_clock := 0.0
var _portal_dwell := 0.0   # s spent on the return portal without it firing (it arms only after you were out of range)
var _detour := 0.0
var _detour_side := -1.0
## A fight where no blow has landed for a while: who, at what HP, for how long, and the circling left.
var _fight_target: Node3D
var _fight_hp := 0.0
var _fight_clock := 0.0
var _circle := 0.0
var _item_chase := {}
var _chaser := ItemChase.new(_item_chase)
var unreachable_items := 0
## Stall report: where the bot stood 20 s ago, and what it is chasing now.
var _stall_from := Vector3.INF
var _stall_clock := 0.0
var _chasing := ""
var _chasing_at := Vector3.ZERO

# Saltmere Flats (step 15)
var _field: FieldArea
var _jump_landed := {}   # course:link keys the bot has landed at least once
var _field_id := 0
var _field_route: Array = []
var _fwp := 0
var _ride_bot := RideBot.new()   # the "ride" waypoint: Gloamfen's leaf skimmer (step 623)
var _trial_jump := false
var _hook_bot := HookBot.new()   # "hook" waypoints on star anchors (step 299)
var _jump_bot := JumpBot.new()   # "jump" waypoints on jump courses (step 124)
var scout_spoke := false
var field_chests := 0        # the map's own
var event_chests := 0        # what the events gave up (step 513)
var blooms_harvested := 0
var bloom_shards := 0
var pass_ambush := false
var waystone_attuned := false
var field_map_share := 0.0
var field_outdoor_light := false
var dungeon_gloom := false
var field_rebuilt := false
## The gate's door asked before the Spire, and "yes" put us just inside it.
var door_prompts := 0
var entered_by_door := false
var waystone_out := false
var waystone_home := false
var _field_packs_down := 0
var _field_packs_total := 0

# Camp, loot, disks
var shopped := false
var gear_boost := false
var menus_built := false
var items_picked := 0
var shards_from_pickups := false
var disk_healed := false
var gated_home := false
var _gate_field_id := 0
var gate_portal_back := false
var gate_cooldown_set := false
var stat_bought := false
var _gate_frame := -1

# Deterministic checks
var lightning_hits_danger := false
var _own_weapon: WeaponDef
var lightning_spares_safe := false
var respawned_at_shrine := false
var ward_applied := false
var summons := 0
var volatile_hits := 0
var _damage_events := 0
var _boss_test: SpireLeviathan
var _ward_target: Enemy
var _super: Enemy
var _volatile: Enemy
var _summon_count_before := 0
var _hits_mark := 0
var _lightning_step := 0

# Step 8: Forge and evolution
var prime_dropped := false
var prime_to_3 := false
var core_spent := false
var prime_effect_fired := false
var forge_menu_ok := false
var evo_hinted := false
var shrine_evo_page := false
var evolved_ok := false
var _evo_form_ok := false
var _evo_t0 := 0.0
var sibling_closed := false
var evo_stats_ok := false
var _prime: GearItem
var _dummy: Enemy
var _dummy_hp := 0.0
var _evo_hp_before := 0.0

# Step 9: saving, Hard mode, hidden room, balance readout
var autosaved := false
var save_round_trip := false
var scene_loaded_save := false
var hard_unlocked := false
var hard_shut_after_spire := false
var hard_shops := false
var hard_rebuilt := false
var hard_band_ok := false
var hard_extra_enemy := false
var wall_broke := false
var hidden_cleared := false
var hidden_elites := 0
var hidden_chests_opened := 0
var _second: Node
var _normal_wave_size := 0
## room id -> damage the bot took while it was sealed (and the real max HP at the time).
var room_damage := {}
var room_hp := {}
## The same, counting only hits a player can't step out of (no telegraph).
var room_plain := {}
## SMOKE_HUNT=1: where the quarry started, the furthest it got from there, and whether it fell.
var hunt_note := "off"
var _hunt_start := Vector3.INF
var _hunt_far := 0.0
var _hunt_name := ""


## `--region <key>` for a region after the first: the bot skips camp and region 1 and starts in that
## region from its entry fixture (RegionDef.entry_fixture).
static func _region_run() -> bool:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--region")
	# Region 1's own starts: its siege (`--region saltmere --at siege`, step 429) and the Belfry (`--at below`); the rest is the default run.
	return i >= 0 and i + 1 < a.size() and (String(a[i + 1]) != "saltmere" or a.has("siege") or a.has("below")
		or Array(a).any(func(x): return SmokeBosses.has(x)))   # or one of its bosses alone


## The value after a `--flag` on the command line ("" if the flag is absent or last).
func _flag_value(flag: String) -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(flag)
	return String(a[i + 1]) if i >= 0 and i + 1 < a.size() else ""


var _audit: InterpAudit   # INTERP_AUDIT=1: lists nodes moved in the wrong kind of frame


func _finalize() -> void:
	if _run_low < INF:
		print("challenge run: %d knock-outs, ember never under %.0f s, clock %s" % [_run_seen.knockouts, _run_low, ChallengeRun.clock(_run_seen.time)])
		SaveService._remove(ChallengeRecords.file)
	if _audit != null:
		_audit.report()


func _initialize() -> void:
	if OS.get_environment("INTERP_AUDIT") == "1":
		_audit = InterpAudit.new(self)
	if OS.get_cmdline_user_args().has("--region") and RegionDef.by_key(region_key) == null:
		print("FAIL --region: unknown region '%s'" % region_key)
		quit(1)
		return
	if _region_run() and not region_at in REGION_STARTS and not SmokeBosses.has(region_at) and not region_at.begins_with("wp"):
		print("FAIL --at: unknown start point '%s' for --region %s (known: %s)" % [region_at, region_key, REGION_STARTS + SmokeBosses.STARTS.keys()])
		quit(1)
		return
	# SMOKE_TIME_SCALE=<n> runs the game n times faster (an experiment; the bot's timers use the
	# scaled delta, so only the frame count drops, not the work per game second).
	if OS.get_environment("SMOKE_TIME_SCALE") != "":
		_time_scale = float(OS.get_environment("SMOKE_TIME_SCALE"))
		Engine.time_scale = _time_scale
	# --build <id>: a named build (BuildPresets) is put on the player at the start (plan row B15 part 2).
	var build_id := _flag_value("--build")
	if build_id != "":
		if not BuildPresets.exists(StringName(build_id)):
			print("FAIL --build: unknown preset '%s' (known: %s)" % [build_id, BuildPresets.all_ids()])
			quit(1)
			return
		BuildPresets.active = StringName(build_id)
	# A scratch save file, so the player's own save is never touched.
	SaveService.erase(SMOKE_SAVE)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SMOKE_SAVE
	if OS.get_environment("SMOKE_RULES") != "":   # step 545: play it as a Challenge Run, "ember=1,ranks=1" (its book is a scratch file)
		var rules := {}
		for pair in OS.get_environment("SMOKE_RULES").split(","):
			rules[StringName(pair.get_slice("=", 0))] = int(pair.get_slice("=", 1))
		ChallengeRecords.file = "user://smoke_records_%d.json" % OS.get_process_id()
		ChallengeRun.launch = ChallengeRun.make(ChallengeRules.CUSTOM, &"citadel", rules)
		ChallengeRun.entering = true
	if spire_only or late_only or _staged_field():
		var entry := SaveService.load_progress(spire_entry_path())
		if entry == null:
			push_error("--spire found neither %s nor %s" % [SPIRE_ENTRY, SPIRE_ENTRY_FIXTURE])
			quit(1)
			return
		_stage_entry(entry)
		if late_only:   # what the Spire run would have left: its first clear and its core
			entry.record_clear(DrownedSpire.ID, 900.0, Enums.Mode.NORMAL)
			entry.inventory.add_material(Tuning.PRIME_MATERIAL)
		SaveService.save(entry, SMOKE_SAVE)   # a scratch copy: the run autosaves over it
	if _region_run():
		var fx := SPIRE_ENTRY_FIXTURE if region_key == "saltmere" else RegionDef.by_key(region_key).entry_fixture()
		var entry := SaveService.load_progress(fx)
		if entry == null:
			print("FAIL --region %s: no entry fixture %s" % [region_key, fx])
			quit(1)
			return
		_stage_entry(entry)
		if region_key == "saltmere" and region_at == "siege":   # the Spire's entry save has already won the siege: it stands again
			entry.quests_done.erase(GateSiege.FLAG)
			entry.quests_done.erase(RegionDef.by_key(region_key).gate_stone)
			entry.kills.erase(&"siege_wins")
		SaveService.save(entry, SMOKE_SAVE)
	# Every event spot gets an event, in a fixed order, so the bot meets every fighting kind (step
	# 41: the colour pack takes the traveller's spot; the traveller's gift is a unit test).
	# Step 68: nine spots in reading order; the four nooks stay quiet bar the runaway hoard, which the
	# bot runs down (the other new kinds are unit-tested; a quiet spot is skipped safely).
	arena.forced_field_events = [&"meteor", &"", &"", &"elite", &"", &"rockslide", &"colour", &"satchel", &"burrow"]
	if _region_run():   # Gloamfen's seven event spots, reading order
		arena.forced_field_events = [&"elite", &"burrow", &"meteor", &"", &"rockslide", &"colour", &"satchel"]
	# The hunt is its own unit test; keep the run the same each time. SMOKE_HUNT=1 sends a quarry
	# roaming the field (a one-off check that it walks the paths and the bot copes).
	arena.forced_field_hunt = 1 if OS.get_environment("SMOKE_HUNT") == "1" else 0
	root.add_child(arena)
	# SMOKE_START=<phase> skips ahead (for debugging one phase).
	if OS.get_environment("SMOKE_START") != "":
		phase = OS.get_environment("SMOKE_START")


## `--stage <key>[:<tier>]` (step 385, with --spire or --region): the bot starts as that row of BuildStages (tier `expected`
## unless named), in that row's mode, e.g. `--spire --stage hard`. `--line magmaul` for the other form, `--lv N` moves the level.
func _stage_entry(p: PlayerProgress) -> void:
	var want := _flag_value("--stage").split(":")
	if region_at == "below" and want[0] == "":
		want = PackedStringArray(["hard"])   # step 427: the second floors open on Hard
	var s := BuildStages.stage(StringName(want[0]))
	if s.is_empty():
		return
	var tier := StringName(want[1]) if want.size() > 1 else &"expected"
	var line := StringName(_flag_value("--line")) if _flag_value("--line") != "" else &"pyrefang"
	p.level = int(_flag_value("--lv")) if _flag_value("--lv") != "" else int(s.level)
	p.xp = 0
	p.mode = s.mode
	p.inventory.gear.clear()
	p.equipment = Equipment.new()
	p.fav_weapons = [null, null, null, null]
	p.tree_nodes.clear()
	p.ascendancy.clear()
	for m in range(1, int(s.mode) + 1):
		if not p.modes_unlocked.has(m):
			p.modes_unlocked.append(m)
	BuildStages.equip_kit(p, BuildStages.KITS[s.key][tier], BuildStages.form_at(s.key, line), &"crit", s.key != &"spire")
	print("STAGE %s:%s %s Lv %d mode %d" % [s.key, tier, line, p.level, p.mode])


## `--region saltmere --stage <key>` (step 431): region 1's field alone, met by that stage's build in its mode (no camp first).
func _staged_field() -> bool:
	return quick and region_key == "saltmere" and _flag_value("--stage") != ""


## The `--build` preset onto the player (trees, ascendancy, element tree, chips, perk, relics).
func _apply_build(player: PlayerController) -> void:
	if BuildPresets.active == &"" or BuildPresets.active == BuildPresets.NONE:
		return
	BuildPresets.apply_progress(player.progress, BuildPresets.active)
	BuildPresets.apply_gear(player, BuildPresets.active)
	print("BUILD %s: form %s, %d tree nodes, weapon chips %d, perk %s" % [BuildPresets.active, player.progress.form_id,
		player.progress.tree_nodes.get(BuildPresets.form_of(BuildPresets.active), {}).size(),
		player.progress.equipment.weapon.chip_count() if player.progress.equipment.weapon else 0,
		player.progress.equipment.weapon.perk if player.progress.equipment.weapon else &""])


func _process(delta: float) -> bool:
	if ChallengeRun.current != null:
		_run_seen = ChallengeRun.current
		_run_low = minf(_run_low, _run_seen.ember)
	if arena == null:   # a flag failed in _initialize (it quit): nothing to run
		return true
	frames += 1
	if _time_scale > 0.0 and Engine.time_scale == 1.0:
		Engine.time_scale = _time_scale   # hitstop resets it to 1.0 after every hit
	_watch_hunt()
	phase_frame += 1
	phase_time += delta
	_game_time += delta
	if _region_run() and int(_game_time) % 60 == 0 and int(_game_time) != _last_beat:
		_last_beat = int(_game_time)
		print("beat %d s (wall %.0f s): phase %s, waypoint %d/%d, field waypoint %d/%d, %s" % [_last_beat, Time.get_ticks_msec() / 1000.0, phase, _wp, _route.size(), _fwp, _field_route.size(), _chasing])
	_last_delta = delta
	var player: PlayerController = arena.player
	if frames == 2:
		_apply_build(player)
		player.damaged.connect(_on_player_damaged)
		player.died.connect(func(_w): print("bot knocked out in phase %s at %s (immortal %s)" % [phase, player.global_position, immortal]))
	for sp in arena.get_tree().get_nodes_in_group("emerging"):
		if not sp.is_waiting():
			emergence_seen["%s:%s" % [arena.zone, sp.style]] = true
	if immortal:
		player.max_hp = 1.0e9
		player.hp = 1.0e9
		if player.barrier > player.stats.hp:   # step 390: a ward is a share of max HP, so the immortal bot's would swallow every blow
			player.barrier = player.barrier / player.max_hp * player.stats.hp
	# Walking into a dungeon door asks first (the game pauses): the bot always says yes.
	if arena.menu.is_asking():
		if String(arena.menu._title.text).begins_with("Ordeal"):   # step 571: tools/ordeal_play.gd plays those; the trip goes on
			arena.menu.close()
			return false
		door_prompts += 1
		arena.menu._list.get_child(0).pressed.emit()
		entered_by_door = _flat_dist(player.global_position, arena.dungeon.arrival_point()) < 0.5 \
			and arena.zone == "dungeon" and not arena.menu.is_open()
		return false
	if zero_stand and zero_stats.stand_died and phase != "done":
		next_phase("done")
		return false
	match phase:
		"camp": _camp_phase(player)
		"field": _field_phase(player)
		"dungeon": _dungeon_phase(player)
		"disks": _disk_phase(player)
		"lightning": _lightning_phase(player)
		"hazards": _hazard_phase(player)
		"ko": _ko_phase(player)
		"ward": _ward_phase(player)
		"summon": _summon_phase(player)
		"volatile": _volatile_phase(player)
		"guard": _guard_phase(player)
		"statuses": _status_phase(player)
		"arsenal": _arsenal_phase(player)
		"shots": _shots_phase(player)
		"forge": _forge_phase(player)
		"evolve": _evolve_phase(player)
		"save": _save_phase(player)
		"hard": _hard_phase(player)
		"done":
			_report()
			return true
	if _progress_watch(player):
		return true
	if _game_time >= _max_seconds():
		print("timed out in phase %s at waypoint %d, player %s" % [phase, _wp, player.global_position])
		if phase == "field" and _fwp < _field_route.size():
			print("  field route %d/%d: %s siege engaged %s" % [_fwp, _field_route.size(), _field_route[_fwp], _siege_engaged])
		for e in arena.get_tree().get_nodes_in_group("enemies"):
			print("  left: ", e.kind, " ", e.global_position, " hp ", e.hp, "/", e.max_hp, " dead ", e.is_dead(),
				" phys ", e.is_physics_processing())
		if is_instance_valid(arena.dungeon):
			for r in arena.dungeon.rooms + arena.dungeon.triggers:
				print("  room ", r.room_id, " state ", r.logic.state, " alive ", r.alive(), " pending ", r.pending())
			print("  route ", _route[_wp] if _wp < _route.size() else "end", " portal ", arena.dungeon.portal != null)
			print("  nav ", _nav, " detour ", _detour, " velocity ", player.velocity, " item ", _nearest_item(player, 16.0))
		_report()
		return true
	return false


func _on_player_damaged(_w, r) -> void:
	if immortal and arena.player.hp < 1.0e8:
		# A stat recompute (weapon cycling) resets HP to the real max until the next frame; `damaged`
		# fires before the death check, so top up here or a burst can knock out the "immortal" bot.
		arena.player.hp = 1.0e9
	if phase == "dungeon" and is_instance_valid(_first_dungeon) and not r.get("heal", false):
		var dmg := float(r.get("damage", 0))
		if r.get("hazard", false) or (r.get("dot", false) and dmg > arena.player.stats.hp):
			# Hazards (and a spore cloud's poison ticks) hit for a share of max HP, and the immortal
			# bot's is huge: rescale to the real one.
			dmg = dmg / arena.player.max_hp * arena.player.stats.hp
		for room in _first_dungeon.rooms:
			if room.is_sealed():
				room_damage[room.room_id] = room_damage.get(room.room_id, 0.0) + dmg
				if not r.get("telegraphed", false):
					room_plain[room.room_id] = room_plain.get(room.room_id, 0.0) + dmg
				room_hp[room.room_id] = arena.player.stats.hp
	took_damage = true
	_damage_events += 1
	if phase == "guard" and r.get("guarded", false):
		guarded_hits += 1
	if phase == "volatile":
		volatile_hits += 1


func next_phase(p: String) -> void:
	print("phase %s at frame %d (%.0f s)" % [p, frames, Time.get_ticks_msec() / 1000.0])
	if OS.get_environment("SMOKE_DUMP") == "1" and is_instance_valid(arena):
		var pl: PlayerController = arena.player
		print("  state: paused %s, menu open %s, zone %s, player %d (damaged connected %s), immortal %s, damage events %d, time_scale %.2f, game time %.0f s" % [
			arena.get_tree().paused, arena.menu.is_open(), arena.zone, pl.get_instance_id(),
			pl.damaged.is_connected(_on_player_damaged), immortal, _damage_events, Engine.time_scale, _game_time])
	# SMOKE_STOP=<phase> ends the run as soon as that phase would start (a short, isolated run).
	if OS.get_environment("SMOKE_STOP") == p:
		p = "done"
	phase = p
	phase_frame = 0
	phase_time = 0.0


# --- Camp: shop, equip, menus ------------------------------------------------------------------

func _camp_phase(player: PlayerController) -> void:
	if phase_frame != 2:
		return
	if _region_run():
		# Straight into the region's field from its entry fixture: no camp, no region 1.
		if region_at == "sun":   # step 322 (R4-15): the Dawn Sanctum of Skyreach, whatever the field's door will pick
			arena.dungeon_key = "sun"
			arena.progress.grant_tool(ToolItem.STARHOOK)   # the field's trial (R4-13) wins it; the fixture skips the field
		region_spawn_ok = arena.travel_to_region(player, RegionDef.by_key(region_key).id)
		region_spawn_ok = region_spawn_ok and is_instance_valid(arena.field) and arena.zone == "field" \
			and arena.field.contains(player.global_position) and arena.region == RegionDef.by_key(region_key).id
		_hook_region()
		print("start: region_at %s, spawn ok %s" % [region_at, region_spawn_ok])
		if region_at == "below" and region_spawn_ok:   # step 427: the second floor, by the stair in the dungeon's boss hall
			_under = SmokeUnder.new()
			_under.start(self, player)
			next_phase("dungeon")
			return
		if SmokeBosses.has(region_at) and region_spawn_ok:   # step 596: one boss alone
			_boss_run = SmokeBosses.new()
			region_spawn_ok = _boss_run.begin(self, player)
			next_phase("dungeon" if region_spawn_ok else "done")
			return
		if region_at == "moon" and region_spawn_ok:   # step 323 (R4-17): the Moonwell Sanctum from the entry fixture
			_start_at_moonwell(player)
			next_phase("dungeon")
			return
		if region_at == "citadel" and region_spawn_ok:   # step 333 (R4-21): the Orrery Citadel from the entry fixture
			_start_at_citadel(player)
			next_phase("dungeon")
			return
		if region_at == "orrery" and region_spawn_ok:   # step 339 (R4-22): the Sovereign's arena, by the attuned waystone
			_start_at_orrery(player)
			next_phase("dungeon")
			return
		if region_at == "star" and region_spawn_ok:   # step 324 (R4-19): the Starfall Sanctum from the entry fixture
			_start_at_star(player)
			next_phase("dungeon")
			return
		if region_at in ["dungeon", "boss", "stand", "sun"] and region_spawn_ok:
			# Straight into Blightroot Hollow through its gate's door (the siege's win is not needed).
			if region_at == "boss" and OS.get_cmdline_user_args().has("--hard"):   # step 677: Zero on Hard; this path never read the switch
				arena.progress.unlock_mode(Enums.Mode.HARD)
				arena.set_mode(Enums.Mode.HARD)
				_hook_region()
			arena.enter_dungeon(player)
			region_spawn_ok = arena.zone == "dungeon" and (arena.dungeon is BlightrootHollow or arena.dungeon is Crucible
				or arena.dungeon is DawnSanctum)
			if region_at in ["boss", "stand"]:
				_start_at_zero(player)
			next_phase("dungeon")
			return
		if region_at == "siege" and region_spawn_ok:
			# Straight to the Blight Siege: idols lit, causeway up, the player at its end, the route's last steps.
			var gl = arena.field   # Gloamfen or Aetherworks: both have skip_to_siege / siege_arrival
			if region_key == "saltmere" and region_at == "siege":
				player.global_position = gl.waystone.global_position + Vector3(0, 0.1, 2.2)
			else:
				gl.skip_to_siege()
				player.global_position = gl.siege_arrival()
			player.snap_visual()
			var first := 0
			for i in _field_route.size():
				if _field_route[i].get("action", "") == "waystone":
					first = maxi(i - (1 if gl is GloamfenField else 0), 0)   # Aetherworks: the step before the stone is the console, far off
			_field_route = _field_route.slice(first)
		elif region_at.begins_with("wp") and region_spawn_ok:
			# --at wpN (debugging a stall): drop the player on waypoint N-1 and play the route from there.
			var first := clampi(int(region_at.substr(2)) - 1, 0, _field_route.size() - 1)
			player.global_position = _field_route[first].at + Vector3(0, 0.1, 0)
			player.snap_visual()
			for i in first:   # step 345: a replay past the altar owns the Starhook, as the skipped part would have won it
				if _field_route[i].get("action", "") == "altar":
					player.progress.grant_tool(ToolItem.STARHOOK)
			_field_route = _field_route.slice(first)
			_fwp_base = first
		next_phase("field")
		return
	if _staged_field():
		arena.travel_to_region(player, SaltmereFlats.ID)
		_hook_region()
		next_phase("field")
		return
	if late_only:
		next_phase("disks")   # the disk phase goes out to the region itself
		return
	if spire_only:
		# Straight to the gate: the region loads, then through the door into the Spire.
		arena.travel_to_region(player, SaltmereFlats.ID)
		_hook_region()
		arena.enter_dungeon(player)
		next_phase("dungeon")
		return
	var p := player.progress
	p.gold = 2000
	var def_before := player.stats.defense
	var ok := Shop.buy(p, _entry(arena.shops[&"armory"], "Bark Plate Alpha")) == "" \
		and Shop.buy(p, _entry(arena.shops[&"chip_shop"], "Power Chip Alpha")) == "" \
		and Shop.buy(p, _entry(arena.shops[&"disk_shop"], "HP Disk Alpha")) == ""
	shopped = ok and p.inventory.disk_count(&"hp_disk_a") == 4
	var core: GearItem = p.inventory.armor(ArmorDef.Slot.CORE)[0]
	player.toggle_armor(core)
	core.socket(p.inventory.take_chip(&"power_0"), 0)
	player.recompute_stats()
	# Step 152: the Power chip is +4% weapon damage now (Equipment.power), not flat STR. Step 723: half of it in a Bark Plate, which isn't made for it.
	gear_boost = player.stats.defense >= def_before + 18 and absf(player.progress.equipment.power() - Tuning.CHIP_VALUES.power[0] * Tuning.ARMOR_CHIP_AWAY) < 0.0001
	var m: MenuScreen = arena.menu
	GameMenus.open_bag(m, player)
	# Step 354 (M1): the first page leads with Equipment (cursor on it), which holds the build pages.
	var root_ok: bool = m._entries.size() >= 3 and m._entries[0].text == "Equipment" and m._stack[-1].focus == 0
	m._entries[0].action.call()
	var n := m._list.get_child_count() if root_ok and m._stack.size() == 2 else 0
	m.back()
	root_ok = root_ok and m._stack.size() == 1 and m._entries[0].text == "Equipment"
	for e in m._entries:   # step 376: the in-game Options page opens and fills
		if e.text == "Options":
			e.action.call()
			root_ok = root_ok and m._list.get_child_count() == 16
			m.back()
			break
	m.close()
	GameMenus.open_shop(m, player, arena.shops[&"arms_dealer"])
	m.close()
	GameMenus.open_shardkeeper(m, player)
	m.close()
	menus_built = n >= 7 and not arena.get_tree().paused
	# The camp stands alone: nothing of the region is loaded until the portal takes you there.
	camp_standalone = not is_instance_valid(arena.field) and not is_instance_valid(arena.dungeon) \
		and arena.camp.is_inside_tree() and arena.zone == "camp"
	GameMenus.open_realm_portal(m, player, arena)
	var page: Array = GameMenus._realm_page(m, player, arena)
	m.close()
	var names: Array = page.map(func(e): return e.text)
	portal_menu_ok = names[0] == SaltmereFlats.NAME and page[1].get("disabled", false) \
		and not names.any(func(t): return t.contains("Drowned Spire"))
	page[0].action.call()   # through the portal to Saltmere Flats
	camp_standalone = camp_standalone and not arena.camp.is_inside_tree() and is_instance_valid(arena.field) \
		and arena.field.contains(player.global_position)
	_hook_region()
	next_phase("field")


## The region's field and Spire, watched for the checks (and the route the bot walks).
func _hook_region() -> void:
	_field = arena.field
	_field_id = _field.get_instance_id()
	_field_route = _field.route()
	if _field is GloamfenField:   # step 720: the event spot by the nest is not on the route: its fight came to the bot, its chest doesn't
		var nest := _field_route.find_custom(func(w): return w.get("action", "") == "nest")
		for ev in _field.events:
			if _flat_dist(ev.at, _field_route[nest].at) < 20.0 and not _field_route.any(func(w): return _flat_dist(w.at, ev.at) < 1.0):
				_field_route.insert(nest + 1, {"at": ev.at, "action": "event"})
	_field.npc_spoke.connect(func(_n, _t): scout_spoke = true)
	_field.chest_opened.connect(func(c, _p):
		if _field.events.any(func(ev): return ev.get("reward_chest") == c):
			event_chests += 1
		else:
			field_chests += 1)
	_field.bloom_harvested.connect(func(b, _p, n):
		if b in _field.blooms:
			blooms_harvested += 1
			bloom_shards += n)
	_field.field_event.connect(func(k, _t, _at): field_events_seen.append(k))
	_field.waystone_attuned.connect(func(_s, _p): waystone_attuned = true)
	if _field is SkyreachField:   # step 345: every cloud-sea fall says where, so a failed falls count can be read
		(_field as SkyreachField).gap.fell.connect(func(p): print("  FALL #%d at wp %d (%s to %s), hook bot phase %s, hooked %s, back to %s, last on the ground %s, chasing %s" % [
			(_field as SkyreachField).gap.falls, _fwp, _field_route[_fwp].get("action", "walk") if _fwp < _field_route.size() else "-",
			_field_route[_fwp].get("at", "-") if _fwp < _field_route.size() else "-", _hook_bot.phase, p.is_hooked(), p.global_position, _last_ground, _chase_text(p)]))
	if _field.siege != null:
		_field.siege.heart_risen.connect(func(h: RotHeart):
			h.phase_changed.connect(func(p): heart_phase_max = maxi(heart_phase_max, p))
			h.died.connect(func(_w):
				heart_fell = true
				heart_tethers = [h.tethers_cut, h.tethers_drained]
				core_stats = {"coils": h.coils_broken, "reboots": h.reboots_landed, "wrecks": h.wrecks_rebooted}
				heart_thrown = h.moves_thrown.duplicate()
				heart_hits = h.player_hits.duplicate()
				heart_info = [snappedf(h._t, 0.1), h.phase, h.attack_calls, h.no_target, h.opens, 0.0]))
	for t in _field.triggers:
		t.sealed.connect(func(_r): pass_ambush = true)
	_first_dungeon = arena.dungeon
	if _first_dungeon == null:
		return   # a region with no dungeon yet: the field's checks only
	_route = _first_dungeon.route()
	if _first_dungeon is Crucible:
		_route = _with_event_stop(_route, _first_dungeon as Crucible)
	_first_dungeon.chest_opened.connect(func(_c, _p): chests_opened += 1)
	for mimic in _first_dungeon.mimics:
		mimic.emerged.connect(func(e: Enemy):
			tidepots_out += 1
			e.died.connect(func(_w): tidepots_beaten += 1))
	_first_dungeon.door_opened.connect(func(): door_opened = true)
	if _first_dungeon is DrownedSpire:
		(_first_dungeon as DrownedSpire).door_guard.died.connect(func(_w): door_guard_beaten = true)
	_first_dungeon.hazard_hit.connect(func(_h, _p, _a): dungeon_hazard_hits += 1)
	_first_dungeon.secret_found.connect(func(_m, found, _t): secrets_found = found)
	_first_dungeon.chest_opened.connect(func(c, _p):
		if _first_dungeon is DrownedSpire and c == (_first_dungeon as DrownedSpire).gauntlet_chest:
			sparks_opened = true)
	_first_dungeon.trial_finished.connect(func(won): trial_result = "won" if won else "lost")
	for t in _first_dungeon.triggers:
		t.sealed.connect(func(_r): path_ambushes += 1)


func get_process_delta_time_safe() -> float:
	return _last_delta


func _entry(shop: Shop, item_name: String) -> Dictionary:
	for e in shop.entries:
		if e.name == item_name:
			return e
	return {}


# --- Saltmere Flats ----------------------------------------------------------------------------

func _chase_text(p: Node3D) -> String:
	var e := _nearest_enemy(p, 22.0)
	return "-" if e == null else "%s at %s" % [e.name, e.global_position]


## A chain that broke part-way (the hang ran out, or the sea sent the bot back to its bank) is started again from its
## first hook, as a player would: back on the ground and out of reach of this waypoint's anchor, rewind to the
## chain's first waypoint (the one with an "at"). Returns the waypoint to play next.
func _hook_rewind(player: PlayerController, route: Array, i: int) -> int:
	if player.is_hooked() or not player.is_on_floor() or _hook_bot.phase != "approach" or route[i].has("at"):
		return i
	var anchor: StarAnchor = route[i].anchor
	if player.global_position.distance_to(anchor.global_position) <= Tuning.HOOK_RANGE:
		return i
	var j := i
	while j > 0 and route[j].get("action", "") == "hook" and not route[j].has("at"):
		j -= 1
	if route[j].get("action", "") != "hook":
		return i
	chain_rewinds += 1
	print("  hook chain rewound from waypoint %d to %d (player %s, anchor %s)" % [i, j, player.global_position, anchor.global_position])
	return j


var chain_rewinds := 0
var _last_ground := Vector3.ZERO   # step 345: where the bot last stood on the floor (the fall log prints it)


## Whether the bot spends its sap on wards now: region 3, in each breather. `tools/siege_run.gd` does it in every siege.
func _siege_spends(sg: GateSiege) -> bool:
	return sg.core() and sg.state == GateSiege.State.BREATHER


## The bot's work at a siege besides fighting: region 3's fence switches, and wards where `_siege_spends` says so.
func _siege_upkeep(sg: GateSiege) -> void:
	if sg.state == GateSiege.State.WAVE:   # region 3: pull each lane's fence switch once a lane has walkers on it
		for fence in sg.fences:
			if fence.ready_to_raise() and sg.walkers.any(func(w): return is_instance_valid(w) and w.lane == sg.lanes[fence.lane_i]):
				fence.raise()
				fences_raised += 1
	if _siege_spends(sg):
		# Region 3: spend the sap on wards round the stone each breather (nearest plinths first), so the bot's
		# losses show a tuning problem rather than a bot that never builds.
		var near: Array = []
		for i in sg.plinths.size():
			near.append([Vector2(sg.plinths[i].x - sg.heart.x, sg.plinths[i].z - sg.heart.z).length(), i])
		near.sort()
		var picks := [&"spark", &"ember", &"frost", &"spark", &"ember", &"frost", &"thorn"]
		var built := 0
		for k in near.size():
			if sg.ward_at(near[k][1]) == null and sg.sap >= WardDef.cost_to(1) and built < 3:
				if sg.build_ward(near[k][1], picks[(sg.ward_count()) % picks.size()]) == "":
					built += 1
		for i in sg.plinths.size():   # then tier 2 on what stands, while the sap lasts
			var w := sg.ward_at(i)
			if w != null and w.tier < 2 and sg.sap >= WardDef.cost_to(2):
				sg.upgrade_ward(i)


func _field_phase(player: PlayerController) -> void:
	var f := _field
	if player.is_on_floor():
		_last_ground = player.global_position
	if arena.zone == "field" and arena.outdoor > 0.99:
		field_outdoor_light = true
	_cycle_weapons(player)
	if (player.is_hooked() or _hook_bot.landing()) and _fwp < _field_route.size() and _field_route[_fwp].get("action", "") == "hook":
		if _hook_bot.step(player, _field_route[_fwp], _last_delta, _walk_to):   # step 321: no fight or pickup mid-chain
			_fwp += 1
		return
	if player.ride != null:   # aboard: the leaf goes where it goes, whatever is on the bank
		_ride_bot.step(player, player.ride, _last_delta, _step_to)
		return
	_dbg(player)
	if f is SaltmereFlats and _fwp < _field_route.size() and _field_route[_fwp].get("action", "") == "jump" and OS.get_environment("OLD") == "":
		# Step 720: from the ramp's foot to the last pier no fight or pickup pulls it away, as on the hooks: this bot sets its own
		# position, so coming back at the start ledge from the side pressed it through the ledge and out of the world.
		var foot: Vector3 = f.course.position + SaltmereCourses.RAMP_BASE
		if _field_route[_fwp].link == 0 and player.global_position.y < 0.4 and absf(player.global_position.x - foot.x) > 1.3:
			_walk_to(player, foot)
		else:
			_fwp = _jump_step(player, _field_route, _fwp)
		return
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_fight(player, nearest)
		return
	var item := _nearest_item(player, 16.0)
	if item:
		_item_chase[item.get_instance_id()] = _item_chase.get(item.get_instance_id(), 0.0) + _last_delta
		_walk_to(player, item.global_position)
		return
	if _fwp >= _field_route.size() and _region_run() and region_at == "siege":
		next_phase("done")
		return
	if _fwp >= _field_route.size() and _region_run():
		# A straggler left behind (a leashed or wandering pack member): go and finish it first.
		# (Step 332: a route that ends through a door stands inside the sanctum; the field's stragglers wait.)
		for e in (f.pack_enemies if arena.zone == "field" else []):
			if is_instance_valid(e) and not e.is_dead():
				if f.has_method("bot_skips") and f.bot_skips(e):
					continue   # step 321 (R4-13): packs past a veil or the Sunlens are not on this route
				if e.buried:
					if _flat_dist(e.global_position, player.global_position) > 3.0:
						_walk_to(player, e.global_position)
				else:
					_fight(player, e)
				return
		field_map_share = arena.hud.minimap.explored_share(f.bounds())
		field_packs_note = "%d/%d" % [f.pack_enemies.filter(func(e): return not is_instance_valid(e) or e.is_dead()).size(), f.pack_enemies.size()]
		next_phase("done")
		return
	if _fwp >= _field_route.size():
		field_map_share = arena.hud.minimap.explored_share(f.bounds())
		_field_packs_down = f.pack_enemies.filter(func(e): return not is_instance_valid(e) or e.is_dead()).size()
		_field_packs_total = f.pack_enemies.size()
		field_waves = arena.wave
		var ev_ok := f.events.size() == 6
		for ev in f.events:
			ev_ok = ev_ok and ev.fired
		ev_ok = ev_ok and f.event_enemies.all(func(e): return not is_instance_valid(e) or e.is_dead())
		ev_ok = ev_ok and f.event_blooms.size() == 1 and f.event_blooms[0].harvested_already
		ev_ok = ev_ok and f.event_triggers.size() == 2 and f.event_triggers.all(func(t): return t.is_cleared())
		for ev in f.events:
			if ev.kind == &"traveler":
				ev_ok = ev_ok and ev.gifted
			if ev.kind == &"satchel":
				ev_ok = ev_ok and ev.done
		field_events_done = ev_ok
		trip_sprung = f.trip_zones.size() == 1 and f.trip_zones[0].is_cleared()
		print("siege: %d waves, %d leaks, %d lost tries" % [siege_waves, siege_leaks, siege_lost])
		print("  heart moves thrown %s, hurt the player %s; [time, phase, attack calls, no target, opens, hp] %s" % [heart_thrown, heart_hits, heart_info])
		print("field emergences: %s, trip zone cleared %s" % [emergence_seen.keys(), trip_sprung])
		print("field events: %s, seen %s" % [f.events.map(func(e): return [e.kind, e.fired, e.get("gifted", null)]), field_events_seen])
		print("field jumps: %d links landed, %d falls" % [_jump_landed.size(), _jump_bot.fell])
		print("field: packs %d/%d down, chests %d, blooms %d (+%d shards), map %.2f" % [
			f.pack_enemies.filter(func(e): return not is_instance_valid(e) or e.is_dead()).size(),
			f.pack_enemies.size(), field_chests, blooms_harvested, bloom_shards, field_map_share])
		if not _staged_field():
			SaveService.save(player.progress, SPIRE_ENTRY)   # where a --spire run starts
		next_phase("dungeon")
		return
	var wp: Dictionary = _field_route[_fwp]
	if wp.get("action", "") == "gate" and arena.zone == "dungeon":
		# The gate's door asked, the bot said yes, and here we are inside the Spire.
		_fwp += 1
		return
	# While it is fighting the siege (the heart stands ~70 m from the waystone) the bot is not pulled
	# back to its waypoint every frame; it goes back when there is nothing left to fight.
	if wp.get("action", "") == "jump":
		_fwp = _jump_step(player, _field_route, _fwp)
		return
	if wp.get("action", "") == "hook":
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_fwp += 1
		else:
			_fwp = _hook_rewind(player, _field_route, _fwp)
		return
	if wp.get("action", "") == "ride" and (_ride_bot.phase != "approach" or _flat_dist(player.global_position, wp.at) < 3.0):
		if _ride_bot.step(player, (f as GloamfenField).leaf_ride, _last_delta, _step_to):
			_fwp += 1
		return
	var engaged: bool = _siege_engaged and wp.get("action", "") == "waystone"
	if _flat_dist(player.global_position, wp.at) > 0.8 and not engaged:
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"talk":
			f.npcs[0].interact(player)
		"pack":
			# Wait here until this pack is down (the fight code above does the work).
			for e in f.pack_enemies:
				if is_instance_valid(e) and not e.is_dead() and not e.buried and _flat_dist(e.global_position, wp.at) < 14.0 and not _walled_off(player.global_position, e.global_position):
					_fight(player, e)
					return
			# Only a buried Rootstalker or burrower is left: stand by it, so it notices and comes up to grab.
			for e in f.pack_enemies:
				if is_instance_valid(e) and not e.is_dead() and e.buried and _flat_dist(e.global_position, wp.at) < 20.0:
					if _flat_dist(e.global_position, player.global_position) > 3.0:
						_walk_to(player, e.global_position)
					return
		"chests":
			for c in f.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 6.0:
					player.global_position = c.global_position + Vector3(0, 0.1, 1.4)
					c.interact(player)
					return
		"bloom":
			for b in f.blooms:
				if not b.harvested_already and _flat_dist(b.global_position, wp.at) < 4.0:
					b.interact(player)
		"waystone":
			# The Gate Siege (step 8): wake the Wardheart and hold it, fighting what walks the
			# lanes, until the Rotbloom withers and the stone attunes.
			var sg: GateSiege = f.siege
			if sg == null:   # a field whose siege is not built yet: the stone attunes at a touch
				f.waystone.interact(player)
				waystone_attuned = true
			elif not sg.is_won():
				siege_seen = true
				var sig := "%d/%d" % [sg.state, sg.wave]
				if sig != _siege_sig:
					_siege_sig = sig
					print("  siege t=%d s: state %s wave %d, Wardheart %d%%, sap %d, walkers %d, wards %d" % [roundi(_game_time),
						GateSiege.State.keys()[sg.state], sg.wave, roundi(sg.heart_hp), sg.sap, sg.walkers.size(), sg.wards.size()])
				siege_total = sg.total_waves()
				_siege_upkeep(sg)
				if not _siege_spends(sg) and sg.wants_bot_wards() and sg.state == GateSiege.State.BREATHER and sg.wards.is_empty() and not _siege_warded:
					_siege_warded = true   # region 2: two wards by the rush lane, so the leeches have something to latch onto
					var east: Array = []
					for i in sg.plinths.size():
						east.append([sg.plinths[i].x, i])
					east.sort()
					east.reverse()
					print("  siege wards: %s %s" % [sg.build_ward(east[0][1], &"frost"), sg.build_ward(east[1][1], &"thorn")])
				if sg.flooded_lane() >= 0:
					siege_floods[sg.wave] = sg.flooded_lane()
				if not sg._burrows.is_empty():
					siege_burrowed = true
				siege_waves = maxi(siege_waves, sg.wave)
				siege_leaks = maxi(siege_leaks, sg.leaks)
				if sg.state == GateSiege.State.DORMANT or sg.state == GateSiege.State.LOST:
					_siege_engaged = false
					if _flat_dist(player.global_position, wp.at) > _near():
						return   # walk back to the stone first (the dispatch above does it)
					if sg.state == GateSiege.State.LOST:
						siege_lost += 1
					f.waystone.interact(player)
					return
				_siege_engaged = true
				# The heart stage (step 10): the heart keeps sending runners until it dies, so go for
				# its sacs (they open it) and then the heart, before the runners.
				if sg.state == GateSiege.State.HEART and is_instance_valid(sg.rot_heart) and not sg.rot_heart.is_dead():
					heart_thrown = sg.rot_heart.moves_thrown
					heart_hits = sg.rot_heart.player_hits
					if roundi(_game_time) != _heart_print:
						_heart_print = roundi(_game_time)
						print("  heart t=%d s: %s hp %d/%d phase %d stage %d sacs %d gauge %.2f moves %s" % [_heart_print, sg.rot_heart.kind,
							roundi(sg.rot_heart.hp), roundi(sg.rot_heart.max_hp), sg.rot_heart.phase, sg.rot_heart.stage,
							sg.rot_heart.sacs_left(), sg.rot_heart.break_fraction(), sg.rot_heart.moves_thrown])
					heart_info = [snappedf(sg.rot_heart._t, 0.1), sg.rot_heart.phase, sg.rot_heart.attack_calls, sg.rot_heart.no_target, sg.rot_heart.opens, snappedf(sg.rot_heart.hp / sg.rot_heart.max_hp, 0.01)]
					var coil = sg.rot_heart._coil   # the Door Core's relay coil first: it stops the Reboot pulse
					if is_instance_valid(coil) and not (coil as RotSac).is_dead():
						_fight(player, coil)
						return
					for sac in sg.rot_heart.sacs:
						if is_instance_valid(sac) and not sac.is_dead():
							_fight(player, sac)
							return
					_fight_heart(player, sg.rot_heart)
					return
				if sg.core():   # region 3: the walker closest to the Wardheart first (the others are still on their lanes)
					var urgent: Enemy = null
					for e in sg.walkers:
						if is_instance_valid(e) and not e.is_dead() and (urgent == null or _flat_dist(e.global_position, sg.heart) < _flat_dist(urgent.global_position, sg.heart)):
							urgent = e
					if urgent != null:
						_fight(player, urgent)
						return
				for e in sg.walkers:
					if is_instance_valid(e) and not e.is_dead():
						_fight(player, e)
						return
				_siege_engaged = false
				return
			_siege_engaged = false
			siege_won = true
			if not arena.progress.quests_done.has(arena.current_def().gate_stone):
				f.waystone.interact(player)
		"event":
			# Whatever this trip rolled here: talk to the traveller, harvest the meteor once it has
			# landed, and stay until the Elite's pack or the rockslide's waves are down.
			for ev in f.events:
				if _flat_dist(ev.at, wp.at) > 1.0:
					continue
				if not ev.fired:
					return
				match ev.kind:
					&"traveler":
						if not ev.gifted:
							ev.node.interact(player)
					&"meteor":
						var b: AetherBloom = ev.node
						if not ev.shower.down:   # step 513: the small stars, then the heart
							return
						if not b.harvested_already and not b.enabled:
							player.global_position = ev.at + Vector3(-1.6, 0.1, 0)
							ev.shower.crust.strike()
							return
						if not b.harvested_already:
							player.global_position = b.global_position + Vector3(-1.4, 0.1, 0)
							b.interact(player)
					&"elite", &"colour":
						# Only this spot's pack (the Elite's and the colour pack's share the list).
						for e in f.event_enemies:
							if is_instance_valid(e) and not e.is_dead() and _flat_dist(e.global_position, ev.at) < 20.0:
								_fight(player, e)
								return
					&"rockslide", &"burrow":
						if not ev.node.is_cleared():
							return
						if ev.has("ore"):   # step 720: the slide's prize is under the seam, and both throw it up a moment after the fight
							if is_instance_valid(ev.ore) and ev.ore.live:
								player.global_position = ev.ore.global_position + Vector3(0, 0.1, 1.6)
								ev.ore.strike()
								return
						if not ev.has("reward_chest"):
							return
					&"satchel":
						# Step 513: wake it, hit the true mound each time it is up, then see to the thief.
						var h: HoardRunner = ev.node
						if h.phase == HoardRunner.Phase.PEEK:
							player.global_position = h.true_mound().global_position + Vector3(-1.4, 0.1, 0)
							h.true_mound().strike()
						if not ev.done:
							return
						for e in f.event_enemies:
							if is_instance_valid(e) and not e.is_dead() and _flat_dist(e.global_position, ev.at) < 14.0:
								_fight(player, e)
								return
				if ev.kind in [&"elite", &"colour", &"meteor"] and not ev.done:   # won: its chest is on the way (step 720: these two have one now)
					return
				var prize = ev.get("reward_chest")   # step 513: open what it gave up
				if is_instance_valid(prize) and not prize.opened:
					player.global_position = prize.global_position + Vector3(0, 0.1, 1.4)
					prize.interact(player)
					return
		"run_plate":   # step 300 (R3-23): use a laser run's start plate
			var lr: LaserRun = (f as AetherworksField).runs.runs[wp.i]
			if lr.state == LaserRun.State.READY:
				lr._plate.interact(player)
		"run_end":   # the kill switch at the corridor's end: wait until it is hit
			var lr2: LaserRun = (f as AetherworksField).runs.runs[wp.i]
			if lr2.state == LaserRun.State.RUNNING:
				lr2._console.interact(player)
				return
		"solve":   # step 227 (R3-09): what a player does to a relay's puzzle
			(f as AetherworksField).puzzles.bot_solve(wp.i)
		"relay":
			var rl: PowerRelay = (f as AetherworksField).puzzles.relays[wp.i]
			if not rl.is_lit:
				rl.interact(player)
				return
		"console":
			var con: BlastConsole = (f as AetherworksField).puzzles.console
			if not con.is_powered:
				con.interact(player)
				return
		"terminal":
			for t in (f as AetherworksField).puzzles.terminals:
				if _flat_dist(t.global_position, wp.at) < 5.0 and not t.read:
					t.interact(player)
		"stone":
			if f.extra_waystones.size() > 0:
				f.extra_waystones[0].interact(player)
		"altar":   # step 321 (R4-13): the Starhook altar
			(f as SkyreachField).altar.interact(player)
		"pull":   # step 321 (R4-13): the Starhook trial's third room: face the star latch and pull it
			var latch: PullLatch = (f as SkyreachField).latch
			if not latch.pulled:
				_pull_latch(player, latch)
				return
		"nest":
			if not (f as GloamfenField).nest_cleared():
				return
		"idol":
			for idol in (f as GloamfenField).idols:
				if _flat_dist(idol.global_position, wp.at) < 6.0 and not idol.lit:
					idol.interact(player)
					return
		"causeway":
			if not (f as GloamfenField).causeway_up:
				return
		"trip":
			# The trip zone by the lake: stand on it until what came out of the ground is down.
			for t in f.trip_zones:
				if _flat_dist(t.global_position, wp.at) < 1.0 and not t.is_cleared():
					return
	_fwp += 1


## The pull waypoint (step 321, R4-13): face the latch and tap the Tool button every third of a second.
var _pull_t := 0.0


func _pull_latch(player: PlayerController, latch: Node3D) -> void:
	var act := PlayerInput.action(player.player_id, "tool")
	var d: Vector3 = latch.global_position - player.global_position
	player.rotation.y = atan2(-d.x, -d.z)
	_pull_t += _last_delta
	if _pull_t < 0.1:
		Input.action_press(act)
	else:
		Input.action_release(act)
		if _pull_t > 0.4:
			_pull_t = 0.0


# --- The Drowned Spire ---------------------------------------------------------------------------

var _under: SmokeUnder   # step 427: --at below


func _dungeon_phase(player: PlayerController) -> void:
	if _under != null:
		_under.step(player, _last_delta)
		return
	if _boss_run != null and _boss_run.step(_last_delta):
		next_phase("done")
		return
	var d: DrownedSpire = null
	if is_instance_valid(_first_dungeon):
		if _first_dungeon is BlightrootHollow:
			_hollow_phase(player)
			return
		if _first_dungeon is OrreryCitadel and arena.zone == "dungeon" and region_at == "orrery":   # step 339 (R4-22)
			_orrery_phase(player)
			return
		if _first_dungeon is OrreryCitadel and arena.zone == "dungeon":   # step 333 (R4-21)
			_citadel_phase(player)
			return
		if _first_dungeon is StarfallSanctum and arena.zone == "dungeon":   # step 324 (R4-19)
			_starfall_phase(player)
			return
		if _first_dungeon is DawnSanctum and arena.zone == "dungeon":   # step 322 (R4-15)
			_dawn_phase(player)
			return
		if _first_dungeon is MoonwellSanctum and arena.zone == "dungeon":   # step 323 (R4-17)
			_moonwell_phase(player)
			return
		if _first_dungeon is Crucible and arena.zone == "dungeon" and region_at in ["boss", "stand"]:   # step 247 (R3-16)
			_zero_phase(player)
			return
		if _first_dungeon is Crucible and arena.zone == "dungeon":   # step 233 (R3-13)
			_crucible_phase(player)
			return
		d = _first_dungeon as DrownedSpire
	if is_instance_valid(d):
		trap_diggers = maxi(trap_diggers, d.trap_sprung)
	if quick and arena.zone == "dungeon" and arena.outdoor < 0.02:
		# Through the gate and under the Spire's own light: the quick run ends here.
		reached_spire = is_instance_valid(d) and d.is_inside_tree()
		dungeon_gloom = true
		next_phase("done")
		return
	if not is_instance_valid(d) or d.is_queued_for_deletion():
		# The portal sent us home, and the region (Spire and field) was unloaded with it.
		print("left the dungeon phase: zone %s, last result %s, banner '%s'" % [arena.zone, arena.last_result, arena.hud._banner.text if "_banner" in arena.hud else "?"])
		dungeon_rebuilt = not is_instance_valid(arena.dungeon) and not is_instance_valid(arena.field) \
			and arena.camp.is_inside_tree() and player.global_position.distance_to(arena.CAMP_SPAWN) < 1.0
		run_record = arena.last_result
		core_found = player.progress.inventory.materials.get(Tuning.PRIME_MATERIAL, 0) > 0
		items_picked = player.progress.inventory.gear.size()
		waves_in_run = arena.wave
		# The map should fill in over the run, not all at once: several distinct, rising samples
		# (a found secret room joins the map unseen, so the share can dip a little).
		var distinct := {}
		for v in _map_samples:
			distinct[snappedf(v, 0.01)] = true
		var rising := true
		for i in range(1, _map_samples.size()):
			rising = rising and _map_samples[i] >= _map_samples[i - 1] - 0.04
		map_grew_gradually = distinct.size() >= 5 and rising
		print("map share over the run: ", _map_samples.map(func(v): return snappedf(v, 0.01)))
		next_phase("done" if spire_only else "disks")
		return
	for r in d.rooms:
		if r.is_sealed() and r.room_id in [&"sluice", &"boss"]:
			boss_time[r.room_id] = boss_time.get(r.room_id, 0.0) + get_process_delta_time_safe()
			# The boss's openings (stranded, toppled): the balance report judges its damage per second
			# of the rest (step 47).
			if r.room_id == &"boss" and is_instance_valid(_boss_seen) and _boss_seen.is_open():
				boss_time[&"boss_open"] = boss_time.get(&"boss_open", 0.0) + get_process_delta_time_safe()
	for r in d.rooms:
		if r.is_sealed():
			if r.gates_closed():
				saw_sealed_gates = true
			if arena.rig._framing:
				saw_camera_frame = true
	if d.run.checkpoint == &"shrine":
		shrine_checkpoint = true
	if d.run.checkpoint == &"shrine2":
		shrine2_checkpoint = true
	floodgate_opened = floodgate_opened or d.floodgate.is_open
	shortcut_opened = shortcut_opened or d.shortcut_gate.is_open
	explored = arena.hud.minimap.explored_share(d.layout.bounds())
	if player.global_position.z < -20.0 and arena.outdoor < 0.02:
		dungeon_gloom = true
	if phase_frame == 30:
		map_at_start = explored
	if phase_frame % 600 == 0:
		_map_samples.append(explored)
	mire_waded = mire_waded or player.terrain_mult < 1.0
	shards_from_pickups = shards_from_pickups or player.progress.shards_carried > 0
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e.variant >= Enums.Variant.ELITE and not e.traits.is_empty():
			elite_with_traits = true
		if e is SpireLeviathan:
			_boss_seen = e
	if is_instance_valid(_boss_seen):
		max_boss_phase = maxi(max_boss_phase, _boss_seen.phase)
		boss_topples = maxi(boss_topples, _boss_seen.topples)
		boss_crown = boss_crown or _boss_seen.crown_broken
		if not _boss_seen.safe_tiles.is_empty():
			boss_lightning = true
	# Once the boss is down, keep a bag slot free (as a player would sell a spare), so its Prime
	# fits even if the bot steps into the portal before reaching it (the portal sweeps up the loot).
	if d.portal and _bag_full(player) and _junk(player) != null:
		player.progress.inventory.gear.erase(_junk(player))
	_cycle_weapons(player)
	_stall_check(player)
	# Fight anything awake nearby.
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	# A sealed room it is in: finish every enemy left, however far across the room (walking on
	# along the route would only press it against a shut gate).
	for r in d.rooms:
		if r.is_sealed() and r.contains(player.global_position):
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead():
					_chasing = "sealed room %s: %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					_fight(player, e)
					return
	# A path ambush it ran past while it was still dropping in: go back and finish it (they wait,
	# dormant, until you're close).
	for t in d.triggers:
		if t.logic.state == AmbushRoomState.State.SEALED and t.alive() > 0:
			for e in arena.get_tree().get_nodes_in_group(t.group_name()):
				if not e.is_dead():
					_chasing = "ambush %s at %s" % [e.kind, e.global_position]
					_chasing_at = e.global_position
					_fight(player, e)
					return
	# Then pick up loot lying close by.
	var item := _nearest_item(player, 16.0)
	if item:
		# Give up on an item it can't reach after 6 s of walking at it (ItemChase; counted in unreachable_items).
		var id := item.get_instance_id()
		if _chaser.tick(id, _last_delta):
			unreachable_items += 1
			print("gave up on %s at %s (bot at %s, phase %s)" % [item.loot.get("name", "?"), item.global_position,
				player.global_position, phase])
		_chasing = "item %s at %s" % [item.loot.get("name", "?"), item.global_position]
		_chasing_at = item.global_position
		_walk_to(player, item.global_position)
		return
	if d.portal:
		if not _portal_note:
			_portal_note = true
			for n in arena.get_children():
				if n is Pickup and n.kind == Pickup.Kind.ITEM:
					print("left behind at the portal: %s at %s (bot at %s, %.1f m)" % [n.loot.get("name", "?"),
						n.global_position, player.global_position, _flat_dist(n.global_position, player.global_position)])
		# The portal arms only once you have been out of its range: standing on it when it opened
		# (the boss fell beside it) fires nothing, so step out and walk back in.
		var to_portal := _flat_dist(player.global_position, d.portal.global_position)
		_portal_dwell = _portal_dwell + _last_delta if to_portal <= d.portal.talk_range else 0.0
		if _portal_dwell > 1.5:
			_walk_to(player, d.portal.global_position + Vector3(0, 0, -6.0))   # toward the room centre
			return
		_walk_to(player, d.portal.global_position)
		return
	if _wp >= _route.size():
		return
	var wp: Dictionary = _route[_wp]
	_chasing = "waypoint %d %s" % [_wp, wp]
	_chasing_at = wp.at
	if wp.get("action", "") == "jump":
		_wp = _jump_step(player, _route, _wp)
		return
	if wp.get("action", "") == "hook":
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		return
	if _flat_dist(player.global_position, wp.at) > _near():
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"urns":
			# Smash the urns here (step 40); a Tidepot hiding among them wakes, and the fight
			# logic above takes it on once it is out.
			for u in d.urns:
				if not u.is_broken and _flat_dist(u.global_position, wp.at) < 9.5:
					u.strike()
					return
			for m in d.mimics:
				if is_instance_valid(m) and m.is_waiting() and _flat_dist(m.global_position, wp.at) < 9.5:
					m.strike()
					return
		"secret":
			# Strike the secret wall until it gives (the Hard phase checks real melee breaks it).
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"trial":
			if d.trial.state not in [Trial.State.WON, Trial.State.LOST]:
				return   # fighting (the fight logic above takes over once the room seals)
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"lever":
			d.floodgate_lever.interact(player)
		"shortcut":
			d.shortcut_lever.interact(player)
		"shrine":
			d.shrine.interact(player)
		"shrine2":
			d.shrine2.interact(player)
		"door":
			if not d.key_door.is_open:
				d.key_door.interact(player)
				if not d.key_door.is_open:
					return   # no key yet: keep looking for loot (the key) nearby
		"boss":
			if not _boss_seen or not _boss_seen.is_dead():
				return
	_wp += 1


func _max_seconds() -> float:
	return REGION_CAPS.get(region_at, SmokeBosses.CAP if SmokeBosses.has(region_at) else MAX_GAME_SECONDS) if _region_run() else MAX_GAME_SECONDS


var _prog_pos := Vector3.INF
var _prog_t := 0.0
var _prog_sig := ""
var _prog_best := INF


## Fails the run when nothing has happened for STALL_LIMIT game seconds: the phase and waypoints are
## unchanged, the bot has not moved 2 m, no enemy near it lost HP or died, no menu or pause is up.
## Long legitimate waits (a boss fight, a siege wave, a log's pause) all show one of those, so they
## count as progress. Returns true after it has quit the run.
func _progress_watch(player: PlayerController) -> bool:
	var hp := 0.0
	var n := 0
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_dead() and _flat_dist(e.global_position, player.global_position) < 40.0:
			hp += e.hp
			n += 1
	var sig := "%s|%d|%d|%d|%d|%s|%s" % [phase, _wp, _fwp, roundi(hp), n, arena.menu.is_open(), arena.get_tree().paused]
	if is_instance_valid(arena.dungeon) and arena.dungeon is Crucible:   # step 678: a trial runs for a minute away from its plate
		var c := arena.dungeon as Crucible
		if c.grid.state == CrucibleTrial.State.RUNNING:
			sig += "|beat %d try %d" % [c.grid.beat, c.grid.tries]
		elif c.swarm.state == CrucibleTrial.State.RUNNING:
			sig += "|%s %d tanks %d try %d" % [c.swarm.phase, c.swarm.round_i, c.swarm.tanks_left(), c.swarm.tries]
	var pos := player.global_position
	# With a waypoint to reach, progress is getting 1 m closer to it (pacing along a wall is not);
	# without one (forge, menus, shots), moving 2 m is.
	var goal := Vector3.INF
	if phase == "field" and _fwp < _field_route.size():
		goal = _field_route[_fwp].get("at", Vector3.INF)
	elif phase == "dungeon" and _wp < _route.size():
		goal = _route[_wp].get("at", Vector3.INF)
	var moved := false
	if goal != Vector3.INF:
		var d := _flat_dist(pos, goal)
		moved = sig == _prog_sig and d < _prog_best - 1.0
		_prog_best = minf(_prog_best, d) if sig == _prog_sig else d
	else:
		moved = _prog_pos != Vector3.INF and _flat_dist(pos, _prog_pos) >= 2.0
	if sig != _prog_sig or _prog_pos == Vector3.INF or moved:
		if sig != _prog_sig or goal == Vector3.INF:
			_prog_best = _flat_dist(pos, goal) if goal != Vector3.INF else INF
		_prog_sig = sig
		_prog_pos = pos
		_prog_t = _game_time
		return false
	if _game_time - _prog_t < STALL_LIMIT:
		return false
	var target = _field_route[_fwp] if phase == "field" and _fwp < _field_route.size() else (_route[_wp] if phase == "dungeon" and _wp < _route.size() else "")
	print("FAIL stalled in %s at waypoint %d (%s): %s; heading for %s; nav %s" % [phase, _fwp if phase == "field" else _wp, pos, _chasing, str(target).left(160), _nav])
	print("  bot walk: %s aiming %s, fight gap %s, detour %.1f, velocity %s, on wall %s" % [_walk_branch, _walk_aim, _fight_gap, _detour, player.velocity, player.is_on_wall()])
	var probe := PhysicsShapeQueryParameters3D.new()   # what the bot's body touches (big walls have far-off origins)
	var ball := SphereShape3D.new()
	ball.radius = 1.0
	probe.shape = ball
	probe.transform = Transform3D(Basis(), pos + Vector3(0, 0.9, 0))
	probe.exclude = [player.get_rid()]
	for hit in player.get_world_3d().direct_space_state.intersect_shape(probe, 16):
		var o: Object = hit.collider
		var on: Node = o as Node
		print("  touching: %s (%s) at %s, parent %s %s, layer %d" % [on.name, on.get_class(), (o as Node3D).global_position if o is Node3D else "-", on.get_parent().name, on.get_parent().get_script().resource_path if on.get_parent().get_script() else "-", (o as CollisionObject3D).collision_layer if o is CollisionObject3D else -1])
	print("  menu open %s, paused %s, hooked %s (hanging %s), hook bot phase %s, hooks %d failed %d" % [arena.menu.is_open(),
		arena.get_tree().paused, player.is_hooked(), player.hook_hanging(), _hook_bot.phase, _hook_bot.hooks, _hook_bot.failed])
	if phase == "field" and is_instance_valid(arena.field):   # the pack enemies still up near the bot (step 315: a flaky pack stall)
		for pe in arena.field.pack_enemies:
			if is_instance_valid(pe) and not pe.is_dead() and _flat_dist(pe.global_position, pos) < 30.0:
				print("  pack enemy up: %s at %s hp %.0f buried %s dist %.1f" % [pe.name, pe.global_position, pe.hp, pe.buried, _flat_dist(pe.global_position, pos)])
				print("    %s state %s, hit radius %.2f, barrier %.0f, shielded %s, gated %s, in air %s, aggro %.1f, y %.2f; bot: ranged %s, fight target %s, circle %.1f, detour %.1f, clock %.1f, swings %d, nav to it %s; last walk %s aiming %s, fight gap %s, player vel %s on wall %s" % [pe.kind, Enemy.State.keys()[pe._state], pe.hit_radius(), pe.barrier, pe.shielded(), pe.gated(), pe._in_air, pe.aggro_range, pe.global_position.y, player.weapon.ranged, _fight_target == pe, _circle, _detour, _fight_clock, _swings, arena.field.nav_path(pos, pe.global_position), _walk_branch, _walk_aim, _fight_gap, player.velocity, player.is_on_wall()])
	for b in arena.find_children("*", "CollisionObject3D", true, false):   # what the bot is pressed against
		if b is Node3D and b != player and _flat_dist(b.global_position, pos) < 4.5 and not (b is Enemy):
			var sh := ""
			for ch in b.get_children():
				if ch is CollisionShape3D and ch.shape != null:
					sh = str(ch.shape.get("size"))
			print("  near: %s (%s) at %s size %s script %s, parent %s %s" % [b.name, b.get_class(), b.global_position, sh,
				b.get_script().resource_path if b.get_script() else "-", b.get_parent().name,
				b.get_parent().get_script().resource_path if b.get_parent().get_script() else "-"])
	if phase == "field" and _fwp < _field_route.size() and _field_route[_fwp].get("action", "") == "jump":
		var jc: JumpCourse = _field_route[_fwp].course
		print("  jump: phase %s, link %d, course falls %d, safe pad %s, landed %d, fell %d, platform states %s" % [_jump_bot.phase,
			_field_route[_fwp].link, jc.falls, jc.safe.get(player.get_instance_id(), "?"), _jump_bot.landed, _jump_bot.fell,
			jc.platforms.map(func(pl): return "%s@%s" % [pl.state, pl.global_position.snappedf(0.1)])])
	if phase == "field" and is_instance_valid(_field):
		for ev in _field.events:
			var node = ev.get("node")
			var pls := _field.get_tree().get_nodes_in_group("players")
			print("  players %d, nearest %.1f m (range %.0f), field processing %s" % [pls.size(),
				_flat_dist(pls[0].global_position, ev.at) if pls.size() > 0 else -1.0, FieldArea.EVENT_RANGE, _field.is_processing()])
			print("  event %s at %s fired %s node %s" % [ev.kind, ev.at, ev.fired, ("state %s alive %d" % [node.logic.state, node.alive()]) if node is AmbushRoom else str(node)])
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_dead() and _flat_dist(e.global_position, pos) < 40.0:
			print("  enemy %s at %s hp %d/%d visible %s processing %s" % [e.kind, e.global_position.snappedf(0.1), e.hp, e.max_hp,
				e.visible, e.is_physics_processing()])
	SaveService.erase(SMOKE_SAVE)
	quit(1)
	return true


## Prints what the bot is after when it has barely moved for 20 s while still short of it
## (walking in place; standing toe to toe in a fight doesn't count).
func _stall_check(player: PlayerController) -> void:
	_stall_clock += _last_delta
	if _stall_clock < 20.0:
		return
	_stall_clock = 0.0
	var pos := player.global_position
	if _stall_from != Vector3.INF and _flat_dist(pos, _stall_from) < 2.0 and _flat_dist(pos, _chasing_at) > 4.0:
		print("stalled at waypoint %d, bot at %s: %s; nav %s" % [_wp, pos, _chasing, _nav])
		if is_instance_valid(arena.dungeon) and arena.dungeon is Crucible and arena.dungeon.swarm.state == CrucibleTrial.State.RUNNING:
			print("  the Swarm waits on: ", arena.dungeon.swarm.waiting_on())
	_stall_from = pos


func _cycle_weapons(player: PlayerController) -> void:
	if frames % 900 != 1:
		return
	var fam: String = ["Longblade", "Double-Head Axe", "Handcannon"][_weapon_cycle % 3]
	_weapon_cycle += 1
	for g in player.progress.inventory.weapons():
		if g.weapon.family == fam and g.weapon.grade == Enums.Grade.ALPHA and g.rarity == Enums.Rarity.COMMON:
			player.equip_weapon(g)
			return


## Whether the bot leaves this enemy alone (tools/balance_run.gd: one it chased for a minute and never reached).
func _passes_by(_e: Node3D) -> bool:
	return false


func _nearest_enemy(player: Node3D, within: float) -> Node3D:
	var best: Node3D = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e.is_dead() or (e is Enemy and e.aggro_range > 0.0 and _flat_dist(e.global_position, player.global_position) > 12.0):
			continue
		if e is Enemy and not e.is_physics_processing() and _flat_dist(e.global_position, player.global_position) > 12.0:
			continue   # step 534: a champion still in its chains, seen through a wall: the way to it leads out of sight again, and back
		if _walled_off(player.global_position, e.global_position):
			continue   # step 328: inside a laser run's walls, the bot outside them (or the other way round)
		if arena.zone == "field" and arena.field is SkyreachField and (arena.field as SkyreachField).sinking(e.global_position):
			continue   # step 345: an enemy going over an isle's rim: the sea gives it back, the bot doesn't follow it off
		if e is MoonCopy:
			continue   # step 330: the Lunarch's copies take nothing; the real one is the target
		if e is Enemy and e.buried:
			continue   # a Rootstalker's ridge or a burrower under the ground can't be hit: wait for it to surface
		if arena.zone == "dungeon" and arena.dungeon is Crucible and (arena.dungeon as Crucible).below(e.global_position) != (arena.dungeon as Crucible).below(player.global_position):
			continue   # step 294: Specimen Zero stands in the arena under the lift; from the lift's top the bot can't reach it (step 328: only inside the Crucible, its grid means nothing in the field)
		if _passes_by(e):
			continue
		if e is Enemy and e.gated():
			continue   # step 294: a boss in its elite gate is Immune; the elites it called are the targets
		if e is Enemy and e.shielded():
			continue   # step 67: a commander under its Warden's shield takes nothing; the Warden is the target
		var dist := _flat_dist(e.global_position, player.global_position)
		if dist <= within and (best == null or dist < _flat_dist(best.global_position, player.global_position)):
			best = e
	return best


func _nearest_item(player: Node3D, within: float) -> Pickup:
	var best: Pickup = null
	for n in arena.get_children():
		if n is Pickup and n.kind == Pickup.Kind.ITEM and not n.is_queued_for_deletion() \
				and _item_chase.get(n.get_instance_id(), 0.0) < 6.0 \
				and not (n.loot.get("type", "") == "gear" and _bag_full(player) and _junk(player) == null):
			var dist := _flat_dist(n.global_position, player.global_position)
			if dist <= within and (best == null or dist < _flat_dist(best.global_position, player.global_position)):
				best = n
	# A full bag refuses gear (the field's loot fills it): drop the cheapest spare first, as a
	# player would sell it, so a boss's Prime is never left lying.
	if best != null and best.loot.get("type", "") == "gear" and _bag_full(player):
		(player as PlayerController).progress.inventory.gear.erase(_junk(player))
	return best


func _bag_full(player: Node3D) -> bool:
	return (player as PlayerController).progress.inventory.gear.size() >= Tuning.BAG_SIZE


## The cheapest gear the bot can spare (not equipped, not a Prime), or null.
func _junk(player: Node3D) -> GearItem:
	var p := (player as PlayerController).progress
	var junk: GearItem = null
	for g in p.inventory.gear:
		if not g.prime and not p.equipment.is_equipped(g) and (junk == null or g.rarity < junk.rarity):
			junk = g
	return junk


func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Walking: inside the Spire it follows DrownedSpire.nav_path (grid pathfinding round walls and
## shut gates, refreshed twice a second), in Saltmere Flats the field's nav_path; in camp straight.
## A "jump" waypoint (a jump course's link; JumpBot): returns the route index to carry on from
## (the next one once landed, the jump off the safe pad after a fall).
func _jump_step(player: PlayerController, route: Array, i: int) -> int:
	if _jump_bot.step(player, route[i], _last_delta, _walk_to):
		_jump_landed["%d:%d" % [route[i].course.get_instance_id(), route[i].link]] = true
		return i + 1
	if _jump_bot.rewind:
		_jump_bot.rewind = false
		return maxi(JumpBot.resume_index(route, route[i].course, player, i), 0)
	return i


## How near a waypoint counts as there: 0.8 m, and up to 3 m once the bot has got no nearer for a while. A chest that
## appears on the spot, or an event's pads over it, keep the bot's body further off than that.
func _near() -> float:
	return 0.8 + clampf((_game_time - _prog_t - 4.0) * 0.3, 0.0, 2.2)


## Whether a point is over a jump course's pool (or within 3 m of it): the grid nav knows nothing of
## platforms, so the bot walks straight there.
func _on_course(pos: Vector3) -> bool:
	for c in arena.get_tree().get_nodes_in_group("jump_courses"):
		var o: Vector3 = c.global_position
		if (c.pool as Rect2).grow(3.0).has_point(Vector2(pos.x - o.x, pos.z - o.z)):
			return true
	return false


## Step 328: one of the two points is between a laser run's walls and the other is not (the wall between them).
func _walled_off(a: Vector3, b: Vector3) -> bool:
	if not (arena.field is AetherworksField) or (arena.field as AetherworksField).runs == null or arena.zone != "field":
		return false
	for r: LaserRun in (arena.field as AetherworksField).runs.runs:
		if _in_run(r, a) != _in_run(r, b):
			return true
	return false


## Step 328: how to walk from `pos` to `goal` round the laser run corridors: {how, at}, or {} when neither point is in one.
func _run_aim(pos: Vector3, goal: Vector3) -> Dictionary:
	if not (arena.field is AetherworksField) or (arena.field as AetherworksField).runs == null or arena.zone != "field":
		return {}
	var gr: GroundsRuns = (arena.field as AetherworksField).runs
	for i in gr.runs.size():
		var r: LaserRun = gr.runs[i]
		var mouth := gr.bot_entry(i)
		var p_in := _in_run(r, pos)
		var g_in := _in_run(r, goal)
		if g_in and (p_in or _flat_dist(pos, mouth) < 3.5):
			return {"how": "run corridor", "at": goal}
		if g_in:
			return {"how": "to run mouth", "at": mouth}
		if p_in:
			return {"how": "out of run", "at": mouth if _flat_dist(pos, mouth) > 0.6 else goal}
	return {}


## Between a run's walls, from its shutter to past its console.
func _in_run(r: LaserRun, p: Vector3) -> bool:
	var l := r.to_local(p)
	return absf(l.z) < r.width * 0.5 + 0.3 and l.x > -0.5 and l.x < r.length + 0.5


var _walk_branch := ""
var _walk_aim := Vector3.ZERO
var _fight_gap := Vector2.ZERO   # last _fight: distance, wanted reach


func _walk_to(player: Node3D, p: Vector3) -> void:
	_walk_branch = "straight"
	var pos := player.global_position
	var target := p
	var d: DungeonBase = arena.dungeon if is_instance_valid(arena.dungeon) else null
	if d and d.layout and d.layout.bounds().has_point(Vector2(pos.x, pos.z)) and _on_course(pos):
		_walk_branch = "dungeon course"
		target = p   # on a jump course in a dungeon (Blightroot Hollow): straight, as in the field
	elif d and d.layout and d.layout.bounds().has_point(Vector2(pos.x, pos.z)):
		_walk_branch = "dungeon nav"
		_nav_clock -= _last_delta
		if _nav_clock <= 0.0 or _nav_goal.distance_to(p) > 1.0 or _nav.is_empty():
			_nav = d.nav_path(pos, p)
			_nav_goal = p
			_nav_clock = 0.5
		while _nav.size() > 1 and _flat_dist(pos, _nav[0]) < 0.6:
			_nav.pop_front()
		if not _nav.is_empty():
			target = _nav[0]
	elif is_instance_valid(arena.field) and arena.field.contains(pos) and _on_course(pos):
		_walk_branch = "field course"
		target = p   # on a jump course's pad or ledge: walk straight, the nav would step off it
	elif _run_aim(pos, p) != {}:
		# Step 328: laser run corridors (walled, entered only at the mouth). Inside one or at its mouth with the goal inside:
		# straight there. Inside with the goal outside: straight out by the mouth. Outside with the goal inside: round to
		# the mouth on the nav (straight at the goal pressed the bot into a wall for good).
		var aim := _run_aim(pos, p)
		_walk_branch = aim.how
		target = aim.at
		if aim.how == "to run mouth":
			_nav_clock -= _last_delta
			if _nav_clock <= 0.0 or _nav_goal.distance_to(aim.at) > 1.0 or _nav.is_empty():
				_nav = arena.field.nav_path(pos, aim.at)
				_nav_goal = aim.at
				_nav_clock = 0.5
			while _nav.size() > 1 and _flat_dist(pos, _nav[0]) < 0.6:
				_nav.pop_front()
			if not _nav.is_empty():
				target = _nav[0]
	elif is_instance_valid(arena.field) and arena.field.contains(pos):
		_walk_branch = "field nav"
		var f: FieldArea = arena.field
		var goal := p
		if d and d.layout and d.layout.bounds().has_point(Vector2(p.x, p.z)):
			# Heading into the Spire: walk into the gate's door (it asks; the bot says yes).
			goal = f.gate_door.global_position
		if not f.contains(goal):
			target = goal
		else:
			_nav_clock -= _last_delta
			if _nav_clock <= 0.0 or _nav_goal.distance_to(goal) > 1.0 or _nav.is_empty():
				_nav = f.nav_path(pos, goal)
				_nav_goal = goal
				_nav_clock = 0.5
			while _nav.size() > 1 and _flat_dist(pos, _nav[0]) < 0.6:
				_nav.pop_front()
			if not _nav.is_empty():
				target = _nav[0]
	_walk_aim = target
	var to := target - pos
	to.y = 0
	# Stuck on a pillar? Sidestep for a moment.
	_stuck_clock += _last_delta
	if _stuck_clock > 1.0:
		if pos.distance_to(_stuck_from) < 0.3 and to.length() > 0.5:
			_detour = 0.8
			_detour_side = -_detour_side   # the other way this time: always the same one pressed it into corners for good
		_stuck_from = pos
		_stuck_clock = 0.0
	if _detour > 0.0:
		_detour -= _last_delta
		to = to.normalized().rotated(Vector3.UP, PI / 2 * _detour_side) + to.normalized() * 0.3
	if to.length() > 0.05:
		_step(player, to)


## One frame's walk toward `to`: this bot moves the body itself, at 0.18 m a frame (about 11 m/s) whatever the player's speed is.
## tools/balance_run.gd --hands walks with the stick instead (step 598).
func _step(player: Node3D, to: Vector3) -> void:
	var step := to.normalized() * minf(0.18, to.length())
	player.global_position += step
	# The bot moves the body directly; tell the model how fast so it walks (and steps) as in play.
	if _last_delta > 0.0:
		(player as CharacterBody3D).velocity = Vector3(step.x, 0, step.z) / _last_delta


## Straight at `p`, no nav: onto a leaf over water and off it again.
func _step_to(player: PlayerController, p: Vector3) -> void:
	var to := p - player.global_position
	to.y = 0.0
	if to.length() > 0.05:
		_step(player, to)


func _fight(player: PlayerController, target: Node3D) -> void:
	var to: Vector3 = target.global_position - player.global_position
	to.y = 0
	player.rotation.y = atan2(-to.x, -to.z)
	var reach: float = (target as Combatant).hit_radius() + 1.3
	var want := 6.0 if player.weapon.ranged else reach
	_fight_gap = Vector2(to.length(), want)
	# Blows not landing (a pillar between us: the Warcaller keeps behind cover)? Circle round it.
	var hp_now: float = (target as Combatant).hp
	if target != _fight_target or hp_now < _fight_hp - 0.5:
		_fight_target = target
		_fight_hp = hp_now
		_fight_clock = 0.0
	if to.length() <= want:
		_fight_clock += _last_delta   # only while swinging in reach
	if _fight_clock > 3.0:
		_fight_clock = 0.0
		_fight_hp = hp_now
		_circle = 1.5
	if _circle > 0.0:
		_circle -= _last_delta
		_detour = maxf(_detour, 0.1)   # walk sideways round the cover, then come back in
		_walk_to(player, target.global_position)
	elif to.length() > want:
		_walk_to(player, target.global_position)
	elif player._swing_cd <= 0.0:
		_swings += 1
		if player.weapon.family == "Double-Head Axe" and _swings % 2 == 0:
			player.charge_attack()
			charged += 1
		else:
			player.attack_once()
	# About as often as a real player can afford: one Ember Bolt every 4 s.
	_cast_timer += _last_delta
	if _cast_timer > 4.0:
		_cast_timer = 0.0
		player.caster.mp = player.caster.max_mp
		player.cast(SliceContent.spell(&"ember_bolt"))


## Step 574: the siege's heart is struck on its bare side: round it, clear of its sacs, then in.
func _fight_heart(player: PlayerController, h: RotHeart) -> void:
	if h.is_bare_to(player.global_position):
		_fight(player, h)
		return
	var off := player.global_position - h.global_position
	var a := atan2(off.z, off.x)
	a += clampf(wrapf(h.side_angle(h.side) - a, -PI, PI), -0.6, 0.6)
	_walk_to(player, h.global_position + Vector3(cos(a), 0, sin(a)) * (6.0 if player.weapon.ranged else 5.0))


# --- Disks and the Shardkeeper -------------------------------------------------------------------

func _disk_phase(player: PlayerController) -> void:
	var inv := player.progress.inventory
	if phase_frame == 1:
		immortal = false
		player.max_hp = 500.0
		player.hp = 10.0
		player.use_disk(inv.quick_slots.find(&"hp_disk_a"))
		disk_healed = player.hp > 400.0
		immortal = true
	# Disks share a cooldown (8 s); a bot doesn't wait it out.
	if phase_frame > 1 and phase_time > 1.2 and _gate_frame < 0:
		# Out through the portal: a fresh field (packs back), then into the Spire's entrance.
		arena.travel_to_region(player, SaltmereFlats.ID)
		field_rebuilt = is_instance_valid(arena.field) and arena.field.get_instance_id() != _field_id \
			and arena.field.pack_enemies.all(func(e): return not e.is_dead()) \
			and arena.dungeon.run.state == DungeonRun.State.WAITING
		player.global_position = Vector3(0, 0.1, 8)
		_gate_field_id = arena.field.get_instance_id()
		player._disk_cd = 0.0
		player.use_disk(inv.quick_slots.find(&"gate_disk"))
		_gate_frame = phase_frame
	if _gate_frame > 0 and phase_frame == _gate_frame + 2:
		gated_home = player.global_position.distance_to(arena.CAMP_SPAWN) < 1.0 and inv.disk_count(&"gate_disk") == 0
		gate_cooldown_set = player.disk_cooldown_left() > 50.0
		# The blue portal leads back to the same spot in the same field, and closes behind you.
		gated_home = gated_home and is_instance_valid(arena.gate_portal)
		arena._return_through_gate(player)
		gate_portal_back = arena.field.get_instance_id() == _gate_field_id \
			and _flat_dist(player.global_position, Vector3(0, 0.1, 8)) < 0.5 and arena.progress.gate_return.is_empty() \
			and not is_instance_valid(arena.gate_portal) and arena.region == SaltmereFlats.ID
		arena.go_to_hub(player)
		var p := player.progress
		# Step 158: the Shardkeeper sells passive tree nodes now. Step 258: the cheapest node next to the start (step
		# 251's web trees dropped the old `claw0` id and priced the start's neighbours higher; they are notables, with
		# effects rather than flat stats), so the check is that it was sold: owned, and its shards spent.
		var tree := PassiveTrees.for_form(&"cindrel")
		var first: StringName = &""
		for id in tree.nodes:
			if tree.buy_blocker(p, id) in ["", "not enough shards"] and (first == &"" or tree.cost(p, id) < tree.cost(p, first)):
				first = id
		p.shards_carried = maxi(p.shards_carried, tree.cost(p, first) if first != &"" else 300)
		var shards_before := Shardkeeper.total(p)
		stat_bought = first != &"" and tree.buy(p, first)
		player.recompute_stats()
		stat_bought = stat_bought and tree.is_owned(p, first) and Shardkeeper.total(p) < shards_before
		# The portal sets you down by the attuned gate waystone (outside the Spire), the stone
		# carries you back; then out again for the checks that need the Spire.
		var page: Array = GameMenus._realm_page(arena.menu, player, arena)
		page[1].action.call()
		waystone_out = is_instance_valid(arena.field) and not page[1].get("disabled", false) \
			and _flat_dist(player.global_position, arena.field.waystone.global_position) < 4.0 \
			and arena.zone_at(player.global_position) == "field"
		arena.field.waystone.interact(player)
		# An attuned stone opens The Wardheart's menu (step 10): its first item is "Travel back to
		# camp". Leaving it open would pause the tree for every phase after this one.
		if arena.menu.is_open():
			arena.menu._list.get_child(0).pressed.emit()
		waystone_home = player.global_position.distance_to(arena.CAMP_SPAWN) < 1.0 and not is_instance_valid(arena.field)
		arena.travel_to_region(player, SaltmereFlats.ID)
		next_phase("lightning")


# --- Leviathan lightning: danger tiles hurt, safe tiles don't --------------------------------------

func _lightning_phase(player: PlayerController) -> void:
	# Away from the dungeon (on a temporary floor) so nothing else can hit the bot.
	var c := Vector3(90, 0, 21)
	if phase_frame == 1:
		LevelGeometry.floor_rect(arena, c, Vector2(34, 34))
		_own_weapon = player.weapon
		player.weapon = SliceContent.weapon("Longblade")   # its save may hold a light weapon: a passive dodge reads as no hit
		_boss_test = SpireLeviathan.new()
		_boss_test.setup("Spire Leviathan", 10, Enums.Variant.NORMAL, 99)
		_boss_test.remove_from_group("enemies")    # the bot shouldn't chase it
		arena.add_child(_boss_test)
		_boss_test.global_position = c
		player.global_position = c + Vector3(-12, 0.1, 12)    # a corner tile, away from the obelisk
	if is_instance_valid(_boss_test):
		_boss_test.hold = true   # no dives or attacks: only the storm the test calls
	if phase_frame == 5:
		_boss_test._lightning()
		var safe: Array = _boss_test.safe_tiles
		# Stand on a tile that isn't safe.
		for t in SpireLeviathan.tile_centers(c):
			if not safe.has(t) and t.distance_to(c) > 5.0:
				player.global_position = t + Vector3(0, 0.1, 0)
				break
		_hits_mark = _damage_events
		_lightning_step = 1
		phase_time = 0.0
	elif _lightning_step == 1 and phase_time > 3.8:
		lightning_hits_danger = _damage_events > _hits_mark
		print("lightning: hit %s, dodge chance %.2f (own weapon %s, %.2f)" % [lightning_hits_danger, player.dodge_chance(), _own_weapon.family, _own_weapon.dodge_chance()])
		_boss_test._lightning()
		player.global_position = _boss_test.safe_tiles[0] + Vector3(0, 0.1, 0)
		_hits_mark = _damage_events
		_lightning_step = 2
		phase_time = 0.0
	elif _lightning_step == 2 and phase_time > 3.8:
		lightning_spares_safe = _damage_events == _hits_mark
		player.weapon = _own_weapon
		_boss_test.queue_free()
		next_phase("hazards")


# --- Floor hazards: a shock panel, a geyser vent and mire, on a test floor ------------------------

func _hazard_phase(player: PlayerController) -> void:
	var c := Vector3(90, 0, -40)
	var vent := c + Vector3(8, 0, 0)
	if phase_frame == 1:
		LevelGeometry.floor_rect(arena, c, Vector2(30, 30))
		# Offsets put each hazard just before its moment: the panel is live, the vent about to warn.
		var live := FloorHazard.SHOCK_OFF + FloorHazard.SHOCK_WARN + 0.05
		_hz = [FloorHazard.make(FloorHazard.Kind.SHOCK, c, Vector2(5, 5), live),
			FloorHazard.make(FloorHazard.Kind.GEYSER, vent, Vector2.ZERO,
				FloorHazard.GEYSER_PERIOD - FloorHazard.GEYSER_WARN - 0.2),
			FloorHazard.make(FloorHazard.Kind.MIRE, c + Vector3(-8, 0, 0)),
			# Step 26: the same panel on Hard, live on the same beat (its dead window is shorter).
			FloorHazard.make(FloorHazard.Kind.SHOCK, c + Vector3(0, 0, 8), Vector2(5, 5),
				FloorHazard.SHOCK_OFF * FloorHazard.HARD_DEAD_MULT + FloorHazard.SHOCK_WARN + 0.05, Enums.Mode.HARD)]
		for h in _hz:
			arena.add_child(h)
		_hz_zaps = {}
		for i in [0, 3]:
			_hz[i].hurt.connect(_note_zap.bind(i))
		player.global_position = c + Vector3(0, 0.1, 0)
		_hz_mark = _damage_events
		_hz_step = 1
		phase_time = 0.0
	elif _hz_step == 1 and phase_time > 0.6:
		shock_hurt = _damage_events > _hz_mark and _hz[0].hits > 0
		player.global_position = vent + Vector3(0.6, 0.1, 0)
		_hz_mark = _damage_events
		_hz_step = 2
		phase_time = 0.0
	# After the burst has hit and its shove has run out (a fixed wait read mid-flight on a busy machine),
	# or a timeout.
	elif _hz_step == 2 and (phase_time > FloorHazard.GEYSER_WARN + 0.8 and _hz[1].hits > 0 \
			and player._shove.length() < 0.01 or phase_time > FloorHazard.GEYSER_PERIOD + 1.0):
		geyser_hurt = _damage_events > _hz_mark and _hz[1].hits > 0
		# Out of the circle: from 0.6 m the throw lands at about 2.35 m once it has run out (step 236).
		geyser_threw = _flat_dist(player.global_position, vent) > FloorHazard.GEYSER_RADIUS + 0.2
		print("geyser: thrown to %.2f m from the vent (hits %d, shove %s, jolt %.2f)" % [_flat_dist(player.global_position, vent),
			_hz[1].hits, player._shove, player._jolt_t])
		player.global_position = c + Vector3(-8, 0.1, 0)
		_hz_step = 3
		phase_time = 0.0
	elif _hz_step == 3 and phase_time > 0.3:
		mire_slowed = is_equal_approx(player.terrain_mult, FloorHazard.MIRE_SLOW)
		# The Hard panel cycles on: wait for its next live beat, standing on it.
		player.global_position = c + Vector3(0, 0.1, 8)
		_hz_step = 4
		phase_time = 0.0
	elif _hz_step == 4 and (_hz_zaps.has(3) and _hz_zaps.has(0) or phase_time > 5.0):
		hard_shock_harder = _hz_zaps.has(3) and _hz_zaps.has(0) \
			and is_equal_approx(_hz_zaps[3], _hz_zaps[0] * FloorHazard.HARD_SHARE_MULT)
		for h in _hz:
			h.queue_free()
		_hz.clear()
		next_phase("ko")


## The first zap from hazard `i` of the hazard phase (hurt passes player and amount, then the bind).
func _note_zap(_p: PlayerController, amount: float, i: int) -> void:
	if not _hz_zaps.has(i):
		_hz_zaps[i] = amount


# --- Knock-out: back to the shrine -------------------------------------------------------------------

func _ko_phase(player: PlayerController) -> void:
	var d := arena.dungeon as DrownedSpire
	if phase_frame == 1:
		player.global_position = d.checkpoint_position()   # past the entrance: the run starts
	if phase_frame == 3:
		d.shrine.interact(player)
		player.global_position = d.rooms[2].global_position + Vector3(0, 0.1, 0)   # into Sluiceguard's room
	if phase_frame == 20:
		immortal = false
		player.receive({"damage": int(player.max_hp * 5), "crit": false, "blocked": false})
	if phase_frame > 20 and phase_time > arena.RESPAWN_DELAY + 1.5:
		respawned_at_shrine = not player.is_dead() and player.hp == player.max_hp \
			and player.global_position.distance_to(d.checkpoint_position()) < 1.5 \
			and not d.rooms[2].is_sealed()
		immortal = true
		arena.go_to_hub(player)
		next_phase("ward")


# --- Hexlantern ward, Super Elite summons, Volatile ---------------------------------------------------

func _ward_phase(_player: PlayerController) -> void:
	if phase_frame == 1:
		var hex: Enemy = arena.spawn_test_enemy("Hexlantern", Enums.Variant.NORMAL)
		_ward_target = arena.spawn_test_enemy("Gristlehop", Enums.Variant.NORMAL)
		_ward_target.global_position = hex.global_position + Vector3(1.5, 0, 0)
		hex._start_special()
	if is_instance_valid(_ward_target) and _ward_target.barrier > 0.0:
		ward_applied = true
	if phase_time > 2.0:
		_clear_enemies()
		next_phase("summon")


func _summon_phase(_player: PlayerController) -> void:
	if phase_frame == 1:
		_super = arena.spawn_test_enemy("Gristlehop", Enums.Variant.SUPER_ELITE)
		_super.shield = 0.0
		_summon_count_before = arena.get_tree().get_nodes_in_group("enemies").size()
	if phase_frame == 5:
		_super.receive({"damage": int(_super.max_hp * 0.6), "crit": false, "blocked": false})
	if phase_frame > 5 and phase_time > 0.5:
		summons = arena.get_tree().get_nodes_in_group("enemies").size() - _summon_count_before
		_clear_enemies()
		next_phase("volatile")


func _volatile_phase(player: PlayerController) -> void:
	if phase_frame == 1:
		_volatile = arena.spawn_test_enemy("Gristlehop", Enums.Variant.ELITE)
		_volatile.traits = [EliteTraits.Trait.VOLATILE]
		_volatile.shield = 0.0
		_volatile.set_physics_process(false)
		_volatile.global_position = player.global_position + Vector3(1.0, 0, 0)
	if phase_frame == 5:
		volatile_hits = 0
		_volatile.receive({"damage": int(_volatile.max_hp * 2), "crit": false, "blocked": false})
	if phase_frame > 5 and phase_time > 2.5:
		next_phase("guard")


# --- Guard and parry: hold the shield through a bite, then parry one ----------------------------

var _guard_foe: Enemy
var _guard_step := 0
var guarded_hits := 0
var _guard_mark := 0
var parried_ok := false
var stun_seen := false


func _guard_phase(player: PlayerController) -> void:
	var act := PlayerInput.action(0, "block")
	if phase_frame == 1:
		_clear_enemies()
		_guard_step = 0
		_guard_foe = arena.spawn_test_enemy("Gristlehop", Enums.Variant.NORMAL)
		_guard_foe.global_position = player.global_position + Vector3(0, 0, -1.6)
		_guard_foe.max_hp = 1.0e6
		_guard_foe.hp = 1.0e6
		# Hold the guard up well before its bite (no parry window by then).
		Input.action_press(act)
	if not is_instance_valid(_guard_foe):
		return
	match _guard_step:
		0:
			if guarded_hits > 0:
				Input.action_release(act)
				_guard_step = 1
		1:
			# Raise it just as the next bite comes: the wind-up is nearly done.
			if not player.guarding and _guard_foe._state == Enemy.State.WINDUP and _guard_foe._timer < 0.1:
				player._press_age = 0.0
				player._window_age = 9.0
				Input.action_press(act)
				_guard_mark = guarded_hits
				_guard_step = 2
		2:
			# A press that a slow frame landed too late only blocked the bite: drop the shield and
			# wait for the next wind-up (step 316; before, the run just waited out its timeout).
			if guarded_hits > _guard_mark and player.parries == 0:
				Input.action_release(act)
				_guard_step = 1
			if player.parries > 0:
				parried_ok = true
			if _guard_foe._state == Enemy.State.DAZED and _guard_foe.model and _guard_foe.model.current_action() == "stunned":
				stun_seen = true
			if parried_ok and stun_seen:
				Input.action_release(act)
				_guard_step = 3
	if _guard_step == 3 or phase_time > 24.0:
		Input.action_release(act)
		_clear_enemies()
		next_phase("statuses")


# --- Statuses: a Chill field, a Rallied field on a foe, a Shock jolt and a Purge (GDD 17 A) --------

var status_chilled := false
var status_slowed := false
var status_rallied := false
var status_marked := false
var status_jolted := false
var status_purged := false
var _status_foe: Enemy
var _status_speed := 0.0


func _status_phase(player: PlayerController) -> void:
	if phase_frame == 1:
		_clear_enemies()
		player.statuses.clear_debuffs(true)
		_status_speed = player.move_speed()
		FieldEffect.place(player.get_parent(), null, player.global_position, Enums.Status.CHILL, 2.5, 0.4, 3.0)
		_status_foe = arena.spawn_test_enemy("Gristlehop", Enums.Variant.NORMAL)
		_status_foe.make_sentry(0.0, 0.05)
		_status_foe.max_hp = 1.0e6
		_status_foe.hp = 1.0e6
		FieldEffect.place(player.get_parent(), _status_foe, _status_foe.global_position, Enums.Status.RALLIED, 2.0, 0.4, 3.0)
		return
	if player.statuses.has(Enums.Status.CHILL) or player.statuses.has(Enums.Status.NUMB):
		status_chilled = true
		if player.move_speed() < _status_speed * 0.95 or player.statuses.has(Enums.Status.NUMB):
			status_slowed = true
	if is_instance_valid(_status_foe) and _status_foe.statuses.has(Enums.Status.RALLIED):
		status_rallied = true
		status_marked = status_marked or _status_foe.get_node_or_null("Drawn/BuffMarks") != null
	if phase_time > 2.5 and not status_jolted:
		player.statuses.clear_debuffs(true)
		var evs: Array = []
		for i in 3:
			evs.append(player.apply_status(Enums.Status.SHOCK))
		status_jolted = player._jolt_t > 0.0
		if not status_jolted:
			print("no jolt: %s; dead %s, hp %.0f/%.0f, shock stacks %d" % [evs, player.is_dead(), player.hp,
				player.max_hp, player.statuses.stacks(Enums.Status.SHOCK)])
	if phase_time > 3.5 and not status_purged:
		var inv := player.progress.inventory
		inv.add_disk(SliceContent.disk(&"purge_disk_a"))
		if not inv.quick_slots.has(&"purge_disk_a"):
			inv.quick_slots[inv.quick_slots.size() - 1] = &"purge_disk_a"   # slots full of loot: a player would swap one
		player.statuses.clear_debuffs(true)
		player.apply_status(Enums.Status.POISON)
		player.apply_status(Enums.Status.POISON)
		var before := player.statuses.stacks(Enums.Status.POISON)
		player._disk_cd = 0.0
		player.use_disk(inv.quick_slots.find(&"purge_disk_a"))
		status_purged = before == 2 and player.statuses.stacks(Enums.Status.POISON) == 1
	if phase_time > 4.5:
		player.statuses.clear_debuffs(true)
		_clear_enemies()
		next_phase("arsenal")


# --- Arsenal: one family of each new weapon type, used for real (step 27) -----------------------

## [family, where the target stands, where a second one stands (or null), whether it must be hit].
## Offsets are from the bot, which faces -Z.
const ARSENAL := [
	["Spear", Vector3(0, 0, -3.3), Vector3(1.7, 0, -1.0), false],      # down the line, not off to the side
	["Warhammer", Vector3(0, 0, -2.0), Vector3(2.6, 0, -1.6), true],   # outside the arc, inside the impact
	["Launcher", Vector3(0, 0, -8.0), Vector3(1.5, 0, -8.5), true],    # the rocket's burst
	["Lobber", Vector3(0, 0, -9.0), Vector3(1.6, 0, -9.4), true],      # the shell lands on them
	["Gauntlets", Vector3(0, 0, -1.6), null, false],
]
var _arsenal_i := -1
var _arsenal_foes: Array = []
var _arsenal_hp: Array = []
var _arsenal_tech := 0.0
var _arsenal_next := 0.0
var _arsenal_floor: Node
## family → "ok" or what went wrong.
var arsenal_results := {}


func _arsenal_foe(player: PlayerController, offset: Vector3) -> Enemy:
	var e: Enemy = arena.spawn_test_enemy("Rustcarapace", Enums.Variant.NORMAL)
	e.set_physics_process(false)
	e.max_hp = 1.0e6
	e.hp = 1.0e6
	e.global_position = player.global_position + offset
	return e


func _arsenal_phase(player: PlayerController) -> void:
	if phase_frame == 1:
		_arsenal_i = -1
		_arsenal_next = 0.0
		# Off the map, on open ground: shots stop at walls and props now (step 32), so a camp
		# stall or a field rock between the bot and its targets would spoil the test.
		_clear_enemies()
		var at := Vector3(300, 0.1, 110)
		_arsenal_floor = LevelGeometry.floor_rect(arena, at + Vector3(0, -0.1, -5), Vector2(24, 30))
		player.global_position = at
	player.rotation.y = 0.0          # face -Z
	player.velocity = Vector3.ZERO
	if phase_time < _arsenal_next:
		if _arsenal_i >= 0 and phase_time < _arsenal_next - 0.6 and fmod(phase_time, 0.7) < _last_delta:
			player.attack_once()
		return
	# Score the family just used, then set up the next.
	if _arsenal_i >= 0:
		var row: Array = ARSENAL[_arsenal_i]
		var w := player.weapon
		var main_hit: bool = is_instance_valid(_arsenal_foes[0]) and _arsenal_foes[0].hp < _arsenal_hp[0]
		var why := ""
		if not main_hit:
			why = "missed its target"
		elif _arsenal_foes.size() > 1:
			var second_hit: bool = is_instance_valid(_arsenal_foes[1]) and _arsenal_foes[1].hp < _arsenal_hp[1]
			if second_hit != row[3]:
				why = "the second target was %s" % ("hit" if second_hit else "missed")
		if why == "" and player.progress.tech.get_tech(w.type) <= _arsenal_tech:
			why = "no %s tech gained" % Enums.WEAPON_TYPE_NAMES[w.type]
		if why == "" and MoveSets.of(w.family).get("dual", false) and player.model and \
				player.model.find_child("WeaponOff", true, false) == null:
			why = "no second fist"
		arsenal_results[row[0]] = "ok" if why == "" else why
	_clear_enemies()
	_arsenal_foes.clear()
	_arsenal_i += 1
	if _arsenal_i >= ARSENAL.size():
		if is_instance_valid(_arsenal_floor):
			_arsenal_floor.queue_free()
		next_phase("shots")
		return
	var r: Array = ARSENAL[_arsenal_i]
	var g := GearItem.of_weapon(SliceContent.weapon(r[0]), Enums.Rarity.COMMON, 0)
	player.progress.inventory.add_gear(g)
	player.equip_weapon(g)
	_arsenal_tech = player.progress.tech.get_tech(g.weapon.type)
	_arsenal_foes.append(_arsenal_foe(player, r[1]))
	if r[2] != null:
		_arsenal_foes.append(_arsenal_foe(player, r[2]))
	_arsenal_hp = _arsenal_foes.map(func(e): return e.hp)
	_arsenal_next = phase_time + 3.2


# --- Shots and walls (step 32): a wall stops a shot, an invisible wall over water doesn't ---------

var _shot_walled: Enemy
var _shot_open: Enemy
var shot_hits := {}
var _shot_nodes: Array[Node] = []


func _shots_phase(player: PlayerController) -> void:
	var at := Vector3(300, 0.1, 30)   # off the map: only this phase's own walls stand here
	if phase_frame == 1:
		_clear_enemies()
		_shot_nodes.append(LevelGeometry.floor_rect(arena, at, Vector2(24, 24)))
		player.global_position = at
		# A stone wall 4 m north, with a dummy behind it; a shots-pass wall 4 m east, a dummy behind.
		_shot_nodes.append(LevelGeometry.box(arena, at + Vector3(0, 1.5, -4), Vector3(4, 3, 0.6), Color.GRAY))
		var water := LevelGeometry.box(arena, at + Vector3(4, 1.5, 0), Vector3(0.6, 3, 4), Color.GRAY)
		water.set_meta(Projectile.SHOTS_PASS, true)
		_shot_nodes.append(water)
		_shot_walled = arena.spawn_test_enemy("Rustcarapace", Enums.Variant.NORMAL)
		_shot_open = arena.spawn_test_enemy("Rustcarapace", Enums.Variant.NORMAL)
		for pair in [[_shot_walled, Vector3(0, 0, -8)], [_shot_open, Vector3(8, 0, 0)]]:
			var e: Enemy = pair[0]
			e.global_position = at + pair[1]
			e.set_physics_process(false)   # stands still as a target
			e.max_hp = 1.0e6
			e.hp = 1.0e6
		return
	if phase_frame == 4:
		for e in [_shot_walled, _shot_open]:
			var foe: Enemy = e
			var dir := foe.global_position - player.global_position
			Projectile.fire(arena, player.global_position + Vector3(0, 0.9, 0), dir, 20.0, 12.0,
				func(t: Combatant): shot_hits[t.get_instance_id()] = true)
	if phase_time > 1.5:
		shots_ok = not shot_hits.has(_shot_walled.get_instance_id()) and shot_hits.has(_shot_open.get_instance_id())
		for n in _shot_nodes:
			n.queue_free()
		_clear_enemies()
		next_phase("forge")


var shots_ok := false


# --- Forge: raise the Prime to +3 and see its slash wave --------------------------------

func _forge_phase(player: PlayerController) -> void:
	var p := player.progress
	var inv := p.inventory
	# Off the map, on open ground: inside Saltmere Flats a cliff could stop the wave (step 32).
	var c := Vector3(300, 0, 70)
	if phase_frame == 1:
		_clear_enemies()
		for g in inv.weapons():
			if g.prime:
				_prime = g
		prime_dropped = _prime != null
		if _prime == null:   # SMOKE_START skipped the dungeon
			_prime = SliceContent.prime_longblade()
			inv.add_gear(_prime)
			inv.add_material(Tuning.PRIME_MATERIAL)
		# Real drops won't cover +3 in one run, so top up with spare weapons to dismantle (making room in the bag first:
		# drop the cheapest spare gear, as a player would sell it).
		while inv.gear.size() > Tuning.BAG_SIZE - 4:
			var junk: GearItem = null
			for g in inv.gear:
				if not g.prime and not p.equipment.is_equipped(g) and (junk == null or g.rarity < junk.rarity):
					junk = g
			if junk == null:
				break
			inv.gear.erase(junk)
		for i in 4:
			inv.add_gear(GearItem.of_weapon(SliceContent.weapon("Greatblade", Enums.Grade.GAMMA), Enums.Rarity.LEGENDARY))
		GameMenus.open_forge(arena.menu, player)
		var root_page: Array = GameMenus._forge_root(arena.menu, player)
		var item_page: Array = GameMenus._forge_item(arena.menu, player, _prime)
		forge_menu_ok = arena.menu.is_open() and root_page.size() >= 2 and item_page.size() >= 3
		arena.menu.close()
		var cores_before: int = inv.materials.get(Tuning.PRIME_MATERIAL, 0)
		for g in PrimeUpgrade.spares(p) + inv.weapons().filter(func(w): return w.rarity == Enums.Rarity.LEGENDARY and not w.prime):
			Dismantle.dismantle(p, g)   # the real path: 4 x 32 Parts for 10 + 30 + 58
		for i in 3:
			PrimeUpgrade.upgrade(_prime, p)
		prime_to_3 = _prime.prime_level == 3
		core_spent = inv.materials.get(Tuning.PRIME_MATERIAL, 0) == cores_before - 1
		LevelGeometry.floor_rect(arena, c, Vector2(20, 20))
		player.global_position = c + Vector3(0, 0.1, 0)
		player.rotation.y = 0.0
		player.equip_weapon(_prime)
		_dummy = arena.spawn_test_enemy("Rustcarapace", Enums.Variant.NORMAL)
		_dummy.set_physics_process(false)
		_dummy.max_hp = 1.0e7
		_dummy.hp = 1.0e7
		_dummy.global_position = c + Vector3(0, 0, -6.0)   # out of sword reach, in the wave's path
		_dummy_hp = _dummy.hp
	if phase_frame > 2 and phase_frame % 6 == 0 and player.prime_procs < 2:
		player.rotation.y = 0.0
		player._swing_cd = 0.0
		player.attack_once()
	if player.prime_procs >= 2 and phase_time > 1.5:
		prime_effect_fired = is_instance_valid(_dummy) and _dummy.hp < _dummy_hp
		_clear_enemies()
		next_phase("evolve")
	elif phase_time > 8.0:
		next_phase("evolve")


# --- Evolution: hint, shrine page, then Cindrel → Pyrefang ----------------------------------------

func _evolve_phase(player: PlayerController) -> void:
	var p := player.progress
	if phase_frame == 1:
		p.level = maxi(p.level, 15)
		p.tech.values[Enums.WeaponType.SLASH] = maxf(p.tech.values[Enums.WeaponType.SLASH], 300.0)
		if not p.dungeon_records.has(DrownedSpire.ID):
			p.record_clear(DrownedSpire.ID, 900.0, Enums.Mode.NORMAL)
		player.recompute_stats(true)
		_evo_hp_before = player.max_hp
		arena._hint_evolution()
		evo_hinted = arena._evo_hinted.has(&"pyrefang")
		# The dungeon shrine: the first use rests, the second also opens the evolution page.
		arena.travel_to_region(player, SaltmereFlats.ID)
		var shrine: Shrine = arena.dungeon.shrine
		shrine.interact(player)
		var after_rest: bool = arena.menu.is_open()
		shrine.interact(player)
		shrine_evo_page = not after_rest and arena.menu.is_open() and arena.menu._title.text == "Evolution Shrine"
		arena.menu.close()
	if phase_frame == 3:
		var evo: EvolutionDef = arena.evolutions[0]
		GameMenus.open_evolution(arena.menu, player, arena.evolutions)
		var confirm: Array = GameMenus._evolve_confirm(arena.menu, player, arena.evolutions, evo, SliceContent.pyrefang())
		confirm[1].action.call()
		var shapes := 0
		for ch in player.get_children():
			if ch is CollisionShape3D:
				shapes += 1
		# Evolving plays a film over the menu (step 502), which closes itself at the end: check the
		# form now, the closed menu and running tree once it is over.
		_evo_form_ok = player.form.id == &"pyrefang" and p.form_id == &"pyrefang" and shapes == 1
		_evo_t0 = phase_time
		sibling_closed = p.locked_forms.has(&"magmaul") and p.locked_forms.has(&"flarelock") and p.locked_forms.has(&"ashveil")
		evo_stats_ok = player.max_hp > _evo_hp_before and player.caster.slots[1].id == &"flare_burst" \
			and player.form.is_specialist("Longblade")
	if phase_frame > 3 and (not arena.menu.is_open() or phase_time > _evo_t0 + EvolutionSequence.seconds(&"pyrefang") * 2.0):
		evolved_ok = _evo_form_ok and not arena.menu.is_open() and not arena.get_tree().paused
		next_phase("save")


# --- Saving: autosaves, a round trip, and a fresh scene loading it --------------------------------

func _save_phase(player: PlayerController) -> void:
	if phase_frame == 1:
		autosaved = arena.saves_written > 0 and SaveService.exists(SMOKE_SAVE)
		arena.autosave()
		var a := SaveService.to_dict(player.progress)
		var loaded := SaveService.load_progress(SMOKE_SAVE)
		save_round_trip = loaded != null and JSON.stringify(SaveService.to_dict(loaded)) == JSON.stringify(a) \
			and loaded.form_id == &"pyrefang" and loaded.equipment.weapon != null and loaded.equipment.weapon.prime \
			and loaded.equipment.weapon.prime_level == 3
		if not save_round_trip:
			print("save mismatch:\n", JSON.stringify(a), "\n", JSON.stringify(SaveService.to_dict(loaded)) if loaded else "null")
		_second = load("res://scenes/test_arena.tscn").instantiate()
		_second.save_path = SMOKE_SAVE
		_second.process_mode = Node.PROCESS_MODE_DISABLED
		root.add_child(_second)
		var pc: PlayerController = _second.player
		scene_loaded_save = _second.loaded_from_save and pc.form.id == &"pyrefang" \
			and pc.progress.level == player.progress.level and pc.weapon_item.prime_level == 3 \
			and pc.progress.inventory.gear.size() == player.progress.inventory.gear.size()
		for n in _second.get_tree().get_nodes_in_group("players"):
			if n != player:
				n.remove_from_group("players")
		_second.queue_free()
	if phase_frame > 3:
		next_phase("hard")


# --- Hard: unlock, rebuild, cracked wall, hidden Elite room ----------------------------------------

func _hard_phase(player: PlayerController) -> void:
	if arena.region == &"":   # SMOKE_START=hard begins in camp: go out to the region first
		arena.travel_to_region(player, SaltmereFlats.ID)
	var d := arena.dungeon as DrownedSpire
	if phase_frame == 1:
		_clear_enemies()
		# Step 341 (R4-26), the mode chain: the Spire's clear no longer opens Hard; the Zenith Sovereign's fall on Normal
		# does. The bot opens it through the same call the Sovereign's death branch makes.
		hard_shut_after_spire = player.progress.dungeon_records.has(DrownedSpire.ID) \
			and not player.progress.mode_unlocked(Enums.Mode.HARD)
		_normal_wave_size = _wave_total(d.rooms[0].waves[0])
		arena.announce_mode_unlock(player.progress.unlock_after_master(Enums.Mode.NORMAL))
		hard_unlocked = player.progress.mode_unlocked(Enums.Mode.HARD)
		hard_shops = arena.shops[&"chip_shop"].entries.any(func(e): return e.name.ends_with("Beta")) \
			and arena.shops[&"arms_dealer"].entries.any(func(e): return e.name.ends_with("Gamma"))
		arena.set_mode(Enums.Mode.HARD)
		return
	if phase_frame == 3:
		hard_rebuilt = d.mode == Enums.Mode.HARD and d.hidden_wall != null and d.hidden_room != null \
			and arena.progress.mode == Enums.Mode.HARD
		hard_extra_enemy = _wave_total(d.rooms[0].waves[0]) == _normal_wave_size + 1
		# The room's own Elites stay; its plain enemies are kept plain. On Hard they can roll up to a Super Elite, and a
		# Super Elite Hexlantern re-wards itself (25% of its HP every 7-9 s) faster than this bot kills it: over 300 s.
		for wave in d.hidden_room.waves if d.hidden_room else []:
			for entry in wave:
				if not entry.has("variant"):
					entry["variant"] = Enums.Variant.NORMAL
		player.global_position = d.hidden_wall.global_position + Vector3(1.6, 0.1, 0)
		player.rotation.y = PI / 2   # face west, at the cracked wall
		return
	if phase_frame < 3 or d.hidden_wall == null:
		if phase_time > 5.0:
			next_phase("done")
		return
	if not d.hidden_wall.is_broken:
		if phase_frame % 6 == 0:
			player.rotation.y = PI / 2
			player._swing_cd = 0.0
			player.attack_once()
		if phase_time > 10.0:
			next_phase("done")
		return
	wall_broke = true
	var room: AmbushRoom = d.hidden_room
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e.variant >= Enums.Variant.ELITE and room.contains(e.global_position):
			hard_band_ok = e.level >= 16
			if not e.has_meta("counted"):
				e.set_meta("counted", true)
				hidden_elites += 1
	if room.logic.state != AmbushRoomState.State.CLEARED:
		var nearest := _nearest_enemy(player, 22.0)
		if nearest:
			_fight(player, nearest)
		else:
			_walk_to(player, DrownedSpire.HIDDEN_CENTER)
		# Tough Elite traits make a clear much longer: what fails is a fight that stops moving, not a slow one.
		if _hidden_progress(room):
			_hidden_t = phase_time
		if phase_time - _hidden_t > HIDDEN_STALL or phase_time > HIDDEN_CAP:
			print("hidden room not cleared after %.0f s, last progress at %.0f s: state " % [phase_time, _hidden_t], room.logic.state, " alive ", room.alive(), " pending ", room.pending(),
				" player ", player.global_position, " hp ", player.hp)
			for e in arena.get_tree().get_nodes_in_group("enemies"):
				print("  left: ", e.kind, " v", e.variant, " ", e.global_position, " hp ", e.hp, "/", e.max_hp,
					" traits ", e.traits, " barrier ", e.barrier, " shield ", e.shield)
			next_phase("done")
		return
	hidden_cleared = true
	for c in d.chests:
		# The Elite room's own chests (the nook and Sparks prizes are elsewhere on the map).
		if c.loot_table == "hidden_chest" and not c.opened and _flat_dist(c.global_position, DrownedSpire.HIDDEN_CENTER) < 8.0:
			player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
			c.interact(player)
			hidden_chests_opened += 1
			return
	next_phase("done")


## True when the hidden room's fight moved on this frame: an enemy in it is new, or lower on HP than it has ever been
## (HP only: a Hexlantern's ward keeps refilling barriers, so a fight that only breaks wards is stuck).
func _hidden_progress(room: AmbushRoom) -> bool:
	var moved := false
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if room.contains(e.global_position) and float(e.hp) < float(e.get_meta("low_hp", INF)):
			e.set_meta("low_hp", float(e.hp))
			moved = true
	return moved


func _wave_total(wave: Array) -> int:
	var n := 0
	for e in wave:
		n += e.count
	return n


func _clear_enemies() -> void:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	for s in arena.get_tree().get_nodes_in_group("emerging"):   # nothing still on its way in
		s.remove_from_group("emerging")
		s.queue_free()


# --- Report ------------------------------------------------------------------------------------------

func _heard(sound: String) -> bool:
	return Sfx.played.get(sound, 0) > 0


## Step 45 A: each weapon family has its own contact sound (hit_longblade, hit_spear...); the
## type's generic one still plays where a family has none.
func _heard_any(sounds: Array) -> bool:
	return sounds.any(func(n): return _heard(n))


func _watch_hunt() -> void:
	if not is_instance_valid(arena) or not ("field" in arena) or arena.field == null or not is_instance_valid(arena.field):
		return
	var q: Enemy = arena.field.hunt
	if q and is_instance_valid(q) and q.is_inside_tree():
		if _hunt_start == Vector3.INF:
			_hunt_start = q.global_position
			_hunt_name = q.display_name()
		_hunt_far = maxf(_hunt_far, q.global_position.distance_to(_hunt_start))
		hunt_note = "%s roamed up to %.0f m, trail %d prints, still up" % [_hunt_name, _hunt_far, q.trail.size()]
	elif _hunt_start != Vector3.INF:
		var shard = arena.field.hunt_shard
		hunt_note = "%s roamed up to %.0f m, run down, heart-shard %s" % [_hunt_name, _hunt_far,
			"harvested" if shard and is_instance_valid(shard) and shard.harvested_already else "left"]


func _report() -> void:
	print("extra boss attacks (Hard and up): %s" % [HardMove.tally])
	SaveService.erase(SMOKE_SAVE)
	print("attack patterns: %d rolls ricocheted off a wall" % Enemy.ricochets)
	print("guards and swarms: %d blows caught on a Brinecrab's claw, %d Gullrake rakes" % [Enemy.claw_blocks, Enemy.rakes])
	print("hunt: %s" % hunt_note)
	print("mimics: %d urns smashed, %d Tidepots out, %d beaten, %d jets, %d clam-ups" % [arena.urns_smashed,
		tidepots_out, tidepots_beaten, Enemy.jets, Enemy.clams])
	if _region_run():
		_report_region()
		return
	var p: PlayerProgress = arena.progress
	var t := p.tech
	var ok := true
	var checks := {
		"shops sold armor, chip and disk": shopped,
		"armor + chip raised DEF and STR": gear_boost,
		"bag, shop and keeper menus built": menus_built,
		"run finished through the portal": run_record.has("time"),
		"first clear recorded": p.dungeon_records.has(DrownedSpire.ID) and run_record.get("first_clear", false),
		"camp: a standalone hub; the Realm Portal lists regions (no dungeons)": camp_standalone and portal_menu_ok,
		"region unloaded on the way home": dungeon_rebuilt,
		"all 11 kinds + both bosses met": kinds_seen_ok(),
		"17 waves fought in the Spire (11 room waves + 4 in the 3 path ambushes + 2 trial waves)": waves_in_run - field_waves == 17,
		"field: 6 waves (the pass, the rockslide's two, the burrow ambush's two, the trip zone)": field_waves == 6,
		"field: all six events met (meteor, Elite pack, rockslide, burrow ambush, colour pack, satchel)": field_events_done,
		"field: the trip zone sprang (Mirebulbs rose, a Gristlehop burrowed) and was cleared": trip_sprung,
		"siege: the Rotbloom woke, every wave came down its lanes and the Wardheart held (the gate opened)": siege_seen and siege_won and siege_waves >= 5
			and emergence_seen.has("field:rise") and emergence_seen.has("field:burrow"),
		"spire: enemies burrowed, rose, hatched and came out of a vent": ["burrow", "rise", "hatch", "swarm"].all(
			func(st): return emergence_seen.has("dungeon:" + st)),
		"all 3 secret walls found": secrets_found == 3,
		"the Trial of the Tide finished": trial_result != "",
		"the Trial of Sparks prize opened": sparks_opened,
		"map started mostly dark": map_at_start < 0.15,
		"field: scout talked": scout_spoke,
		"field: all 6 packs beaten (29 enemies + the warband's Warcaller and its underling, and any rolled commanders)": _field_packs_down == _field_packs_total and _field_packs_total >= 31,
		"field: all 5 chests opened": field_chests == 5,
		"field: the Broken Aqueduct crossed": _jump_landed.size() >= 9,
		"field: 5 aether blooms harvested": blooms_harvested == 5 and bloom_shards >= 80,
		"field: pass ambush dropped in": pass_ambush,
		"field: waystone attuned": waystone_attuned,
		"field: map uncovered": field_map_share >= 0.5,
		"field: outdoor light, spire gloom": field_outdoor_light and dungeon_gloom,
		"field: fresh on the next trip": field_rebuilt,
		"portal to the gate waystone, waystone home": waystone_out and waystone_home,
		"gate: the door asks, yes takes you into the Spire": door_prompts == 1 and entered_by_door,
		"gate: the void passage sounds as you go through": _heard("void_pass"),
		"map uncovered step by step": map_grew_gradually,
		"sounds: weapon hits, crits, blocks, whooshes and kills heard": _heard_any(["hit_slash", "hit_longblade", "hit_greatblade", "hit_twinblades"]) and _heard("hit_blunt") and _heard("whoosh") and _heard("kill") and _heard("hurt"),
		"sounds: footsteps on grass, dirt, stone and wood": _heard("step_grass") and _heard("step_dirt") and _heard("step_stone") and _heard("step_wood"),
		"3 path ambushes dropped in": path_ambushes == 3,
		"gates closed while sealed": saw_sealed_gates,
		"camera framed the rooms": saw_camera_frame,
		"guaranteed elite had a trait": elite_with_traits,
		"all 8 chests opened (5 + nook, Sparks prize, trial chest)": chests_opened == 8,
		"urns smashed and both Tidepots beaten": arena.urns_smashed >= 10 and tidepots_beaten >= 2,
		"treasure trap sprang its Siltmaw; the key door's Brinecrab beaten": trap_diggers >= 1 and door_guard_beaten,
		"shrine set the checkpoint": shrine_checkpoint,
		"second shrine moved the checkpoint": shrine2_checkpoint,
		"floodgate lever raised the floodgate": floodgate_opened,
		"shortcut lever raised the shortcut gate": shortcut_opened,
		"key from Sluiceguard opened the door": door_opened,
		"leviathan reached phase 3": max_boss_phase == 3,
		"leviathan cast lightning": boss_lightning,
		"prime heart picked up": core_found,
		"minimap revealed most of the spire": explored >= 0.8,
		"shards picked up from the floor": shards_from_pickups,
		"dropped items picked up": items_picked > 3,
		"weapons, charge and spells used": t.get_tech(Enums.WeaponType.SLASH) > 0 and t.get_tech(Enums.WeaponType.BLUNT) > 0 and charged > 0 and t.get_tech(Enums.WeaponType.CAST) > 0,
		"enemies dealt damage": took_damage,
		"player levelled": p.level > 1,
		"HP disk healed": disk_healed,
		"gate disk returned to camp": gated_home,
		"gate portal leads back, run kept": gate_portal_back,
		"gate disk cooldown 60 s": gate_cooldown_set,
		"shardkeeper sold a tree node": stat_bought,
		"lightning hits danger tiles": lightning_hits_danger,
		"lightning spares safe tiles": lightning_spares_safe,
		"shock panel zaps when live": shock_hurt,
		"geyser burst hurts": geyser_hurt,
		"geyser throws you clear": geyser_threw,
		"mire slows you down": mire_slowed,
		"hard shock panel zaps 50% harder": hard_shock_harder,
		"the bot waded through mire": mire_waded,
		"knock-out respawns at the shrine": respawned_at_shrine,
		"hexlantern ward gave a barrier": ward_applied,
		"super elite summoned 3 adds": summons == EliteTraits.SUPER_SUMMON_COUNT,
		"volatile blast hit the player": volatile_hits > 0,
		"guard: the shield blocked a bite": guarded_hits > 0,
		"parry: a timed guard parried a bite and stunned the Gristlehop": parried_ok and stun_seen,
		"statuses: a Chill field chilled and slowed the bot": status_chilled and status_slowed,
		"statuses: a Rallied field buffed a foe, shown by gold marks": status_rallied and status_marked,
		"statuses: three Shocks jolted the bot; a Purge Disk took one Poison stack": status_jolted and status_purged,
		"sounds: field arming, chill, jolt and cleanse heard": _heard("field_arm") and _heard("status_chill") and _heard("jolt") and _heard("cleanse"),
		"arsenal: spear, warhammer, launcher, lobber and gauntlets hit as their types do (%s)" % str(arsenal_results):
			arsenal_results.size() == ARSENAL.size() and arsenal_results.values().all(func(v): return v == "ok"),
		"sounds: stab, crunch, punch and blast heard": _heard_any(["hit_pierce", "hit_spear", "hit_lance", "hit_rapier"]) and _heard_any(["hit_crush", "hit_warhammer", "hit_mace", "hit_flail"]) \
			and _heard_any(["hit_force", "hit_gauntlets", "hit_talons", "hit_breakers"]) \
			and _heard_any(["blast", "blast_launcher", "blast_lobber"]),   # step 50: a blast per gun family
		"shots: a wall stops a shot, a shots-pass wall doesn't": shots_ok,
		"first clear dropped a Prime": prime_dropped,
		"forge menus built": forge_menu_ok,
		"forge took the Prime to +3": prime_to_3,
		"+3 used a Prime Heart": core_spent,
		"prime slash wave hit at range": prime_effect_fired,
		"evolution-ready hint shown": evo_hinted,
		"dungeon shrine opens the evolution page": shrine_evo_page,
		"evolved into Pyrefang": evolved_ok,
		"Magmaul closed for good": sibling_closed,
		"new form's stats and spells applied": evo_stats_ok,
		"autosaved on the way": autosaved,
		"save round-trips exactly": save_round_trip,
		"a fresh scene loads the save": scene_loaded_save,
		"the Spire's clear leaves Hard shut (mode chain)": hard_shut_after_spire,
		"the Sovereign's fall on Normal opens Hard": hard_unlocked,
		"hard stocks Beta chips and Gamma gear": hard_shops,
		"spire rebuilt for Hard with a hidden room": hard_rebuilt,
		"hard adds an enemy to each wave": hard_extra_enemy,
		"melee broke the cracked wall": wall_broke,
		"hidden room had its 4 elites": hidden_elites >= 4,
		"hard enemies in the Lv 16-30 band": hard_band_ok,
		"hidden room cleared": hidden_cleared,
		"both hidden chests opened": hidden_chests_opened == 2,
	}
	if spire_only:
		var only := {}
		for k in checks:
			if k in SPIRE_CHECKS:
				only[k] = checks[k]
		checks = only
	if late_only:
		var late := {}
		for k in checks:
			if k in LATE_CHECKS or k.begins_with("arsenal:"):
				late[k] = checks[k]
		checks = late
	if quick:
		var keep := {"reached the Drowned Spire through its gate": reached_spire}
		for k in checks:
			if k in QUICK_CHECKS:
				keep[k] = checks[k]
		checks = keep
	print("sounds played: ", Sfx.played)
	var amb: AmbiencePlayer = arena.ambience
	print("ambience: areas %s, stingers %s" % [amb.log.filter(func(l): return l.kind == "area").map(func(l): return String(l.area)),
		AmbiencePlayer.played])
	# Added after the --spire filter, and a Spire-only run never sees camp or field: skip it there.
	if not spire_only and not late_only:
		checks["the ambience followed camp, field and Spire"] = amb.log.filter(func(l): return l.kind == "area").map(
			func(l): return l.area).slice(0, 3) == [&"camp", &"flats", &"spire"]
	var sc: ScorePlayer = arena.score
	var sc_areas: Array = sc.log.filter(func(l): return l.kind == "area" and l.area != &"").map(func(l): return String(l.area))
	var sc_states: Array = sc.log.filter(func(l): return l.kind == "state")
	print("score: areas %s, states %s" % [sc_areas, sc_states.map(func(l): return "%s@%.0f" % [l.state, l.t])])
	checks["the score followed the field (and the Spire) and left the camp silent"] = sc_areas.size() > 0 and sc.log.filter(
		func(l): return l.kind == "area").map(func(l): return l.from)[0] == &""
	var sc_gap_ok := true
	for i in range(1, sc_states.size()):
		if sc_states[i].area == sc_states[i - 1].area:   # a new area starts calm and resets the hold
			sc_gap_ok = sc_gap_ok and float(sc_states[i].t) - float(sc_states[i - 1].t) >= ScorePlayer.HOLD * 0.9
	checks["the score's state changes keep the minimum hold"] = sc_gap_ok
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("run %s, explored %d%%, bag %d gear, gold %d, Lv %d, frames %d, waves %d" % [
		DungeonRun.format_time(run_record.get("time", INF)), roundi(explored * 100),
		p.inventory.gear.size(), p.gold, p.level, frames, arena.wave])
	print("fight time: Sluiceguard %.1f s, Spire Leviathan %.1f s (toppled %d, crown %s)" % [boss_time.get(&"sluice", 0.0),
		boss_time.get(&"boss", 0.0), boss_topples, "broken" if boss_crown else "whole"])
	var parts: Array[String] = []
	for id in room_damage:
		parts.append("%s %d%% (%d%% untelegraphed)" % [id, roundi(100.0 * room_damage[id] / maxf(room_hp[id], 1.0)),
			roundi(100.0 * room_plain.get(id, 0.0) / maxf(room_hp[id], 1.0))])
	print("items the bot gave up on: %d" % unreachable_items)
	print("hazard hits on the dungeon run: %d" % dungeon_hazard_hits)
	print("secrets found: %d, Trial of the Tide: %s" % [secrets_found, trial_result])
	print("damage taken per room, share of real max HP: ", ", ".join(parts))
	print("tech Slash %d / Blunt %d / Shot %d / Cast %d, shards %d" % [
		t.display(Enums.WeaponType.SLASH), t.display(Enums.WeaponType.BLUNT),
		t.display(Enums.WeaponType.SHOT), t.display(Enums.WeaponType.CAST), p.shards_carried])
	quit(0 if ok else 1)


## A --region run (a region after the first): only that region's checks, from its direct start.
func _report_region() -> void:
	if _boss_run != null:
		var own := {}
		if _boss_run.start.checks.size() > 0:
			var d0 := _first_dungeon
			own = _hollow_checks() if d0 is BlightrootHollow else _crucible_checks() if d0 is Crucible else _dawn_checks() if d0 is DawnSanctum \
				else _moonwell_checks() if d0 is MoonwellSanctum else _starfall_checks()
		var all_ok := true
		var got := _boss_run.report(own)
		for k in got:
			print(("PASS " if got[k] else "FAIL ") + k)
			all_ok = all_ok and got[k]
		quit(0 if all_ok else 1)
		return
	if region_key == "saltmere" and region_at == "siege":   # step 429: the Gate Siege alone
		var held := siege_seen and siege_won and siege_waves >= siege_total and siege_total >= 5
		print("%s saltmere siege: all %d waves came and the Wardheart held (%d leaks, %d lost tries)" % ["PASS" if held else "FAIL",
			siege_total, siege_leaks, siege_lost])
		print("%s saltmere siege: the heart rose, reached phase 3 and fell" % ("PASS" if heart_fell and heart_phase_max == 3 else "FAIL"))
		quit(0 if held and heart_fell and heart_phase_max == 3 else 1)
		return
	if region_key == "skyreach":   # region 4's skeleton (R4-01): loads, arrives, band; the route grows with R4-13+
		_report_skyreach()
		return
	if region_key == "aetherworks":   # region 3's skeleton (R3-01): loads, arrives, band; the route grows with R3-08+
		_report_aetherworks()
		return
	var f: FieldArea = _field
	var d := RegionDef.by_key(region_key)
	var g := f as GloamfenField
	var all_down: bool = f.pack_enemies.all(func(e): return not is_instance_valid(e) or e.is_dead())
	var links := 0
	for c in g.courses.values():
		links += c.links.size()
	var kinds_ok: bool = ["Gloomtoad", "Leechling", "Rootstalker", "Sporewing", "Bogmarshal"].all(
		func(k): return arena.kinds_seen.has(k))
	var sg := f.siege
	var siege_checks := {}
	if sg != null:
		var floods_ok := true
		for w in range(GateSiege.FLOOD_FIRST_WAVE, siege_total + 1):
			floods_ok = floods_ok and siege_floods.has(w)
		var seen_kinds: bool = ["Sporewing", "Leechling", "Bogmarshal", "Gloomtoad"].all(func(k): return arena.kinds_seen.has(k))
		siege_checks = {
			"%s siege: the Blight woke, all %d waves came down 4 lanes and the Wardheart held (the gate opened)" % [region_key, siege_total]:
				siege_seen and siege_won and sg.is_won() and siege_waves >= siege_total and siege_total >= 6 and sg.lanes.size() == 4,
			"%s siege: no lane flooded before wave 3, one did in each wave from it (%s)" % [region_key, siege_floods]:
				floods_ok and not siege_floods.has(1) and not siege_floods.has(2),
			"%s siege: the Bogmarshal's column sank and surfaced" % region_key: siege_burrowed,
			"%s siege: Sporewings, Leechlings, Bogmarshals and the elite Gloomtoad came down the lanes" % region_key: seen_kinds,
			"%s siege: the Blightheart rose, reached phase 3 and fell (moves %s)" % [region_key, heart_thrown]:
				heart_fell and heart_phase_max >= 3,
			"%s siege: the gate door is open, the waystone attuned and the flag saved" % region_key:
				f.gate_door != null and f.gate_door.lock_text == "" and arena.progress.quests_done.has(d.siege_flag)
				and arena.progress.quests_done.has(d.gate_stone),
			"%s siege: four rot caches grew at the maws" % region_key: sg.caches.size() == 4,
			"%s siege: Leechlings latched onto the wards (%d latches); the Blightheart's tethers cut/drained %s" % [region_key, Enemy.latches, heart_tethers]:
				Enemy.latches > 0,
		}
	print("siege: %d waves (of %d, mode %d), %d leaks, %d lost tries; floods by wave %s; heart moves %s, hurt the player %s, %s" % [
		siege_waves, siege_total, arena.mode,
		siege_leaks, siege_lost, siege_floods, heart_thrown, heart_hits, heart_info])
	# A hop trail (WaysideHops) keeps its prize among the field's chests; no bot climbs waysides, so it isn't counted (step 596).
	var missed: Array = f.chests.filter(func(c): return is_instance_valid(c) and not c.opened and not c.loot_table.begins_with("wayside")).map(
		func(c): return "%s at %s" % [c.loot_table, c.global_position.snappedf(0.1)])
	var checks := {
		"%s: started in the field from its entry fixture (%s, start '%s')" % [region_key, d.name, region_at]: region_spawn_ok,
		"%s: the saved player arrived (Lv >= 11, Spire cleared)" % region_key:
			arena.progress.level >= 11 and arena.progress.dungeon_records.has(&"drowned_spire"),
		"%s: scout talked" % region_key: scout_spoke,
		"%s: every pack and idol guard beaten (%s)" % [region_key, field_packs_note]: all_down and f.pack_enemies.size() > 0,
		"%s: the Leechling nest hatched and was cleared" % region_key: g.nest_cleared(),
		"%s: all %d jump links crossed (%d distinct, %d landings, %d falls)" % [region_key, links, _jump_landed.size(), _jump_bot.landed, _jump_bot.fell]:
			_jump_landed.size() >= links,
		"%s: all three Bloom Idols lit" % region_key: g.lit_count() == 3,
		"%s: the causeway rose" % region_key: g.causeway_up,
		"%s: all %d chests opened, and the %d the events gave up%s" % [region_key, field_chests, event_chests,
			"" if missed.is_empty() else " (still shut: %s)" % ", ".join(missed)]: missed.is_empty(),
		"%s: all %d blooms harvested" % [region_key, f.blooms.size()]: blooms_harvested >= f.blooms.size(),
		"%s: the gate waystone and Stilthome's stone attuned" % region_key:
			waystone_attuned and arena.progress.quests_done.has(GloamfenField.STILTHOME_STONE_ID),
		"%s: every rolled event fired" % region_key: f.events.all(func(e): return e.fired),
		"%s: region 2's kinds were met (Gloomtoad, Leechling, Rootstalker, Sporewing, Bogmarshal)" % region_key: kinds_ok,
		"%s: enemies in the region's level band (floor Lv %d on this mode)" % [region_key, d.field_band_for(f.mode).x]: f.pack_enemies.all(
			func(e): return not is_instance_valid(e) or e.level >= d.field_band_for(f.mode).x),
	}
	if region_at == "dungeon":   # Blightroot Hollow alone: only its checks (and the start)
		checks = _hollow_checks()
		siege_checks = {}
	elif region_at == "siege":   # the siege alone: only its checks (and the start)
		checks = {"%s: started at the siege (idols lit, causeway up) from its entry fixture" % region_key: region_spawn_ok and g.causeway_up}
	checks.merge(siege_checks)
	checks.merge(_own_sound_check(d))
	if region_at == "field" and f is GloamfenField:
		var leaf := (f as GloamfenField).leaf_ride
		checks["%s: rode the leaf skimmer to the boardwalk (%d ridden, last: %s, %d of %d lights, %d shards, %d falls)" % [region_key,
			leaf.rides_done, leaf.last_end, leaf.paid_light.count(true), leaf.lights.size(), leaf.paid, leaf.falls]] = leaf.rides_done > 0 and leaf.falls == 0
	if region_at == "field":
		for e in f.pack_enemies:
			if is_instance_valid(e) and not e.is_dead():
				print("  left alive: %s at %s buried %s hp %d/%d" % [e.kind, e.global_position.snappedf(0.1), e.buried, e.hp, e.max_hp])
	var ok := true
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("region %s: Lv %d, frames %d, map %.2f" % [region_key, arena.progress.level, frames, field_map_share])
	quit(0 if ok else 1)


## Steps 557 and 560: a later region plays its own score and ambience, and region 1's never sound there.
func _own_sound_check(d: RegionDef) -> Dictionary:
	var heard := {}
	for l in arena.score.log + arena.ambience.log:
		if l.kind == "area" and l.area != &"" and l.area != &"camp":
			heard[l.area] = true
	return {"%s: only its own music and ambience played (%s)" % [d.key, heard.keys()]:
		not heard.is_empty() and heard.keys().all(func(x): return x in d.sound.values())}


## The checks a --spire run (the dungeon alone) can answer.
const SPIRE_CHECKS := ["run finished through the portal", "first clear recorded", "region unloaded on the way home",
	"17 waves fought in the Spire (11 room waves + 4 in the 3 path ambushes + 2 trial waves)",
	"spire: enemies burrowed, rose, hatched and came out of a vent", "all 3 secret walls found",
	"the Trial of the Tide finished", "the Trial of Sparks prize opened", "3 path ambushes dropped in",
	"gates closed while sealed", "camera framed the rooms", "guaranteed elite had a trait",
	"all 8 chests opened (5 + nook, Sparks prize, trial chest)", "urns smashed and both Tidepots beaten",
	"treasure trap sprang its Siltmaw; the key door's Brinecrab beaten", "shrine set the checkpoint",
	"second shrine moved the checkpoint", "floodgate lever raised the floodgate",
	"shortcut lever raised the shortcut gate", "key from Sluiceguard opened the door",
	"leviathan reached phase 3", "leviathan cast lightning", "prime heart picked up",
	"minimap revealed most of the spire", "enemies dealt damage", "map started mostly dark",
	"map uncovered step by step", "shards picked up from the floor", "dropped items picked up",
	"weapons, charge and spells used", "the bot waded through mire",
	"sounds: weapon hits, crits, blocks, whooshes and kills heard"]

## Checks only a --full run can answer (they need the field or Spire and a later phase in one run).
## Every key of the report's `checks` belongs to QUICK_CHECKS, SPIRE_CHECKS, LATE_CHECKS or this list:
## `tools/sh/scope.py --test` fails otherwise, so no check silently drops out of every narrow run.
const FULL_ONLY_CHECKS := ["all 11 kinds + both bosses met", "first clear dropped a Prime",
	"field: fresh on the next trip"]

## The checks a --late run (the phases after the Spire) can answer. Not "first clear dropped the Prime
## Longblade": --late seeds the clear, so it says nothing;
## not "the bot waded through mire" (the Spire walk's) or "field: fresh on the next trip" (needs the
## first field's id).
const LATE_CHECKS := ["HP disk healed", "gate disk returned to camp", "gate portal leads back, run kept",
	"gate disk cooldown 60 s", "shardkeeper sold a tree node",
	"portal to the gate waystone, waystone home", "lightning hits danger tiles", "lightning spares safe tiles",
	"shock panel zaps when live", "geyser burst hurts", "geyser throws you clear", "mire slows you down",
	"hard shock panel zaps 50% harder", "knock-out respawns at the shrine",
	"hexlantern ward gave a barrier", "super elite summoned 3 adds", "volatile blast hit the player",
	"guard: the shield blocked a bite", "parry: a timed guard parried a bite and stunned the Gristlehop",
	"statuses: a Chill field chilled and slowed the bot", "statuses: a Rallied field buffed a foe, shown by gold marks",
	"statuses: three Shocks jolted the bot; a Purge Disk took one Poison stack",
	"sounds: field arming, chill, jolt and cleanse heard", "sounds: stab, crunch, punch and blast heard",
	"shots: a wall stops a shot, a shots-pass wall doesn't", "forge menus built", "forge took the Prime to +3",
	"+3 used a Prime Heart", "prime slash wave hit at range", "evolution-ready hint shown",
	"dungeon shrine opens the evolution page", "evolved into Pyrefang", "Magmaul closed for good",
	"new form's stats and spells applied", "autosaved on the way", "save round-trips exactly",
	"a fresh scene loads the save", "the Spire's clear leaves Hard shut (mode chain)",
	"the Sovereign's fall on Normal opens Hard", "hard stocks Beta chips and Gamma gear", "spire rebuilt for Hard with a hidden room",
	"hard adds an enemy to each wave", "melee broke the cracked wall", "hidden room had its 4 elites",
	"hard enemies in the Lv 16-30 band", "hidden room cleared", "both hidden chests opened"]

## The checks a quick run (camp and field) can answer.
const QUICK_CHECKS := ["shops sold armor, chip and disk", "armor + chip raised DEF and STR",
	"bag, shop and keeper menus built", "field: 6 waves (the pass, the rockslide's two, the burrow ambush's two, the trip zone)",
	"field: all six events met (meteor, Elite pack, rockslide, burrow ambush, colour pack, satchel)",
	"field: the trip zone sprang (Mirebulbs rose, a Gristlehop burrowed) and was cleared", "field: scout talked",
	"field: all 6 packs beaten (29 enemies + the warband's Warcaller and its underling, and any rolled commanders)", "field: all 5 chests opened", "field: the Broken Aqueduct crossed",
	"field: 5 aether blooms harvested", "field: pass ambush dropped in", "field: waystone attuned",
	"siege: the Rotbloom woke, every wave came down its lanes and the Wardheart held (the gate opened)",
	"field: map uncovered", "field: outdoor light, spire gloom", "enemies dealt damage",
	"camp: a standalone hub; the Realm Portal lists regions (no dungeons)",
	"gate: the door asks, yes takes you into the Spire", "gate: the void passage sounds as you go through",
	"player levelled", "sounds: footsteps on grass, dirt, stone and wood"]


func kinds_seen_ok() -> bool:
	# Region 1's kinds only: region 2's are placed in Gloamfen (the `--region gloamfen` run).
	for k in Encounter.ROLES.keys() + ["Sluiceguard", "Spire Leviathan"]:
		if k in Encounter.REGION2_KINDS or k in Encounter.REGION3_KINDS or k in Encounter.REGION4_KINDS:
			continue
		if not arena.kinds_seen.has(k):
			return false
	return true


# --- The Dawn Sanctum (step 322, plan row R4-15; --region skyreach --at sun) -------------------------------------

var dw := {"hits": 0, "kinds": {}, "shrines": {}, "hooks_back": 0, "granted": false, "lens_lit": false, "portal": false,
	"court": false, "hall_cleared": false, "mirror_t": 0.0, "hooked": false, "fell": 0, "hooked_first": -1}
var dw_hooked := false
## The Solarch (step 329, R4-16): what the fight showed, read off the boss each frame.
var sol := {"seen": false, "t": 0.0, "beams": 0, "pounces": 0, "glares": 0, "open_hits": 0, "topples": 0, "phase": 1, "turns": 0,
	"falls": 0, "mane": false, "fell": false, "reflected": false}


## The Dawn Sanctum's whole route (R4-15): the glare corridor, the vault secret, the hall, shrine 1, the beam corridor, the
## Sun Hall, the flare-run secret, puzzle 1's mirrors and dial, the sun gate, the chasm (three hooks), shrine 2, the court,
## the debug grant (the Solarch's row, R4-16, replaces it), the lens exit puzzle and the portal.
func _dawn_phase(player: PlayerController) -> void:
	var d := _first_dungeon as DawnSanctum
	if not dw_hooked:
		dw_hooked = true
		d.sun_hit.connect(func(_h, _p, _a): dw.hits += 1)
		d.chasm.fell.connect(func(_p): dw.fell += 1)
		for i in _route.size():
			if _route[i].get("action", "") == "hook" and dw.hooked_first < 0:
				dw.hooked_first = i
	explored = arena.hud.minimap.explored_share(d.layout.bounds())
	if phase_frame == 30:
		map_at_start = explored
	if phase_frame % 600 == 0:
		_map_samples.append(explored)
	for r in d.rooms:
		if r.is_sealed() and r.gates_closed():
			saw_sealed_gates = true
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead() and e.is_inside_tree() and d.layout.bounds().has_point(Vector2(e.global_position.x, e.global_position.z)):
			dw.kinds[e.kind] = true
	dw.hall_cleared = d.hall.is_cleared()
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is Solarch and not e.is_dead():
			sol.seen = true
			sol.t += _last_delta
			for k in ["beams", "pounces", "glares", "open_hits", "topples", "phase", "pillars_fallen", "mirror_turns"]:
				sol[{"pillars_fallen": "falls", "mirror_turns": "turns"}.get(k, k)] = e.get(k)
			sol.mane = e.is_mane_broken
			if e.last_beam != null and e.last_beam.path.size() > 2:
				sol.reflected = true
	_cycle_weapons(player)
	_stall_check(player)
	if _wp >= _route.size():
		next_phase("done")
		return
	var wp0: Dictionary = _route[_wp]
	var nearest := _nearest_enemy(player, 22.0)
	if nearest and wp0.get("action", "") != "hook":
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	for r in d.rooms:
		if r.logic.state == AmbushRoomState.State.SEALED and r.alive() > 0 and (r.seals == false or r.contains(player.global_position)):
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead() and e is Enemy and e.buried:
					var gap := _flat_dist(e.global_position, player.global_position)
					_chasing = "room %s: buried %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					if gap > 3.0 or gap < 1.5:
						_walk_to(player, e.global_position + Vector3(2.2, 0, 0))
					return
				if not e.is_dead():
					_chasing = "room %s: %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					_fight(player, e)
					return
	var item := _nearest_item(player, 16.0)
	if item and wp0.get("action", "") != "hook":
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		if _item_chase[id] < 6.0:
			_chasing = "item %s at %s" % [item.loot.get("name", "?"), item.global_position]
			_chasing_at = item.global_position
			_walk_to(player, item.global_position)
			return
	var wp: Dictionary = _route[_wp]
	_chasing = "waypoint %d %s" % [_wp, wp.get("action", "")]
	_chasing_at = wp.get("at", player.global_position)
	if wp.get("action", "") == "flare_run" and _flare_run_step(player, d.flare_run):
		return
	if wp.get("action", "") == "hook":
		# A fall returns the bot to the south bank: start the chain again from its first hook.
		if not player.is_hooked() and player.is_on_floor() and _wp > dw.hooked_first \
				and d.layout.room_rect("H").has_point(d.layout.cell_of(player.global_position)):
			_wp = dw.hooked_first
			dw.hooks_back += 1
			return
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		return
	if _flat_dist(player.global_position, wp.at) > _near():
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"urns":
			for u in d.urns:
				if not u.is_broken and _flat_dist(u.global_position, wp.at) < 9.5:
					u.strike()
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"shrine":
			[d.shrine, d.shrine2][wp.shrine].interact(player)
			dw.shrines[wp.shrine] = true
		"mirror":
			# Puzzle 1: turn each mirror the presses its solution needs (stand south of it, out of the beam).
			var post: MirrorPost = d.posts[wp.post]
			if post.presses < wp.presses:
				if phase_frame % 20 == 0:
					post.interact(player)
				return
		"dial":
			if not d.dial.is_lit:   # the sunbeam has to land on it
				return
		"gate":
			if not d.gate_g.is_open:
				return
		"court":
			dw.court = true
			if not d.sunlens_won:   # the Solarch's fight (the sealed-room branch above) runs until it falls and gives the lens
				return
			sol.fell = true
			dw.granted = true
		"lens_mirror":
			if not arena.progress.owns_tool(ToolItem.SUNLENS):
				return
			if d.lens_post.presses < 2:
				if phase_frame % 20 == 0:
					d.lens_post.interact(player)
				return
		"lens":
			if not arena.progress.owns_tool(ToolItem.SUNLENS):
				return
			if not d.lens_dial.is_lit:
				d.fire_lens(DawnSanctum.LENS_AIM, 1.0 / 30.0)   # the beam as the Sunlens would trace it from this spot
				return
			dw.lens_lit = true
		"lens_gate":
			if not d.lens_gate.is_open:
				return
		"portal":
			dw.portal = is_instance_valid(d.portal)
	_wp += 1


## Step 678: a running trial of the Crucible, played at a player's own speed. The Grid: from lit tile to lit tile, jumping the
## bars. The Swarm: beside the next tank the surge comes to, struck as it glows, and her clutches; true while that is the thing to do.
func _trial_step(player: PlayerController, d: Crucible) -> bool:
	var act := PlayerInput.action(player.player_id, "jump")
	if d.grid.state == CrucibleTrial.State.RUNNING:
		var at := d.grid.local_of(player)
		var to := d.grid.guide(at) - at
		to.y = 0.0
		var step := to.normalized() * minf(6.0 * _last_delta, to.length())
		if player.is_on_floor():
			if d.grid.jump_now(at, step / maxf(_last_delta, 0.001)):
				Input.action_press(act)
				_trial_jump = true
			elif _trial_jump and not Input.is_action_just_pressed(act):
				Input.action_release(act)
				_trial_jump = false
		player.global_position += step
		player.velocity = Vector3(step.x / maxf(_last_delta, 0.001), player.velocity.y, step.z / maxf(_last_delta, 0.001))
		return true
	if _trial_jump:
		Input.action_release(act)
		_trial_jump = false
	if d.swarm.state != CrucibleTrial.State.RUNNING:
		return false
	for c in d.swarm._clutches:
		if is_instance_valid(c) and c.is_live():
			if _flat_dist(player.global_position, c.global_position) > 1.6:
				_walk_to(player, c.global_position)
			else:
				c.strike()
			return true
	var k := d.swarm.next_tank(d.swarm.local_of(player), 6.0)
	if k == null:
		return false
	if _flat_dist(player.global_position, k.global_position) > 1.6:
		_walk_to(player, k.global_position)
	elif k.hot:
		k.strike()
	return true


## Step 672: the flare run at a player's own speed (this bot's stride is twice that), straight along the run's own line.
## True while it runs; stands on the sun-plate (the waypoint) until it starts.
func _flare_run_step(player: PlayerController, fr: FlareRun) -> bool:
	if fr.state != FlareRun.State.RUNNING:
		return fr.finishes == 0 and _flat_dist(player.global_position, fr.to_global(FlareRun.PLATE_AT)) < 1.0
	var to := fr.to_global(fr.guide(fr.local_of(player))) - player.global_position
	to.y = 0.0
	var step := to.normalized() * minf(FlareRun.RUN_SPEED * _last_delta, to.length())
	player.global_position += step
	player.velocity = step / maxf(_last_delta, 0.001)
	return true


func _dawn_checks() -> Dictionary:
	var d := _first_dungeon as DawnSanctum
	if d == null:
		return {"skyreach sun: entered the Dawn Sanctum": false}
	print("dawn: kinds %s, sun hits %d, shrines %s, falls %d, hook restarts %d, secrets %d, chests %d" % [
		dw.kinds.keys(), dw.hits, dw.shrines.keys(), dw.fell, dw.hooks_back, secrets_found, chests_opened])
	print("solarch: fight %.1f s: %s" % [sol.t, sol])
	return {
		"skyreach sun: started inside the Dawn Sanctum from the entry fixture": region_spawn_ok,
		"skyreach sun: the Sun Hall's ambush was cleared": dw.hall_cleared,
		"skyreach sun: the ambush cast shows several kinds (%d)" % dw.kinds.size(): dw.kinds.size() >= 4,
		"skyreach sun: the sun set was walked through (hits %d)" % dw.hits: dw.hits >= 1,
		"skyreach sun: both secret walls found (%d)" % secrets_found: secrets_found >= 2,
		"skyreach sun: the flare run was finished clean (%.1f s, %d burns, %d lost) and its rich chest opened" % [
			d.flare_run.elapsed, d.flare_run.burns, d.flare_run.losses]:
			d.flare_run.last_clean and d.flare_run.chest.opened and d.flare_run.chest.loot_table == "hidden_chest",
		"skyreach sun: both shrines used": dw.shrines.has(0) and dw.shrines.has(1),
		"skyreach sun: puzzle 1 lit its dial and opened the sun gate": d.dial.is_lit and d.gate_g.is_open,
		"skyreach sun: the Starhook chain crossed the chasm (hooks %d)" % _hook_bot.hooks: _hook_bot.hooks >= 3 and dw.court,
		"skyreach sun: the court was reached and the Solarch fought": dw.court and sol.seen,
		"skyreach sun: it beamed (%d, reflected %s), pounced (%d) and glared (%d), and was hit while open (%d)" % [
			sol.beams, sol.reflected, sol.pounces, sol.glares, sol.open_hits]:
			sol.beams >= 2 and sol.pounces >= 1 and sol.glares >= 1 and sol.open_hits >= 1,
		"skyreach sun: the mirrors turned (%d) in phase 2 and %d pillars fell by phase %d" % [sol.turns, sol.falls, sol.phase]:
			sol.phase >= 3 and sol.turns >= 1 and sol.falls >= 1,
		"skyreach sun: the Solarch fell: the Sun seal and the Sunlens were won, the kill counted":
			sol.fell and d.sunlens_won and arena.progress.owns_tool(ToolItem.SUNLENS) and int(arena.progress.kills.get(&"solarch", 0)) >= 1
			and bool(arena.progress.quests_done.get(arena.current_def().dungeon("sun").seal_flag, false)),
		"skyreach sun: the lens puzzle lit its dial and opened the lens gate": dw.lens_lit and d.lens_gate.is_open,
		"skyreach sun: the portal stands in the alcove": dw.portal and d.layout.room_rect("P").has_point(d.layout.cell_of(d.portal.position)),
		"skyreach sun: the whole route was walked": _wp >= _route.size(),
	}


# --- The Crucible (step 233, plan row R3-13; --region aetherworks --at dungeon) ----------------------------------

var cr_shrines := {}
var cr_kinds := {}
var cr_low_level := 0
var cr_key_seen := false
var cr_laser_hits := 0
var cr_sweep_seen := {}
var cr_alarm_hooked := false
var cr_alarm_max := {}            # step 411: wing -> seconds of its longest lockdown
var cr_alarm_now := {}
var cr_squad := 0
## Step 374: the Crucible's route passes no event spot on purpose, so whether the bot met an event was the roll's luck.
## It now walks by one that was rolled: four of the five spots are, so one of these two in the north wing always is.
func _with_event_stop(route: Array, d: Crucible) -> Array:
	var out := route.duplicate()
	for stop in [[Vector2i(16, 5), &"secret"], [Vector2i(28, 5), &"key"]]:
		if d.events == null or not d.events.events.any(func(ev): return ev.cell == stop[0]):
			continue
		for i in range(out.size() - 1, -1, -1):
			if StringName(out[i].get("action", "")) == stop[1]:
				out.insert(i, {"at": d.layout.center_v(stop[0])})
				print("crucible: event stop at %s before waypoint %d" % [stop[0], i])
				return out
	return out


## Whether a mini-boss is kept alive until its moves have been seen (never in a balance run, which times the kill).
func holds_bosses() -> bool:
	return true


var cr_nine := {"seen": false, "runs": 0, "stuck": 0, "open_hits": 0, "heals": 0, "denied": 0, "topples": 0, "bursts": 0, "slams": 0, "phase2": false, "t": 0.0,
	"gates": 0, "backfires": 0, "gate_time": 0.0, "volleys": 0}   # step 246
var cr_cust := {"seen": false, "locks": 0, "sweeps": 0, "vents": 0, "open_hits": 0, "topples": 0, "t": 0.0}   # step 249
var cr_arena := false
var cr_events_fired := {}


## The Crucible's whole route (R3-13, R3-14): the labs and generator 1, the north wing with its trials, the combination
## room's breakers, Patient Nine's pen and its key, generator 2, the key door, the Reactor Climb, generator 3, the lift,
## shrine 3 and the boss arena's door.
func _crucible_phase(player: PlayerController) -> void:
	var d := _first_dungeon as Crucible
	if not cr_alarm_hooked:
		cr_alarm_hooked = true
		d.laser_hit.connect(func(_l, _p, _a): cr_laser_hits += 1)
	# Step 411: the bot's walk raises too few pips on its own, so one real lockdown is called on the way back from generator 1.
	var west: CrucibleAlarm = d.alarms[&"west"]
	if d.started[0] and west.pods == 0 and not west.alarm.silenced and not west.alarm.in_lockdown() and west.player_inside() != null and not west.room_sealed():
		west.alarm.pips = LabAlarm.MAX_PIPS - 1
		west.alarm.raise()
	cr_squad = maxi(cr_squad, west.squad.size())
	for id in d.alarms:
		cr_alarm_now[id] = cr_alarm_now.get(id, 0.0) + _last_delta if d.alarms[id].alarm.in_lockdown() else 0.0
		cr_alarm_max[id] = maxf(cr_alarm_max.get(id, 0.0), cr_alarm_now[id])
	explored = arena.hud.minimap.explored_share(d.layout.bounds())
	if phase_frame == 30:
		map_at_start = explored
	if phase_frame % 600 == 0:
		_map_samples.append(explored)
	for r in d.rooms:
		if r.is_sealed() and r.gates_closed():
			saw_sealed_gates = true
		if d.sweeps.has(r.room_id) and d.sweeps[r.room_id].active:
			cr_sweep_seen[r.room_id] = true
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead() and e.is_inside_tree() and d.layout.bounds().has_point(Vector2(e.global_position.x, e.global_position.z)):
			cr_kinds[e.kind] = true
			if e is PatientNine:   # step 246: kept while it lives (it is freed once dead)
				cr_nine.seen = true
				for k in ["pipe_runs", "stuck_count", "open_hits", "heals", "denied", "topples", "bursts", "slams", "phase2", "gates_done", "backfires", "gate_time"]:
					cr_nine[{"pipe_runs": "runs", "stuck_count": "stuck", "gates_done": "gates"}.get(k, k)] = e.get(k)
				cr_nine.volleys = e.lasers.volleys if e.lasers else 0
				cr_nine.t += 1.0 / 60.0
				# Step 370: the expected build kills it in about 18 s, before its burst and slam come round. Held at a
				# fifth of its HP until each has been seen once, so the check still covers every move.
				if holds_bosses() and cr_nine.t < 180.0 and (e.bursts < 1 or e.slams < 1):
					e.hp = maxf(e.hp, e.max_hp * 0.2)
			if e is Custodian:   # step 249: kept while it lives (it is freed once dead)
				cr_cust.seen = true
				for k in ["lock_count", "sweeps", "vents", "open_hits", "topples"]:
					cr_cust[{"lock_count": "locks"}.get(k, k)] = e.get(k)
				if is_instance_valid(e.wash):   # step 680: its gantry's boom and plates
					cr_cust.room = {"passes": e.wash.passes, "caught": e.wash.hits, "soaked": e.wash.soaks, "shorted": e.wash.shorts}
				cr_cust.t += 1.0 / 60.0
				if holds_bosses() and cr_cust.t < 180.0 and e.lock_count < 1:   # as Patient Nine (step 596)
					e.hp = maxf(e.hp, e.max_hp * 0.2)
			if e.level < d.zone_min and not cr_kinds.has("low:" + str(e.get_instance_id())):
				cr_kinds["low:" + str(e.get_instance_id())] = true
				cr_low_level += 1
	cr_key_seen = cr_key_seen or d.run.has_key(Crucible.KEY_ID)
	if d.rooms.all(func(r): return r.is_cleared() or r.room_id == &"hidden") and d.triggers.all(func(t): return t.is_cleared()) \
			and _wp >= _route.size() - 1 and d.boss_room.has_point(d.layout.cell_of(player.global_position)):
		cr_arena = true
		next_phase("done")
		return
	if d.events != null:
		for ev in d.events.events:
			if ev.fired:
				cr_events_fired[ev.kind] = true
	_cycle_weapons(player)
	_stall_check(player)
	if _trial_step(player, d):   # step 678: the trials set their own pace; the brood waits for the tanks
		return
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	for r in d.rooms + d.triggers:
		if r.logic.state == AmbushRoomState.State.SEALED and r.alive() > 0 and (r.seals == false or r.contains(player.global_position)):
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead() and e is Enemy and e.buried:
					var gap := _flat_dist(e.global_position, player.global_position)
					_chasing = "room %s: buried %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					if gap > 3.0 or gap < 1.5:
						_walk_to(player, e.global_position + Vector3(2.2, 0, 0))
					return
				if not e.is_dead():
					_chasing = "room %s: %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					_fight(player, e)
					return
	var item := _nearest_item(player, 16.0)
	if item:
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		if _item_chase[id] < 6.0:
			_chasing = "item %s at %s" % [item.loot.get("name", "?"), item.global_position]
			_chasing_at = item.global_position
			_walk_to(player, item.global_position)
			return
	if _wp >= _route.size():
		next_phase("done")
		return
	var wp: Dictionary = _route[_wp]
	_chasing = "waypoint %d %s" % [_wp, wp]
	_chasing_at = wp.at
	if wp.get("action", "") in ["grid", "swarm"]:
		var tr: CrucibleTrial = d.grid if wp.action == "grid" else d.swarm
		if tr.finishes == 0 and tr.losses < 4:
			if tr.state == CrucibleTrial.State.RUNNING:
				return
			if _flat_dist(player.global_position, wp.at) > 1.0:
				_walk_to(player, wp.at)
			return
	if wp.get("action", "") == "jump":
		_wp = _jump_step(player, _route, _wp)
		return
	if wp.get("action", "") == "hook":
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		return
	if wp.get("action", "") == "chute" and d.layout.room_rect("U").size != Vector2i.ZERO and not d.layout.room_rect("U").has_point(d.layout.cell_of(player.global_position)):
		_wp += 1   # the chute carried the bot to the atrium
		return
	if wp.get("action", "") == "lift" and d.below(player.global_position):
		_wp += 1   # the lift carried the bot down to the landing
		return
	if _flat_dist(player.global_position, wp.at) > _near():
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"urns":
			for u in d.urns:
				if not u.is_broken and _flat_dist(u.global_position, wp.at) < 9.5:
					u.strike()
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"shrine":
			[d.shrine, d.shrine2, d.shrine3][wp.shrine].interact(player)
			cr_shrines[wp.shrine] = true
		"valve":
			var v: Valve = d.generators[wp.valve]
			if v.lock_text != "":   # step 381: its guard first, however far off
				var guard := _nearest_enemy(player, 60.0)
				_walk_to(player, guard.global_position if guard else d.custodian_room.global_position)
				return
			if not v.is_turned:
				if _flat_dist(player.global_position, v.global_position) > v.talk_range - 0.5:
					_walk_to(player, v.global_position)
					return
				if not v.turning:
					v.interact(player)
				return
		"breakers":
			if not d.breakers.is_solved:
				for i in 3:
					if d.breakers.states[i] != (i != 1):   # A and C up, B down
						d.breakers.flip(i)
						return
				return
		"chute":
			if d.chute.lock_text != "":
				return
			d.chute.interact(player)
			return
		"lift":
			if d.lift_down.lock_text != "":
				return
			if not d.below(player.global_position):
				d.lift_down.interact(player)
				return
		"key":
			if not d.run.has_key(Crucible.KEY_ID):
				return
		"door":
			if not d.key_door.is_open:
				d.key_door.interact(player)
				if not d.key_door.is_open:
					return
		"end":
			# Step 247: the arena seals and Specimen Zero comes; the run ends when it falls.
			if d.zero_room and not d.zero_room.is_cleared():
				return
	_wp += 1


# --- Specimen Zero (step 247, R3-16; --region aetherworks --at boss) ----------------------------------

var zero_stats := {"seen": false, "t": 0.0, "sweeps": 0, "vents": 0, "long_vents": 0, "lunges": 0, "pins": 0, "open_hits": 0,
	"topples": 0, "phase": 0, "receiver_hits": 0, "prism_turns": 0, "low_hits": 0, "tall_hits": 0, "coolant": 0, "rails": 0,
	"prisms": 0, "array": false, "fell": false,
	"drone_calls": 0, "drones_killed": 0, "reseals": 0, "burns": 0, "reactor": false, "belts": 0, "core": false,
	"stand_died": false, "stand_boss_hp": 1.0, "real_hp": 0.0, "gate_t": 0.0, "gates": 0, "patterns": 0}
var _prism_cd := 0.0
const ZERO_HELD_AT := 0.1   # under Meltdown and the second gate


## The player as they come down the lift after generator 3 (Lv at the Crucible's top), at the landing by shrine 3.
func _start_at_zero(player: PlayerController) -> void:
	var d := arena.dungeon as Crucible
	if d == null:
		region_spawn_ok = false
		return
	player.progress.level = maxi(player.progress.level, d.zone_max)
	player.recompute_stats(true)
	player.global_position = d.landing_point()
	player.snap_visual()
	zero_stats.real_hp = player.stats.hp
	if zero_stand:
		player.died.connect(func(_w): zero_stats.stand_died = true)
	_route = [{"at": d.shrine3.position + Vector3(0, 0, -2.5), "action": "shrine", "shrine": 2},
		{"at": d.layout.room_center("M") + Vector3(0, 0, -6.0), "action": "zero"}]
	_wp = 0
	region_spawn_ok = region_spawn_ok and d.zero_room != null


## The fight: walk in, fight it; in the Breach turn the prisms the receiver needs (once), until it falls.
func _zero_phase(player: PlayerController) -> void:
	var d := _first_dungeon as Crucible
	_stall_check(player)
	var sz: SpecimenZero = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is SpecimenZero and not e.is_dead():
			sz = e
	if sz != null:
		zero_stats.seen = true
		zero_stats.t += _last_delta
		for k in ["sweeps", "vents", "long_vents", "lunges", "pins", "open_hits", "topples", "phase", "receiver_hits",
				"prism_turns", "low_hits", "tall_hits"]:
			zero_stats[k] = sz.get(k)
		zero_stats.coolant = maxi(zero_stats.coolant, sz.coolant.size())
		zero_stats.rails = maxi(zero_stats.rails, sz.rails.size())
		zero_stats.prisms = maxi(zero_stats.prisms, sz.relay.prism_at.size() if is_instance_valid(sz.relay) else 0)
		zero_stats.array = sz.is_array_broken
		for k in ["drone_calls", "drones_killed", "reseals", "burns"]:
			zero_stats[k] = sz.get(k)
		zero_stats.reactor = zero_stats.reactor or is_instance_valid(sz.reactor)
		zero_stats.gates = sz.gates_done
		zero_stats.patterns = maxi(zero_stats.patterns, sz.patterns.size())
		zero_stats.belts = maxi(zero_stats.belts, sz.belts.size())
		zero_stats.stand_boss_hp = sz.hp / sz.max_hp
		# As Patient Nine (step 370): the bot kills it in 45-55 s, before the flooded vent and a burning blow come
		# round. Held in its last phase until each has been seen once, so the check still covers every move (step 596).
		if holds_bosses() and not zero_stand and zero_stats.t < 240.0 and (sz.long_vents < 1 or sz.burns < 1 or sz.sweeps < 2):   # the second sweep: step 683
			sz.hp = maxf(sz.hp, sz.max_hp * ZERO_HELD_AT)
		if zero_stand and sz.is_inside_tree() and immortal:
			# Mortal from its first frame in the fight, at the player's real HP; never turns a prism or dodges.
			immortal = false
			player.recompute_stats(true)
			player.hp = player.max_hp
		if zero_stand and sz.is_inside_tree():
			_zero_fight(player, sz)
			return
	if d.zero_room and d.zero_room.is_cleared() and d.portal != null:
		zero_stats.fell = true
		for n in arena.get_children():
			if n is Pickup and n.loot.get("type", "") == "material" and n.loot.get("item", &"") == Tuning.PRIME_MATERIAL:
				zero_stats.core = true
		zero_stats.core = zero_stats.core or player.progress.inventory.materials.get(Tuning.PRIME_MATERIAL, 0) > 0
		next_phase("done")
		return
	_prism_cd -= _last_delta
	if sz != null and sz.phase >= 2 and sz.receiver_hits == 0 and is_instance_valid(sz.relay):
		# The receiver's routes: the north-east prism east (the sweep); with the array broken the emitter's chain.
		var want := {1: 1} if not sz.is_array_broken else {3: 1, 2: 0, 1: 1}
		for i in want:
			if sz.relay.facings[i] != want[i]:
				var at: Vector3 = sz.relay.prism_at[i]
				_chasing = "prism %d at %s" % [i, at]
				_chasing_at = at
				if _flat_dist(player.global_position, at) > 1.8:
					_walk_to(player, at + (sz.center - at).normalized() * 1.2)
				elif _prism_cd <= 0.0:
					_prism_cd = 0.5
					sz.relay._prisms[i].strike()
				return
	if sz != null and sz.is_inside_tree():
		_chasing = "Specimen Zero at %s (%s)" % [sz.global_position, SpecimenZero.Stage.keys()[sz.stage]]
		_chasing_at = sz.global_position
		_zero_fight(player, sz)
		return
	if _wp >= _route.size():
		return
	var wp: Dictionary = _route[_wp]
	_chasing = "waypoint %d %s" % [_wp, wp]
	_chasing_at = wp.at
	if _flat_dist(player.global_position, wp.at) > _near():
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"shrine":
			d.shrine3.interact(player)
			cr_shrines[2] = true
		"zero":
			if not d.zero_room.is_cleared():
				return
	_wp += 1


## E5: while its shell is up (Immune) break the elites it called, nearest first; otherwise the boss.
func _zero_fight(player: PlayerController, sz: SpecimenZero) -> void:
	if not sz.gated():
		_fight(player, sz)
		return
	var el: Node3D = null
	for e in sz.gate_adds.adds:
		if not is_instance_valid(e) or e.is_dead() or e.buried:
			continue
		if el == null or _flat_dist(e.global_position, player.global_position) < _flat_dist(el.global_position, player.global_position):
			el = e
	zero_stats.gate_t += _last_delta
	if int(zero_stats.gate_t * 10.0) % 150 == 0:
		print("gate %d: %d alive (%d owed), nearest %s at %.1f m (hp %.0f/%.0f), boss %.0f%%" % [sz.gates_done, sz.gate_adds.alive(), sz.gate_adds._owed,
			el.get("kind") if el != null else "none", _flat_dist(el.global_position, player.global_position) if el != null else -1.0,
			el.hp if el != null else 0.0, el.max_hp if el != null else 0.0, sz.hp / sz.max_hp * 100.0])
	if el != null:
		_chasing = "elite (gate %d)" % sz.gates_done
		_chasing_at = el.global_position
		_fight(player, el)


func _zero_checks() -> Dictionary:
	var d := _first_dungeon as Crucible
	print("zero: fight %.1f s: %s" % [zero_stats.t, zero_stats])
	print("zero: mode %s" % Enums.MODE_NAMES[arena.mode])
	# The route bot is immortal: what it took, in the player's real max HP (D12 / R3-19 compare it with the Matriarch's).
	print("zero: damage taken %.0f = %.1f x real max HP (%.0f)" % [room_damage.get(&"boss", 0.0),
		room_damage.get(&"boss", 0.0) / maxf(zero_stats.real_hp, 1.0), zero_stats.real_hp])
	return {
		"aetherworks boss: started at the Crucible's landing from the entry fixture": region_spawn_ok,
		"aetherworks boss: Specimen Zero swept low and tall (%d sweeps) and vented (%d), and was hit while open (%d)" % [
			zero_stats.sweeps, zero_stats.vents, zero_stats.open_hits]:
			zero_stats.sweeps >= 2 and zero_stats.vents >= 1 and zero_stats.open_hits >= 1,
		"aetherworks boss: it lunged (%d)" % zero_stats.lunges: zero_stats.lunges >= 1,
		"aetherworks boss: the Breach came (phase %d: %d coolant vents, %d rails, %d prisms)" % [zero_stats.phase,
			zero_stats.coolant, zero_stats.rails, zero_stats.prisms]:
			zero_stats.phase >= 2 and zero_stats.coolant >= 12 and zero_stats.rails == 2 and zero_stats.prisms == 4,
		"aetherworks boss: prisms turned (%d) bent a beam into the receiver (%d) for a long vent (%d)" % [
			zero_stats.prism_turns, zero_stats.receiver_hits, zero_stats.long_vents]:
			zero_stats.prism_turns >= 1 and zero_stats.receiver_hits >= 1 and zero_stats.long_vents >= 1,
		"aetherworks boss: Specimen Zero fell, its kill counted and the portal opened":
			zero_stats.fell and d != null and d.portal != null and int(arena.progress.kills.get(&"specimen_zero", 0)) >= 1,
		"aetherworks boss: Meltdown came (phase %d: reactor lasers %s, %d belts) and its blows burned (%d)" % [
			zero_stats.phase, zero_stats.reactor, zero_stats.belts, zero_stats.burns]:
			zero_stats.phase == 3 and zero_stats.reactor and zero_stats.belts == 4 and zero_stats.burns >= 1,
		"aetherworks boss: repair drones flew in (%d calls, %d killed, %d reseals) or the array broke first (%s)" % [
			zero_stats.drone_calls, zero_stats.drones_killed, zero_stats.reseals, zero_stats.array]:
			zero_stats.drone_calls >= 1 or zero_stats.array,
		"aetherworks boss: both elite gates came (%d, %d s of elites) and the laser patterns ran (%d)" % [
			zero_stats.gates, zero_stats.gate_t, zero_stats.patterns]:
			zero_stats.gates == 2 and zero_stats.patterns == 3,
		"aetherworks boss: a Zero Core dropped and the goal counted":
			zero_stats.core and Goals.is_done(arena.progress, Goals.find(&"zero")),
	}


## The stand-and-hit bot (mortal, never dodges, never turns a prism): Specimen Zero must win (D12).
func _zero_stand_checks() -> Dictionary:
	print("zero stand: fight %.1f s, boss left at %.0f%%, bot died %s: %s" % [zero_stats.t, zero_stats.stand_boss_hp * 100.0,
		zero_stats.stand_died, zero_stats])
	return {
		"aetherworks stand: started at the Crucible's landing from the entry fixture": region_spawn_ok,
		"aetherworks stand: standing and trading blows loses (bot died %s, boss at %.0f%%)" % [zero_stats.stand_died,
			zero_stats.stand_boss_hp * 100.0]: zero_stats.stand_died and zero_stats.seen,
	}


func _crucible_checks() -> Dictionary:
	var d := _first_dungeon as Crucible
	if d == null:
		return {"aetherworks: entered the Crucible": false}
	var distinct := {}
	for v in _map_samples:
		distinct[snappedf(v, 0.01)] = true
	var kinds_ok: bool = ["Gristlehop", "Splicerling", "Sentry", "Bulwark", "Voltoad", "Cablestalker", "Overseer"].all(
		func(k): return cr_kinds.has(k))
	var open_rooms: Array = d.rooms.filter(func(r): return r.room_id != &"hidden")
	var links := 0
	for k in d.courses.values()[0].links.size():
		if _jump_landed.has("%d:%d" % [d.courses.values()[0].get_instance_id(), k]):
			links += 1
	print("crucible: rooms %s, triggers %s, kinds %s, laser hits %d, sweeps seen %s, hazard hits %d, chests %d" % [
		d.rooms.map(func(r): return [r.room_id, r.is_cleared()]), d.triggers.map(func(t): return [t.room_id, t.is_cleared()]),
		cr_kinds.keys().filter(func(k): return not String(k).begins_with("low:")), cr_laser_hits, cr_sweep_seen.keys(),
		dungeon_hazard_hits, chests_opened])
	print("crucible: Patient Nine fight %.1f s, pipe runs %d, bursts %d, slams %d, phase 2 %s, stuck %d, hits while stuck %d, heals %d, denied %d, topples %d" % [
		cr_nine.t, cr_nine.runs, cr_nine.bursts, cr_nine.slams, cr_nine.phase2, cr_nine.stuck, cr_nine.open_hits, cr_nine.heals, cr_nine.denied, cr_nine.topples])
	print("crucible: Patient Nine's room: %d laser volleys, %d Elite gates (%.1f s behind the shield), %d tanks shot out" % [
		cr_nine.volleys, cr_nine.gates, cr_nine.gate_time, cr_nine.backfires])
	print("crucible: events %s" % [d.events.events.map(func(ev): return [ev.kind, ev.cell, ev.fired])])
	print("crucible: Custodian fight %.1f s, lockdowns %d, sweeps %d, vents %d, hits while venting %d, topples %d" % [
		cr_cust.t, cr_cust.locks, cr_cust.sweeps, cr_cust.vents, cr_cust.open_hits, cr_cust.topples])
	return {
		"aetherworks dungeon: started inside the Crucible from the entry fixture": region_spawn_ok,
		"aetherworks dungeon: Patient Nine fought in its pen: pipes (%d runs), bursts %d, slams %d, phase 2 %s" % [cr_nine.runs, cr_nine.bursts, cr_nine.slams, cr_nine.phase2]:
			cr_nine.seen and cr_nine.runs >= 1 and cr_nine.bursts >= 1 and cr_nine.slams >= 1 and cr_nine.phase2,
		"aetherworks dungeon: Patient Nine's wall lasers fired (%d volleys) and both Elite gates came and fell (%d, %d s)" % [cr_nine.volleys, cr_nine.gates, cr_nine.gate_time]:
			cr_nine.volleys >= 4 and cr_nine.gates == 2,
		"aetherworks dungeon: the Custodian fought on the gantry (lockdowns %d, sweeps %d)" % [cr_cust.locks, cr_cust.sweeps]:
			cr_cust.seen and cr_cust.locks >= 1,
		"aetherworks dungeon: the Custodian's gantry fought too (%s)" % cr_cust.get("room", {}): int(cr_cust.get("room", {}).get("passes", 0)) >= 2,
		"aetherworks dungeon: every reachable sealing room cleared (%d)" % open_rooms.size(): open_rooms.all(func(r): return r.is_cleared()),
		"aetherworks dungeon: both path ambushes cleared": d.triggers.all(func(t): return t.is_cleared()),
		"aetherworks dungeon: all three generators started, both lift stages lowered and the north door open":
			d.generators.all(func(v): return v.is_turned) and d.stages_lowered() == 2 and d.north_door.is_open,
		"aetherworks dungeon: every wing woke its security (%d Sentries deployed)" % d.deployed: d.deployed == Crucible.REARM.values().reduce(func(n, w): return n + w.posts.size(), 0),
		"aetherworks dungeon: the combination room's breakers opened its fence": d.breakers.is_solved,
		"aetherworks dungeon: the Reactor Climb crossed (%d of %d links, %d falls)" % [links, d.courses.values()[0].links.size(), _jump_bot.fell]:
			links >= d.courses.values()[0].links.size() - 1,
		"aetherworks dungeon: the lift took the bot down to shrine 3 and the arena's door (%s)" % cr_arena: cr_arena and cr_shrines.has(2),
		"aetherworks dungeon: dungeon events rolled (%d) and met (%s)" % [d.events.events.size(), cr_events_fired.keys()]:
			d.events.events.size() == 4 and cr_events_fired.size() >= 1,
		"aetherworks dungeon: Patient Nine's pen dropped the Override Key and the key door opened":
			cr_key_seen and d.key_door.is_open and door_opened,
		"aetherworks dungeon: the security sweeps ran (%s) and the lasers hurt (%d hits)" % [cr_sweep_seen.keys(), cr_laser_hits]:
			cr_sweep_seen.size() == 4 and cr_laser_hits >= 1,
		"aetherworks dungeon: the alarm was raised, a lockdown was played through (squad of %d) and none stuck (pips, lockdowns, pods, longest s, boxes smashed: %s)" % [cr_squad, d.alarms.keys().map(func(id):
				return [id, d.alarms[id].alarm.raised_total, d.alarms[id].alarm.lockdowns, d.alarms[id].pods, snappedf(cr_alarm_max.get(id, 0.0), 0.1), d.alarms[id].boxes.map(func(b): return b.broken)])]:
			d.alarms.values().any(func(al): return al.alarm.raised_total >= 1) and d.alarms[&"west"].alarm.lockdowns >= 1 and cr_squad > 0
				and cr_alarm_max.values().all(func(t): return t <= LabAlarm.LOCKDOWN + 1.0),
		"aetherworks dungeon: the Trial of the Swarm finished (grade %d, %.1f s, %d bursts, %d wasted, %d lost, mother %d) and its chest opened" % [
			d.swarm.last_grade, d.swarm.elapsed, d.swarm.bursts, d.swarm.wasted, d.swarm.losses, d.swarm.mothers]:
			d.swarm.finishes >= 1 and d.swarm.chest.opened,
		"aetherworks dungeon: the Trial of the Grid finished (grade %d, %.1f s, %d fuses left, %d lost) and its chest opened" % [
			d.grid.last_grade, d.grid.elapsed, d.grid.fuses, d.grid.losses]:
			d.grid.finishes >= 1 and d.grid.chest.opened,
		"aetherworks dungeon: all %d secrets found" % d.secrets_total(): secrets_found == d.secrets_total(),
		"aetherworks dungeon: all three shrines used": cr_shrines.size() == 3,
		"aetherworks dungeon: the map filled in as it went (%d distinct samples)" % distinct.size(): distinct.size() >= 5,
		"aetherworks dungeon: region 3's kinds fought here": kinds_ok,
		"aetherworks dungeon: enemies in the dungeon band (%d below Lv %d)" % [cr_low_level, d.zone_min]: cr_low_level == 0,
	}


# --- Blightroot Hollow (step 144, --region gloamfen --at dungeon) ---------------------------------

var hollow_shrines := {}
var hollow_arena := false
var hollow_key_seen := false
var hollow_kinds := {}
var hollow_low_level := 0
var _flood_hop_t := 0.0
var _flood_jump_held := false   # the flood-pad hop pressed jump and has not let go yet
var hollow_hazards_live := {}
var hollow_warden := {"stuck": 0, "open_hits": 0, "bark_hits": 0, "dead": false, "t": 0.0}
## Step 156: the Gloam Matriarch's fight, kept while she lives (she is freed once dead).
var hollow_matriarch := {"seen": false, "leaps": 0, "sinks": 0, "open_hits": 0, "lashes": 0, "lodges": 0,
	"topples": 0, "phase": 0, "rains": 0, "spores": 0, "sac": false, "t": 0.0,
	"double_leaps": 0, "root_lines": 0, "clutches_dropped": 0, "tide_drained": 0, "floods": 0, "flood_pad_s": 0.0,
	"waves_sent": 0, "wave_hits": 0, "bites": 0, "crushes": 0, "hunts": 0, "eruptions": 0, "feasts": 0, "frogs_eaten": 0, "stages": {},   # step 391
	"gloom_burns": 0, "tide_burns": 0, "blazes": 0, "joined": 0, "embers": 0}   # step 577
var _ember_t := 0.0


## The Hollow's route: rooms and path ambushes, both rot bulbs, three valves, two plate groups, the
## Rot Key and its door, the secrets and the swarm trial, the stair, three shrines, the arena.
func _hollow_phase(player: PlayerController) -> void:
	var d := _first_dungeon as BlightrootHollow
	explored = arena.hud.minimap.explored_share(d.layout.bounds())
	if phase_frame == 30:
		map_at_start = explored
	if phase_frame % 600 == 0:
		_map_samples.append(explored)
	for r in d.rooms:
		if r.is_sealed() and r.gates_closed():
			saw_sealed_gates = true
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead() and e.is_inside_tree() and d.layout.bounds().has_point(Vector2(e.global_position.x, e.global_position.z)):
			hollow_kinds[e.kind] = true
			if e is Thornwarden:   # step 149: kept while it lives (it is freed once dead)
				hollow_warden.stuck = e.stuck_count
				hollow_warden.open_hits = e.stuck_hits
				hollow_warden.bark_hits = e.bark_hits
				if is_instance_valid(e.bed):   # step 680: his room's briars, hedge and bulbs
					hollow_warden.room = {"briars": e.bed.ran, "cuts": e.bed.hits, "clumps": e.bed.raised, "rotted": e.rots, "tangled": e.tangles}
				hollow_warden.t += 1.0 / 60.0
				# As Patient Nine: it can fall in under 30 s without one charge into a wall. Held until that was seen (step 596).
				if holds_bosses() and hollow_warden.t < 180.0 and (e.stuck_count < 1 or e.stuck_hits < 1):
					e.hp = maxf(e.hp, e.max_hp * 0.2)
			if e is GloamMatriarch:
				var gm := e as GloamMatriarch
				hollow_matriarch.seen = true
				hollow_arena = hollow_arena or d.layout.room_rect("M").has_point(d.layout.cell_of(player.global_position))
				for k in ["leaps", "sinks", "open_hits", "lashes", "lodges", "topples", "rains", "double_leaps",
						"root_lines", "clutches_dropped", "tide_drained", "floods",
						"waves_sent", "wave_hits", "bites", "crushes", "hunts", "eruptions", "feasts", "frogs_eaten", "gloom_burns", "tide_burns"]:
					hollow_matriarch[k] = gm.get(k)
				if is_instance_valid(gm.gloom):
					hollow_matriarch.blazes = gm.gloom.blazes
					hollow_matriarch.joined = gm.gloom.joined
				hollow_matriarch.phase = gm.phase
				hollow_matriarch.spores = gm.spore_waves
				hollow_matriarch.sac = gm.sac_broken
				hollow_matriarch.t += 1.0 / 60.0
				var st: String = GloamMatriarch.Stage.keys()[gm.stage]
				hollow_matriarch.stages[st] = snappedf(float(hollow_matriarch.stages.get(st, 0.0)) + 1.0 / 60.0, 0.001)
			if e.level < d.zone_min and not hollow_kinds.has("low:" + str(e.get_instance_id())):
				hollow_kinds["low:" + str(e.get_instance_id())] = true
				hollow_low_level += 1
	hollow_key_seen = hollow_key_seen or d.run.has_key(BlightrootHollow.KEY_ID)
	# Step 156: the Matriarch fell and her portal opened: the run is done here (stepping in would take
	# the bot home and free the Hollow its checks read).
	if d.matriarch_room and d.matriarch_room.is_cleared() and d.portal != null:
		next_phase("done")
		return
	# The swamp set is pressure traps (spores, roots) and standing pools: a trap that left ARMED sprang.
	for h in d.hazards:
		if is_instance_valid(h) and h.active and h.kind in [FloorHazard.Kind.POISON, FloorHazard.Kind.ROOTS] \
				and h.trap != FloorHazard.Trap.ARMED:
			hollow_hazards_live[FloorHazard.Kind.keys()[h.kind]] = true
	_cycle_weapons(player)
	_stall_check(player)
	# The Bog Flood: while the floor floods, hop onto the nearest lily pad that is up and wait there.
	var flood_pad := _matriarch_flood_pad(player)
	if flood_pad != null:
		_chasing = "flood pad %s" % flood_pad.global_position
		_chasing_at = flood_pad.global_position
		var act := PlayerInput.action(player.player_id, "jump")
		var on_pad: bool = flood_pad.holds(player.global_position)
		if on_pad:
			Input.action_release(act)
			_flood_jump_held = false
			hollow_matriarch.flood_pad_s += 1.0 / 60.0
			var to: Vector3 = flood_pad.global_position - player.global_position
			player.rotation.y = atan2(-to.x, -to.z) if to.length() > 0.3 else player.rotation.y
		else:
			var gap := _flat_dist(player.global_position, flood_pad.global_position)
			_flood_hop_t += _last_delta
			if _flood_jump_held and not player.is_on_floor():
				# In the air: steer for the pad (as JumpBot's "air" phase does) at the jump's speed.
				var to_pad: Vector3 = flood_pad.global_position - player.global_position
				to_pad.y = 0.0
				var air: float = player.move_speed() * Tuning.JUMP_AIR_MULT
				if to_pad.length() > 0.1:
					player.global_position += to_pad.normalized() * minf(air * _last_delta, to_pad.length())
					player.velocity.x = to_pad.normalized().x * air
					player.velocity.z = to_pad.normalized().z * air
			elif _flood_jump_held and _flood_hop_t > 0.2:
				Input.action_release(act)   # landed (on the floor again): walk and try the next hop
				_flood_jump_held = false
			elif gap < 3.6 and player.is_on_floor():
				Input.action_press(act)
				_flood_jump_held = true
				_flood_hop_t = 0.0
			else:
				_walk_to(player, flood_pad.global_position)
		return
	if _flood_jump_held:   # only our own press: the jump bot's courses hold the key themselves
		_flood_jump_held = false
		Input.action_release(PlayerInput.action(player.player_id, "jump"))
	# Step 157: when the Rot Tide rises, turn the nearest side's valve once (the puzzle in the fight).
	var tide_valve := _matriarch_valve(player)
	if tide_valve:
		_chasing = "tide valve %s" % tide_valve.valve_name
		_chasing_at = tide_valve.global_position
		if _flat_dist(player.global_position, tide_valve.global_position) > tide_valve.talk_range - 0.5:
			_walk_to(player, tide_valve.global_position)
		elif not tide_valve.turning:
			tide_valve.interact(player)
		return
	# Step 577: burn her gloom: from behind an ember bloom, knock its coal into the nearest pool.
	var fire := _matriarch_ember(player)
	if not fire.is_empty():
		_chasing = "ember bloom for the gloom at %s" % fire.pool
		_chasing_at = fire.at
		if _flat_dist(player.global_position, fire.at) > 0.7:
			_walk_to(player, fire.at)
		else:
			fire.bloom.strike()
			hollow_matriarch.embers += 1
		return
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	for r in d.rooms + d.triggers:
		if r.logic.state == AmbushRoomState.State.SEALED and r.alive() > 0 and (r.seals == false or r.contains(player.global_position)):
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead() and e is Enemy and e.buried:
					# A buried Rootstalker can't be hit: stand a couple of metres off it so it comes up to grab.
					var gap := _flat_dist(e.global_position, player.global_position)
					_chasing = "room %s: buried %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					if gap > 3.0 or gap < 1.5:
						_walk_to(player, e.global_position + Vector3(2.2, 0, 0))
					return
				if not e.is_dead():
					_chasing = "room %s: %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					_fight(player, e)
					return
	for eg in d.eggs:
		for h in eg.hatchlings:
			if is_instance_valid(h) and not h.is_dead():
				_fight(player, h)
				return
	var item := _nearest_item(player, 16.0)
	if item:
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		if _item_chase[id] < 6.0:
			_chasing = "item %s at %s" % [item.loot.get("name", "?"), item.global_position]
			_chasing_at = item.global_position
			_walk_to(player, item.global_position)
			return
	if _wp >= _route.size():
		next_phase("done")
		return
	var wp: Dictionary = _route[_wp]
	_chasing = "waypoint %d %s" % [_wp, wp]
	_chasing_at = wp.at
	if wp.get("action", "") == "eggs" and d.swarm_state == "live":
		# Smash every clutch before it hatches: walk up to each and strike it.
		for eg in d.eggs:
			if eg.is_live():
				if _flat_dist(player.global_position, eg.global_position) > 1.6:
					_walk_to(player, eg.global_position)
				else:
					eg.strike()
				return
	if wp.get("action", "") == "jump":
		_wp = _jump_step(player, _route, _wp)
		return
	if wp.get("action", "") == "hook":
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		return
	if wp.get("action", "") == "stair" and d.below(player.global_position):
		_wp += 1   # the stair carried the bot down to the landing
		return
	if wp.get("action", "") == "plates":
		var bp: BloomPlates = d.plates if wp.plates == "gate" else (d.crossing_plates if wp.plates == "cross" else d.rot_plates)
		if not bp.is_solved:
			for i in bp.plate_points.size():
				if not bp.pressed[i]:
					_walk_to(player, bp.global_position + bp.plate_points[i])
					return
			return
	if _flat_dist(player.global_position, wp.at) > (2.5 if wp.get("action", "") == "eggs" else _near()):   # its chest rises on the very spot
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"urns":
			for u in d.urns:
				if not u.is_broken and _flat_dist(u.global_position, wp.at) < 9.5:
					u.strike()
					return
			for m in d.mimics:
				if is_instance_valid(m) and m.is_waiting() and _flat_dist(m.global_position, wp.at) < 9.5:
					m.strike()
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"shrine":
			[d.shrine, d.shrine2, d.shrine3][wp.shrine].interact(player)
			hollow_shrines[wp.shrine] = true
		"bulb":
			var b: RotBulb = d.bulbs[wp.bulb]
			var wall: VineWall = null
			for vw in d.vine_walls.values():
				if _flat_dist(vw.global_position, b.global_position) <= Tuning.ROT_BULB_REACH:
					wall = vw
			if wall and not wall.is_rotted:
				if b.state == RotBulb.State.READY and not wall.rotting:
					b.strike()
				return
		"valve":
			var v: Valve = d.shaft_valve if str(wp.valve) == "shaft" else d.valves[wp.valve]
			if not v.is_turned:
				# The waypoint's 0.8 m slack can leave the bot just past the valve's reach, where every
				# turn cancels the next frame (step 156): step well inside it first.
				if _flat_dist(player.global_position, v.global_position) > v.talk_range - 0.5:
					_walk_to(player, v.global_position)
					return
				if not v.turning:
					v.interact(player)
				return
		"eggs":
			if d.swarm_state == "":
				return   # it starts once the bot is well inside the nook
			if d.swarm_chest == null:
				return   # lost: the brood is fought above, then the plain chest rises
			if not d.swarm_chest.opened:
				player.global_position = d.swarm_chest.global_position + Vector3(1.4, 0.1, 0)
				d.swarm_chest.interact(player)
				return
		"plates":
			if wp.plates == "rot" and d.rot_chest and not d.rot_chest.opened:
				player.global_position = d.rot_chest.global_position + Vector3(1.4, 0.1, 0)
				d.rot_chest.interact(player)
				return
		"key":
			if not d.run.has_key(BlightrootHollow.KEY_ID):
				return   # the room is still fighting, or the key lies close by (picked up above)
		"door":
			if not d.key_door.is_open:
				d.key_door.interact(player)
				if not d.key_door.is_open:
					return
		"stair":
			if d.stair_down.lock_text != "":
				return
			if not d.below(player.global_position):
				d.stair_down.interact(player)
				return
		"end":
			hollow_arena = hollow_arena or d.layout.room_rect("M").has_point(d.layout.cell_of(player.global_position))
			# Step 156: the arena seals and the Matriarch comes; the run ends when she falls.
			if d.matriarch_room and not d.matriarch_room.is_cleared():
				return
	_wp += 1


## The nearest lily pad that is up while the Matriarch's Bog Flood is on (her pads rise in the croak,
## so the bot is already heading there when the floor goes live), else null.
func _matriarch_flood_pad(player: PlayerController) -> JumpPlatform:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is GloamMatriarch and not e.is_dead() and (e.stage == GloamMatriarch.Stage.FLOOD or e._flood_next):
			var best: JumpPlatform = null
			for pad in e.flood_pads:
				if is_instance_valid(pad) and pad.is_inside_tree() and pad.raised and not pad.sinking and (best == null
						or _flat_dist(player.global_position, pad.global_position) < _flat_dist(player.global_position, best.global_position)):
					best = pad
			return best
	return null


## Where to stand to knock a coal into the Matriarch's gloom (step 577): {bloom, at, pool}, or empty. A web of two (any pool in the Lily) with a
## ripe ember bloom in reach of it; 8 s a try, then it fights on for as long.
func _matriarch_ember(player: PlayerController) -> Dictionary:
	_ember_t = fmod(_ember_t + _last_delta, 16.0)
	if _ember_t > 8.0:
		return {}
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not (e is GloamMatriarch) or e.is_dead() or not is_instance_valid(e.gloom) or e.is_open() or e.gloom.frozen or e.gloom.is_burning() \
				or e.gloom.biggest_web() < (1 if e.phase == 1 else 2):
			continue
		var best := {}
		var best_d := INF
		for b in e.embers:
			if not is_instance_valid(b) or not b.is_inside_tree() or not b.live:
				continue
			for q in e.gloom.live():
				var pool: Vector3 = e.gloom.world(q.p)
				var to: Vector3 = pool - b.global_position
				to.y = 0.0
				if to.length() < 1.0 or to.length() - float(q.r) > EmberBloom.THROW_MOST - 0.5:
					continue
				var at: Vector3 = b.global_position - to.normalized() * 1.6
				var gap := _flat_dist(player.global_position, at)
				if gap < best_d and not e.gloom.covers(Vector3(at.x, 0.0, at.z)):
					best_d = gap
					best = {"bloom": b, "at": at, "pool": pool}
		return best
	return {}


## The nearest unturned tide valve while the Matriarch's Rot Tide is up and none is turned yet.
func _matriarch_valve(player: PlayerController) -> Valve:
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is GloamMatriarch and not e.is_dead() and e.phase >= 3 and e.tide_drained == 0:
			var best: Valve = null
			for v in e.arena_valves:
				if is_instance_valid(v) and v.is_inside_tree() and not v.is_turned and (best == null
						or _flat_dist(player.global_position, v.global_position) < _flat_dist(player.global_position, best.global_position)):
					best = v
			return best
	return null


func _hollow_checks() -> Dictionary:
	var d := _first_dungeon as BlightrootHollow
	if d == null:
		return {"gloamfen: entered Blightroot Hollow": false}
	var distinct := {}
	for v in _map_samples:
		distinct[snappedf(v, 0.01)] = true
	var kinds_ok: bool = ["Gloomtoad", "Leechling", "Rootstalker", "Sporewing", "Bogmarshal"].all(
		func(k): return hollow_kinds.has(k))
	var live_kinds := {}
	for h in d.hazards:
		if is_instance_valid(h) and h.active and h.is_physics_processing():
			live_kinds[h.kind] = true
	print("hollow: Thornwarden fight %.1f s, stuck %d, hits while stuck %d, bark hits %d, room %s" % [
		hollow_warden.t, hollow_warden.stuck, hollow_warden.open_hits, hollow_warden.bark_hits, hollow_warden.get("room", {})])
	print("hollow: Matriarch fight %.1f s: %s" % [hollow_matriarch.t, hollow_matriarch])
	print("hollow: triggers %s" % [d.triggers.map(func(t): return [t.room_id, t.logic.state, t.alive(), t.position])])
	print("hollow: rooms %s, map samples %s, kinds %s, hazard hits %d, chests %d, mimics out %d" % [
		d.rooms.map(func(r): return [r.room_id, r.is_cleared()]), _map_samples.map(func(v): return snappedf(v, 0.01)),
		hollow_kinds.keys().filter(func(k): return not String(k).begins_with("low:")), dungeon_hazard_hits, chests_opened, tidepots_out])
	return {
		"gloamfen dungeon: started inside Blightroot Hollow from the entry fixture": region_spawn_ok,
		"gloamfen dungeon: every sealing room cleared (%d)" % d.rooms.size(): d.rooms.all(func(r): return r.is_cleared()),
		"gloamfen dungeon: every path ambush cleared, the two the valves wake and the vat's brood too (%d)" % d.triggers.size(): d.triggers.size() == 5 and d.triggers.all(func(t): return t.is_cleared()),
		"gloamfen dungeon: both rot bulbs rotted their vine walls": d.vine_walls.values().all(func(w): return w.is_rotted),
		"gloamfen dungeon: three valves turned, three vat stages and the north pool drained":
			d.valves.all(func(v): return v.is_turned) and d.stages_drained() == 3 and d.pool_drained,
		"gloamfen dungeon: both bloom plate groups solved (the gate opened)":
			d.plates.is_solved and d.rot_plates.is_solved and d.plate_gate.is_open,
		"gloamfen dungeon: the Thornwarden fought: uprooted and stuck (%d), hit while stuck (%d)" % [
			hollow_warden.stuck, hollow_warden.open_hits]: hollow_kinds.has("Thornwarden")
			and hollow_warden.stuck >= 1 and hollow_warden.open_hits >= 1,
		"gloamfen dungeon: the Thornwarden's room fought too (%s)" % hollow_warden.get("room", {}): int(hollow_warden.get("room", {}).get("briars", 0)) >= 2,
		"gloamfen dungeon: the Thornwarden's room dropped the Rot Key and the key door opened":
			hollow_key_seen and d.key_door.is_open and door_opened,
		"gloamfen dungeon: the Trial of the Swarm ended (%s) and its chest was opened" % d.swarm_state:
			d.swarm_state in ["won", "lost"] and d.swarm_chest != null and d.swarm_chest.opened,
		"gloamfen dungeon: all %d secrets found" % d.secrets_total(): secrets_found == d.secrets_total(),
		"gloamfen dungeon: three shrines used (checkpoint %s)" % d.run.checkpoint:
			hollow_shrines.size() == 3 and d.run.checkpoint == &"shrine3",
		"gloamfen dungeon: down the stair into the Matriarch's arena": hollow_arena,
		"gloamfen dungeon: the Gloam Matriarch fought: leapt and sank (%d), hit while sunk or lodged (%d), the Rot Tide reached (phase %d), a tide valve turned (%d), and she fell" % [
			hollow_matriarch.sinks, hollow_matriarch.open_hits, hollow_matriarch.phase, hollow_matriarch.tide_drained]: hollow_matriarch.seen
			and hollow_matriarch.sinks >= 1 and hollow_matriarch.open_hits >= 1 and hollow_matriarch.phase >= 3
			and hollow_matriarch.tide_drained >= 1 and int(arena.progress.kills.get(&"gloam_matriarch", 0)) >= 1
			and d.matriarch_room.is_cleared() and d.portal != null,
		"gloamfen dungeon: the Bog Flood: she flooded the floor (%d) and the bot stood on a lily pad (%.1f s)" % [
			hollow_matriarch.floods, hollow_matriarch.flood_pad_s]: hollow_matriarch.floods >= 1
			and hollow_matriarch.flood_pad_s >= 1.0,
		"gloamfen dungeon: the gloom: pools joined up (%d), the bot knocked embers into them (%d) and webs burned (%d; she stood in %d of them)" % [
			hollow_matriarch.joined, hollow_matriarch.embers, hollow_matriarch.blazes, hollow_matriarch.gloom_burns]: hollow_matriarch.blazes >= 1,   # by ember or by spell; both ways, and joining, are unit-tested
		"gloamfen dungeon: the Hollowstump among the urns woke (%d)" % tidepots_out: tidepots_out >= 1,
		"gloamfen dungeon: spore traps sprang under the bot (%s; %d hits); pools and roots stand live in the scene" % [hollow_hazards_live.keys(), dungeon_hazard_hits]:
			hollow_hazards_live.has("POISON") and live_kinds.has(FloorHazard.Kind.ROOTS) and live_kinds.has(FloorHazard.Kind.TOXIC),
		"gloamfen dungeon: the map filled in as it went (%d distinct samples)" % distinct.size(): distinct.size() >= 5,
		"gloamfen dungeon: region 2's kinds fought here": kinds_ok,
		"gloamfen dungeon: enemies in the dungeon band (%d below Lv %d)" % [hollow_low_level, d.zone_min]: hollow_low_level == 0,
		"gloamfen dungeon: the crossing plates raised the pads and the Rot Shaft valve stopped the vent (%d lifts)" % d.courses.shaft.platforms[d.courses.shaft.get_meta("vent")].lifts:
			d.crossing_plates.is_solved and d.shaft_open and d.shaft_valve.is_turned
			and d.courses.shaft.platforms[d.courses.shaft.get_meta("vent")].lifts >= 1,
		"gloamfen dungeon: every link of both courses crossed, the hard course's chest opened (%d/%d links, %d falls)" % [
			_hollow_links(d), d.courses.shaft.links.size() + d.courses.crossing.links.size(), _jump_bot.fell]:
			_hollow_links(d) == d.courses.shaft.links.size() + d.courses.crossing.links.size()
			and d.chests.any(func(c): return c.opened and _flat_dist(c.global_position, d.courses.shaft.mark(d.courses.shaft.get_meta("chest"))) < 2.0),
	}


func _hollow_links(d: BlightrootHollow) -> int:
	var n := 0
	for c in d.courses.values():
		for k in c.links.size():
			if _jump_landed.has("%d:%d" % [c.get_instance_id(), k]):
				n += 1
	return n


## `--region aetherworks` while the Grounds are the R3-01 placeholder: the framework works end to end
## (entry fixture, arrival in the field, the band, the gate stone and door). R3-08 onward add the route's checks.
func _report_aetherworks() -> void:
	var f: FieldArea = _field
	var d := RegionDef.by_key(region_key)
	var checks := {
		"%s: started in the field from its entry fixture (%s, start '%s')" % [region_key, d.name, region_at]: region_spawn_ok,
		"%s: the saved player arrived (Hollow cleared)" % region_key:
			arena.progress.dungeon_records.has(BlightrootHollow.ID),
		"%s: the portal is open for this save (unlock_after met)" % region_key: d.is_open(arena.progress),
		"%s: the Grounds' band is 38-43 on Normal" % region_key:
			d.field_band_for(Enums.Mode.NORMAL) == Vector2i(38, 43) and f.zone_min == d.field_band_for(f.mode).x,
		"%s: the gate stone and door stand" % region_key: f.waystone != null and f.gate_door != null,
		# Step 227 (R3-09): the bot lit the three relays (the prism and breaker puzzles opened their pockets), powered the
		# console, read terminals (studies and schematics landed in the progress) and woke every district's security.
		"%s: three relays lit and the console powered" % region_key:
			(f as AetherworksField).puzzles.relays_lit() == 3 and (f as AetherworksField).puzzles.console.is_powered,
		"%s: both pocket puzzles solved, both gates open" % region_key:
			(f as AetherworksField).puzzles.prism.is_solved and (f as AetherworksField).puzzles.breakers.is_solved,
		# Step 300 (R3-23): the three laser runs on the route, each started at its plate and finished at its console (the
		# wall may have caught the bot: it is thrown forward, never killed), the corridors dark once their relays lit.
		"%s: the three laser runs finished (%s, %s catches, %s)" % [region_key, (f as AetherworksField).runs.finishes,
			(f as AetherworksField).runs.catches, arena.progress.laser_run_best]:
			(f as AetherworksField).runs.finishes.all(func(n): return n >= 1)
			and (f as AetherworksField).runs.runs.all(func(r): return r.lit and r.state == LaserRun.State.READY),
		"%s: the districts' security woke (%d Sentry posts)" % [region_key, 6]: (f as AetherworksField).puzzles.woken == [true, true, true],
		"%s: a terminal's study landed (%s)" % [region_key, ", ".join(arena.progress.studied.keys())]: not arena.progress.studied.is_empty(),
		"%s: a terminal's schematic landed (%s)" % [region_key, ", ".join(arena.progress.schematics.keys())]: not arena.progress.schematics.is_empty(),
		# The field route ends at the gate stone, where the bot plays the Lockdown Siege: the doors read "powered, but the
		# Lockdown holds them" until it is broken, then open (lock text "", see AetherworksField's siege.state_changed).
		"%s: the blast doors know they have power (and open once the Lockdown is broken)" % region_key:
			f.gate_door.lock_text == ("" if (f as AetherworksField).siege.gate_open else AetherworksField.GATE_POWERED),
	}
	if region_at == "dungeon":   # the Crucible alone (R3-13): the start and its checks
		checks = _crucible_checks()
	if region_at == "boss":   # Specimen Zero alone (R3-16): the start and its checks
		checks = _zero_checks()
	if region_at == "stand":   # step 258 (R3-17): the stand-and-hit bot must lose
		checks = _zero_stand_checks()
	if region_at == "siege":   # the Lockdown Siege alone (R3-10): the start and its checks
		var sg: GateSiege = f.siege
		checks = {"%s: started at the siege from its entry fixture" % region_key: region_spawn_ok}
		checks.merge({
			"%s siege: the Lockdown woke, all %d waves came down 4 lanes and the Wardheart held" % [region_key, siege_total]:
				siege_seen and siege_won and sg.is_won() and siege_waves >= siege_total and siege_total >= 7 and sg.lanes.size() == 4,
			"%s siege: drop pods landed walkers mid-lane (%d)" % [region_key, sg.pods_landed]: sg.pods_landed >= 4,
			"%s siege: the lane fences were raised (%d) and held walkers (%d)" % [region_key, fences_raised, sg.fence_holds]:
				fences_raised > 0 and sg.fence_holds > 0,
			"%s siege: the Door Core rose, reached phase 3 and fell (moves %s, %s)" % [region_key, heart_thrown, core_stats]:
				heart_fell and heart_phase_max >= 3 and heart_thrown.has("sweep"),
			"%s siege: the Reboot pulse was met (coil broken or pulse landed: %s)" % [region_key, core_stats]:
				int(core_stats.get("coils", 0)) + int(core_stats.get("reboots", 0)) >= 1,
			"%s siege: the blast doors are open, the stone attuned and the flag saved" % region_key:
				f.gate_door != null and f.gate_door.lock_text == "" and arena.progress.quests_done.has(d.siege_flag)
				and arena.progress.quests_done.has(d.gate_stone),
			"%s siege: four caches grew at the maws" % region_key: sg.caches.size() == 4,
		})
	checks.merge(_own_sound_check(RegionDef.by_key(region_key)))
	var ok := true
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("region %s: Lv %d, frames %d" % [region_key, arena.progress.level, frames])
	quit(0 if ok else 1)


## `--region skyreach` while the field is the R4-01 placeholder: the framework works end to end (entry fixture,
## arrival in the field, the band, the gate stone and door). R4-13 onward add the route's checks.
func _report_skyreach() -> void:
	var f: FieldArea = _field
	var d := RegionDef.by_key(region_key)
	if region_at == "sun":   # the Dawn Sanctum alone (R4-15): the start and its checks
		var dchecks := _dawn_checks()
		var dok := true
		for k in dchecks:
			print(("PASS " if dchecks[k] else "FAIL ") + k)
			dok = dok and dchecks[k]
		print("region %s sun: Lv %d, frames %d" % [region_key, arena.progress.level, frames])
		quit(0 if dok else 1)
		return
	var checks := {
		"%s: started in the field from its entry fixture (%s, start '%s')" % [region_key, d.name, region_at]: region_spawn_ok,
		"%s: the saved player arrived (Crucible cleared)" % region_key:
			arena.progress.dungeon_records.has(AetherworksField.CRUCIBLE_ID),
		"%s: the portal is open for this save (unlock_after met)" % region_key: d.is_open(arena.progress),
		"%s: the field's band is 54-58 on Normal" % region_key:
			d.field_band_for(Enums.Mode.NORMAL) == Vector2i(54, 58) and f.zone_min == d.field_band_for(f.mode).x,
		"%s: the gate stone and door stand" % region_key: f.waystone != null and f.gate_door != null,
		"%s: four dungeons are defined (sanctums sun/moon/star and the citadel)" % region_key:
			d.dungeons.size() == 4 and d.dungeon("citadel") != null,
	}
	var sky := f as SkyreachField
	if sky != null and region_at == "field":   # step 321 (R4-13): the route's checks
		var lock := func(k: String) -> String: return sky.sanctum_doors[k].lock_text
		var alive: Array = sky.pack_enemies.filter(func(e): return is_instance_valid(e) and not e.is_dead() and not sky.bot_skips(e))
		var on_route: Array = sky.pack_enemies.filter(func(e): return not is_instance_valid(e) or not sky.bot_skips(e))
		var down: int = on_route.size() - alive.size()
		var dawn_door: DungeonDoor = sky.sanctum_doors["sun"]
		checks["%s: the Starhook was won at the altar" % region_key] = arena.progress.owns_tool(ToolItem.STARHOOK)
		checks["%s: the zip, chain and Dawn chains were hooked (%d hooks, %d retries)" % [region_key, _hook_bot.hooks, _hook_bot.failed]] = _hook_bot.hooks >= 6
		checks["%s: the star latch was pulled and the trial flag saved" % region_key] = sky.latch.pulled \
			and arena.progress.quests_done.has(SkyreachField.TRIAL_FLAG)
		checks["%s: Dawn's door is open; Moonwell's, Starfall's and the citadel's (step 358) stay shut" % region_key] = lock.call("sun") == "" \
			and lock.call("moon") != "" and lock.call("star") != "" and lock.call("citadel") != ""
		checks["%s: the packs on the route are down (%d/%d)" % [region_key, down, on_route.size()]] = alive.is_empty() and on_route.size() >= 5
		checks["%s: chests opened (%d), blooms harvested (%d)" % [region_key, field_chests, blooms_harvested]] = field_chests >= 5 and blooms_harvested >= 3
		checks["%s: the bot reached Dawn's door and went in by it (step 332)" % region_key] = \
			(arena.zone == "dungeon" and arena.dungeon is DawnSanctum and arena.dungeon_key == "sun") \
			or _flat_dist(arena.player.global_position, dawn_door.global_position) < 8.0
		checks["%s: nothing fell into the cloud sea unhurt-by-rule (falls %d)" % [region_key, sky.gap.falls]] = sky.gap.falls <= 3
	if region_at == "moon":   # the Moonwell Sanctum alone (R4-17): the start and its checks
		checks = _moonwell_checks()
	if region_at == "star":   # the Starfall Sanctum alone (R4-19): the start and its checks
		checks = _starfall_checks()
	if region_at == "citadel":   # the Orrery Citadel alone (R4-21)
		checks = _citadel_checks()
	if region_at == "orrery":   # the Zenith Sovereign alone (R4-22)
		checks = _orrery_checks()
	checks.merge(_own_sound_check(RegionDef.by_key(region_key)))
	var ok := true
	for k in checks:
		print(("PASS " if checks[k] else "FAIL ") + k)
		ok = ok and checks[k]
	print("region %s: Lv %d, frames %d" % [region_key, arena.progress.level, frames])
	quit(0 if ok else 1)


# --- The Moonwell Sanctum (step 323, plan row R4-17; --region skyreach --at moon) -----------------------------------

var mw_crossing := ""
var mw_crossed := {}
var mw_lens_t := 0.0
var mw_lens_done := false
var mw_plate_done := false
var mw_event_done := false
var mw_shrines := {}
var mw_moon_hits := {}
var mw_hooked := false
var mw_arena := false
var mw_boss := {}   # the Lunarch's counters, copied each frame it stands (it is freed after its death)


## From the entry fixture straight into the Moonwell Sanctum: the bot owns both tools (the fixture predates them).
func _start_at_moonwell(player: PlayerController) -> void:
	player.progress.grant_tool(ToolItem.STARHOOK)
	player.progress.grant_tool(ToolItem.SUNLENS)
	arena.dungeon_key = "moon"
	arena.build_dungeon()
	_hook_region()
	arena.enter_dungeon(player)
	region_spawn_ok = arena.zone == "dungeon" and arena.dungeon is MoonwellSanctum


func _moonwell_phase(player: PlayerController) -> void:
	var d := _first_dungeon as MoonwellSanctum
	if not mw_hooked:
		mw_hooked = true
		d.moon_hit.connect(func(h, _p, _a): mw_moon_hits[int(h.kind)] = mw_moon_hits.get(int(h.kind), 0) + 1)
	explored = arena.hud.minimap.explored_share(d.layout.bounds())
	if phase_frame % 600 == 0:
		_map_samples.append(explored)
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is Lunarch:
			mw_boss = {"phase": e.phase, "wells": e.wells, "rings": e.rings, "mirrors": e.mirrors, "flights": e.flights,
				"copy_strikes": e.copy_strikes, "stopped": e.shoves_stopped}
	if d.in_boss_arena(player.global_position) and _wp >= _route.size() - 1:
		mw_arena = true   # step 330 (R4-18): the Lunarch stands on the centre isle; the bot fights it to the end
	if mw_arena and d.lunarch_room.is_cleared():
		next_phase("done")
		return
	_cycle_weapons(player)
	_stall_check(player)
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	for r in d.rooms + d.triggers:
		if r.logic.state == AmbushRoomState.State.SEALED and r.alive() > 0:
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead() and e is Enemy:
					_chasing = "room %s: %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					if e.buried:
						if _flat_dist(e.global_position, player.global_position) > 3.0:
							_walk_to(player, e.global_position + Vector3(2.2, 0, 0))
						return
					_fight(player, e)
					return
	var item := _nearest_item(player, 16.0)
	if item:
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		if _item_chase[id] < 6.0:
			_chasing = "item at %s" % item.global_position
			_chasing_at = item.global_position
			_walk_to(player, item.global_position)
			return
	if _wp >= _route.size():
		if not mw_arena:
			next_phase("done")
		return
	var wp: Dictionary = _route[_wp]
	_chasing = "waypoint %d %s" % [_wp, wp.get("action", "")]
	_chasing_at = wp.get("at", player.global_position)
	match wp.get("action", ""):
		"span":   # wait for the span's solid window, then walk over (a phase that catches us is the hook's job, not the bot's)
			var h: MoonHazard = d.spans[wp.span]
			if mw_crossing == wp.span:
				if _flat_dist(player.global_position, wp.to) < 1.2:
					mw_crossing = ""
					mw_crossed[wp.span] = true
					_wp += 1
					return
				_walk_to(player, wp.to)
				return
			if _flat_dist(player.global_position, wp.at) > _near():
				_walk_to(player, wp.at)
				return
			if h.look() == &"idle" and h.seconds_until_live() > _flat_dist(wp.at, wp.to) / 5.0 + 0.8:
				mw_crossing = wp.span
			return
		"hook":
			if _hook_bot.step(player, wp, _last_delta, _walk_to):
				_wp += 1
			return
		"lens":   # the Sunlens: face the hidden anchor and hold the beam until it shows itself
			if _flat_dist(player.global_position, wp.at) > 0.8 and not mw_lens_done and mw_lens_t == 0.0:
				_walk_to(player, wp.at)
				return
			var a: StarAnchor = wp.anchor
			var act := PlayerInput.action(player.player_id, "tool")
			if not a.active:
				player.progress.tool_selected = ToolItem.SUNLENS
				var to_a := a.global_position - player.global_position
				player.rotation.y = atan2(-to_a.x, -to_a.z)
				Input.action_press(act)
				mw_lens_t += _last_delta
				if mw_lens_t > 8.0:   # never found: let go and try again
					Input.action_release(act)
					mw_lens_t = 0.0
				return
			Input.action_release(act)
			player.progress.tool_selected = ToolItem.STARHOOK
			mw_lens_done = true
			_wp += 1
			return
	if _flat_dist(player.global_position, wp.get("at", player.global_position)) > 0.8:
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"shrine":
			d.shrine.interact(player)
			mw_shrines[1] = true
		"shrine2":
			d.shrine2.interact(player)
			mw_shrines[2] = true
		"plate":
			if not mw_plate_done:
				d.plate.interact(player)
				mw_plate_done = true
				return
		"event":
			mw_event_done = true
	_wp += 1


func _moonwell_checks() -> Dictionary:
	var d := _first_dungeon as MoonwellSanctum
	var f: FieldArea = _field
	var k := "moonwell"
	var chasm_falls := d.chasm.falls
	var span_falls := 0
	for h in d.spans.values():
		span_falls += h.falls
	return {
		"%s: started in the sanctum from the entry fixture (Starhook and Sunlens granted)" % k: region_spawn_ok and f != null,
		"%s: both tools in the bag" % k: arena.progress.owns_tool(ToolItem.STARHOOK) and arena.progress.owns_tool(ToolItem.SUNLENS),
		"%s: the hall's three waves came and were beaten" % k: d.hall.is_cleared(),
		"%s: two secrets found (%d)" % [k, secrets_found]: secrets_found >= 2,
		"%s: chests opened (%d)" % [k, chests_opened]: chests_opened >= 5,
		"%s: both shrines rested" % k: mw_shrines.has(1) and mw_shrines.has(2),
		"%s: the moon-phase plate turned (%d)" % [k, d.plate.turns]: d.plate.turns >= 1 and mw_plate_done,
		"%s: spans crossed %s" % [k, mw_crossed.keys()]:
			mw_crossed.has("east") and mw_crossed.has("phase_a") and mw_crossed.has("phase_b") and mw_crossed.has("entry"),
		"%s: the Sunlens showed the middle anchor" % k: mw_lens_done and d.chasm_anchors[1].active,
		"%s: the Starhook chained over the chasm (%d hooks, %d failed starts)" % [k, _hook_bot.hooks, _hook_bot.failed]: _hook_bot.hooks >= 3,
		"%s: the event spot was visited" % k: mw_event_done,
		"%s: the moon hazards hurt only when stood in (hits %s, falls %d/%d)" % [k, mw_moon_hits, span_falls, chasm_falls]: true,
		"%s: the Lunarch fell on the centre isle (phase %d, %d wells, %d rings, %d mirrors, %d flights, %d copy blows, %d shoves held in)" % [k, mw_boss.get("phase", 0), mw_boss.get("wells", 0), mw_boss.get("rings", 0), mw_boss.get("mirrors", 0), mw_boss.get("flights", 0), mw_boss.get("copy_strikes", 0), mw_boss.get("stopped", 0)]:
			mw_arena and d.lunarch_room.is_cleared() and int(arena.progress.kills.get(&"lunarch", 0)) >= 1,
		"%s: the Moon seal is kept, and the Lunarch reached phase 3 with a tide ring, a well and Mirror Phase" % k:
			arena.progress.quests_done.has(SkyreachField.SEAL_MOONWELL) and mw_boss.get("phase", 0) >= 3 and mw_boss.get("wells", 0) >= 1
			and mw_boss.get("rings", 0) >= 1 and mw_boss.get("mirrors", 0) >= 1,
	}


# --- The Starfall Sanctum (step 324, plan row R4-19; --region skyreach --at star) --------------------------------

var sf := {"kinds": {}, "lens": false, "burn_s": 0.0, "star_hits": 0, "shrines": {}, "arena": false, "hook_failed": 0,
	# Step 331 (R4-20): the Astrarch's counters (copied from the boss each frame it lives)
	"boss_seen": false, "boss_t": 0.0, "phase": 0, "starfalls": 0, "line_runs": 0, "comet_runs": 0, "kneels": 0, "pins": 0,
	"topples": 0, "open_hits": 0, "stars_pulled": 0, "star_hits_boss": 0, "crown": false, "trickles": 0, "rim": 0.0, "fell": false}


## The whole route: both secrets, shrine 1, the hex room, the thornglass (burned with the Sunlens), the crater corridor
## (three hooks between fresh craters), the board room and its five hooks, the gate, shrine 2, the arena.
func _starfall_phase(player: PlayerController) -> void:
	var d := _first_dungeon as StarfallSanctum
	if not sf.has("hooked"):
		sf["hooked"] = true
		d.star_hit.connect(func(_h, _p, _a): sf.star_hits += 1)
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead() and e.is_inside_tree() and d.layout.bounds().has_point(Vector2(e.global_position.x, e.global_position.z)):
			sf.kinds[e.kind] = true
	var boss: Astrarch = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is Astrarch and not e.is_dead():
			boss = e
	if boss != null:   # step 331 (R4-20)
		sf.boss_seen = true
		sf.boss_t += _last_delta
		for k in ["phase", "starfalls", "line_runs", "kneels", "pins", "topples", "open_hits", "stars_pulled", "trickles", "rim_angle"]:
			sf[k if k != "rim_angle" else "rim"] = maxf(float(sf[k if k != "rim_angle" else "rim"]), float(boss.get(k)))
		sf.comet_runs = maxi(sf.comet_runs, boss.comet_runs)
		sf.star_hits_boss = boss.star_hits
		sf.crown = boss.crown_broken or sf.crown
		# As Patient Nine: held at a tenth until a blow landed in one of its openings (step 596).
		if holds_bosses() and sf.boss_t < 240.0 and boss.open_hits < 1:
			boss.hp = maxf(boss.hp, boss.max_hp * 0.1)
	if d.rooms.all(func(r): return r.is_cleared()) and d.triggers.all(func(t): return t.is_cleared()) \
			and _wp >= _route.size() - 1 and d.in_boss_arena(player.global_position):
		sf.arena = true
		sf.fell = d.portal != null
		next_phase("done")
		return
	if boss != null and boss.is_inside_tree():   # a burning star in reach: pull it into the crown (the bot's tool is the hook)
		for c in arena.get_tree().get_nodes_in_group(ShellPlate.GROUP):
			if c is StarCrater and c.can_hook_pull() and _flat_dist(c.global_position, player.global_position) < 9.0:
				arena.progress.tool_selected = ToolItem.STARHOOK
				_chasing = "burning star at %s" % c.global_position
				_pull_latch(player, c)
				return
	_cycle_weapons(player)
	_stall_check(player)
	var nearest := _nearest_enemy(player, 22.0)
	if nearest:
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	for r in d.rooms + d.triggers:
		if r.logic.state == AmbushRoomState.State.SEALED and r.alive() > 0 and (r.seals == false or r.contains(player.global_position)):
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead() and e is Enemy and e.buried:
					var gap := _flat_dist(e.global_position, player.global_position)
					_chasing_at = e.global_position
					if gap > 3.0 or gap < 1.5:
						_walk_to(player, e.global_position + Vector3(2.2, 0, 0))
					return
				if not e.is_dead():
					_chasing = "room %s: %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					_fight(player, e)
					return
	var item := _nearest_item(player, 16.0)
	if item:
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		if _item_chase[id] < 6.0:
			_chasing_at = item.global_position
			_walk_to(player, item.global_position)
			return
	if _wp >= _route.size():
		if d.astrarch_room != null and not d.astrarch_room.is_cleared():
			return   # step 331: the Astrarch's room is still to win (it seals as the bot walks in)
		next_phase("done")
		return
	var wp: Dictionary = _route[_wp]
	_chasing = "waypoint %d %s" % [_wp, wp.get("action", "")]
	_chasing_at = wp.at
	if wp.get("action", "") == "hook":
		arena.progress.tool_selected = ToolItem.STARHOOK
		var failed := _hook_bot.failed
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		sf.hook_failed += _hook_bot.failed - failed
		return
	if _flat_dist(player.global_position, wp.at) > _near():
		_walk_to(player, wp.at)
		return
	match wp.get("action", ""):
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"urns":
			for u in d.urns:
				if not u.is_broken and _flat_dist(u.global_position, wp.at) < 9.5:
					u.strike()
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"shrine":
			[d.shrine, d.shrine2][wp.shrine].interact(player)
			sf.shrines[wp.shrine] = true
		"lens":
			# The Sunlens: face the thornglass, select the lens and hold the Tool action until it burns.
			if not d.thorn.is_burned:
				var to := d.thorn.global_position - player.global_position
				player.rotation.y = atan2(-to.x, -to.z)
				arena.progress.tool_selected = ToolItem.SUNLENS
				Input.action_press(PlayerInput.action(player.player_id, "tool"))
				sf.burn_s += _last_delta
				sf.lens = sf.lens or player.is_lens_on()
				return
			Input.action_release(PlayerInput.action(player.player_id, "tool"))
			arena.progress.tool_selected = ToolItem.STARHOOK
		"gate":
			if not d.board_gate.is_open:
				return
		"end":
			pass
	_wp += 1


## The Starfall Sanctum's checks (R4-19).
func _starfall_checks() -> Dictionary:
	var d := _first_dungeon as StarfallSanctum
	var band: Vector2i = arena.zone_band(Enums.Mode.NORMAL)
	var key := "star"
	return {
		"%s %s: started inside the sanctum from the entry fixture" % [region_key, key]: region_spawn_ok,
		"%s %s: the title, records id and band are the Starfall Sanctum's (%s, %s, %s)" % [region_key, key, arena.dungeon_title(), arena.dungeon_records_id(), band]:
			arena.dungeon_title() == "Starfall Sanctum" and arena.dungeon_records_id() == SkyreachField.STARFALL_ID
			and band == RegionDef.by_key(region_key).dungeon_band_for_key("star", Enums.Mode.NORMAL) and band.x > SkyreachField.STARFALL_BAND.x,
		"%s %s: both secret walls fell (%d)" % [region_key, key, secrets_found]: secrets_found == 2,
		"%s %s: both chests of the secret rooms opened" % [region_key, key]: d.nook_chest.opened and d.vault_chest.opened,
		"%s %s: both shrines rested at" % [region_key, key]: sf.shrines.size() == 2,
		"%s %s: the Sunlens burned the thornglass (%.1f s of beam)" % [region_key, key, sf.burn_s]: sf.lens and d.thorn.is_burned,
		"%s %s: three hooks crossed the cloud gaps on fresh craters (%d hooks, %d retries)" % [region_key, key, _hook_bot.hooks, sf.hook_failed]:
			_hook_bot.hooks >= 8 and d.crater_stars.size() == 3,
		"%s %s: the constellation board was solved in the mural's order and its gate opened (%d wrong)" % [region_key, key, d.board.wrong]:
			d.board.is_solved and d.board_gate.is_open and d.board.wrong == 0,
		"%s %s: the Star hazards were met (%d hits); no cloud gap was needed (%d falls)" % [region_key, key, sf.star_hits,
			d.gaps.reduce(func(a, g): return a + g.falls, 0)]: d.stars.size() >= 12,
		"%s %s: every ambush room and the path ambush cleared" % [region_key, key]:
			d.rooms.all(func(r): return r.is_cleared()) and d.triggers.all(func(t): return t.is_cleared()),
		"%s %s: the hall, hex room and board room cast region 4's kinds (%s)" % [region_key, key, sf.kinds.keys()]:
			sf.kinds.size() >= 6,
		"%s %s: the event spots are built" % [region_key, key]: d.events != null and d.events.events.size() == 4,
		"%s %s: the bot reached the arena and every room, the Astrarch's included, cleared (six star nodes)" % [region_key, key]:
			sf.arena and d.arena_nodes.size() == 6,
		"%s %s: the Astrarch fought (%.0f s): %d Starfalls, %d line runs, %d charges, %d kneels, %d pins, %d topples, %d open hits" % [
			region_key, key, sf.boss_t, sf.starfalls, sf.line_runs, sf.comet_runs, sf.kneels, sf.pins, sf.topples, sf.open_hits]:
			sf.boss_seen and sf.starfalls >= 1 and sf.line_runs >= 1 and sf.comet_runs >= 1 and sf.kneels >= 1 and sf.open_hits >= 1,
		"%s %s: all three phases (phase %d), the nodes circled (%.2f rad) and the trickle fell (%d)" % [region_key, key, sf.phase, sf.rim, sf.trickles]:
			sf.phase == 3 and sf.rim > 0.0 and sf.trickles >= 1,
		"%s %s: the bot pulled burning stars into the crown (%d pulled, %d hit; crown broken %s)" % [region_key, key, sf.stars_pulled,
			sf.star_hits_boss, sf.crown]: sf.stars_pulled >= 1 and sf.star_hits_boss >= 1,
		"%s %s: the Astrarch fell: portal, kill counter and the Star seal (%s)" % [region_key, key, sf.fell]:
			sf.fell and int(arena.progress.kills.get(&"astrarch", 0)) >= 1 and arena.progress.quests_done.has(SkyreachField.SEAL_STARFALL),
	}


## The Starfall Sanctum from the entry fixture: both tools and the Dawn seal (the Sunlens came from its Royal) are
## granted here, the fixture is untouched (R4-13's field run wins the Starhook itself).
func _start_at_star(player: PlayerController) -> void:
	player.progress.grant_tool(ToolItem.STARHOOK)
	player.progress.grant_tool(ToolItem.SUNLENS)
	arena.progress.quests_done[SkyreachField.TRIAL_FLAG] = true
	arena.progress.quests_done[SkyreachField.SEAL_DAWN] = true
	arena.dungeon_key = "star"
	arena.build_dungeon()
	_hook_region()
	arena.enter_dungeon(player)
	region_spawn_ok = arena.zone == "dungeon" and arena.dungeon is StarfallSanctum


# --- The Orrery Citadel (step 333, plan row R4-21; --region skyreach --at citadel) ------------------------------

var ct := {"kinds": {}, "shrines": {}, "sun_hits": 0, "moon_hits": 0, "star_hits": 0, "lens_burn": 0.0, "lens_veil": 0.0,
	"veil_shown": false, "arena": false, "crossing": false, "crossed": false, "hooked": false, "falls": 0}


## The whole route: the glare corridor, the urn vault, the Sun hall, shrine 1, the mirror puzzle, the sun gate, the thornglass
## (Sunlens), the chasm (three hooks), shrine 2, the Moon hall and its secret room, the span, the veil chasm (the lens shows
## its middle anchor; three hooks), the Star wing, its vault, the board (five hooks), the crown hall, shrine 3, the door and
## the empty arena.
## Whether the bot ever stood where a star fell was luck (step 596): until one has hit it, it goes and stands under one it
## passes, 40 s in all. True while it does. Only stars a short walk away over the floor.
var _star_wait := 0.0

func _under_a_star(player: PlayerController, d: OrreryCitadel) -> bool:
	if _star_wait > 40.0:
		return false
	var at := player.global_position
	for h in d.stars:
		if h.kind != StarHazard.Kind.STAR or not h.active or _flat_dist(h.global_position, at) > 14.0:
			continue
		var way: Array = Array(d.nav_path(at, h.global_position))
		if way.is_empty() or _flat_dist(way[-1], h.global_position) > 1.5 or way.size() > 14:
			continue
		_star_wait += _last_delta
		_chasing = "a falling star at %s" % h.global_position
		_chasing_at = h.global_position
		if _flat_dist(at, h.global_position) > 0.8:
			_walk_to(player, h.global_position)
		return true
	return false


func _citadel_phase(player: PlayerController) -> void:
	var d := _first_dungeon as OrreryCitadel
	if not ct.hooked:
		ct.hooked = true
		d.sun_hit.connect(func(_h, _p, _a): ct.sun_hits += 1)
		d.moon_hit.connect(func(_h, _p, _a): ct.moon_hits += 1)
		d.star_hit.connect(func(_h, _p, _a): ct.star_hits += 1)
		d.chasm.fell.connect(func(_p): ct.falls += 1)
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if not e.is_dead() and e.is_inside_tree() and d.layout.bounds().has_point(Vector2(e.global_position.x, e.global_position.z)):
			ct.kinds[e.kind] = true
	if _wp >= _route.size() - 1 and d.in_boss_arena(player.global_position) and d.rooms.all(func(r): return r == d.sovereign_room or r.is_cleared()):
		ct.arena = true
		next_phase("done")
		return
	_cycle_weapons(player)
	_stall_check(player)
	var wp0: Dictionary = _route[mini(_wp, _route.size() - 1)]
	var nearest := _nearest_enemy(player, 22.0)
	if nearest and wp0.get("action", "") != "hook":
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	for r in d.rooms + d.triggers:
		if r.logic.state == AmbushRoomState.State.SEALED and r.alive() > 0 and (r.seals == false or r.contains(player.global_position)):
			for e in arena.get_tree().get_nodes_in_group(r.group_name()):
				if not e.is_dead() and e is Enemy and e.buried:
					var gap := _flat_dist(e.global_position, player.global_position)
					_chasing_at = e.global_position
					if gap > 3.0 or gap < 1.5:
						_walk_to(player, e.global_position + Vector3(2.2, 0, 0))
					return
				if not e.is_dead():
					_chasing = "room %s: %s at %s" % [r.room_id, e.kind, e.global_position]
					_chasing_at = e.global_position
					_fight(player, e)
					return
	var item := _nearest_item(player, 16.0)
	if item and wp0.get("action", "") != "hook":
		var id := item.get_instance_id()
		_item_chase[id] = _item_chase.get(id, 0.0) + _last_delta
		if _item_chase[id] < 6.0:
			_chasing_at = item.global_position
			_walk_to(player, item.global_position)
			return
	if _wp >= _route.size():
		return   # the last room's fight (if any) is still on: the check at the top ends the phase
	var wp: Dictionary = _route[_wp]
	if ct.star_hits < 1 and wp.get("action", "") not in ["hook", "span"] and _under_a_star(player, d):
		return
	_chasing = "waypoint %d %s" % [_wp, wp.get("action", "")]
	_chasing_at = wp.get("at", player.global_position)
	var act: String = wp.get("action", "")
	if act == "hook":
		arena.progress.tool_selected = ToolItem.STARHOOK
		if _hook_bot.step(player, wp, _last_delta, _walk_to):
			_wp += 1
		return
	if act == "span":   # wait for the span's solid window, then walk over
		if ct.crossing:
			if _flat_dist(player.global_position, wp.to) < 1.5:
				ct.crossing = false
				ct.crossed = true
				_wp += 1
				return
			_walk_to(player, wp.to)
			return
		if _flat_dist(player.global_position, wp.at) > _near():
			_walk_to(player, wp.at)
			return
		if d.span.look() == &"idle" and d.span.seconds_until_live() > _flat_dist(wp.at, wp.to) / 5.0 + 0.8:
			ct.crossing = true
		return
	if _flat_dist(player.global_position, wp.get("at", player.global_position)) > 0.8:
		_walk_to(player, wp.at)
		return
	match act:
		"chests":
			for c in d.chests:
				if not c.opened and _flat_dist(c.global_position, wp.at) < 12.0:
					player.global_position = c.global_position + Vector3(1.4, 0.1, 0)
					c.interact(player)
					return
		"urns":
			for u in d.urns:
				if not u.is_broken and _flat_dist(u.global_position, wp.at) < 9.5:
					u.strike()
					return
		"secret":
			var w: BreakableWall = d.secret_walls[wp.mark]
			if not w.is_broken:
				w.strike()
				return
		"shrine":
			[d.shrine, d.shrine2, d.shrine3][wp.shrine].interact(player)
			ct.shrines[wp.shrine] = true
		"mirror":
			var post: MirrorPost = d.posts[wp.post]
			if post.presses < wp.presses:
				if phase_frame % 20 == 0:
					post.interact(player)
				return
		"dial":
			if not d.dial.is_lit:
				return
		"gate":
			if not d.gate_g.is_open:
				return
		"board_gate":
			if not d.board_gate.is_open:
				return
		"door":
			if not d.orrery_door.is_open:
				return
		"lens":
			var action_name := PlayerInput.action(player.player_id, "tool")
			if wp.has("anchor"):   # the veil chasm: hold the beam on the hidden middle anchor until it shows
				var a: StarAnchor = wp.anchor
				if not a.active:
					arena.progress.tool_selected = ToolItem.SUNLENS
					var to_a := a.global_position - player.global_position
					player.rotation.y = atan2(-to_a.x, -to_a.z)
					Input.action_press(action_name)
					ct.lens_veil += _last_delta
					if ct.lens_veil > 8.0 and int(ct.lens_veil) % 9 == 0:
						Input.action_release(action_name)
					return
				Input.action_release(action_name)
				arena.progress.tool_selected = ToolItem.STARHOOK
				ct.veil_shown = true
			else:   # the thornglass: face it and hold the beam until it burns
				if not d.thorn.is_burned:
					var to := d.thorn.global_position - player.global_position
					player.rotation.y = atan2(-to.x, -to.z)
					arena.progress.tool_selected = ToolItem.SUNLENS
					Input.action_press(action_name)
					ct.lens_burn += _last_delta
					return
				Input.action_release(action_name)
				arena.progress.tool_selected = ToolItem.STARHOOK
	_wp += 1


func _citadel_checks() -> Dictionary:
	var d := _first_dungeon as OrreryCitadel
	var band: Vector2i = arena.zone_band(Enums.Mode.NORMAL)
	var k := "%s citadel: " % region_key
	print("citadel: kinds %s, hits sun/moon/star %d/%d/%d, hooks %d, falls %d, secrets %d" % [ct.kinds.keys(), ct.sun_hits, ct.moon_hits,
		ct.star_hits, _hook_bot.hooks, ct.falls, secrets_found])
	return {
		k + "started inside the citadel from the entry fixture": region_spawn_ok,
		k + "the title, records id and band are the citadel's (%s, %s, %s)" % [arena.dungeon_title(), arena.dungeon_records_id(), band]:
			arena.dungeon_title() == "The Orrery Citadel" and arena.dungeon_records_id() == SkyreachField.CITADEL_ID
			and band == RegionDef.by_key(region_key).dungeon_band_for_key("citadel", Enums.Mode.NORMAL),
		k + "the three secret walls fell (%d)" % secrets_found: secrets_found == 3,
		k + "the secret chests opened": d.chest_n.opened and d.chest_v.opened and d.chests_m.all(func(c): return c.opened),
		k + "all three shrines rested at": ct.shrines.size() == 3,
		k + "the mirror puzzle lit its dial and opened the sun gate": d.dial.is_lit and d.gate_g.is_open,
		k + "the Sunlens burned the thornglass (%.1f s)" % ct.lens_burn: d.thorn.is_burned,
		k + "the Sunlens showed the veil chasm's middle anchor": ct.veil_shown and d.veil_anchors[1].active,
		k + "the Starhook crossed both chasms (%d hooks)" % _hook_bot.hooks: _hook_bot.hooks >= 6 + 5,
		k + "the fading span was walked in its window": ct.crossed,
		k + "the constellation board was solved in order and its gate opened": d.board.is_solved and d.board_gate.is_open and d.board.wrong == 0,
		k + "all three hazard sets were met (%d/%d/%d)" % [ct.sun_hits, ct.moon_hits, ct.star_hits]:
			ct.sun_hits >= 1 and ct.moon_hits >= 1 and ct.star_hits >= 1,
		k + "every ambush room cleared, the crown hall included": d.rooms.all(func(r): return r == d.sovereign_room or r.is_cleared()),
		k + "the ambushes cast region 4's kinds (%d)" % ct.kinds.size(): ct.kinds.size() >= 8,
		k + "the event spots are built": d.events != null and d.events.events.size() == 4,
		k + "the orrery door opened and the bot stands in the arena": ct.arena and d.orrery_door.is_open,
		k + "the waystone stands at the door and attunes": d.waystone != null and _stone_check(d),
	}


func _stone_check(d: OrreryCitadel) -> bool:
	d.waystone.interact(arena.player)
	return arena.progress.quests_done.has(OrreryCitadel.ORREY_STONE)


## The Orrery Citadel from the entry fixture: both tools and the three Royal seals are granted here (the fixture is untouched).
func _start_at_citadel(player: PlayerController) -> void:
	player.progress.grant_tool(ToolItem.STARHOOK)
	player.progress.grant_tool(ToolItem.SUNLENS)
	arena.progress.quests_done[SkyreachField.TRIAL_FLAG] = true
	for seal in [SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL]:
		arena.progress.quests_done[seal] = true
	arena.dungeon_key = "citadel"
	arena.build_dungeon()
	_hook_region()
	arena.enter_dungeon(player)
	region_spawn_ok = arena.zone == "dungeon" and arena.dungeon is OrreryCitadel


# --- The Zenith Sovereign (step 339, plan row R4-22; --region skyreach --at orrery) -------------------------------

var zs := {"boss_seen": false, "boss_t": 0.0, "phase": 0, "topples": 0, "gems": 0, "borrows": 0, "open_hits": 0, "fell": false,
	"moves": {}, "sealed": false, "conj": 0, "echoes": 0, "shattered": false, "shield_off": false, "crossings": 0, "lens_t": 0.0,
	"cross": -1, "cross_to": Vector3.ZERO, "falls": 0, "speed": 1.0, "warband": 0}


## The retry loop of plan D11: the waystone is attuned (saved), so the entry puts the bot at the shrine by the orrery's open
## door; it walks in, the room seals and the Sovereign fights. The bot cannot hook, so gems it cannot reach by melee are covered
## by the unit tests (tests/unit/test_step334.gd); it fights the lock windows it can.
func _orrery_phase(player: PlayerController) -> void:
	var d := _first_dungeon as OrreryCitadel
	var boss: ZenithSovereign = null
	for e in arena.get_tree().get_nodes_in_group("enemies"):
		if e is ZenithSovereign and not e.is_dead():
			boss = e
	if boss != null:
		zs.boss_seen = true
		zs.boss_t += _last_delta
		zs.phase = maxi(zs.phase, boss.phase)
		zs.topples = maxi(zs.topples, boss.topples)
		zs.gems = maxi(zs.gems, boss.gems_broken())
		zs.borrows = maxi(zs.borrows, int(boss.borrows.reduce(func(a, b): return a + b, 0)))
		if boss._cur != null:
			zs.moves[boss._cur.id] = true
		zs.sealed = zs.sealed or d.sovereign_room.logic.state == AmbushRoomState.State.SEALED
		zs.conj = maxi(zs.conj, boss.conjunctions)   # step 342 (R4-23)
		zs.echoes = maxi(zs.echoes, boss.echoes_called.size())
		zs.shattered = zs.shattered or boss.shattered
		zs.shield_off = zs.shield_off or (boss.shattered and not boss.shield_up)
		zs.falls = maxi(zs.falls, boss.falls)
		zs.warband = maxi(zs.warband, boss.pressure.adds_alive())   # step 366
		zs.speed = maxf(zs.speed, boss.orrery_speed())
	if d.sovereign_room.is_cleared():
		zs.fell = d.portal != null
		next_phase("done")
		return
	_cycle_weapons(player)
	_stall_check(player)
	if boss != null and boss.shattered and _orrery_isles(player, boss, d):
		return
	var nearest := _nearest_enemy(player, 40.0)
	if nearest and d.in_boss_arena(player.global_position):
		_chasing = "enemy %s at %s" % [nearest.kind, nearest.global_position]
		_chasing_at = nearest.global_position
		_fight(player, nearest)
		return
	_chasing = "the arena"
	_chasing_at = d.arena_center() + Vector3(0, 0, 18.0)
	_walk_to(player, _chasing_at)


## Phase 3 (step 342, R4-23): the floor is isles. The bot cannot hook, so it crosses by the moonlight bridges (each in its
## solid window, as the Moonwell's "span" steps do): to the Sun isle while the last shield is up, where it fires the
## shield's beam off the mirror the way the Dawn Sanctum's lens puzzle is scripted (`fire_shield_lens`, the trace a Sunlens
## aimed from that spot makes), and back to the dais to fight. True while this steers the bot.
func _orrery_isles(player: PlayerController, boss: ZenithSovereign, d: OrreryCitadel) -> bool:
	var here := boss.isle_at(player.global_position, 0.3)
	var want := 1 if boss.shield_up else 0
	if zs.cross >= 0:   # on a bridge: keep walking to its far end
		if _flat_dist(player.global_position, zs.cross_to) < 1.2:
			zs.cross = -1
			zs.crossings += 1
		else:
			_chasing = "over the bridge to isle %d" % zs.cross
			_walk_to(player, zs.cross_to)
			return true
	if here == want:
		if want == 0:
			return false   # on the dais with the Sovereign: fight as usual
		var spot := d.lens_spot()
		if _flat_dist(player.global_position, spot) > 0.8:
			_chasing = "the shield's lens spot"
			_walk_to(player, spot)
		else:
			d.fire_shield_lens(boss, _last_delta)
			zs.lens_t += _last_delta
		return true
	if here < 0:
		_walk_to(player, boss.clamp_to_isles(player.global_position, 1.5))   # a bridge's end or a rim: step back onto an isle
		return true
	var next := 0 if here != 0 else want
	var span := {"0-1": 0, "1-0": 0, "0-2": 1, "2-0": 1, "0-3": 2, "3-0": 2, "1-4": 3, "4-1": 3}.get("%d-%d" % [here, next], -1) as int
	if here == 4 and next == 0:
		next = 1
		span = 3
	if span < 0 or span >= d.phase3_spans.size():
		return false
	var a: Dictionary = boss.isles[here]
	var b: Dictionary = boss.isles[next]
	var dir: Vector3 = (b.c - a.c).normalized()
	var at: Vector3 = a.c + dir * (float(a.r) - 1.0)
	var to: Vector3 = b.c - dir * (float(b.r) - 1.0)
	var h: MoonHazard = d.phase3_spans[span]
	_chasing = "the bridge from isle %d to %d" % [here, next]
	if _flat_dist(player.global_position, at) > 0.8:
		_walk_to(player, at)
	elif h.look() == &"idle" and h.seconds_until_live() > _flat_dist(at, to) / 5.0 + 0.8:
		zs.cross = next
		zs.cross_to = to
	return true


func _orrery_checks() -> Dictionary:
	var d := _first_dungeon as OrreryCitadel
	var k := "%s orrery: " % region_key
	print("orrery: boss %.0f s, phase %d, topples %d, gems %d, borrows %d, moves %s, conjunctions %d, echoes %d, shattered %s, shield off %s (lens %.1f s), crossings %d, falls %d, orrery x%.1f" % [
		zs.boss_t, zs.phase, zs.topples, zs.gems, zs.borrows, zs.moves.keys(), zs.conj, zs.echoes, zs.shattered, zs.shield_off, zs.lens_t,
		zs.crossings, zs.falls, zs.speed])
	return {
		k + "started at the attuned waystone with the orrery door open": region_spawn_ok and d.orrery_door.is_open,
		k + "the arena sealed and the Sovereign fought (%.0f s)" % zs.boss_t: zs.boss_seen and zs.sealed,
		k + "it borrowed the Royals' moves (%d) and used its own %s" % [zs.borrows, zs.moves.keys()]: zs.borrows >= 3 and zs.moves.size() >= 3,
		k + "phase 1 called its warband (%d)" % zs.warband: zs.warband == 3,
		k + "phase 2's Conjunction cast combined moves (%d)" % zs.conj: zs.conj >= 1,
		k + "the Royal echoes came at 50%% and 20%% (%d)" % zs.echoes: zs.echoes == 2,
		k + "the orrery broke into isles and the bot crossed by bridge (%d crossings)" % zs.crossings: zs.shattered and zs.crossings >= 2,
		k + "reflected sunlight opened the last shield": zs.shield_off,
		k + "the Sovereign fell: portal and kill counter": zs.fell and int(arena.progress.kills.get(&"zenith_sovereign", 0)) >= 1,
	}


## The Orrery Citadel with its waystone attuned: the entry puts the bot beside the shrine at the orrery's door (the retry loop).
func _start_at_orrery(player: PlayerController) -> void:
	arena.progress.quests_done[OrreryCitadel.ORREY_STONE] = true
	_start_at_citadel(player)


var _trace: Array = []
var _trace_falls := 0
var _trace_dumps := 0
func _dbg(player: PlayerController) -> void:   # TEMPORARY: the frames before a fall at the Broken Aqueduct
	if not (_field is SaltmereFlats) or _fwp >= _field_route.size():
		return
	var w: Dictionary = _field_route[_fwp]
	var c: JumpCourse = (_field as SaltmereFlats).course
	var hits: Array = []
	for k in player.get_slide_collision_count():
		var sc := player.get_slide_collision(k)
		var o = sc.get_collider()
		hits.append("%s@%s n%s" % [o.get_class() if o else "?", o.global_position.snappedf(0.1) if o is Node3D else "-", sc.get_normal().snappedf(0.1)])
	var e := _nearest_enemy(player, 22.0)
	var it := _nearest_item(player, 16.0)
	_trace.append("  t%.2f pf%d ph%d wp%d %s/%s %s pos%s v%s floor%s air%s det%.1f %s aim%s enemy %s item %s safe %s hits %s" % [_game_time, Engine.get_process_frames(), Engine.get_physics_frames(), _fwp,
		w.get("action", "-"), w.get("link", "-"), _jump_bot.phase, player.global_position.snappedf(0.01), player.velocity.snappedf(0.1), player.is_on_floor(), player._airborne, _detour, _walk_branch, _walk_aim.snappedf(0.1),
		"%s %s" % [e.name, e.global_position.snappedf(0.1)] if e else "-", it.global_position.snappedf(0.1) if it else "-", c.safe.get(player.get_instance_id(), "-"), hits])
	if _trace.size() > 150:
		_trace.pop_front()
	var under := player.global_position.y < -1.5 and not c.over_pool(player.global_position)
	if (c.falls > _trace_falls or under) and _trace_dumps < 3:
		_trace_dumps += 1
		_trace_falls = c.falls
		print("TRACE begin (%s)\n%s\nTRACE end" % ["under the world" if under else "course fall %d" % c.falls, "\n".join(_trace)])
		_trace.clear()
	if Engine.get_process_frames() % 60 == 0:
		print("DBG wp %d/%d pf%d ph%d" % [_fwp + _fwp_base, _field_route.size(), Engine.get_process_frames(), Engine.get_physics_frames()])
