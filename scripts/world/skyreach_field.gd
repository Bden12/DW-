class_name SkyreachField
extends FieldArea
## Region 4's field, the Skyreach Isles (docs/PLAN-region4.md row R4-01, step 302): a PLACEHOLDER yard until
## R4-13 builds the hub isle, the Starhook trial and the three sanctum isles. It carries the region's
## constants (ids, names, bands, the sanctums and the citadel's DungeonDefs live in RegionDef.skyreach).

const ID := &"skyreach"
const NAME := "Skyreach Isles"
const KEY := "skyreach"
const WAYSTONE_ID := &"waystone_skyreach_hub"
## Saved ids (never renamed): records / mode_unlocked ids and the Royal seals (quests_done flags).
const DAWN_ID := &"dawn_sanctum"
const MOONWELL_ID := &"moonwell_sanctum"
const STARFALL_ID := &"starfall_sanctum"
const CITADEL_ID := &"orrery_citadel"
const SEAL_DAWN := &"seal_dawn"
const SEAL_MOONWELL := &"seal_moonwell"
const SEAL_STARFALL := &"seal_starfall"
## Set by R4-13's Starhook trial; opens the Dawn Sanctum.
const TRIAL_FLAG := &"starhook_trial"
## Base bands; Tuning.SKYREACH_LEVEL_BONUS lifts them (Normal: field 54-58, Dawn 55-60, Moonwell and
## Starfall 58-63, the Citadel 62-68; R4-27's balance pass sets them from the measured arrival level).
const FIELD_BAND := Vector2i(34, 38)
const DAWN_BAND := Vector2i(35, 40)
const MOONWELL_BAND := Vector2i(38, 43)
const STARFALL_BAND := Vector2i(38, 43)
const CITADEL_BAND := Vector2i(42, 48)
const MAP := [
	"#######################",
	"#.....................#",
	"#.........E...........#",
	"#.....................#",
	"#.....................#",
	"#.........w...........#",
	"#.....................#",
	"#.....................#",
	"#.........,...........#",
	"#.........,...........#",
	"#.........C...........#",
	"#######################",
]
const ORIGIN_COL := 11
const TOP_Z := 700.0
const THEME := {
	"grass": Color(0.24, 0.3, 0.2), "dry": Color(0.3, 0.31, 0.24), "earth": Color(0.22, 0.21, 0.19),
	"sand": Color(0.34, 0.34, 0.3), "shore_grass": Color(0.24, 0.3, 0.2),
	"rock": Color(0.36, 0.37, 0.4), "strata": Color(0.26, 0.27, 0.3), "cliff_grass": Color(0.2, 0.27, 0.17),
	"water_deep": Color(0.07, 0.1, 0.16), "water_shallow": Color(0.16, 0.22, 0.28), "riverbed": Color(0.06, 0.07, 0.09),
	"wood": Color(0.28, 0.26, 0.23), "bark": Color(0.22, 0.2, 0.18),
	"leaves": [Color(0.22, 0.3, 0.18), Color(0.26, 0.32, 0.2), Color(0.2, 0.26, 0.16)],
	"tuft": Color(0.25, 0.31, 0.19), "reeds": Color(0.32, 0.34, 0.22),
	"flowers": [Color(0.85, 0.85, 0.7)],
	"ruin": Color(0.4, 0.4, 0.42), "vein": Color(0.7, 0.8, 0.95),
	"cliff_tree_share": 0.2, "trees": FieldKit.SWAMP_TREES,
}


func _init() -> void:
	theme = THEME


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


func _populate() -> void:
	waystone = Waystone.new()
	waystone.stone_id = WAYSTONE_ID
	waystone.display_name = "Waystone: Skyreach Hub"
	waystone.position = layout.center_v(layout.find("w")[0])
	add_child(waystone)
	waystone.attuned.connect(func(s, p): waystone_attuned.emit(s, p))
	waystone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	var e := layout.center_v(layout.find("E")[0])
	gate_door = DungeonDoor.new()
	gate_door.action_text = "enter the Dawn Sanctum"
	gate_door.title = "Dawn Sanctum"
	gate_door.position = e + Vector3(0, 0, -0.6)
	gate_door.depth = 1.7
	add_child(gate_door)
	gate_door.set_lock("The sanctum's door is sealed. The Starhook trial comes first.")
	_keep.append(e)


func hunt_kinds() -> Array:
	return ["Gristlehop"]


func return_point() -> Vector3:
	return layout.center_v(layout.find("E")[0]) + Vector3(0, 0.1, 4.5)


func route() -> Array:
	return [{"at": layout.center_v(layout.find("w")[0]) + Vector3(0, 0, 1.6), "action": "waystone"}]
