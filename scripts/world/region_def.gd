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
## Its own music and ambience (step 557): {zone ("field", "dungeon"): the AreaScore and AmbienceSynth area}. A zone it doesn't
## name plays region 1's (ScorePlayer.AREAS, AmbiencePlayer.AREAS). A dungeon's key (`sun`) may name its own (step 560, `sound_for`).
var sound := {}
## Whether the Realm Portal offers it. A region still being built is reachable by the bot's direct
## start (`check.sh --region <key>`) but not by players until its last step turns this on.
var listed := true
## The dungeon records id a player must have cleared before the portal opens this region (empty: open
## from the start), and the reason the portal shows while it is shut.
var unlock_after: StringName = &""
var unlock_text := ""
## The first-visit flag (quests_done) and the colour the camp's portal takes until it is set. Empty: the portal stays blue.
var seen_flag: StringName = &""
var new_glow := Color.WHITE
## A region with several dungeons (region 4, R4-01): its sanctums and the citadel. Empty for regions 1-3, whose
## one dungeon is `dungeon_script` above. For such a region the single-dungeon fields (`records_id`,
## `dungeon_band`, `dungeon_name`) name the last one, the end of the region (the citadel).
var dungeons: Array[DungeonDef] = []
## The second floor under the region's (last) dungeon, open from Hard up (step 427, UnderTrip): its key is "below". null: not built yet.
var lower: DungeonDef
## The two armor families this region's drops lean to once the later families are open (ArmorPool, step 510).
var armor: Array = []
## The bot's saved player for a direct start in this region (`tests/fixtures/<key>_entry.json`).
func entry_fixture() -> String:
	return "res://tests/fixtures/%s_entry.json" % key


static var _all: Array[RegionDef] = []


static func all() -> Array[RegionDef]:
	if _all.is_empty():
		_all.append(saltmere())
		_all.append(gloamfen())
		_all.append(aetherworks())
		_all.append(skyreach())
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
	d.armor = ["Siege Board", "Scout Board"]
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
	d.lower = _dungeon("below", SunkenBelfry.NAME, d.dungeon_band, SunkenBelfry.ID, &"", [], "")
	d.lower.dungeon_script = SunkenBelfry
	d.siege = {"waves": GateSiege.WAVES, "lanes": 3, "phase_elites": GateSiege.PHASE_ELITE,
		"heart": &"rotbloom"}
	return d


## Whether the portal opens this region for this progress (old saves: no record, so still shut).
func is_open(p: PlayerProgress) -> bool:
	return unlock_after == &"" or (p != null and p.dungeon_records.has(unlock_after))


## Open, and you have not been there yet (step 550): the camp's portal glows in `new_glow` and its row says NEW. Only a region
## with a `seen_flag` asks for it; a save from before the flag that has begun the region's story has been.
func is_new(p: PlayerProgress) -> bool:
	return seen_flag != &"" and p != null and is_open(p) and not p.quests_done.has(seen_flag) \
		and not QuestLog.begun(p, unlock_after)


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


## The sound map as heard with `dungeon_key` loaded: that dungeon's own area, if it has one, stands in for "dungeon".
func sound_for(dungeon_key: String) -> Dictionary:
	if not sound.has(dungeon_key):
		return sound
	var out := sound.duplicate()
	out["dungeon"] = sound[dungeon_key]
	return out


## One of this region's several dungeons by `--at` key (`sun`, `moon`, `star`, `citadel`); null if none.
func dungeon(k: String) -> DungeonDef:
	if lower != null and k == lower.key:
		return lower
	for dd in dungeons:
		if dd.key == k:
			return dd
	return null


## A multi-dungeon region's dungeon band as a mode meets it (the region's `level_bonus` lifts every one).
func dungeon_band_for_key(k: String, m: Enums.Mode) -> Vector2i:
	var dd := dungeon(k)
	return _raised(dd.band, m) if dd != null else dungeon_band_for(m)


func event_recipe(kind: StringName) -> String:
	return recipes.get("events", {})[kind]


## Region 2: Gloamfen and Blightroot Hollow (docs/PLAN-region2.md). Listed in the Realm
## Portal; the bot also reaches it with `--region gloamfen`.
static func gloamfen() -> RegionDef:
	var d := RegionDef.new()
	d.id = GloamfenField.ID
	d.armor = ["Gloam Shroud", "Catalyst Board"]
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
	d.lower = _dungeon("below", WetherBarrow.NAME, d.dungeon_band, WetherBarrow.ID, &"", [], "")
	d.lower.dungeon_script = WetherBarrow
	d.look = GloamfenField.LOOK
	d.sound = {"field": &"fen", "dungeon": &"hollow"}
	d.unlock_after = DrownedSpire.ID
	d.unlock_text = "Defeat the Spire Leviathan to open the way."
	d.seen_flag = GloamfenField.SEEN
	d.new_glow = Color(0.5, 0.86, 0.34)   # its glowcaps, and the light at the foot of the dead tree
	d.listed = true
	return d


## Region 3: the Aetherworks Grounds and the Crucible (docs/PLAN-region3.md, row R3-01). Listed on the
## Realm Portal since R3-12 (step 232), shut until the Hollow's clear; the bot reaches it with
## `--region aetherworks`. The field is the real Grounds (R3-08, step 226; relays, alarm and terminals come with
## R3-09, the siege with R3-10), the dungeon is the Crucible (R3-13, step 233) and the siege slot R3-10.
static func aetherworks() -> RegionDef:
	var d := RegionDef.new()
	d.id = AetherworksField.ID
	d.armor = ["Storm Harness", "Longsight Board"]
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
	d.sound = {"field": &"grounds", "dungeon": &"crucible"}
	d.unlock_after = BlightrootHollow.ID
	d.unlock_text = "Defeat the Hollow's boss to open the way."
	d.listed = true
	d.lower = _dungeon("below", StrikeFloor.NAME, d.dungeon_band, StrikeFloor.ID, &"", [], "")
	d.lower.dungeon_script = StrikeFloor
	return d


## Region 4: the Skyreach Isles, three Royal sanctums and the Orrery Citadel (docs/PLAN-region4.md, row R4-01,
## step 302). Unlisted until its last step; the bot reaches it with `--region skyreach`. The field is a
## placeholder until R4-13 and the dungeons' scripts are null until R4-15..21; `dungeons` holds the four and
## the single-dungeon fields name the citadel, so TestArena's "dungeon not built yet" path covers it.
static func skyreach() -> RegionDef:
	var d := RegionDef.new()
	d.id = SkyreachField.ID
	d.armor = ["Bloodrust Cage", "Sage Board"]
	d.key = SkyreachField.KEY
	d.name = SkyreachField.NAME
	d.desc = "Islands of the old sky, where the shards fall from. Three sanctums guard the Orrery Citadel."
	d.gate_stone = SkyreachField.WAYSTONE_ID
	d.gate_name = "the Dawn Sanctum's gate"
	d.field_script = SkyreachField
	d.dungeon_script = null
	d.field_band = SkyreachField.FIELD_BAND
	d.dungeon_band = SkyreachField.CITADEL_BAND
	d.level_bonus = Tuning.SKYREACH_LEVEL_BONUS
	d.dungeon_name = "The Orrery Citadel"
	d.records_id = SkyreachField.CITADEL_ID
	d.mode_key = SkyreachField.CITADEL_ID
	d.siege_flag = &""   # no siege in region 4 (the sanctums are the gate; plan D7)
	d.recipes = Encounter.recipe_set("skyreach")
	# Step 349: the Skyreach is lit by night (WorldLook.NIGHT_*): a silver moon over the starry deep (the owner's pick).
	d.look = {"night": true}
	d.sound = {"field": &"isles", "dungeon": &"citadel", "sun": &"sanctum", "moon": &"sanctum", "star": &"sanctum"}
	d.unlock_after = AetherworksField.CRUCIBLE_ID
	d.unlock_text = "Clear the Crucible to open the way."
	d.listed = true   # step 332 (R4-14): on the Realm Portal, shut until the Crucible's clear
	d.dungeons = [
		_dungeon("sun", "Dawn Sanctum", SkyreachField.DAWN_BAND, SkyreachField.DAWN_ID, SkyreachField.SEAL_DAWN,
			[SkyreachField.TRIAL_FLAG], "The sanctum's door is sealed. The Starhook trial comes first."),
		_dungeon("moon", "Moonwell Sanctum", SkyreachField.MOONWELL_BAND, SkyreachField.MOONWELL_ID,
			SkyreachField.SEAL_MOONWELL, [SkyreachField.SEAL_DAWN], "Win the Sunlens in the Dawn Sanctum first."),
		_dungeon("star", "Starfall Sanctum", SkyreachField.STARFALL_BAND, SkyreachField.STARFALL_ID,
			SkyreachField.SEAL_STARFALL, [SkyreachField.SEAL_DAWN], "Win the Sunlens in the Dawn Sanctum first."),
		_dungeon("citadel", "The Orrery Citadel", SkyreachField.CITADEL_BAND, SkyreachField.CITADEL_ID, &"",
			[SkyreachField.SEAL_DAWN, SkyreachField.SEAL_MOONWELL, SkyreachField.SEAL_STARFALL],
			"The door holds three Royal seals. Bring them all."),
	]
	d.dungeon("sun").dungeon_script = DawnSanctum   # step 322 (R4-15); the others join as their rows land
	d.dungeon("moon").dungeon_script = MoonwellSanctum   # step 323 (R4-17)
	d.dungeon("star").dungeon_script = StarfallSanctum
	d.dungeon("citadel").dungeon_script = OrreryCitadel   # step 333 (R4-21)
	d.lower = _dungeon("below", Nadir.NAME, d.dungeon_band, Nadir.ID, &"", [], "")
	d.lower.dungeon_script = Nadir
	return d


static func _dungeon(k: String, nm: String, band: Vector2i, rid: StringName, seal: StringName, req: Array[StringName],
		shut: String) -> DungeonDef:
	var dd := DungeonDef.new()
	dd.key = k
	dd.name = nm
	dd.band = band
	dd.records_id = rid
	dd.mode_key = rid
	dd.seal_flag = seal
	dd.requires = req
	dd.shut_text = shut
	return dd
