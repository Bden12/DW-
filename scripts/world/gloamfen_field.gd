class_name GloamfenField
extends FieldArea
## Region 2's field, Gloamfen (docs/PLAN-region2.md, row 129). STEP 131 STUB: a tiny valley that
## stands only so the bot's direct start (`check.sh --region gloamfen`) has a place to spawn; the
## real map (Stilthome, the three spokes, jump courses, idols, causeway) replaces it in row 129.

const ID := &"gloamfen"
const NAME := "Gloamfen"
const WAYSTONE_ID := &"waystone_hollow_gate"
const MAP := [
	"#######E#######",
	"#.............#",
	"#......w......#",
	"#.............#",
	"#......p......#",
	"#.............#",
	"#......N......#",
	"#......,......#",
	"#.....#C#.....#",
]
const ORIGIN_COL := 7
const TOP_Z := 315.0
const GATE_SHUT := "The Hollow's gate is sealed. The Blight Siege is not built yet."
const THEME := {
	"grass": Color(0.2, 0.3, 0.16), "dry": Color(0.36, 0.38, 0.2), "earth": Color(0.3, 0.26, 0.2),
	"sand": Color(0.38, 0.4, 0.3), "shore_grass": Color(0.26, 0.34, 0.2),
	"rock": Color(0.34, 0.34, 0.32), "strata": Color(0.27, 0.27, 0.27), "cliff_grass": Color(0.2, 0.3, 0.16),
	"water_deep": Color(0.06, 0.08, 0.1), "water_shallow": Color(0.12, 0.2, 0.18), "riverbed": Color(0.08, 0.09, 0.08),
	"wood": Color(0.3, 0.25, 0.18), "bark": Color(0.22, 0.18, 0.14),
	"leaves": [Color(0.2, 0.3, 0.18), Color(0.26, 0.34, 0.2)],
	"tuft": Color(0.3, 0.42, 0.2), "reeds": Color(0.4, 0.44, 0.26),
	"flowers": [Color(0.9, 0.9, 0.8), Color(0.7, 0.8, 0.5)],
	"ruin": Color(0.32, 0.34, 0.33), "vein": Color(0.3, 0.65, 1.0),
	"cliff_tree_share": 0.3,
}


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


func _init() -> void:
	theme = THEME


static func make_layout() -> TileLayout:
	return TileLayout.new(MAP, ORIGIN_COL, TOP_Z + (MAP.size() - 1) * TileLayout.CELL, "")


func _populate() -> void:
	for cell in layout.find("p"):
		_pack_recipe(layout.center_v(cell), "fen_skirmish")
	_npc(layout.center_v(layout.find("N")[0]) + Vector3(0.5, 0, 0), "Scout", Color(0.4, 0.5, 0.35),
		["Scout: Gloamfen is still being surveyed."], &"scout")
	waystone = Waystone.new()
	waystone.stone_id = WAYSTONE_ID
	waystone.display_name = "Waystone: Hollow Gate"
	waystone.position = layout.center_v(layout.find("w")[0])
	add_child(waystone)
	waystone.attuned.connect(func(s, p): waystone_attuned.emit(s, p))
	waystone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	_gate()


func _gate() -> void:
	var e := layout.center_v(layout.find("E")[0])
	gate_door = DungeonDoor.new()
	gate_door.action_text = "enter Blightroot Hollow"
	gate_door.title = "Blightroot Hollow"
	gate_door.frame_color = THEME.ruin
	gate_door.position = e + Vector3(0, 0, -0.6)
	gate_door.depth = 1.7
	add_child(gate_door)
	gate_door.set_lock(GATE_SHUT)
	_keep.append(e)


func return_point() -> Vector3:
	return layout.center_v(layout.find("E")[0]) + Vector3(0, 0.1, 4.5)


func route() -> Array:
	var l := layout
	return [
		{"at": l.center_v(l.find("N")[0]) + Vector3(-1.2, 0, 0.6), "action": "talk"},
		{"at": l.center_v(l.find("p")[0]), "action": "pack"},
		{"at": waystone.position + Vector3(0, 0, 2.2), "action": "waystone"},
		{"at": l.center_v(l.find("E")[0]), "action": "gate"},
	]
