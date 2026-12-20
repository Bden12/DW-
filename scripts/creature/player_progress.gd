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
## Step 167 (B14): the primary element tree (a form id like `el_fire`), or &"" before the first purchase.
var element_primary: StringName = &""
var shards_carried: int = 0
var shards_banked: int = 0
var gold: int = 0
var quests_done: Dictionary = {}                 # quest id -> true
var kills: Dictionary = {}                       # counter id -> int
var items_held: Dictionary = {}                  # item id -> count
var inventory := Inventory.new()
var equipment := Equipment.new()
## Where a Gate Disk was used and the run left there (GateReturn); empty when none.
var gate_return: Dictionary = {}
## dungeon id -> {"best_time": float seconds, "best_mode": int}
var dungeon_records: Dictionary = {}
## Solved puzzle pieces (step 132; PuzzleSave): "<dungeon>/<piece id>" -> true.
var puzzles_solved: Dictionary = {}
## Forms permanently closed because a sibling branch was chosen.
var locked_forms: Dictionary = {}
## Goals whose reward was claimed at the Shardkeeper (GDD 21 §7): goal id -> true.
var goals_claimed: Dictionary = {}
## Step 206: boss uniques that have dropped (relic id -> true), and each boss's unique pity (kill key -> misses).
var relics_found: Dictionary = {}
var unique_pity: Dictionary = {}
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
## Step 155: the spell id chosen for each of the 2 spell slots ("" = the form's own default).
var spell_picks: Array[StringName] = [&"", &""]
## Step 299 (R4-02): the tools won so far (ToolItem ids) and the one the Tool action uses. Saves without
## them own none; nothing happens on the Tool action until a tool is won.
var tools_owned: Array[StringName] = []
var tool_selected: StringName = &""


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


func record_clear(dungeon_id: StringName, seconds: float, mode: Enums.Mode) -> void:
	var rec: Dictionary = dungeon_records.get(dungeon_id, {"best_time": INF, "best_mode": -1})
	rec.best_time = minf(rec.best_time, seconds)
	rec.best_mode = maxi(rec.best_mode, mode)
	dungeon_records[dungeon_id] = rec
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


## Hard opens once the slice boss falls on Normal; Very Hard after Hard (GDD 10, 13).
func mode_unlocked(m: Enums.Mode, dungeon_id: StringName = &"drowned_spire") -> bool:
	if m == Enums.Mode.NORMAL:
		return true
	var rec: Dictionary = dungeon_records.get(dungeon_id, {})
	return not rec.is_empty() and rec.best_mode >= m - 1


## Step 223: the lab's stock opens in the Chip Shop once you have met one of its machines (a robot or experiment).
func lab_open() -> bool:
	for k in met_kinds:
		if k is String or k is StringName:
			if EnemyProfiles.family(String(k)) != &"":
				return true
	return false
