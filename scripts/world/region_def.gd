class_name RegionDef
extends RefCounted
## One region's descriptor (docs/PLAN-region2.md step 122): plain data the entry points read, not a
## scene system. A region is a field area (between camp and dungeon), a dungeon, a level band, a
## records/goals id, an encounter recipe set and a Gate Siege slot.
##
## `id` is the id saved in `region` / gate_return (SaltmereFlats.ID), never renamed; `key` is the
## short name the bot flag uses (`--region saltmere`). The field and dungeon classes are Script
## vars set in the static constructor (not consts) so the classes can reach a def without a cycle.
## Encounter.RECIPES stays global: `recipes` only selects which recipe ids a region uses.

var id: StringName
var key := ""
var name := ""
var desc := ""
## The waystone attunement that lets the Realm Portal arrive at the dungeon gate, and what to call it.
var gate_stone: StringName
var gate_name := ""
var field_script: Script
var dungeon_script: Script
## Enemy level bands (zone_min, zone_max): the field's and the dungeon's.
var field_band := Vector2i(1, 6)
var dungeon_band := Vector2i(1, 15)
## Levels added to both bands (floor and top) by Mode (one value per Enums.Mode); empty adds none (region 1).
var level_bonus: Array = []
## The dungeon's name for the HUD's timer panel and the enter/leave/cleared lines.
var dungeon_name := ""
## Dungeon records / goals id; also the `PlayerProgress.mode_unlocked` key.
var records_id: StringName
var mode_key: StringName
## The save flag (progress.quests_done) the Gate Siege sets on a win.
var siege_flag: StringName
## {packs: Array of recipe ids in reading order, events: {event kind: recipe id}, affinity: weights}.
var recipes := {}
## The Gate Siege slot: {waves: [[{lane, kind, count}]], lanes: int, phase_elites: {phase: kind},
## heart: StringName, optional start_sap: int, flood: bool}. GateSiege reads it instead of its constants.
var siege := {}
## The field's tint over the approved outdoor light (WorldLook.apply): fog and background only.
## Empty for Saltmere, so region 1 looks exactly as approved.
var look := {}
## Whether the Realm Portal offers it. A region still being built is reachable by the bot's direct
## start (`check.sh --region <key>`) but not by players until its last step turns this on.
var listed := true
## The dungeon records id a player must have cleared before the portal opens this region (empty: open
## from the start), and the reason the portal shows while it is shut.
var unlock_after: StringName = &""
var unlock_text := ""
## The bot's saved player for a direct start in this region (`tests/fixtures/<key>_entry.json`).
func entry_fixture() -> String:
	return "res://tests/fixtures/%s_entry.json" % key


static var _all: Array[RegionDef] = []


static func all() -> Array[RegionDef]:
	if _all.is_empty():
		_all.append(saltmere())
		_all.append(gloamfen())
		_all.append(aetherworks())
	return _all


static func by_id(rid: StringName) -> RegionDef:
	for d in all():
		if d.id == rid:
			return d
	return null


## By the bot flag's short key (`--region saltmere`); null if unknown.
static func by_key(k: String) -> RegionDef:
	for d in all():
		if d.key == k:
			return d
	return null


## Region 1: Saltmere Flats and the Drowned Spire (step 209: both bands 2 levels up on every mode).
static func saltmere() -> RegionDef:
	var d := RegionDef.new()
	d.id = SaltmereFlats.ID
	d.key = "saltmere"
	d.name = SaltmereFlats.NAME
	d.desc = "A windswept coastal moor. The Drowned Spire stands at the valley's far north end."
	d.gate_stone = SaltmereFlats.WAYSTONE_ID
	d.gate_name = "the Spire's gate"
	d.field_script = SaltmereFlats
	d.dungeon_script = DrownedSpire
	d.field_band = SaltmereFlats.ZONE_BAND
	d.dungeon_band = Vector2i(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX)
	d.dungeon_name = DrownedSpire.NAME
	d.records_id = DrownedSpire.ID
	d.mode_key = DrownedSpire.ID
	d.siege_flag = GateSiege.FLAG
	d.recipes = {"packs": SaltmereFlats.PACKS,
		"events": {&"elite": "elite", &"rockslide": "rockslide", &"burrow": "burrow_ambush",
			&"colour": "colour_pack"},
		"affinity": Tuning.AFFINITY_WEIGHTS.saltmere}
	d.siege = {"waves": GateSiege.WAVES, "lanes": 3, "phase_elites": GateSiege.PHASE_ELITE,
		"heart": &"rotbloom"}
	return d


## Whether the portal opens this region for this progress (old saves: no record, so still shut).
func is_open(p: PlayerProgress) -> bool:
	return unlock_after == &"" or (p != null and p.dungeon_records.has(unlock_after))


## What the Realm Portal lists (the dictionary TestArena.REGIONS always held).
func portal_entry() -> Dictionary:
	return {"id": id, "name": name, "gate_stone": gate_stone, "gate_name": gate_name, "desc": desc,
		"unlock_text": unlock_text}


## The bands as a mode meets them: the whole band moved up by level_bonus[mode], so its width (and the
## mode shift, Difficulty.mode_shift) is unchanged.
func field_band_for(m: Enums.Mode) -> Vector2i:
	return _raised(field_band, m)


func dungeon_band_for(m: Enums.Mode) -> Vector2i:
	return _raised(dungeon_band, m)


func _raised(band: Vector2i, m: Enums.Mode) -> Vector2i:
	var b: int = level_bonus[int(m)] if int(m) < level_bonus.size() else 0
	return band + Vector2i(b, b)


func event_recipe(kind: StringName) -> String:
	return recipes.get("events", {})[kind]


## Region 2: Gloamfen and Blightroot Hollow (docs/PLAN-region2.md). Listed in the Realm
## Portal; the bot also reaches it with `--region gloamfen`.
static func gloamfen() -> RegionDef:
	var d := RegionDef.new()
	d.id = GloamfenField.ID
	d.key = "gloamfen"
	d.name = GloamfenField.NAME
	d.desc = "A drowned swamp of stilt villages and toxic water. The Blightroot Hollow lies under a dead giant tree."
	d.gate_stone = GloamfenField.WAYSTONE_ID
	d.gate_name = "the Hollow's gate"
	d.field_script = GloamfenField
	d.dungeon_script = BlightrootHollow
	d.field_band = Vector2i(16, 21)
	d.dungeon_band = Vector2i(BlightrootHollow.ZONE_MIN, BlightrootHollow.ZONE_MAX)
	d.level_bonus = Tuning.GLOAMFEN_LEVEL_BONUS
	d.dungeon_name = BlightrootHollow.NAME
	d.records_id = BlightrootHollow.ID
	d.mode_key = BlightrootHollow.ID
	d.siege_flag = &"siege_gloamfen"
	d.recipes = Encounter.recipe_set("gloamfen")
	d.siege = {"waves": GloamfenField.SIEGE_WAVES, "lanes": 4, "phase_elites": GloamfenField.SIEGE_ELITES,
		"heart": &"blightheart", "start_sap": GloamfenField.SIEGE_START_SAP, "flood": true}
	d.look = GloamfenField.LOOK
	d.unlock_after = DrownedSpire.ID
	d.unlock_text = "Defeat the Spire Leviathan to open the way."
	d.listed = true
	return d


## Region 3: the Aetherworks Grounds and the Crucible (docs/PLAN-region3.md, row R3-01). Not listed on
## the Realm Portal until the region's last row (R3-21) turns `listed` on; the bot reaches it with
## `--region aetherworks`. The field is the real Grounds (R3-08, step 226; relays, alarm and terminals come with
## R3-09, the siege with R3-10), the dungeon is the Crucible (R3-13, step 233) and the siege slot R3-10.
static func aetherworks() -> RegionDef:
	var d := RegionDef.new()
	d.id = AetherworksField.ID
	d.key = AetherworksField.KEY
	d.name = AetherworksField.NAME
	d.desc = "A derelict aether research campus, overgrown and still guarded. The Crucible lies at its heart."
	d.gate_stone = AetherworksField.WAYSTONE_ID
	d.gate_name = "the Crucible's gate"
	d.field_script = AetherworksField
	d.dungeon_script = Crucible
	d.field_band = AetherworksField.FIELD_BAND
	d.dungeon_band = AetherworksField.CRUCIBLE_BAND
	d.level_bonus = Tuning.AETHERWORKS_LEVEL_BONUS
	d.dungeon_name = AetherworksField.CRUCIBLE_NAME
	d.records_id = AetherworksField.CRUCIBLE_ID
	d.mode_key = AetherworksField.CRUCIBLE_ID
	d.siege_flag = AetherworksField.SIEGE_FLAG
	d.recipes = Encounter.recipe_set("aetherworks")
	d.siege = {"waves": AetherworksField.SIEGE_WAVES, "lanes": 4, "phase_elites": AetherworksField.SIEGE_ELITES,
		"heart": &"doorcore", "start_sap": AetherworksField.SIEGE_START_SAP, "fences": true}
	d.look = AetherworksField.LOOK
	d.unlock_after = BlightrootHollow.ID
	d.unlock_text = "Defeat the Hollow's boss to open the way."
	d.listed = false
	return d
