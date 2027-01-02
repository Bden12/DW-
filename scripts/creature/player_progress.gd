class_name PlayerProgress
extends RefCounted
## Everything one player has earned. Keyed by player_id so co-op can hold several.

var player_id: int = 0
var form_id: StringName = &""
var level: int = 1
## The story mode picked at camp (GDD 10).
var mode: Enums.Mode = Enums.Mode.NORMAL
var xp: int = 0
var tech := TechProgress.new()
## Retired in step 158: Shardkeeper stat buying became the passive trees. An old save's purchases are
## refunded on load (SaveService), so these stay empty; kept so old code and tests still read a StatBlock.
var bought_stats: StatBlock = StatBlock.new()
## Step 158 (B6): the passive trees. form id -> {node id: shards paid} (PassiveTree).
var tree_nodes: Dictionary = {}
## Step 170 (B7): form id -> [ascendancy node ids] (points spent = the count; points earned are worked out from feats),
## and form id -> the minor trait picked at the Evolution Shrine (permanent).
var ascendancy: Dictionary = {}
var minor_traits: Dictionary = {}
## Step 571 (Ordeals): Ordeal id -> 1 (won) or 2 (its Hard version too). An older save also keeps the points its boss feats gave
## and, if it owned a keystone, the right to buy one (Ordeals.settle).
var ordeals: Dictionary = {}
var old_feat_points := 0
var keystones_kept := false
## Step 167 (B14): the primary element tree (a form id like `el_fire`), or &"" before the first purchase.
var element_primary: StringName = &""
var shards_carried: int = 0
var shards_banked: int = 0
var gold: int = 0
var quests_done: Dictionary = {}                 # quest id -> true
var kills: Dictionary = {}                       # counter id -> int
## The camp's job board (step 467, Jobs): {id, from, pay} each, and how many can be swapped (one a dungeon clear).
var jobs: Array = []
var job_swaps := 0
var items_held: Dictionary = {}                  # item id -> count
var inventory := Inventory.new()
var equipment := Equipment.new()
## Where a Gate Disk was used and the run left there (GateReturn); empty when none.
var gate_return: Dictionary = {}
## dungeon id -> {"best_time": float seconds, "best_mode": int}
var dungeon_records: Dictionary = {}
## Step 341 (R4-26, the mode chain): the modes opened so far (`Enums.Mode` ints; Normal is always open and never listed).
## Only grows. The Zenith Sovereign opens them: Hard when it falls on Normal, each later mode when it falls on the one
## before (`unlock_after_master`). Saves from before this had no list: SaveService seeds it once from the old rule
## (`seed_modes_from_records`, the Spire's record), so a mode an old save had stays open.
var modes_unlocked: Array[int] = []
## Step 400: Overload is open (the Zenith Sovereign fell on Nightmare). Not a mode, so not in the list above.
var overload_open := false
## Solved puzzle pieces (step 132; PuzzleSave): "<dungeon>/<piece id>" -> true.
var puzzles_solved: Dictionary = {}
## Forms permanently closed because a sibling branch was chosen.
var locked_forms: Dictionary = {}
## Goals whose reward was claimed at the Shardkeeper (GDD 21 §7): goal id -> true.
var goals_claimed: Dictionary = {}
## Step 383: the goal pinned to the HUD's goal line (&"" none: it picks one itself).
var goal_pinned: StringName = &""
## Step 468: the coat worn (Coats; which are owned is worked out from goals and jobs).
var coat: StringName = Coats.PLAIN
## Step 470: the boss on the camp's trophy plinth (Trophies).
var trophy: StringName = Trophies.FIRST
## Step 206: boss uniques that have dropped (relic id -> true), and each boss's unique pity (kill key -> misses).
var relics_found: Dictionary = {}
var unique_pity: Dictionary = {}
## Step 735 (BossMythics): the boss Mythics that have dropped (id -> true), each boss's misses since its last one, and the piece
## marked on each boss (boss -> id).
var mythics_found: Dictionary = {}
var mythic_misses: Dictionary = {}
var mythic_marks: Dictionary = {}
var mythic_rises: Dictionary = {}   ## step 741: piece id -> the grade it is owed (BossMythics.settle)
## Step 165 (B10): the Curio Trader's visit counter (a new themed stock each return to camp) and which of the
## stock's slots (0..) are already sold this visit.
var curio_visit := 0
var curio_sold: Array = []
## What the Compendium has met (step 107): enemy kind -> true, FloorHazard.Kind -> true.
var met_kinds: Dictionary = {}
## Step 223 (R3-18): the Forge schematics you have found (Schematics ids -> true). Older saves have none.
var schematics: Dictionary = {}
## Step 227 (R3-09): the robot and experiment kinds a lab terminal has taught you (LabStudy): kind -> true. +10% damage to each.
var studied: Dictionary = {}
## Step 227 (R3-09): your best Proving Range time in seconds (0 = never beaten).
var proving_best := 0.0
## Step 295 (R3-22): laser runs. Best time per run id (seconds), and the run ids already paid their first Gold.
var laser_run_best := {}
var laser_run_gold: Array = []
var met_hazards: Dictionary = {}
## Four favourite weapon slots (C2; WeaponFavourites): GearItems or null. `fav_seeded` is false only
## for a save made before they existed, which starts with the weapon in hand in slot 1.
var fav_weapons: Array = [null, null, null, null]
var fav_seeded := false
## Step 382: the three saved loadouts (Loadouts; null = empty). Older saves have none.
var loadouts: Array = [null, null, null]
## Step 155: the spell id chosen for each of the 2 spell slots ("" = the form's own default).
var spell_picks: Array[StringName] = [&"", &""]
## Step 299 (R4-02): the tools won so far (ToolItem ids) and the one the Tool action uses. Saves without
## them own none; nothing happens on the Tool action until a tool is won.
var tools_owned: Array[StringName] = []
var tool_selected: StringName = &""


## Step 397 (The Long Wager, GDD 23): its currency, the best wave per mode, and the pot of a run left at a break
## ({"pot", "wave", "mode"}; empty while a wave is on, so quitting mid-wave forfeits it).
var wagermarks := 0
var wager_best: Array[int] = [0, 0, 0, 0]
var wager_pending: Dictionary = {}


## Step 401 (Aether Faults, GDD 11): the tier the key opens (read it through FaultRun.key_of), the best tier closed
## inside the clock and the best time on it.
var fault_key := 0
var fault_best := 0
var fault_time := 0.0
## Step 410: Faults closed inside the clock at Tuning.AETHERFORGE_TIER or higher; every 10th pays a themed cache.
var fault_timed := 0
## Step 418: the first, certain Pure Cut has been paid.
var fault_pure := false
## Step 436 (ChipLevels): attempts to raise a Delta chip's level, tier -> count.
var chip_attempts := {}
## Step 439 (FaultWeekly): your best timed close of each recent week, week -> {tier, time, level, form, family}, and
## the Blightseeds of your choice still to take.
var fault_weeks := {}
var seed_picks := 0
## Step 426: the last Fault's Warden (a FaultWardens row): the next one is another.
var fault_warden: StringName = &""
## Step 404 (GDD 20), the Lantern Deep: whether you have been down (the Realm Portal then takes you), the deepglass
## banked, and the deepest lampstead held.
var deep_open := false
var deepglass := 0
var deep_dry := 0      # step 676: held trips since the last piece of Deep gear (DeepGear.chance)
var deep_best := 0
## Step 409 (DeepShop): Marrow's upgrades (id -> rank), whether you have met him, and the quick slot each thing you throw
## had on your last trip.
var deep_ranks: Dictionary = {}
var deep_met := false
var deep_slots: Dictionary = {}
## Step 413 (DeepChart): the seed your chart is drawn from (0: not drawn yet), the caves you hold on it, and glowmoss.
var deep_seed := 0
var deep_held: Array[int] = []
var deep_moss := 0
## Step 446 (DeepChart.record): {"depth", "day", "form", "weapon", "level"} of the deepest lampstead below the Drowned Gate; {} before one.
var deep_record: Dictionary = {}


## Step 545 (GDD 24): the Challenge Run this creature is on; null in the story. Saved in the run's own file.
var challenge: ChallengeRun


## The Long Wager opens with the first Zenith Sovereign kill, on any mode.
func wager_open() -> bool:
	return int(kills.get(&"zenith_sovereign", 0)) > 0


## Pays the pot of a run that was left at a break. Returns the marks paid (0 = there was none).
func settle_wager() -> int:
	var paid := maxi(int(wager_pending.get("pot", 0)), 0)
	wagermarks += paid
	wager_pending = {}
	return paid


func owns_tool(id: StringName) -> bool:
	return id in tools_owned


## Gives a tool (the first one won is selected at once).
func grant_tool(id: StringName) -> void:
	if ToolItem.find(id) == null or id in tools_owned:
		return
	tools_owned.append(id)
	if tool_selected == &"":
		tool_selected = id


## Selects the next owned tool in the game's order; returns the id now selected ("" when none).
func cycle_tool() -> StringName:
	var order: Array[StringName] = []
	for t in ToolItem.all():
		if t.id in tools_owned:
			order.append(t.id)
	if order.is_empty():
		tool_selected = &""
	else:
		var i := order.find(tool_selected)
		tool_selected = order[(i + 1) % order.size()]
	return tool_selected


func record_clear(dungeon_id: StringName, seconds: float, p_mode: Enums.Mode) -> void:
	var rec: Dictionary = dungeon_records.get(dungeon_id, {"best_time": INF, "best_mode": -1})
	rec.best_time = minf(rec.best_time, seconds)
	rec.best_mode = maxi(rec.best_mode, p_mode)
	dungeon_records[dungeon_id] = rec
	job_swaps = 1
	refresh_bag()


## Bag slots: BAG_SIZE + BAG_PER_MODE per mode up to the highest unlocked, so switching back to
## Normal never strands items. Works for any number of modes.
func bag_size() -> int:
	var top := 0
	for m in range(1, Enums.MODE_NAMES.size()):
		if mode_unlocked(m as Enums.Mode):
			top = m
	return Tuning.BAG_SIZE + Tuning.BAG_PER_MODE * top


## Re-reads the size into the inventory; call after records change or load.
func refresh_bag() -> void:
	inventory.capacity = bag_size()


func add_kill(counter: StringName, n: int = 1) -> void:
	kills[counter] = kills.get(counter, 0) + n


## Story modes chain off the Zenith Sovereign (step 341, R4-26; GDD 10): Normal is always open, the rest from
## `modes_unlocked`.
func mode_unlocked(m: Enums.Mode) -> bool:
	return m == Enums.Mode.NORMAL or int(m) in modes_unlocked


## Opens a mode (bag grows with it). Returns true if it was shut.
func unlock_mode(m: Enums.Mode) -> bool:
	if mode_unlocked(m) or int(m) < 0 or int(m) >= Enums.MODE_NAMES.size():
		return false
	modes_unlocked.append(int(m))
	modes_unlocked.sort()
	refresh_bag()
	return true


## The Zenith Sovereign fell on `on_mode`: opens the mode after it. Returns that mode if it was shut, else -1
## (it was open already, `on_mode` itself is shut, or `on_mode` is the top: `unlock_overload` follows it).
func unlock_after_master(on_mode: Enums.Mode) -> int:
	if not mode_unlocked(on_mode):
		return -1
	var next := int(on_mode) + 1
	if next < Enums.MODE_NAMES.size() and unlock_mode(next as Enums.Mode):
		return next
	return -1


## The Zenith Sovereign fell on `on_mode`: on Nightmare it opens Overload (step 400). True if that was news.
func unlock_overload(on_mode: Enums.Mode) -> bool:
	if overload_open or on_mode != OverloadLadder.BASE_MODE or not mode_unlocked(on_mode):
		return false
	overload_open = true
	return true


## The old per-dungeon rule, still used by the Distortion Engine: this dungeon was cleared on the mode before `m`.
func dungeon_mode_cleared(m: Enums.Mode, dungeon_id: StringName) -> bool:
	if m == Enums.Mode.NORMAL:
		return true
	var rec: Dictionary = dungeon_records.get(dungeon_id, {})
	return not rec.is_empty() and int(rec.best_mode) >= m - 1


## What a save from before step 341 had open by the old rule (each mode after a Spire clear on the one before):
## the seed for a save with no `modes_unlocked`, so no old save loses a mode (grandfathered).
static func seed_modes_from_records(records: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var rec: Dictionary = records.get(&"drowned_spire", {})
	if rec.is_empty():
		return out
	for m in range(1, Enums.MODE_NAMES.size()):
		if int(rec.best_mode) >= m - 1:
			out.append(m)
	return out


## Step 223: the lab's stock opens in the Chip Shop once you have met one of its machines (a robot or experiment).
func lab_open() -> bool:
	for k in met_kinds:
		if k is String or k is StringName:
			if EnemyProfiles.family(String(k)) != &"":
				return true
	return false


## Every piece of gear once, worn first (step 420): worn gear usually sits in the bag's list too.
func all_gear() -> Array[GearItem]:
	var out := equipment.pieces()
	for g in inventory.gear:
		if not out.has(g):
			out.append(g)
	return out
