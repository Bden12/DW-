class_name AetherworksField
extends FieldArea
## Region 3's field, the Aetherworks Grounds (docs/PLAN-region3.md; row R3-01 is only the framework).
## This is a PLACEHOLDER: a small bare yard with the portal home (C), the Crucible's gate stone (w)
## and the gate door (E), so the region loads, the bot's `--region aetherworks` starts and the portal
## list, saves and bands can be tested. R3-08 replaces the map, theme, packs, courses, the Field Office
## and the Lockdown Siege (R3-10) with the real Grounds. The Crucible itself (dungeon_script) is R3-13.

const ID := &"aetherworks"
const NAME := "Aetherworks Grounds"
const KEY := "aetherworks"
const WAYSTONE_ID := &"waystone_crucible_gate"
## The dungeon this region leads to (R3-13): its records / mode_unlocked id and its name.
const CRUCIBLE_ID := &"crucible"
const CRUCIBLE_NAME := "The Crucible"
## Base bands; Tuning.AETHERWORKS_LEVEL_BONUS lifts them (Normal: Grounds 38-43, Crucible 38-52).
const FIELD_BAND := Vector2i(30, 35)
const CRUCIBLE_BAND := Vector2i(30, 44)
const SIEGE_FLAG := &"siege_aetherworks"
const GATE_SHUT := "The Crucible's door is sealed. The Lockdown must be broken first."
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
## A fixed placeholder palette (R3-08 draws the real one from the PLAN's palette table).
const THEME := {
	"grass": Color(0.2, 0.26, 0.16), "dry": Color(0.27, 0.28, 0.2), "earth": Color(0.2, 0.2, 0.17),
	"sand": Color(0.3, 0.31, 0.27), "shore_grass": Color(0.2, 0.25, 0.16),
	"rock": Color(0.3, 0.32, 0.31), "strata": Color(0.22, 0.24, 0.24), "cliff_grass": Color(0.18, 0.24, 0.14),
	"water_deep": Color(0.06, 0.09, 0.1), "water_shallow": Color(0.15, 0.22, 0.2), "riverbed": Color(0.05, 0.06, 0.06),
	"wood": Color(0.25, 0.25, 0.22), "bark": Color(0.2, 0.2, 0.18),
	"leaves": [Color(0.2, 0.26, 0.15), Color(0.24, 0.28, 0.16), Color(0.18, 0.22, 0.13)],
	"tuft": Color(0.22, 0.27, 0.15), "reeds": Color(0.3, 0.32, 0.2),
	"flowers": [Color(0.7, 0.85, 0.8)],
	"ruin": Color(0.3, 0.33, 0.32), "vein": Color(0.5, 0.8, 0.75),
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
	waystone.display_name = "Waystone: Crucible Gate"
	waystone.position = layout.center_v(layout.find("w")[0])
	add_child(waystone)
	waystone.attuned.connect(func(s, p): waystone_attuned.emit(s, p))
	waystone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	var e := layout.center_v(layout.find("E")[0])
	gate_door = DungeonDoor.new()
	gate_door.action_text = "enter the Crucible"
	gate_door.title = CRUCIBLE_NAME
	gate_door.position = e + Vector3(0, 0, -0.6)
	gate_door.depth = 1.7
	add_child(gate_door)
	gate_door.set_lock(GATE_SHUT)
	_keep.append(e)


func hunt_kinds() -> Array:
	return ["Gristlehop"]


func return_point() -> Vector3:
	return layout.center_v(layout.find("E")[0]) + Vector3(0, 0.1, 4.5)


## The bot's route: the gate stone, nothing else yet (R3-08 writes the real one).
func route() -> Array:
	return [{"at": layout.center_v(layout.find("w")[0]) + Vector3(0, 0, 1.6), "action": "waystone"}]
