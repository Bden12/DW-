class_name SkyreachField
extends FieldArea
## Region 4's field, the Skyreach Isles (docs/PLAN-region4.md row R4-13, step 321). Islands in a cloud sea: the
## arrival isle (portal home, landing stone, the Celestial) -> the hub (waystone, the citadel's gate and the orrery) ->
## the Starhook trial to the west (altar, zip, chain, pull, guard pack) -> three sanctum spokes. Each spoke is a
## launch isle on foot and a Starhook chain to the sanctum isle and its DungeonDoor. Dawn is open first; the Moon
## and Star bridges lie under veils of shadow only the Sunlens fades. Four side isles hold secrets (two need the
## Sunlens). The map is written by tools/skyreach_map.py (it patches the MAP and DATA blocks below).
## Cloud gaps and updrafts are R4-12's StarHazard: one gap hazard covers the whole cloud sea, and the field tells it
## where you last stood on ground, so a fall returns you there for 8% max HP (plan decision D10).

signal citadel_ready   # step 673: the third seal is home and the citadel has not opened before your eyes yet; repeats until it has
signal door_used(key: String, player: PlayerController)
signal trial_won(player: PlayerController)
@warning_ignore("unused_signal")
signal mural_read(entry: Dictionary)   # step 346: a star mural was read (SkyMurals)

const ID := &"skyreach"
const NAME := "Skyreach Isles"
const KEY := "skyreach"
const WAYSTONE_ID := &"waystone_skyreach_hub"
const LANDING_STONE_ID := &"waystone_skyreach_landing"
## Saved ids (never renamed): records / mode_unlocked ids and the Royal seals (quests_done flags).
const DAWN_ID := &"dawn_sanctum"
const MOONWELL_ID := &"moonwell_sanctum"
const STARFALL_ID := &"starfall_sanctum"
const CITADEL_ID := &"orrery_citadel"
const SEAL_DAWN := &"seal_dawn"
const SEAL_MOONWELL := &"seal_moonwell"
const SEAL_STARFALL := &"seal_starfall"
## Set by the Starhook trial (the star latch's pull); opens the Dawn Sanctum.
const TRIAL_FLAG := &"starhook_trial"
## Step 356 (playtest 4, R1): set the first time the Dawn Sanctum's door is used; ends the star trail and its goal.
const DAWN_REACHED := &"dawn_reached"
## Step 673: the citadel has opened (its film has played, where films play); it is on the map from then on.
const CITADEL_OPENED := &"citadel_opened"
## The star trail (StarTrail), in cell units: across the trial isle from its gate, over the bridge, through the hub
## (stepping round the waystone on the road) and up Dawn's spoke to the foot of its hook chain (HOOKS.dawn.from).
const TRAIL := [Vector2(21, 38), Vector2(24, 39.4), Vector2(27, 40), Vector2(32, 40), Vector2(36, 40),
	Vector2(39, 38), Vector2(41, 35.5), Vector2(41, 30.5), Vector2(40, 29.4), Vector2(40, 15.4)]
const TRAIL_STEP := 1.25   # cells between glyphs
## Base bands; Tuning.SKYREACH_LEVEL_BONUS lifts them (Normal: field 54-58, Dawn 55-60, Moonwell and
## Starfall 58-63, the Citadel 62-68; R4-27's balance pass sets them from the measured arrival level).
const FIELD_BAND := Vector2i(34, 38)
const DAWN_BAND := Vector2i(35, 40)
const MOONWELL_BAND := Vector2i(38, 43)
const STARFALL_BAND := Vector2i(38, 43)
const CITADEL_BAND := Vector2i(42, 48)
# --- MAP BEGIN (tools/skyreach_map.py --write)
const MAP := [
	"################################################################################",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvEvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.........vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.............vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.............vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.......p..$....vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.............vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.............vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvGvvvvvvvvvvvvv.........vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvv.......vvvvvvvvvvvvvv.vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvv...........vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvv...........vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvv....$.p......vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvv...........vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvv...........vvvvvvvvvvvv.vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvv.......vvvvvvvvvvv.......vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvv.vvvvvvvvvvvvv..e......vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.........vvvvvvvvvvvvvvvFvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.....p.....vvvvvvvvvvv.......vvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.....ag..vvvvvvvvvv...........vvvvvvvvvvvvv#",
	"#vvvvvvvv.vvvvvvvvvvvvvvvvvvvvvvvvvv.........vvvvvvvvvv...........vvvvvvvvvvvvv#",
	"#vvvvvv.....vvvvvvvvvvvvvvvvvvvvvvvvv.......vvvvvvvvvv......p......vvvvvvvvvvvv#",
	"#vvvvv.......vvvvvvvvvvvvvvvvvvvvvvvvvvv.vvvvvvvvvvvvvv...........vvvvvvvvvvvvv#",
	"#vvvv....$....vvvvvvvvvvvvvvvvvvvvvvvvvv=vvvvvvvvvvvvvv.....$.....vvvvvvvvvvvvv#",
	"#vvvvv.......vvvvvvvvv.vvvvvvvvvvvvvvvvv=vvvvvvvvvvvvvvvv.......vvvvvvvvvvvvvvv#",
	"#vvvvvv.....vvvvvvv.......vvvvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvv.vvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvv.vvvvvvvv.........vvvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvv.........vvvvvvvvvvvvv=vvvvvvvvvvvv.vvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvv.....p.....vvvvvvvvvvvv.vvvvvvvvvv.....vvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvvvvvvvvvv.........vvvvvvvvv....,..O.vvvvv..g.$..vvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvv.vvvvvvv....e....=======......e......====.....vvvv.vvvvvvvvvvvvvvvvvv#",
	"#vvvvvv.......vvvvv.......vvvvvvv.......,.......vvvvv.vvv.......vvvvvvvvvvvvvvv#",
	"#vvvvv.........vvvvvvv.vvvvvvvvv....e...w........vvvvvvv.e.......vvvvvvvvvvvvvv#",
	"#vvvv...........vvvvvvvvvvvvvvvv........,........vvvvvvv.........vvvvvvvvvvvvvv#",
	"#vvvv...........vvvvvvvvvvvvvvvv........,...e....vvvvvvv.........vvvvvvvvvvvvvv#",
	"#vvv......p...g..vvvvvvv.vvvvvv..$......,.........=====.....p.g...vvvvvvvvvvvvv#",
	"#vvvv...........vvvvvv.....vvvvv........,........vvvvvvv.........vvvvvvvvvvvvvv#",
	"#vvvv...........=====.......vvvv....p...,........vvvvvvv.........vvvvvvvvvvvvvv#",
	"#vvvvv.........vvvvvv.......vvvv........,........vvvvvvv.........vvvvvvvvvvvvvv#",
	"#vvvvvv...e...vvvvvv.........====.g.....,..g.e..vvvvvvvvv.......vvvvvvvvvvvvvvv#",
	"#vvvvvvvvv.vvvvvvvvvv...u...vvvvvv......z......vvvvvvvvvvvvv.vvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvv=vvvvvvvvvv.......vvvvvvvv....,....vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvv=vvvvvvvvvvv.....vvvvvvvvvvvvv,vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvv=vvvvvvvvvvvvv.vvvvvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvvvv.vvvvvvvvvvvvv.vvvvvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvvv.....vvvvvvvvv.....vvvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvv.......vvvvvvv.......vvvvvvvvvvvv=vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvv....g....vvvvv.........vvvvvvvvvvv,vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"#vvvvvv.......vvvvvvv....$..vvvvvvvv....,....vvvvvvvvvvvvv.vvvvvvvvvvvvvv.vvvvv#",
	"#vvvvvvv.....vvvvvvvvv.....vvvvvvv......,......vvvvvvvv.......vvvvvvvvv.....vvv#",
	"#vvvvvvvvv.vvvvvvvvvvvvv.vvvvvvvvv......,......vvvvvvv.........vvvvvvv.......vv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.h.$...,.....g.=====....ep.....vvvvv....$.g..v#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv......,...N..vvvvvvv......$..vvvvvvv.......vv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv......,......vvvvvvvv.......vvvvvvvvv.....vvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv....C....vvvvvvvvvvvvv.vvvvvvvvvvvvvv.vvvvv#",
	"#vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv.vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv#",
	"################################################################################",
]
# --- MAP END
# --- DATA BEGIN (tools/skyreach_map.py --write)
## Hook links: {from: where you stand, anchors: star anchors in order (cell units, integer = a cell centre),
## land: where you end up}. The same anchor shared by two links is one node.
const HOOKS := {
	"zip": {"from": Vector2(24, 44.4), "anchors": [Vector2(24, 46.6)], "land": Vector2(24, 47.2)},
	"chain": {"from": Vector2(19.6, 50), "anchors": [Vector2(17.5, 50), Vector2(15.4, 50), Vector2(13.0, 50)], "land": Vector2(12.5, 50)},
	"dawn": {"from": Vector2(40, 14.6), "anchors": [Vector2(40, 12.0), Vector2(40, 9.8)], "land": Vector2(40, 9.2)},
	"moon": {"from": Vector2(60, 30.6), "anchors": [Vector2(60, 28.4), Vector2(60, 25.8)], "land": Vector2(60, 25.2)},
	"star": {"from": Vector2(22, 24.6), "anchors": [Vector2(22, 22.2), Vector2(22, 19.6), Vector2(22, 17.0)], "land": Vector2(22, 16.5)},
	"dawnback": {"from": Vector2(40, 10.4), "anchors": [Vector2(40, 12.0), Vector2(41.4, 13.6), Vector2(40, 15.0)], "land": Vector2(40, 15.6)},
	"moonback": {"from": Vector2(60, 26.4), "anchors": [Vector2(60, 28.4), Vector2(61.4, 30.0), Vector2(60, 31.0)], "land": Vector2(60, 31.6)},
	"starback": {"from": Vector2(22, 17.4), "anchors": [Vector2(22, 19.6), Vector2(22, 22.2), Vector2(23.4, 23.8), Vector2(22, 25.0)], "land": Vector2(22, 25.6)},
	"eddy": {"from": Vector2(63.4, 54), "anchors": [Vector2(65.6, 54), Vector2(67.8, 54), Vector2(69.6, 54)], "land": Vector2(70.2, 54)},
	"eddyback": {"from": Vector2(68.6, 54), "anchors": [Vector2(67.8, 54), Vector2(65.6, 54), Vector2(63.2, 54)], "land": Vector2(62.6, 54)},
	"roost": {"from": Vector2(12.2, 25.0), "anchors": [Vector2(14.4, 25.8), Vector2(16.6, 27.2), Vector2(18.6, 28.4)], "land": Vector2(19.2, 28.8)},
	"roostback": {"from": Vector2(17.6, 28.0), "anchors": [Vector2(16.6, 27.2), Vector2(14.4, 25.8), Vector2(12.0, 25.0)], "land": Vector2(11.4, 25.0)},
}
const HIDDEN_ANCHORS := [Vector2(14.4, 25.8), Vector2(16.6, 27.2)]
const UPDRAFTS := [Vector2(72, 56), Vector2(56, 52), Vector2(45, 32), Vector2(13, 38)]
const VEIL_CELLS := {&"moon": [Vector2i(51, 36), Vector2i(52, 36)], &"star": [Vector2i(30, 31), Vector2i(31, 31)]}
const GATE_CELLS := [Vector2i(17, 38), Vector2i(18, 38)]
const GLASS_CELLS := [Vector2i(49, 31)]
# --- DATA END
const ORIGIN_COL := 40
## The Star Stair (step 572): the landing isle's north-west corner, off the track.
const ORDEAL_CELL := Vector2i(36, 52)
const TOP_Z := 700.0
const ANCHOR_LIFT := 3.0   # the anchor's height over the ground: the hook hangs you 1.6 m below it
## Step 358: the citadel's door "O" stands on the hub's north rim under the orrery, on foot; three Royal seals open it.
const SANCTUM_CELLS := {"sun": "E", "moon": "F", "star": "G", "citadel": "O"}
## Recipe by pack cell (col, row): the order a typical route meets them (Encounter.SETS.skyreach).
const PACK_AT := {
	Vector2i(58, 54): "sky_swarm",        # Lantern Reach
	Vector2i(36, 38): "sky_skirmish",     # the hub
	Vector2i(10, 36): "sky_guard",        # the trial courtyard (it guards the star latch)
	Vector2i(40, 19): "sky_crossfire",    # Dawn's launch isle
	Vector2i(40, 6): "sky_kill_zone",     # the Dawn isle
	Vector2i(60, 36): "sky_warband",      # Moonwell's launch isle (behind the veil)
	Vector2i(60, 22): "sky_guard",        # the Moonwell isle
	Vector2i(22, 29): "sky_skirmish",     # Starfall's launch isle (behind the veil)
	Vector2i(22, 13): "sky_crossfire",    # the Starfall isle
}
const TRIP_CELL := Vector2i(40, 41)       # the hub's south road: something comes out of the clouds
const DROP_CELL := Vector2i(41, 20)       # Dawn's launch isle: a drop-in ambush
const ALTAR_CELL := Vector2i(24, 41)
const LATCH_CELL := Vector2(10.0, 29.0)  # over the gap north of the courtyard (cell units)
const GUARD_CELL := Vector2i(10, 36)
## The celestial palette (step 349): pale silver-sage high turf with gold patches, a road of white star-dust
## stone, SkyKit's white and grey-white strata, silver tufts, gold and blue-white star flowers, star-glass trees.
const THEME := {
	"grass": Color(0.36, 0.46, 0.43), "dry": Color(0.74, 0.62, 0.36), "earth": Color(0.8, 0.77, 0.7),
	"sand": Color(0.86, 0.82, 0.7), "shore_grass": Color(0.36, 0.46, 0.43),
	"rock": SkyKit.STONE, "strata": SkyKit.STONE_SHADE, "cliff_grass": Color(0.38, 0.48, 0.45),
	"water_deep": Color(0.07, 0.1, 0.16), "water_shallow": Color(0.16, 0.22, 0.28), "riverbed": Color(0.06, 0.07, 0.09),
	"wood": SkyKit.STONE, "bark": SkyKit.TRUNK,
	"leaves": [Color(0.95, 0.9, 0.72), Color(0.88, 0.9, 0.96), Color(1.0, 0.86, 0.58)],
	"tuft": Color(0.46, 0.57, 0.52), "reeds": Color(0.72, 0.74, 0.62),
	"flowers": [Color(1.0, 0.95, 0.8), Color(1.0, 0.84, 0.5), Color(0.8, 0.9, 1.0)],
	"ruin": SkyKit.STONE, "vein": SkyKit.VEIN,
	"cliff_tree_share": 0.0, "trees": FieldKit.SWAMP_TREES,
}

## The richer look (step 656, PLAN-environments section 15), for moonlight: relief on turf and stone, a road of fitted star-stone,
## silver feather grass and star flowers in drifts, ragged isle edges, trees of star-glass leaves.
const RICH := {
	"relief": Rect2(-240.0, TOP_Z - 60.0, 480.0, 420.0), "stone_tone": 1.5, "flags": 1.0, "drift_tries": 44,
	"rim_out": 0.4,     # you can walk off an isle, so its ledge may only just stick out past the ground that holds you
	"moor": {&"starbloom": [Color(0.42, 0.52, 0.5), Color(1.0, 0.93, 0.72)], &"sedge": [Color(0.44, 0.54, 0.54), Color(0.86, 0.84, 0.72)]},
	"tall": {&"drygrass": [Color(0.55, 0.62, 0.6), Color(0.95, 0.88, 0.68)]},
	"fights": "paze$MPSw1234NuhCEFGO",
}

## The one gap hazard over the whole cloud sea: R4-12's rules, with the field telling it where you last stood.
class SkyGap extends StarHazard:
	func _build() -> void:
		_built = true   # no decal over the whole map: the cloud sea itself is the picture

	func note_safe(id: int, at: Vector3) -> void:
		_safe[id] = at

var sanctum_doors: Dictionary = {}     # key ("sun", "moon", "star", "citadel") -> DungeonDoor
var veils: Dictionary = {}             # &"moon" / &"star" -> ShadowVeil
var glass: Thornglass
var altar: StarhookAltar
var latch: PullLatch
var trial_gate: StaticBody3D
var anchors: Array[StarAnchor] = []
var hook_anchors: Dictionary = {}      # link name -> Array[StarAnchor]
var gap: SkyGap
var updrafts: Array[StarHazard] = []
var landing_stone: Waystone
var progress: PlayerProgress
var trial_done := false
var trail: StarTrail
var celestial: Npc
var gate: CitadelGate
var _shut := {}                        # Vector2i -> true: a bridge cell shut by a veil, the glass or the trial gate
var _wards := {}                       # &"moon" / &"star" / &"trial" / &"glass" -> Node3D: the shut gate's wings (step 379)
var _door_t := 0.0


func _init() -> void:
	theme = THEME.duplicate()
	if rich_look:
		theme.merge(RICH, true)
		batch_square = 55.0


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


## Cells that stop the player and the nav: rock, deep water, trees and the open cloud sea (v).
func is_blocked_char(ch: String) -> bool:
	return "#~Tv".contains(ch)


func walkable(c: int, r: int) -> bool:
	if _shut.has(Vector2i(c, r)):
		return false
	return not is_blocked_char(layout.at(c, r))


## A point in cell units (integer = a cell centre) as a world position at height `y`.
func at_cell(p: Vector2, y: float = 0.0) -> Vector3:
	return Vector3((p.x - origin_col()) * TileLayout.CELL, y, bottom_z() + (p.y - (MAP.size() - 1)) * TileLayout.CELL)


## No cliff walls round an isle: the cloud sea is open air (you can walk off, and the gap hazard brings you back).
func _build_chasms() -> void:
	for r in layout.height:
		for c in layout.width:
			if layout.at(c, r) == "v":
				_count("chasm")


## The isles float: the gaps between them are open sky, not ravines.
func _chasm_floor() -> bool:
	return false


func _grass_ok(at: Vector3) -> bool:
	var c := layout.cell_of(at)
	return not "=".contains(layout.at(c.x, c.y))


# --- Building ---------------------------------------------------------------------------------

## No plant hangs over an isle's edge, or stands in an updraft (step 656).
func _drift_ok(at: Vector3) -> bool:
	for d in [Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0), Vector3(0, 0, 0.6), Vector3(0, 0, -0.6)]:
		var c := layout.cell_of(at + d)
		if layout.at(c.x, c.y) == "v":
			return false
	for u in UPDRAFTS:
		var p := at_cell(u)
		if Vector2(p.x - at.x, p.z - at.z).length() < 3.0:
			return false
	return _grass_ok(at)


## The hook's anchors and landings stay in plain sight.
func _tall_ok(at: Vector3) -> bool:
	return _hook_line_dist(at) >= HOOK_CLEAR + 1.0


func _populate() -> void:
	for cell in VEIL_CELLS.get(&"moon", []) + VEIL_CELLS.get(&"star", []) + GATE_CELLS + GLASS_CELLS:
		_shut[cell] = true
	waystone = Waystone.new()
	waystone.stone_id = WAYSTONE_ID
	waystone.display_name = "Waystone: Skyreach Hub"
	waystone.position = layout.center_v(layout.find("w")[0])
	add_child(waystone)
	waystone.attuned.connect(func(s, p): waystone_attuned.emit(s, p))
	waystone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	landing_stone = Waystone.new()
	landing_stone.stone_id = LANDING_STONE_ID
	landing_stone.display_name = "Waystone: Landing"
	landing_stone.position = layout.center_v(layout.find("h")[0])
	add_child(landing_stone)
	landing_stone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	extra_waystones.append(landing_stone)
	_build_doors()
	for cell in layout.find("p"):
		_pack_recipe(layout.center_v(cell), PACK_AT[cell])
	for cell in layout.find("$"):
		_chest(layout.center_v(cell), "field_chest").rotation.y = PI
	var shards := [16, 18, 20, 16, 18]
	var gs := layout.find("g")
	for i in gs.size():
		_bloom(layout.center_v(gs[i]), shards[i % shards.size()])
	celestial = _npc(layout.center_v(layout.find("N")[0]) + Vector3(0.5, 0, 0), "Aurelle, a Celestial",
		Color(0.95, 0.85, 0.55), CELESTIAL_LINES, &"scout_wren")
	var waves := Encounter.waves("sky_rockslide", rng, mode, affinity_weights, &"field_event")
	_trip(&"sky_trip", TRIP_CELL, waves)
	_trigger(&"sky_drop", DROP_CELL, Encounter.waves("sky_rockslide", rng, mode, affinity_weights, &"field_event"))
	_build_trial()
	_build_veils()
	_build_hooks()
	_build_sky()
	place_ordeal(OrdealStarStair.new(), layout.center_v(ORDEAL_CELL), Vector2(13, 9))   # step 572
	SkyMurals.place(self, SkyMurals.field(), layout.center_v(layout.find("w")[0]), layout.center_v(layout.find("h")[0]), _keep)
	_keep.append(layout.center_v(layout.find("E")[0]))


const CELESTIAL_LINES: Array[String] = [
	"Welcome to the Skyreach, wanderer. The old sky-folk raised three sanctums round the hub: Dawn, Moonwell, Starfall.",
	"Take the Starhook from the altar to the west and pass its three rooms. Dawn opens first. Its Royal keeps the Sunlens.",
	"With the Sunlens you can fade the veils on the Moon and Star bridges, in either order. Three seals open the Orrery Citadel: its door is here on the hub, under the orrery.",
	"Mind the cloud sea. If you fall, the sky puts you back where you last stood, and it asks a toll.",
]
## Step 356: what Aurelle says first once the Starhook is won (until the Dawn Sanctum is reached).
const CELESTIAL_AFTER_TRIAL := "You carry the Starhook now. Follow the star anchors from the trial, through the hub and north up Dawn's spoke: where they end, the hook carries you to the Dawn Sanctum."


func _build_doors() -> void:
	for key in SANCTUM_CELLS:
		var cell := layout.find(SANCTUM_CELLS[key])[0]
		var e := layout.center_v(cell)
		var d := DungeonDoor.new()
		var dd := RegionDef.by_key(KEY).dungeon(key)
		d.action_text = "enter the %s" % dd.name
		d.title = dd.name
		d.frame_color = THEME.ruin
		d.position = e + Vector3(0, 0, -0.6)
		d.depth = 1.7
		if key == "citadel":   # step 673: its own gate, with nothing in the doorway but the stair
			d.build_frame = false
		add_child(d)
		if key == "citadel":
			gate = CitadelGate.new()
			d.add_child(gate)
			for s in CitadelGate.solids():
				_solid_box(d.position + s[0], s[1], 0.0)
			var sign_ := Interactable.label(d, dd.name, Color(1.0, 0.88, 0.62), 7.9, 110)   # between the door's point and the Star's socket
			sign_.position.z = CitadelGate.PLANE + 1.6
			sign_.visibility_range_end = 60.0   # the camera stands well back here
		d.set_lock(dd.shut_text)
		var k: String = key
		d.used.connect(func(p): _on_door(k, p))
		sanctum_doors[key] = d
		_keep.append(e)
	gate_door = sanctum_doors["sun"]
	_refresh_doors()


func _on_door(key: String, p: PlayerController) -> void:
	if key == "sun" and p != null and p.progress != null and not p.progress.quests_done.has(DAWN_REACHED):
		p.progress.quests_done[DAWN_REACHED] = true
		_refresh_guide()
	door_used.emit(key, p)


## The Dawn door opens with the trial; the others open on Dawn's seal; the cloud and the doors keep the dungeon rule.
func _refresh_doors() -> void:
	var d := RegionDef.by_key(KEY)
	for key in sanctum_doors:
		var dd := d.dungeon(key)
		var open := progress != null and dd.is_open(progress)
		sanctum_doors[key].set_lock("" if open else dd.shut_text)
	_refresh_citadel()


## Step 673: the citadel's gate shows the seals you hold. All three, and it asks for its opening (`citadel_ready`, until the arena answers
## with `open_citadel`): until then it stands shut and off the map.
func _refresh_citadel() -> void:
	var held := CitadelGate.held_by(progress)
	if held != gate.seals:
		gate.set_seals(held)
	var n := held.count(true)
	if n < 3:
		var dd := RegionDef.by_key(KEY).dungeon("citadel")
		sanctum_doors["citadel"].set_lock("%s You have %s." % [dd.shut_text, ["none yet", "one of the three", "two of the three"][n]])
	elif gate.is_open:
		return
	elif progress.quests_done.has(CITADEL_OPENED):
		open_citadel()
	else:
		citadel_ready.emit()


func open_citadel() -> void:
	progress.quests_done[CITADEL_OPENED] = true
	gate.set_open(true)


## Whether a sanctum's door may have its emblem on the map: the citadel's only once it has opened (the film is what reveals it).
func is_marked(door: Node) -> bool:
	return door != sanctum_doors.get("citadel") or gate.is_open


## Gives the field the player's save (puzzle store, quest flags): veils and the glass remember, doors unlock.
func bind_progress(p: PlayerProgress) -> void:
	progress = p
	trial_done = p != null and p.quests_done.has(TRIAL_FLAG)
	if trial_done:
		_open_trial_gate()
	# Saves from before step 356 that already won Dawn's seal or cleared it count as having found the way.
	if p != null and (p.quests_done.has(SEAL_DAWN) or p.dungeon_records.has(DAWN_ID)):
		p.quests_done[DAWN_REACHED] = true
	_refresh_guide()
	for k in veils:
		var v: ShadowVeil = veils[k]
		v.store = p.puzzles_solved
		v.apply_solved()
	if glass:
		glass.store = p.puzzles_solved
		glass.apply_solved()
		if glass.is_burned:   # restoring a burned wall emits nothing
			_open_way(&"glass", GLASS_CELLS)
	_refresh_doors()


func _process(delta: float) -> void:
	super._process(delta)
	_door_t += delta
	if _door_t > 0.5:
		_door_t = 0.0
		_refresh_doors()


func _physics_process(_delta: float) -> void:
	if gap == null:
		return
	for p in get_tree().get_nodes_in_group("players"):
		var pc := p as PlayerController
		if pc == null or pc.is_dead() or not pc.is_on_floor():
			continue
		var c := layout.cell_of(pc.global_position)
		if walkable(c.x, c.y) and not _near_edge(pc.global_position):
			gap.note_safe(pc.get_instance_id(), pc.global_position)


## Safe ground is a few steps in from the edge of an isle, so a fall returns you to a place you can stand.
func _near_edge(p: Vector3) -> bool:
	var c := layout.cell_of(p)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if layout.at(c.x + d.x, c.y + d.y) == "v":
			var edge := layout.center_v(c + d)
			if Vector2(p.x - edge.x, p.z - edge.z).length() < TileLayout.CELL * 0.9:
				return true
	return false


# --- The Starhook trial -----------------------------------------------------------------------

func _build_trial() -> void:
	altar = StarhookAltar.new()
	altar.position = layout.center_v(ALTAR_CELL)
	add_child(altar)
	latch = PullLatch.new()
	latch.position = at_cell(LATCH_CELL, 2.0)
	latch.ready_check = func() -> bool: return _guards_down()
	add_child(latch)
	latch.pulled_by.connect(_on_latch_pulled)
	# The trial gate: a barrier across the bridge that carries you back from the courtyard.
	var mid := (layout.center_v(Vector2i(17, 38)) + layout.center_v(Vector2i(18, 38))) * 0.5
	trial_gate = LevelGeometry.box(self, mid + Vector3(0, GATE_H * 0.5, 0), Vector3(0.7, GATE_H, 4.8), Color(0.55, 0.62, 0.78))
	Interactable.label(trial_gate, "Sealed by the star latch", Color(0.75, 0.92, 1.0), GATE_H * 0.5 + 0.6, 40)
	_ward(&"trial", mid, Color(0.5, 0.75, 1.0))
	_keep.append(altar.position)


func _guards_down() -> bool:
	for e in pack_enemies:
		if is_instance_valid(e) and not e.is_dead() and e.position.distance_to(layout.center_v(GUARD_CELL)) < 22.0:
			return false
	return true


func _on_latch_pulled(p: PlayerController) -> void:
	_open_trial_gate()
	trial_done = true
	if p != null and p.progress != null:
		p.progress.quests_done[TRIAL_FLAG] = true
		_refresh_doors()
	_refresh_guide()
	field_event.emit(&"trial", "The star latch comes free and the gate unseals. Follow the star anchors to the Dawn Sanctum: they lead to its hook chain.", latch.position)
	trial_won.emit(p)


func _open_trial_gate() -> void:
	_open_way(&"trial", GATE_CELLS)
	if trial_gate and is_instance_valid(trial_gate):
		trial_gate.queue_free()
		trial_gate = null
	if latch and not latch.pulled:
		latch.pulled = true
		latch.remove_from_group(ShellPlate.GROUP)
		latch.visible = false


# --- The way to Dawn (step 356, playtest 4 R1) ------------------------------------------------

## The trail's glyph spots in cell units, every TRAIL_STEP cells along TRAIL.
static func trail_cells() -> Array:
	var out: Array = [TRAIL[0]]
	var carry := 0.0
	for i in range(1, TRAIL.size()):
		var a: Vector2 = TRAIL[i - 1]
		var b: Vector2 = TRAIL[i]
		var seg := a.distance_to(b)
		var d := TRAIL_STEP - carry
		while d <= seg:
			out.append(a.lerp(b, d / seg))
			d += TRAIL_STEP
		carry = seg - (d - TRAIL_STEP)
	return out


## Between the trial and the Dawn door: the trail shines and Aurelle leads with the way. Otherwise neither.
func _refresh_guide() -> void:
	var on := trial_done and not (progress != null and progress.quests_done.has(DAWN_REACHED))
	if on and trail == null:
		trail = StarTrail.new()
		trail.name = "StarTrail"
		add_child(trail)
		var pts: Array = []
		for c in trail_cells():
			pts.append(at_cell(c))
		trail.build(pts)
	elif not on and trail != null:
		trail.queue_free()
		trail = null
	if celestial:
		var lines: Array[String] = []
		if on:
			lines.append(CELESTIAL_AFTER_TRIAL)
		lines.append_array(CELESTIAL_LINES)
		if lines != celestial.lines:
			celestial.lines = lines
			celestial._next = 0


# --- Veils and the glass ----------------------------------------------------------------------

func _build_veils() -> void:
	for key in VEIL_CELLS:
		var cells: Array = VEIL_CELLS[key]
		var mid := (layout.center_v(cells[0]) + layout.center_v(cells[cells.size() - 1])) * 0.5
		var v := ShadowVeil.new()
		v.save_key = PuzzleSave.key(&"skyreach", StringName("veil_%s" % key))
		v.position = mid
		var along_x: bool = cells[0].y == cells[cells.size() - 1].y
		v.size = Vector3(1.0, GATE_H, 5.4) if along_x else Vector3(5.4, GATE_H, 1.0)
		add_child(v)
		_ward(key, mid, Color(0.2, 0.12, 0.38), along_x)
		veils[key] = v
		var k: StringName = key
		v.faded.connect(func(_v): _open_way(k, VEIL_CELLS[k]))
	for c in GLASS_CELLS:
		glass = Thornglass.new()
		glass.size = Vector3(5.0, GATE_H, 0.6)
		glass.save_key = PuzzleSave.key(&"skyreach", &"glasshouse")
		glass.position = layout.center_v(c)
		glass.rotation.y = PI * 0.5
		add_child(glass)
		glass.burned.connect(func(_g): _open_way(&"glass", GLASS_CELLS))
		_ward(&"glass", glass.position, Color(0.55, 0.28, 0.62))


## Step 379: a bridge's rails are low and the sky beside it is open, so a gate only as wide as its deck was jumped
## round (over the rail, past the gate, back) or over from the rail. Each shut gate gets a ward: a wall across the open
## sky WARD_HALF m to each side and WARD_H high, shown as a curtain of the gate's colour that thins out away from it.
## It goes with the gate. The map must keep that strip open sky (tests/unit/test_step379.gd).
const GATE_H := 5.0
const WARD_HALF := 15.0
const WARD_H := 16.0


func _ward(key: StringName, mid: Vector3, tint: Color, along_x: bool = true) -> void:
	var w := Node3D.new()
	w.name = "Ward_%s" % key
	w.position = mid
	w.rotation.y = 0.0 if along_x else PI * 0.5
	add_child(w)
	_wards[key] = w
	var body := StaticBody3D.new()
	body.set_meta(Projectile.SHOTS_PASS, true)
	body.position.y = WARD_H * 0.5 - 3.0   # from under the deck up past any jump or updraft
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, WARD_H, WARD_HALF * 2.0)
	cs.shape = shape
	body.add_child(cs)
	w.add_child(body)
	var grad := Gradient.new()
	grad.set_color(0, Color(tint, 0.5))
	grad.set_color(1, Color(tint, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 64
	tex.height = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_repeat = false   # or the strong end wraps onto the far edge
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var inner := 2.4
	for s in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(WARD_HALF - inner, GATE_H)
		wing.mesh = q
		wing.material_override = mat
		wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing.position = Vector3(0, GATE_H * 0.5, s * (inner + WARD_HALF) * 0.5)
		wing.rotation.y = -s * PI * 0.5   # the quad's left edge (the strong end) lies at the gate
		w.add_child(wing)


## A gate is open: its cells can be walked again and its ward is gone.
func _open_way(key: StringName, cells: Array) -> void:
	for c in cells:
		_shut.erase(c)
	if _wards.has(key):
		_wards[key].queue_free()
		_wards.erase(key)


# --- Star anchors, gaps and updrafts ----------------------------------------------------------

func _anchor(p: Vector2) -> StarAnchor:
	for a in anchors:
		if a.position.distance_to(at_cell(p, ANCHOR_LIFT)) < 0.3:
			return a
	var a := StarAnchor.new()
	a.position = at_cell(p, ANCHOR_LIFT)
	a.hidden_until_lens = HIDDEN_ANCHORS.has(p)
	add_child(a)
	anchors.append(a)
	return a


func _build_hooks() -> void:
	for hook_name in HOOKS:
		var list: Array[StarAnchor] = []
		for p in HOOKS[hook_name].anchors:
			list.append(_anchor(p))
		hook_anchors[hook_name] = list
	gap = SkyGap.new()
	gap.kind = StarHazard.Kind.GAP
	gap.size = Vector2(layout.width * TileLayout.CELL, layout.height * TileLayout.CELL)
	gap.mode = mode
	@warning_ignore("integer_division")
	gap.position = layout.center_v(Vector2i(layout.width / 2, layout.height / 2))
	add_child(gap)
	for p in UPDRAFTS:
		var u := StarHazard.updraft(at_cell(p))
		add_child(u)
		updrafts.append(u)


# --- Sky: the cloud sea, isle trees -----------------------------------------------

func _build_sky() -> void:
	# The deep sky far below (step 349): stars and nebula between the isles, out of the haze, never lit by the sun.
	var deep := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(layout.width, layout.height) * TileLayout.CELL * 3.0
	deep.mesh = pm
	deep.material_override = SkyKit.material("void")
	@warning_ignore("integer_division")
	deep.position = layout.center_v(Vector2i(layout.width / 2, layout.height / 2)) + Vector3(0, VOID_DEPTH, 0)
	deep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deep.name = "SkyVoid"
	add_child(deep)
	_build_undersides()
	_build_deep_sky()


const VOID_DEPTH := -60.0
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


func _rim(c: int, r: int) -> bool:
	if layout.at(c, r) == "v" or layout.at(c, r) == "=":
		return false
	for d in DIRS4:
		if layout.at(c + d.x, r + d.y) == "v":
			return true
	return false


## What holds each isle up (step 349): white strata with gold seams hanging under its rim, and under a bridge a
## cluster of crystal stalactites. Scenery only: no collision (the gap hazard owns the open sky).
func _build_undersides() -> void:
	var rock := SkyKit.mesh(&"isle_rock")
	var spire := SkyKit.mesh(&"isle_spire")
	if rock == null:
		return
	var n := 0
	for r in layout.height:
		for c in layout.width:
			var h := absi(c * 73856093 ^ r * 19349663) % 1000
			if _rim(c, r) and (c + 2 * r) % 2 == 0:
				var at := layout.center_v(Vector2i(c, r))
				var out := Vector3.ZERO
				for d in DIRS4:
					if layout.at(c + d.x, r + d.y) == "v":
						out += Vector3(d.x, 0, d.y)
				var s := 0.95 + h * 0.0006
				var xf := Transform3D(Basis(Vector3.UP, h * 0.0063).scaled(Vector3(s, s * (0.9 + h * 0.0008), s)),
					at - out.normalized() * 1.1 + Vector3(0, -0.2, 0))
				_add("isle_under", rock, null, xf)
				n += 1
			elif layout.at(c, r) == "=" and spire != null and (c + r) % 2 == 0:
				var at := layout.center_v(Vector2i(c, r))
				_add("bridge_under", spire, null, Transform3D(Basis(Vector3.UP, h * 0.0063).scaled(Vector3.ONE * 1.3),
					at + Vector3(0, -0.5, 0)))
	_count("isle_under", n)


## Between the isles and the deep: a few aurora ribbons and banks of cloud drifting far below the rims.
func _build_deep_sky() -> void:
	var cloud := SkyKit.mesh(&"cloud_bank")
	var aurora := SkyKit.mesh(&"aurora_curtain")
	var dr := RandomNumberGenerator.new()
	dr.seed = 3490
	@warning_ignore("integer_division")
	var mid := layout.center_v(Vector2i(layout.width / 2, layout.height / 2))
	var span := Vector2(layout.width, layout.height) * TileLayout.CELL * 0.5
	if aurora != null:
		for i in 7:
			var at := mid + Vector3(dr.randf_range(-span.x, span.x), dr.randf_range(-34.0, -24.0), dr.randf_range(-span.y, span.y))
			_add("aurora", aurora, null, Transform3D(Basis(Vector3.UP, dr.randf() * TAU).scaled(Vector3.ONE * dr.randf_range(1.2, 1.8)), at))
	if cloud != null:
		var placed := 0
		for r in layout.height:
			for c in layout.width:
				if layout.at(c, r) != "v" or placed >= 70 or absi(c * 31 + r * 57) % 7 != 0:
					continue
				var at := layout.center_v(Vector2i(c, r)) + Vector3(dr.randf_range(-2.0, 2.0), dr.randf_range(-16.0, -8.0), dr.randf_range(-2.0, 2.0))
				_add("cloud_deep", cloud, null, Transform3D(Basis(Vector3.UP, dr.randf() * TAU).scaled(Vector3.ONE * dr.randf_range(1.0, 1.8)), at))
				placed += 1


## Star-bridges (step 349) in place of the plank bridges: a white stone deck with a gold seam, stone rails on
## blue-white glyph posts (blue = safe), hanging crystal under it. Collision, walls and map marks are the shared
## bridge's exactly, and the rng is drawn the same number of times so the rolls after it don't change.
func _build_bridges() -> void:
	var deck := EnvMaterials.flat(SkyKit.STONE, Color.BLACK, 0.0, 0.8)
	var shade := EnvMaterials.flat(SkyKit.STONE_SHADE, Color.BLACK, 0.0, 0.85)
	var seam := SkyKit.material("vein")
	var glyph := SkyKit.material("glyph")
	for cell in layout.find("="):
		var p := layout.center_v(cell)
		var along_z := "~v".contains(layout.at(cell.x - 1, cell.y)) or "~v".contains(layout.at(cell.x + 1, cell.y))
		var axis := Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)
		var side := Vector3(1, 0, 0) if along_z else Vector3(0, 0, 1)
		var deck_w := 4.4
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = (side * deck_w + axis * TileLayout.CELL).abs() + Vector3(0, 0.4, 0)
		cs.shape = shape
		body.add_child(cs)
		body.position = p + Vector3(0, -0.2, 0)
		add_child(body)
		for i in 10:
			rng.randf_range(-0.04, 0.04)
			rng.randf_range(-0.2, 0.2)
		# Two slabs per cell, a thin gold seam between them, a darker keel under the deck.
		for k in [-1.0, 1.0]:
			_mesh_box("sky_deck", deck, p + axis * (TileLayout.CELL * 0.25 * k) + Vector3(0, 0.06, 0),
				(side * deck_w + axis * (TileLayout.CELL * 0.5 - 0.08)).abs() + Vector3(0, 0.16, 0))
		_mesh_box("sky_seam", seam, p + Vector3(0, 0.08, 0), (side * (deck_w - 0.6) + axis * 0.07).abs() + Vector3(0, 0.16, 0))
		_mesh_box("sky_keel", shade, p + Vector3(0, -0.45, 0), (side * (deck_w - 0.6) + axis * TileLayout.CELL).abs() + Vector3(0, 0.7, 0))
		for s in [-1.0, 1.0]:
			var edge: Vector3 = p + side * (deck_w * 0.5 - 0.1) * s
			for t in [-2.2, 2.2]:
				_mesh_box("sky_post", shade, edge + axis * t + Vector3(0, 0.45, 0), Vector3(0.3, 0.9, 0.3))
				_mesh_box("sky_glyph", glyph, edge + axis * t + Vector3(0, 0.98, 0), Vector3(0.2, 0.2, 0.2))
			_mesh_box("sky_rail", deck, edge + Vector3(0, 0.8, 0), (axis * TileLayout.CELL).abs() + Vector3(0.16, 0.12, 0.16))
			_wall(edge + Vector3(0, 0.6, 0), (axis * TileLayout.CELL).abs() + Vector3(0.3, 1.2, 0.3))
		_map_rect(p, Vector2(TileLayout.CELL, TileLayout.CELL), "bridge")
		_count("bridge")


## Star bridges ring like stone underfoot; the rest is the shared ground's answer.
func surface_at(p: Vector3) -> String:
	if layout != null:
		var c := layout.cell_of(p)
		if layout.at(c.x, c.y) == "=":
			return "stone"
	return super(p)


## Trees on the isles are SkyKit's star-glass trees, not the lowland kinds (the rng is drawn as the shared tree draws it).
func _tree(at: Vector3, s: float, solid: bool = false) -> void:
	var a := SkyKit.mesh(&"star_tree_a")
	var b := SkyKit.mesh(&"star_tree_b")
	if a == null:
		super(at, s, solid)
		return
	if solid:
		_solid_cylinder(at, 0.28 * s, 3.0 * s)
	var pick := rng.randi()
	rng.randi()
	rng.randf_range(-0.1, 0.12)
	var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.92, 1.1), s)), at)
	if theme.has("relief") and FieldKit.has(FieldKit.STAR_TREES[0]):
		_star_tree(FieldKit.STAR_TREES[pick % 2], xf, pick)
	else:
		_add("star_tree", b if pick % 2 == 1 and b != null else a, null, xf)
	_count("tree")


## A tree of star-glass leaves (step 656), pale gold, silver or amber. The foliage shader lights both sides of a leaf alike.
func _star_tree(id: StringName, xf: Transform3D, pick: int) -> void:
	var tint: Color = theme.leaves[posmod(pick, theme.leaves.size())]
	var glass := EnvMaterials.foliage(Color.WHITE, 0.03)
	_add("trunk", FieldKit.part(id, "bark"), EnvMaterials.bark(SkyKit.TRUNK), xf)
	_add("canopy", FieldKit.part(id, "leaf"), glass, xf, tint.darkened(0.2))
	_add("leaves", FieldKit.part(id, "leaves"), glass, xf, tint)


## Step 379: no tree within this many metres of a hook link's line. A trunk on the trial's third anchor's isle hid that
## anchor in about one trip in four, and the trial could not be finished.
const HOOK_CLEAR := 2.0


## Flat distance from `at` to the nearest hook link's path (start, anchors, landing).
func _hook_line_dist(at: Vector3) -> float:
	var p := Vector2(at.x, at.z)
	var best := INF
	for hook_name in HOOKS:
		var pts: Array = [HOOKS[hook_name].from] + HOOKS[hook_name].anchors + [HOOKS[hook_name].land]
		for i in pts.size() - 1:
			var a := at_cell(pts[i])
			var b := at_cell(pts[i + 1])
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(a.x, a.z), Vector2(b.x, b.z))))
	return best


func _build_dressing() -> void:
	var crystal := SkyKit.mesh(&"vein_crystal")
	var tree_a := SkyKit.mesh(&"star_tree_a")
	var tree_b := SkyKit.mesh(&"star_tree_b")
	if tree_a == null:
		return
	var keep: Array = _keep.duplicate()
	for ch in ["p", "e", "$", "g", "z", "a", "N", "u", "h"]:
		for c in layout.find(ch):
			keep.append(layout.center_v(c))
	var placed := 0
	for r in layout.height:
		for c in layout.width:
			if layout.at(c, r) != "." or placed >= 120:
				continue
			# an isle's rim: open ground with cloud sea beside it, thinned by a hash
			var rim := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if layout.at(c + d.x, r + d.y) == "v":
					rim = true
			if not rim or (c * 7 + r * 13) % 4 != 0:
				continue
			var at := layout.center_v(Vector2i(c, r)) + Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0))
			var near := false
			for k in keep:
				if Vector2(at.x - k.x, at.z - k.z).length() < 6.0:
					near = true
			if near or _hook_line_dist(at) < HOOK_CLEAR:
				continue
			var m := MeshInstance3D.new()
			m.mesh = tree_b if (c + r) % 3 == 0 and tree_b != null else tree_a
			m.position = at
			m.rotation.y = rng.randf() * TAU
			m.scale = Vector3.ONE * rng.randf_range(0.9, 1.3)
			if theme.has("relief") and FieldKit.has(FieldKit.STAR_TREES[0]):
				_star_tree(FieldKit.STAR_TREES[1] if m.mesh == tree_b else FieldKit.STAR_TREES[0], m.transform, placed)
				m.free()
			else:
				add_child(m)
			_solid_cylinder(at, 0.3, 3.0)
			placed += 1
			if crystal != null and placed % 5 == 0:
				var q := MeshInstance3D.new()
				q.mesh = crystal
				q.position = at + Vector3(1.6, 0, 0.8)
				add_child(q)
	_count("sky_tree", placed)


# --- Hunt, rampager and bot -------------------------------------------------------------------

## Ascended quarry; they roam only where you can walk (the hub, the arrival isle, Lantern Reach).
func hunt_kinds() -> Array:
	return ["Comet Toad", "Starshell Sentinel", "Prism Sentry"]


func hunt_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var reach := foot_reach()
	var home := arrival_point()
	for ch in ["e", "p", "g", "$"]:
		for c in layout.find(ch):
			if reach.has(c):
				var v := layout.center_v(c)
				if Vector2(v.x - home.x, v.z - home.z).length() >= HUNT_FROM_HOME:
					out.append(v)
	return out


## Every cell the player can walk to from the portal home with nothing opened (veils, glass and trial gate shut).
func foot_reach() -> Dictionary:
	var home := layout.find("C")[0]
	var seen := {home: true}
	var q: Array[Vector2i] = [home]
	var shut_before := _shut.duplicate()
	for c in VEIL_CELLS.get(&"moon", []) + VEIL_CELLS.get(&"star", []) + GATE_CELLS + GLASS_CELLS:
		_shut[c] = true
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if not seen.has(n) and walkable(n.x, n.y):
				seen[n] = true
				q.append(n)
	_shut = shut_before
	return seen


## The smoke bot's straggler sweep skips what sits where nothing but the Sunlens or a hook leads.
func bot_skips(e: Node3D) -> bool:
	var c := layout.cell_of(e.global_position)
	return not foot_reach().has(c) and not _hooked_reach().has(c)


## True for something already sinking past the rim over the cloud sea (the bot must not chase it off the isle).
func sinking(p: Vector3) -> bool:
	var c := layout.cell_of(p)
	return p.y < -0.3 and not walkable(c.x, c.y)


func _hooked_reach() -> Dictionary:
	var seen := foot_reach()
	var q: Array = seen.keys()
	var added := true
	while added:
		added = false
		for hook_name in HOOKS:
			if hook_name.ends_with("back") or hook_name == "roost":
				continue
			var f: Dictionary = HOOKS[hook_name]
			var from := Vector2i(roundi(f.from.x), roundi(f.from.y))
			if seen.has(from):
				var land := Vector2i(roundi(f.land.x), roundi(f.land.y))
				if not seen.has(land):
					seen[land] = true
					q.append(land)
					added = true
		# flood on the new isle
		var i := 0
		while i < q.size():
			var c: Vector2i = q[i]
			i += 1
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if not seen.has(n) and walkable(n.x, n.y):
					seen[n] = true
					q.append(n)
					added = true
	return seen


func return_point() -> Vector3:
	return return_point_for("sun")


func return_point_for(key: String) -> Vector3:
	return layout.center_v(layout.find(SANCTUM_CELLS[key])[0]) + Vector3(0, 0.1, 4.5)


func _nearest(cells: Array, to: Vector2i) -> Vector2i:
	var best: Vector2i = cells[0]
	for c in cells:
		if Vector2(c - to).length() < Vector2(best - to).length():
			best = c
	return best


## The bot's walk: the arrival isle, Lantern Reach, the hub, the Starhook trial, then Dawn's spoke and its door.
func route() -> Array:
	var l := layout
	var out: Array = []
	var front := Vector3(0, 0, 1.6)
	var west := Vector3(-1.4, 0, 0)
	var ev_spots := l.find("e")
	var used_ev := {}
	var ev_near := func(center: Vector2i, radius: float) -> void:
		for i in ev_spots.size():
			if not used_ev.has(i) and Vector2(ev_spots[i] - center).length() <= radius:
				used_ev[i] = true
				out.append({"at": l.center_v(ev_spots[i]), "action": "event"})
	var walk := func(c: Vector2i) -> void:
		out.append({"at": l.center_v(c), "action": "walk"})
	var hook_chain := func(p_name: String) -> void:
		var f: Dictionary = HOOKS[p_name]
		var list: Array = hook_anchors[p_name]
		for i in list.size():
			var wp := {"action": "hook", "anchor": list[i]}
			if i == 0:
				wp["at"] = at_cell(f.from)
			if i == list.size() - 1:
				wp["to"] = at_cell(f.land)
			out.append(wp)
	# The arrival isle
	out.append({"at": l.center_v(l.find("N")[0]) + Vector3(-1.2, 0, 0.6), "action": "talk"})
	out.append({"at": l.center_v(l.find("h")[0]) + Vector3(0, 0, 2.2), "action": "stone"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(36, 54))) + front, "action": "chests"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(46, 54))) + west, "action": "bloom"})
	# Lantern Reach (east)
	walk.call(Vector2i(52, 54))
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(58, 54))), "action": "pack"})
	ev_near.call(Vector2i(57, 54), 3.0)
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(60, 55))) + front, "action": "chests"})
	walk.call(Vector2i(46, 54))
	# The hub
	walk.call(Vector2i(40, 46))
	walk.call(Vector2i(40, 40))
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(36, 38))), "action": "pack"})
	ev_near.call(Vector2i(40, 33), 8.0)
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(43, 40))) + west, "action": "bloom"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(33, 36))) + front, "action": "chests"})
	out.append({"at": waystone.position + Vector3(0, 0, 2.2), "action": "waystone"})
	# The Starhook trial: altar, zip, chain, the courtyard and the pull, the gate and home
	walk.call(Vector2i(33, 40))
	out.append({"at": altar.position + Vector3(0, 0, 1.8), "action": "altar"})
	hook_chain.call("zip")
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(25, 51))) + front, "action": "chests"})
	hook_chain.call("chain")
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(10, 50))) + west, "action": "bloom"})
	walk.call(Vector2i(10, 47))
	walk.call(Vector2i(10, 41))
	out.append({"at": l.center_v(GUARD_CELL), "action": "pack"})
	out.append({"at": l.center_v(Vector2i(10, 31)), "action": "pull"})
	out.append({"at": l.center_v(_nearest(l.find("g"), Vector2i(14, 36))) + west, "action": "bloom"})
	walk.call(Vector2i(15, 38))
	walk.call(Vector2i(19, 38))
	walk.call(Vector2i(24, 38))
	walk.call(Vector2i(33, 40))
	# Dawn's spoke: the launch isle, the drop-in ambush, the hook chain and the door
	walk.call(Vector2i(40, 34))
	walk.call(Vector2i(40, 24))
	walk.call(Vector2i(40, 21))
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(40, 19))), "action": "pack"})
	ev_near.call(Vector2i(38, 17), 3.0)
	out.append({"at": l.center_v(Vector2i(40, 16)), "action": "walk"})
	hook_chain.call("dawn")
	out.append({"at": l.center_v(_nearest(l.find("p"), Vector2i(40, 6))), "action": "pack"})
	out.append({"at": l.center_v(_nearest(l.find("$"), Vector2i(43, 6))) + front, "action": "chests"})
	out.append({"at": l.center_v(l.find("E")[0]), "action": "gate"})
	return out
