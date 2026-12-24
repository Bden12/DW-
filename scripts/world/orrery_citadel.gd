class_name OrreryCitadel
extends DungeonBase
## Region 4's Orrery Citadel (PLAN-region4 row R4-21, step 333): the end of the region, a ~30 min dungeon of three wings that
## each echo a sanctum (Sun, Moon, Star: their hazards taught alone in corridors, then together in a hall, and their puzzles),
## a crown hall where all three sets meet, a shrine and a waystone at the orrery's door (plan D11: quick retries for the
## master), and an EMPTY arena behind that door. R4-22 (the Zenith Sovereign) builds the rings and the fight on it.
## Text map and checks: tools/citadel_map.py (its docstring is the key and the route); unit test tests/unit/test_orrery_citadel.gd.
## Both tools are required throughout: the Sunlens burns the thornglass and shows the veil chasm's hidden anchor, the Starhook
## crosses the chasms and solves the constellation board.
##
## THE ARENA CONTRACT (GDD 09 "The Orrery Citadel"): the room O is a 13x13-cell square; `arena_center()` is its middle.
## Everything of R4-22's is measured from that point: the dais (DAIS_RADIUS), three ring bands (RING_RADII, RING_WIDTH),
## the floating isles of phase 3 between ISLE_EDGE and ARENA_RADIUS, and the cloud sea beyond.

const ID := SkyreachField.CITADEL_ID
const NAME := "The Orrery Citadel"
const ENTRANCE_Z := 13.0
const ARENA_RADIUS := 30.0        # walkable floor disc (the room is 65 m across: the radius stops short of its walls)
const DAIS_RADIUS := 7.0          # the central dais
const RING_RADII := [12.0, 17.0, 22.0]   # Sun (gold), Moon (silver), Star (white): the middle of each ring's band
const RING_WIDTH := 3.0
const ISLE_EDGE := 26.0           # phase 3: floating isles stand between this radius and ARENA_RADIUS; the cloud sea lies beyond
## Phase 3, the orrery breaks (step 342, R4-23; GDD 09 "The Orrery Citadel", GDD 18): everything but these isles falls to the
## cloud sea. Each isle is [centre offset (x, z) from arena_center(), radius]: the dais (the Sovereign's), the Sun, Moon and
## Star isles on the Moon band (south, west, east; 6 m from the dais: too far to jump), and the door ledge, which stands in
## the ISLE_EDGE..ARENA_RADIUS band and runs on to the door. SPANS are the moonlight bridges (axis-aligned, centre offset and
## size; a MoonHazard BRIDGE cycle each), HOOKS the star anchors on the rims (offset, one at each end of every span), and the
## shield's SunMirror stands on the Sun isle: a beam from LENS_SPOT aimed LENS_AIM bounces off it onto the crown.
const ISLES := [[Vector2(0, 0), 7.5], [Vector2(0, 18), 4.5], [Vector2(-18, 0), 4.5], [Vector2(18, 0), 4.5], [Vector2(0, 29.5), 4.5]]
const ISLE_NAMES := ["dais", "sun", "moon", "star", "door"]
const SPANS := [[Vector2(0, 10.5), Vector2(3, 7)], [Vector2(-10.5, 0), Vector2(7, 3)], [Vector2(10.5, 0), Vector2(7, 3)],
	[Vector2(0, 23.75), Vector2(3, 3.5)]]
const HOOKS := [Vector2(1.8, 6.2), Vector2(-1.8, 14.6), Vector2(-6.2, 1.8), Vector2(-14.6, -1.8), Vector2(6.2, -1.8),
	Vector2(14.6, 1.8), Vector2(-1.8, 21.6), Vector2(1.8, 26.2)]
const SUN_MIRROR := Vector2(0, 15.5)
const SUN_MIRROR_NORMAL := Vector3(0.7071, 0, -0.7071)   # out toward the dais for light coming from the east
const LENS_SPOT := Vector2(3, 15.5)
const LENS_AIM := Vector3(-1, 0, 0)
const ORREY_STONE := &"orrery_stone"   # the waystone's attunement (a key in progress.quests_done)
## Glyphs as in tools/citadel_map.py.
const MAP := [
	"############################################################",
	"############################################################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"########################OOOOOOOOOOOOO#######################",
	"##############################d#############################",
	"##############################.#############################",
	"##############################.#############################",
	"############################UUUUU###########################",
	"############################UUUUU###########################",
	"############################UUUUU###########################",
	"##############################.#############################",
	"##############################.#############################",
	"########################DDDDDDDDDDDDD#######################",
	"########################DDDDDDDDDDDDD#######################",
	"########################DDDDDDDDDDDDD#######################",
	"########################DDDDDDDDDDDDD#######################",
	"########################DDDDDDDDDDDDD#######################",
	"########################DDDDDDDDDDDDD#######################",
	"########################DDDDDDDDDDDDD#######################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################k#############################",
	"##############################.#############################",
	"##########################KKKKKKKKK#########################",
	"##########################KKKKKKKKK#########################",
	"##########################KKKKKKKKK#########################",
	"##########################KKKKKKKKK#########################",
	"##########################KKKKKKKKK#########################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##########################SSSSSSSSS#########################",
	"##########################SSSSSSSSS#########################",
	"####################vvvvv#SSSSSSSSS#########################",
	"####################vvvvvZSSSSSSSSS#########################",
	"####################vvvvv#SSSSSSSSS#########################",
	"##########################SSSSSSSSS#########################",
	"##########################SSSSSSSSS#########################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################c#############################",
	"##############################.#############################",
	"##############################c#############################",
	"##############################.#############################",
	"##############################s#############################",
	"##############################.#############################",
	"##############################s#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################V#############################",
	"##############################V#############################",
	"##############################V#############################",
	"##############################V#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################b#############################",
	"##############################b#############################",
	"##############################.#############################",
	"##########################BBBBBBBBB#########################",
	"##########################BBBBBBBBB#########################",
	"##################...#####BBBBBBBBB#mmmmm###################",
	"##################.e......BBBBBBBBBXmmmmm###################",
	"##################...#####BBBBBBBBB#mmmmm###################",
	"##########################BBBBBBBBB#########################",
	"##########################BBBBBBBBB#########################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################T#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################w#############################",
	"##############################.#############################",
	"############################NNNNN###########################",
	"############################NNNNN###########################",
	"############################NNNNN###########################",
	"############################fffff###########################",
	"############################fffff###########################",
	"############################fffff###########################",
	"############################fffff###########################",
	"############################HHHHH###########################",
	"############################HHHHH###########################",
	"############################HHHHH###########################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################t#############################",
	"##############################.#############################",
	"##############################g#############################",
	"##############################.#############################",
	"#############CCCCCCC######AAAAAAAAA#########################",
	"#############CCCCCCC######AAAAAAAAA#########################",
	"#############CCCCCCC######AAAAAAAAA##qqq####################",
	"#############CCCCCCC......AAAAAAAAA..qqq####################",
	"#############CCCCCCC######AAAAAAAAA##qqq####################",
	"#############CCCCCCC######AAAAAAAAA#########################",
	"#############CCCCCCC######AAAAAAAAA#########################",
	"##############################.#############################",
	"##############################.#############################",
	"##############################G#############################",
	"##############################G#############################",
	"##############################G#############################",
	"#########################nnnn#.#############################",
	"#########################nnnnY.#############################",
	"#########################nnnn#.#############################",
	"##############################E#############################",
]
const ORIGIN_COL := 30
const BOTTOM_Z := 10.0
const ROOM_CHARS := "ACqnHNBmSvKDUO"
const SECRETS := {"Y": "n", "X": "m", "Z": "v"}
const SECRET_MARKS := "YXZ"
const GAP_MARKS := "bV"
const URNS := {"n": [Vector3(-3.5, 0, -4.5), Vector3(3.4, 0, -4.6), Vector3(3.5, 0, 4.2)]}
const HARD_EXTRAS := ["Skyrake", "Starmote", "Aurorawing", "Cloudmaw", "Voidstalker", "Comet Toad"]
const PATROL := "Dawn Lion"
## Waves within the Normal budget of 11 (Encounter.cost_of, points per kind: Encounter.THREAT).
const SUN_HALL_WAVES := [
	[{"kind": "Skyrake", "count": 4}, {"kind": "Aurorawing", "count": 2}, {"kind": "Starshell Sentinel", "count": 1}],
	[{"kind": "Comet Toad", "count": 1}, {"kind": "Prism Sentry", "count": 2}, {"kind": "Starmote", "count": 4},
		{"kind": "Cloudmaw", "count": 1, "style": "burrow"}],
]
const MOON_HALL_WAVES := [
	[{"kind": "Starshell Sentinel", "count": 1}, {"kind": "Skyrake", "count": 4}, {"kind": "Aurorawing", "count": 1}],
	[{"kind": "Comet Toad", "count": 1}, {"kind": "Starmote", "count": 4}, {"kind": "Prism Sentry", "count": 1},
		{"kind": "Cloudmaw", "count": 1}],
]
const STAR_HALL_WAVES := [
	[{"kind": "Starshell Sentinel", "count": 1}, {"kind": "Aurorawing", "count": 2}, {"kind": "Starmote", "count": 4}],
	[{"kind": "Comet Toad", "count": 1}, {"kind": "Voidstalker", "count": 2, "style": "burrow"}, {"kind": "Skyrake", "count": 4}],
]
const BOARD_WAVES := [
	[{"kind": "Prism Sentry", "count": 2}, {"kind": "Zenith Marshal", "count": 1, "variant": Enums.Variant.NORMAL},
		{"kind": "Starmote", "count": 3}],
]
const CROWN_WAVES := [
	[{"kind": "Zenith Marshal", "count": 1, "variant": Enums.Variant.NORMAL}, {"kind": "Skyrake", "count": 4},
		{"kind": "Aurorawing", "count": 2}, {"kind": "Starmote", "count": 2}],
	[{"kind": "Starshell Sentinel", "count": 2}, {"kind": "Comet Toad", "count": 1}, {"kind": "Prism Sentry", "count": 2},
		{"kind": "Cloudmaw", "count": 1, "style": "burrow"}],
	[{"kind": "Comet Toad", "count": 2}, {"kind": "Voidstalker", "count": 2, "style": "burrow"}, {"kind": "Aurorawing", "count": 2},
		{"kind": "Skyrake", "count": 3}],
]
## Puzzle 1 (the mirror room C), as the Dawn Sanctum's (the room is the same 7x7 cells): the sun-eye shoots south, mirror 1
## sends it east, mirror 2 north onto the dial. Start yaws are two and three presses short of the solution.
const EYE_AT := Vector3(-6, 0, -13.5)
const MIRROR_1 := {"at": Vector3(-6, 0, 4), "start": 225.0, "solved": 315.0}
const MIRROR_2 := {"at": Vector3(4, 0, 4), "start": 270.0, "solved": 45.0}
const DIAL_1_AT := Vector3(4, 0, -6)
## The sun chasm's three star anchors, metres in from the south bank (the last hangs over the north bank).
const ANCHOR_AT := [7.0, 14.0, 21.0]
const ANCHOR_Y := 2.4
const ANCHOR_HEIGHT := 3.0
## The constellation board (as the Starfall Sanctum's): five nodes (K centre offsets) and the order the mural shows.
const BOARD_NODES := [Vector3(-11, 2.6, -4), Vector3(-5.5, 3.0, 4), Vector3(0, 2.8, -5), Vector3(5.5, 3.0, 4), Vector3(11, 2.6, -4)]
const BOARD_ORDER := [2, 0, 3, 1, 4]
const DRESSING := {
	"floor": Color(0.56, 0.55, 0.52), "room_floor": Color(0.68, 0.67, 0.63),
	"wall": Color(0.62, 0.64, 0.7), "trim": Color(0.74, 0.7, 0.58),
	"moss": Color(0.74, 0.66, 0.42), "vein": Color(1.0, 0.74, 0.28),
	"water_deep": Color(0.55, 0.62, 0.78), "water_shallow": Color(0.74, 0.8, 0.92),
	"puddle": Color(0.6, 0.68, 0.82), "weed": Color(0.74, 0.66, 0.42),
	"coral": [Color(1.0, 0.85, 0.5), Color(0.8, 0.85, 0.95), Color(0.93, 0.88, 0.7)],
	"corner_props": ["crystals", "column", "rubble", "crystals"],
	"room_light": Color(0.95, 0.92, 0.82), "room_light_energy": 1.15,
	"room_lights": {"q": Color(1.0, 0.82, 0.55), "N": Color(1.0, 0.82, 0.55), "U": Color(1.0, 0.82, 0.55), "O": Color(0.85, 0.9, 1.0)},
	"bare_rooms": "O",
	"weed_share": 0.04, "sconce_share": 0.12, "rubble_share": 0.05, "ruin_share": 0.05,
	"room_themes": {"A": "hall", "B": "hall", "S": "hall", "D": "hall", "H": "bank", "N": "shrine", "q": "shrine", "U": "shrine"},
	"signatures": {
		"hall": [["pillar", 2], ["wall_broken", 2]],
		"bank": [["arch", 1], ["rubble", 2]],
		"shrine": [["arch", 3], ["pillar", 1]],
	},
}

var puzzle_store := {}
# Sun wing
var gate_g: PuzzleGate
var thorn: Thornglass
var eye: SunHazard
var posts: Array[MirrorPost] = []
var dial: SunDial
var chasm: JumpCourse
var anchors: Array[StarAnchor] = []
var teach_glare: SunHazard
var teach_beam: SunHazard
var hall_glare: SunHazard
var hall_beam: SunHazard
var hall_flares: Array[SunHazard] = []
var crown_glare: SunHazard
var crown_beam: SunHazard
# Moon wing
var span: MoonHazard
var veil: MoonHazard
var veil_anchors: Array[StarAnchor] = []
# Star wing
var board: ConstellationBoard
var board_gate: PuzzleGate
var gaps: Array[StarHazard] = []
# The top
var orrery_door: PuzzleGate
var waystone: Waystone
var shrine3: Shrine
var sun_hall: AmbushRoom
var moon_hall: AmbushRoom
var star_hall: AmbushRoom
var board_room: AmbushRoom
var crown_hall: AmbushRoom
var sovereign_room: AmbushRoom   # step 339 (R4-22): the Zenith Sovereign's arena (O)
var arena_dais: MeshInstance3D
var chest_n: Chest
var chests_m: Array[Chest] = []
var chest_v: Chest
## Set by the scene: true once the orrery waystone has been attuned (a saved flag); the next entry then starts beside it (plan D11).
var stone_attuned := Callable()


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = SkyreachField.CITADEL_BAND.x
	zone_max = SkyreachField.CITADEL_BAND.y
	entrance_z = ENTRANCE_Z
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	gap_marks = GAP_MARKS
	secret_hint = "The old stone here rings hollow..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.default
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	key_line = ""
	boss_title = "The Zenith Sovereign"
	room_frame = Tuning.CAMERA_ROOM_FRAME
	event_set = "aetherworks"   # a stand-in until Region 4's own event set (as RegionDef.skyreach's recipes)


static func make_layout(_p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""   # a place of its own: the way out is a door in the walled mouth
	return l


## The middle of the orrery arena: the contract point R4-22 builds the dais, the three rings and the isles round.
func arena_center() -> Vector3:
	return layout.room_center("O")


func _build() -> void:
	if run == null:
		run = DungeonRun.new(ID, mode)
	layout = make_layout(mode)
	_build_geometry()
	exit_door = DungeonDoor.new()
	exit_door.action_text = "leave %s" % NAME
	exit_door.title = "Way out"
	exit_door.frame_color = DRESSING.trim
	exit_door.glow_color = Color(1.0, 0.9, 0.6)
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	_build_sun_wing()
	_build_moon_wing()
	_build_star_wing()
	_build_crown()
	_build_arena()
	_build_secret_content()
	_urns("n")
	_seal_secrets()
	rooms = [sun_hall, moon_hall, star_hall, board_room, crown_hall, sovereign_room]
	var bb := layout.bounds().grow(120.0)
	var cloud := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = bb.size
	cloud.mesh = plane
	cloud.material_override = SkyKit.material("void")   # the starry deep (step 349)
	cloud.position = Vector3(bb.get_center().x, -40.0, bb.get_center().y)
	add_child(cloud)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))
	_sky_dress()


# --- The Sun wing ------------------------------------------------------------------------------------------

## A pergola of four posts with a shade patch under it (the Sun set's cool spot: a safe place in a glare zone).
func _shade_spot(at: Vector3, size: Vector2) -> Rect2:
	var half := size * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			LevelGeometry.box(self, at + Vector3(sx * half.x, 1.6, sz * half.y), Vector3(0.5, 3.2, 0.5),
				Color(0.55, 0.54, 0.5)).set_meta(Projectile.SHOTS_PASS, true)
	var mesh := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mesh.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.08, 0.14, 0.38)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position = at + Vector3(0, 0.05, 0)
	add_child(mesh)
	return Rect2(at.x - half.x, at.z - half.y, size.x, size.y)


func _persist(piece: Node, id: StringName) -> void:
	if "save_id" in piece:
		piece.save_id = id
	piece.save_key = PuzzleSave.key(ID, id)
	piece.store = puzzle_store


func _post(at: Vector3, d: Dictionary) -> MirrorPost:
	var p := MirrorPost.new()
	p.mirror_name = "mirror"
	p.start_yaw = d.start
	p.position = at
	add_child(p)
	return p


func _build_sun_wing() -> void:
	# The glare corridor alone: three cells of sunlight with one cool spot in the middle.
	var cells := layout.find("G")
	@warning_ignore("integer_division")
	var mid := layout.center_v(cells[cells.size() / 2])
	var shade := _shade_spot(mid, Vector2(3.6, 3.6))
	teach_glare = _sun(SunHazard.glare(mid, Vector2(5.0, 5.0 * cells.size()), [shade], mode))
	_plain("n")
	# The hall: the Sun set together (asleep until the doors slam), a Dawn Lion on watch before it.
	_patrol(PATROL, layout.room_center("A") + Vector3(6.0, 0.1, 0.0))
	sun_hall = _ambush("A", &"sun_hall", SUN_HALL_WAVES, "room", [{"wave": 1, "down": 0.5, "style": "rise",
		"at": layout.room_center("A") + Vector3(-12, 0, 4), "entries": [{"kind": "Starmote", "count": 3}]}])
	var c := layout.room_center("A")
	var shades: Array[Rect2] = [_shade_spot(c + Vector3(-10, 0, 3), Vector2(5, 5)), _shade_spot(c + Vector3(10, 0, 3), Vector2(5, 5))]
	hall_glare = _sun(SunHazard.glare(c + Vector3(0, 0, 2), Vector2(34, 14), shades, mode))
	hall_beam = _sun(SunHazard.beam(c + Vector3(22.2, 0, -7.5), PI * 0.5, 1.2, mode))
	hall_flares = [_sun(SunHazard.flare(c + Vector3(-1, 0, 5), 0.0, mode)), _sun(SunHazard.flare(c + Vector3(1, 0, -3), 1.5, mode))]
	_sleep_sun(false)
	sun_hall.sealed.connect(func(_r): _sleep_sun(true))
	sun_hall.cleared.connect(func(_r): _sleep_sun(false))
	shrine = _shrine(layout.room_center("q") + Vector3(3.0, 0, 0), &"shrine")
	_plain("q")
	# Puzzle 1: the sun-eye's own beam, two mirrors and a dial open the sun gate (the Dawn Sanctum's, in the room C).
	var cc := _plain("C")
	var m1 := _post(cc + MIRROR_1.at, MIRROR_1)
	var m2 := _post(cc + MIRROR_2.at, MIRROR_2)
	posts = [m1, m2]
	dial = SunDial.new()
	dial.position = cc + DIAL_1_AT
	_persist(dial, &"dial1")
	add_child(dial)
	eye = _sun(SunHazard.beam(cc + EYE_AT, PI, 0.0, mode))
	eye.mirrors_override = [m1.mirror, m2.mirror]
	eye.rest_mult = 0.8
	eye.guide = not dial.is_lit
	gate_g = PuzzleGate.new()
	gate_g.width = 5.2
	gate_g.key_name = "Sun gate"
	gate_g.hint = "Barred. A sun-dial in the west room opens it: turn the mirrors so the sunbeam lands on it."
	_place_across(gate_g, layout.find("g")[0])
	add_child(gate_g)
	dial.lit_changed.connect(func(dl: SunDial):
		run.add_key(StringName(dl.save_key))
		eye.guide = false
		gate_g.open()
		solved_beat("C", gate_g, "The dial locks. The Sun gate opens."))
	var sign_board := Interactable.label(self, "Turn the mirrors: send the sunbeam to the dial", Color(1.0, 0.85, 0.4), 3.0, 40)
	sign_board.position = cc + Vector3(0, 3.0, 14.0)
	# The thornglass: only the Sunlens burns it.
	thorn = Thornglass.new()
	thorn.size = Vector3(TileLayout.CELL + 0.2, LevelGeometry.WALL_HEIGHT, 0.8)
	_place_across(thorn, layout.find("t")[0])
	_persist(thorn, &"thornglass")
	add_child(thorn)
	thorn.burned.connect(func(w): run.add_key(StringName(w.save_key)))
	# The chasm (the Starhook): a JumpCourse pit under three star anchors, as the Dawn Sanctum's.
	var fcells := layout.find("f")
	var x0 := 99999.0
	var x1 := -99999.0
	var z0 := 99999.0
	var z1 := -99999.0
	for cl in fcells:
		var cp := layout.center_v(cl)
		x0 = minf(x0, cp.x - 2.5)
		x1 = maxf(x1, cp.x + 2.5)
		z0 = minf(z0, cp.z - 2.5)
		z1 = maxf(z1, cp.z + 2.5)
	chasm = JumpCourse.new()
	chasm.position = Vector3(x0, 0, z1)
	var pad := chasm.add(JumpPlatform.make(JumpPlatform.Kind.STATIC, Vector3((x1 - x0) * 0.5, -0.3, 2.5), Vector2(3, 3), 0.0))
	chasm.safe_fixed = pad
	chasm.set_pool(Rect2(0.0, -(z1 - z0), x1 - x0, z1 - z0), 0.0, "pit")
	add_child(chasm)
	_map_rect(Vector3((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5), Vector2(x1 - x0, z1 - z0), "water")
	for d in ANCHOR_AT:
		var a := StarAnchor.new()
		a.position = Vector3((x0 + x1) * 0.5, ANCHOR_Y, z1 - float(d))
		add_child(a)
		anchors.append(a)
	_plain("H")
	shrine2 = _shrine(layout.room_center("N") + Vector3(-8.0, 0, 0), &"shrine2")
	_plain("N")


## After a knock-out the ambush halls' suns go back to sleep with their waves (step 386: they burned on in an empty hall).
func reset_unfinished_rooms() -> void:
	super.reset_unfinished_rooms()
	if hall_glare:
		_sleep_sun(false)
	if crown_glare:
		crown_glare.set_active(false)
		crown_beam.set_active(false)


func _sleep_sun(awake: bool) -> void:
	for h in [hall_glare, hall_beam] + hall_flares:
		h.set_active(awake)


func hook_start() -> Vector3:
	return Vector3(anchors[0].position.x, 0.1, anchors[0].position.z + ANCHOR_AT[0] + 2.0)


func hook_landing() -> Vector3:
	return layout.room_center("N") + Vector3(0, 0.1, 3.5)


## Puzzle 1's beam resting on the dial: while the eye is live and its path crosses the dial, the dial warms.
func _physics_process(delta: float) -> void:
	if eye != null and dial != null and not dial.is_lit and eye.look() == &"live":
		if SunHazard.path_hits(eye.beam_path(), dial.global_position):
			dial.sun_hit(delta * PULSE_WARMS)


# --- The Moon wing -----------------------------------------------------------------------------------------

func _cells_centre(cells: Array) -> Vector3:
	var sum := Vector3.ZERO
	for c in cells:
		sum += layout.center_v(c)
	return sum / float(maxi(cells.size(), 1))


func _cells_size(cells: Array) -> Vector2:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-(1 << 20), -(1 << 20))
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	return Vector2(hi.x - lo.x + 1, hi.y - lo.y + 1) * TileLayout.CELL


func _anchor(at: Vector3, hidden := false) -> StarAnchor:
	var a := StarAnchor.new()
	a.hidden_until_lens = hidden
	a.position = at + Vector3(0, ANCHOR_HEIGHT, 0)
	add_child(a)
	return a


func _build_moon_wing() -> void:
	# The well and the tide ring each alone on a quiet corridor.
	for cell in layout.find("w"):
		_moon(MoonHazard.well(layout.center_v(cell), 0.0, mode))
	for cell in layout.find("T"):
		_moon(MoonHazard.tide(layout.center_v(cell), 0.0, mode))
	# The hall: the Moon set together (wells and a tide ring in the corners).
	moon_hall = _ambush("B", &"moon_hall", MOON_HALL_WAVES)
	var bc := layout.room_center("B")
	_moon(MoonHazard.well(bc + Vector3(-12.0, 0, -6.0), 0.0, mode))
	_moon(MoonHazard.well(bc + Vector3(12.0, 0, 6.0), 2.2, mode))
	_moon(MoonHazard.tide(bc + Vector3(0, 0, -9.0), 1.4, mode))
	_plain("m")
	# The fading span (the lesson from the Moonwell): walk it in its solid window.
	var sc: Array[Vector2i] = layout.find("b")
	span = MoonHazard.bridge(_cells_centre(sc), _cells_size(sc), 0.0, mode)
	span.tag = &"span"
	_moon(span)
	# The veil chasm: no floor, never solid. Its middle anchor shows only to the Sunlens; the Starhook crosses it.
	var vc: Array[Vector2i] = layout.find("V")
	veil = MoonHazard.bridge(_cells_centre(vc), _cells_size(vc), 0.0, mode)
	veil.chasm = true
	_moon(veil)
	var edge := veil.size.y * 0.5
	veil_anchors = [_anchor(veil.position + Vector3(0, 0, edge + 1.0)), _anchor(veil.position, true),
		_anchor(veil.position + Vector3(0, 0, -(edge + 1.0)))]
	veil_anchors[1].thread(veil_anchors[0].position)


# --- The Star wing -----------------------------------------------------------------------------------------

func _build_star_wing() -> void:
	var i := 0
	for cell in layout.find("s"):
		_star(StarHazard.star(layout.center_v(cell), i * 4.85, mode))
		i += 1
	for cell in layout.find("c"):
		var at := layout.center_v(cell)
		var half := TileLayout.CELL * 0.5 - 0.3
		_star(StarHazard.lines([at + Vector3(-half, 0, 0), at + Vector3(half, 0, 0)], true, false, i * 1.7, mode))
		i += 1
	# The hex hall: stars and a constellation together (lines stay low, so the room can always be crossed).
	star_hall = _ambush("S", &"star_hall", STAR_HALL_WAVES)
	var sc := layout.room_center("S")
	for off in [Vector3(-12, 0, -7), Vector3(12, 0, 7), Vector3(0, 0, 0)]:
		_star(StarHazard.star(sc + off, i * 2.1, mode))
		i += 1
	_star(StarHazard.lines([sc + Vector3(-15, 0, 8), sc + Vector3(-4, 0, 6), sc + Vector3(7, 0, 9), sc + Vector3(16, 0, 6)],
		true, false, 0.8, mode))
	_plain("v")
	# The board room: hook the nodes in the order the mural shows; its gate opens the way on.
	board_room = _ambush("K", &"board", BOARD_WAVES)
	var kc := layout.room_center("K")
	_star(StarHazard.star(kc + Vector3(-16, 0, 6), 2.4, mode))
	board_gate = PuzzleGate.new()
	board_gate.width = 5.2
	board_gate.key_name = "Starlit gate"
	board_gate.hint = "Barred. The constellation on the wall opens it."
	_place_across(board_gate, layout.find("k")[0])
	add_child(board_gate)
	board = ConstellationBoard.new()
	board.position = kc
	var pts: Array[Vector3] = []
	for p in BOARD_NODES:
		pts.append(p)
	board.node_points = pts
	var ord: Array[int] = []
	for o in BOARD_ORDER:
		ord.append(o)
	board.order = ord
	board.opens = [board_gate]
	board.mural_at = Vector3(0, 3.4, -layout.room_size("K").y * 0.5 + 1.0)
	_persist(board, &"board")
	add_child(board)
	board.solved.connect(func(b):
		run.add_key(StringName(b.save_key))
		solved_beat("K", board_gate, "The constellation holds. The Starlit gate opens, to the north."))


# --- The crown hall (all three sets), the last shrine, the orrery's door ----------------------------------------

func _build_crown() -> void:
	crown_hall = _ambush("D", &"crown", CROWN_WAVES, "room", [{"wave": 2, "down": 0.5, "style": "rise",
		"at": layout.room_center("D") + Vector3(-18, 0, 6), "entries": [{"kind": "Starmote", "count": 3}]}])
	var c := layout.room_center("D")
	# Sun: a glare with two cool spots and a beam (asleep until the doors slam).
	var shades: Array[Rect2] = [_shade_spot(c + Vector3(-22, 0, 0), Vector2(5, 5)), _shade_spot(c + Vector3(22, 0, 0), Vector2(5, 5))]
	crown_glare = _sun(SunHazard.glare(c + Vector3(0, 0, 2), Vector2(56, 14), shades, mode))
	crown_beam = _sun(SunHazard.beam(c + Vector3(-31.2, 0, -8.0), -PI * 0.5, 0.6, mode))
	crown_glare.set_active(false)
	crown_beam.set_active(false)
	crown_hall.sealed.connect(func(_r):
		crown_glare.set_active(true)
		crown_beam.set_active(true))
	crown_hall.cleared.connect(func(_r):
		crown_glare.set_active(false)
		crown_beam.set_active(false)
		if orrery_door:
			orrery_door.open())
	# Moon and Star: wells and a tide ring, falling stars and a low constellation line (always awake, as in their wings).
	_moon(MoonHazard.well(c + Vector3(-9.0, 0, -8.0), 0.0, mode))
	_moon(MoonHazard.well(c + Vector3(9.0, 0, 8.0), 2.2, mode))
	_moon(MoonHazard.tide(c + Vector3(0, 0, -10.0), 1.0, mode))
	_star(StarHazard.star(c + Vector3(-16, 0, 8), 0.6, mode))
	_star(StarHazard.star(c + Vector3(16, 0, -8), 3.0, mode))
	_star(StarHazard.lines([c + Vector3(-6, 0, 12), c + Vector3(6, 0, 12)], true, false, 1.7, mode))
	# The last shrine and the waystone (plan D11): quick retries for the master.
	shrine3 = _shrine(layout.room_center("U") + Vector3(-5.0, 0, 0), &"shrine3")
	_plain("U")
	waystone = Waystone.new()
	waystone.stone_id = ORREY_STONE
	waystone.display_name = "Orrery waystone"
	waystone.attuned_prompt = "leave the citadel (you will return here)"
	waystone.position = layout.room_center("U") + Vector3(5.0, 0, 0)
	add_child(waystone)
	# The door into the orrery opens when the crown hall falls.
	orrery_door = PuzzleGate.new()
	orrery_door.width = 5.2
	orrery_door.key_name = "Orrery door"
	orrery_door.hint = "The orrery's door stays shut while the crown hall stands."
	_place_across(orrery_door, layout.find("d")[0])
	add_child(orrery_door)


## The arena (step 339, R4-22): the pale dais, the three ring bands inlaid in the floor (the Sovereign's glowing rings turn
## over them) and the Zenith Sovereign itself, alone on the dais (a placed NORMAL entry; it calls its own warband in phase 1, step 366), as the Astrarch's
## room. The Sovereign is told the arena's centre and radius, so every reach is measured from the contract above. The ambush
## draws a seed, so the dungeon's random stream is put back after it.
func _build_arena() -> void:
	_plain("O")
	var c := arena_center()
	arena_dais = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = DAIS_RADIUS
	cm.bottom_radius = DAIS_RADIUS
	cm.height = 0.3
	arena_dais.mesh = cm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.82, 0.7)
	arena_dais.material_override = m
	arena_dais.position = c + Vector3(0, 0.15, 0)
	add_child(arena_dais)
	var band_cols := [Color(0.62, 0.5, 0.2), Color(0.5, 0.54, 0.62), Color(0.62, 0.62, 0.66)]   # dim Sun gold, Moon silver, Star white
	for i in 3:
		var bm := MeshInstance3D.new()
		bm.mesh = _flat_ring(RING_RADII[i] - RING_WIDTH * 0.5, RING_RADII[i] + RING_WIDTH * 0.5)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = band_cols[i]
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		bm.material_override = bmat
		bm.position = c + Vector3(0, 0.03, 0)
		add_child(bm)
		_bands.append(bm)
	var rng_state := rng.state
	sovereign_room = _ambush("O", &"boss", [
		[{"kind": "Zenith Sovereign", "count": 1, "at": Vector3.ZERO, "variant": Enums.Variant.NORMAL}],
	], "boss")
	rng.state = rng_state
	sovereign_room.level_bonus = 3


## A flat annulus (r0 to r1) lying on the floor: one ring band of the orrery.
static func _flat_ring(r0: float, r1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 96
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p00 := Vector3(cos(a0) * r0, 0, sin(a0) * r0)
		var p01 := Vector3(cos(a1) * r0, 0, sin(a1) * r0)
		var p10 := Vector3(cos(a0) * r1, 0, sin(a0) * r1)
		var p11 := Vector3(cos(a1) * r1, 0, sin(a1) * r1)
		for v in [p00, p10, p11, p00, p11, p01]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


# --- Phase 3: the orrery breaks (step 342, R4-23) ----------------------------------------------------------------

var shattered := false
var phase3_spans: Array = []      # the MoonHazard bridges
var phase3_anchors: Array = []
var shield_mirror: SunMirror
var _bands: Array = []
var _dropped: Array = []          # [body, y] of the arena floor strips that fell
var _phase3_nodes: Array = []
var _shield_lens := SunLens.new()


## The Sovereign's phase 3 (its `shattered_now`): room O's floor strips fall to the cloud sea (their collision goes at once; a
## 2 s sink for the eye) and the isles, bridges, rim anchors and the Sun isle's mirror rise in their place.
func shatter() -> void:
	if shattered:
		return
	shattered = true
	var c := arena_center()
	for n in get_children():
		if n is StaticBody3D and absf((n as Node3D).position.y + 0.5) < 0.01 and in_boss_arena((n as Node3D).position):
			var b := n as StaticBody3D
			var tw := b.create_tween() if b.is_inside_tree() else null
			_dropped.append([b, b.position.y, b.collision_layer, tw])
			b.collision_layer = 0
			if tw != null:
				tw.tween_property(b, "position:y", b.position.y - 40.0, 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_callback(func(): b.visible = false)
			else:
				b.visible = false
	for bm in _bands:
		(bm as Node3D).visible = false
	for i in ISLES.size():
		var o: Vector2 = ISLES[i][0]
		var r: float = ISLES[i][1]
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = r
		shape.height = 1.0
		cs.shape = shape
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r * 0.55   # a floating isle tapers under its top
		cm.height = 3.0
		mi.mesh = cm
		mi.position = Vector3(0, -1.0, 0)
		mi.material_override = SkyKit.material("stone")
		body.add_child(mi)
		var rim := MeshInstance3D.new()
		rim.mesh = _flat_ring(r - 0.35, r)
		rim.material_override = SkyKit.material("vein")
		rim.position = Vector3(0, 0.52, 0)
		body.add_child(rim)
		body.position = c + Vector3(o.x, -0.5, o.y)
		add_child(body)
		_phase3_nodes.append(body)
	for i in SPANS.size():
		var o: Vector2 = SPANS[i][0]
		var h := MoonHazard.bridge(c + Vector3(o.x, 0, o.y), SPANS[i][1], 1.75 * i, mode)
		add_child(h)
		phase3_spans.append(h)
		_phase3_nodes.append(h)
	for o in HOOKS:
		var a := _anchor(c + Vector3((o as Vector2).x, 0, (o as Vector2).y))
		a.kindle()
		phase3_anchors.append(a)
		_phase3_nodes.append(a)
	shield_mirror = SunMirror.new()
	add_child(shield_mirror)
	shield_mirror.global_position = c + Vector3(SUN_MIRROR.x, 0, SUN_MIRROR.y)
	shield_mirror.look_at(shield_mirror.global_position + SUN_MIRROR_NORMAL, Vector3.UP)
	_phase3_nodes.append(shield_mirror)
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	sea.mesh = plane
	sea.material_override = SkyKit.material("void")   # the starry deep (step 349)
	sea.position = c + Vector3(0, -14.0, 0)
	add_child(sea)
	_phase3_nodes.append(sea)


## It fell (or the fight reset): the orrery settles and the floor comes back, so the portal and a retry walk on solid ground.
func mend() -> void:
	if not shattered:
		return
	shattered = false
	for n in _phase3_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_phase3_nodes.clear()
	phase3_spans.clear()
	phase3_anchors.clear()
	shield_mirror = null
	for d in _dropped:
		var b: StaticBody3D = d[0]
		if d[3] != null and (d[3] as Tween).is_valid():
			(d[3] as Tween).kill()
		if is_instance_valid(b):
			b.position.y = d[1]
			b.collision_layer = d[2]
			b.visible = true
	_dropped.clear()
	for bm in _bands:
		(bm as Node3D).visible = true


## Where the shield's beam is fired from (the Sun isle, beside its mirror) and the beam itself, for the bot as the Dawn
## Sanctum's lens puzzle does it: the trace a Sunlens held at LENS_SPOT and aimed LENS_AIM would make, applied `seconds`.
func lens_spot() -> Vector3:
	return arena_center() + Vector3(LENS_SPOT.x, 0, LENS_SPOT.y)


func fire_shield_lens(boss: ZenithSovereign, seconds: float) -> Dictionary:
	var targets: Array = [boss._shield] if boss != null and is_instance_valid(boss._shield) else []
	var res := SunLens.trace(get_world_3d() if is_inside_tree() else null, lens_spot() + Vector3(0, Tuning.LENS_HEIGHT, 0),
		LENS_AIM, [shield_mirror] if is_instance_valid(shield_mirror) else [], targets, [])
	if seconds > 0.0:
		_shield_lens.apply(res, seconds)   # one step of `seconds`: the bot pays the shield's whole ZS_SHIELD_SUN
	return res


func in_boss_arena(p: Vector3) -> bool:
	return layout.room_rect("O").has_point(layout.cell_of(p))


func open_portal() -> ReturnPortal:
	if is_instance_valid(portal):
		return portal
	portal = ReturnPortal.new()
	portal.position = arena_center() + Vector3(0, 0, ARENA_RADIUS - 4.0)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


## The door's way in, or, once the waystone is attuned (saved), beside the shrine at the orrery's door with that door open:
## a retry for the master costs no walk through the wings (plan D11).
func arrival_point() -> Vector3:
	if stone_attuned.is_valid() and stone_attuned.call() and orrery_door != null:
		orrery_door.open_now()
		return layout.room_center("U") + Vector3(0, 0.1, 3.0)
	return super.arrival_point()


# --- Secrets -----------------------------------------------------------------------------------------------

func _build_secret_content() -> void:
	# Y: the urn vault by the start (every urn real) and a chest.
	chest_n = _chest(layout.room_center("n") + Vector3(0, 0, 0.5), "hidden_chest")
	# X: the Moon wing's reward room: two chests under a low gravity pocket.
	var mc := layout.room_center("m")
	_moon(MoonHazard.low_gravity(mc, layout.room_size("m")))
	for off in [Vector3(-3.0, 0, -3.5), Vector3(3.0, 0, 3.5)]:
		chests_m.append(_chest(mc + off, "hidden_chest"))
	# Z: the Star vault: two low constellation lines out of step guard its chest.
	var vc := _plain("v")
	_star(StarHazard.lines([vc + Vector3(-6.5, 0, 3.0), vc + Vector3(6.5, 0, 3.0)], true, false, 0.0, mode))
	_star(StarHazard.lines([vc + Vector3(-6.5, 0, -1.0), vc + Vector3(6.5, 0, -1.0)], true, false, 2.9, mode))
	chest_v = _chest(vc + Vector3(0, 0, -5.4), "hidden_chest")


# --- Look: the R4-05 kit -----------------------------------------------------------------------------------

func _sky_prop(id: StringName, at: Vector3, p_scale: float, yaw: float = 0.0) -> void:
	if not SkyKit.has(id):
		return
	var m := SkyKit.mesh(id)
	if m == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.scale = Vector3.ONE * p_scale
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _sky_dress() -> void:
	for ch in ["N", "H", "q", "U"]:
		var c := layout.room_center(ch)
		var hs := layout.room_size(ch) * 0.5 - Vector2(2.0, 2.0)
		_sky_prop(&"star_sapling", c + Vector3(-hs.x, 0, -hs.y), 1.4, 0.4)
		_sky_prop(&"star_sapling", c + Vector3(hs.x, 0, -hs.y), 1.2, 2.1)
	for ch in ["A", "B", "S", "D"]:
		var c := layout.room_center(ch)
		_sky_prop(&"vein_crystal", c + Vector3(-14, 0, -7), 1.5, 0.3)
		_sky_prop(&"vein_crystal", c + Vector3(14, 0, 7), 1.3, 1.9)
	var oc := arena_center()
	_sky_prop(&"star_tree_b", oc + Vector3(-26, 0, -26), 1.6, 0.8)
	_sky_prop(&"star_tree_a", oc + Vector3(26, 0, -26), 1.6, 2.4)
	if chasm != null:
		for i in 4:
			_sky_prop(&"cloud_bank", chasm.position + Vector3(12.5, 0.45, -3.0 - 5.0 * i), 1.1, float(i))
	_sky_prop(&"cloud_bank", veil.position + Vector3(0, -3.5, 0), 1.6, 0.5)


func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for arr in [suns, moons, stars]:
		for h in arr:
			out.append(h.position)
	var nodes: Array = [shrine, shrine2, shrine3, gate_g, thorn, board_gate, board, orrery_door, waystone, exit_door, dial, portal]
	nodes.append_array(chests + posts + anchors + veil_anchors + secret_walls.values() + urns + triggers)
	for nd in nodes:
		if is_instance_valid(nd):
			out.append(nd.position)
	for r in rooms:
		out.append_array(r.emergence_spots())
	for cell in layout.find("e"):
		out.append(layout.center_v(cell))
	for ch in "HNU":
		out.append(layout.room_center(ch))
	out.append(arena_center())
	return out


# --- Run ---------------------------------------------------------------------------------------------------

func restore_run() -> void:
	for k in run.keys:
		if String(k).begins_with(String(ID) + "/"):
			puzzle_store[String(k)] = true
	dial.apply_solved()
	thorn.apply_solved()
	board.apply_solved()
	if dial.is_lit:
		gate_g.open_now()
	if board.is_solved:
		solved_beat("K", board_gate, "", true)


func is_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	match ch:
		"f", "V", "b": return true   # a chasm and the fading span: the hook crosses, a walker would fall
		"g": return gate_g != null and not gate_g.is_open
		"t": return thorn != null and not thorn.is_burned
		"k": return board_gate != null and not board_gate.is_open
		"d": return orrery_door != null and not orrery_door.is_open
		"?": return sealed_blocked(cell)
	if secrets.has(ch):
		var w: BreakableWall = secret_walls.get(ch)
		return w == null or not w.is_broken
	return false


## Where a knock-out sends you: the last shrine you rested at (the entrance's door before the first). Dying in the orrery
## sends you to the shrine at its door (plan D11).
func checkpoint_position() -> Vector3:
	var s := shrine
	if run and run.checkpoint == &"shrine2":
		s = shrine2
	elif run and run.checkpoint == &"shrine3":
		s = shrine3
	var at := s.global_position if s.is_inside_tree() else position + s.position
	return at + Vector3(-2.5, 0.1, 0)


## Where the bot stands to burn the thornglass: the corridor cell south of it, facing north.
func lens_front() -> Vector3:
	return layout.center_v(layout.find("t")[0]) + Vector3(0, 0, TileLayout.CELL)


## Where the bot (and a curious player) should go, in order: the glare corridor, the urn vault, the Sun hall, shrine 1, the
## mirror room (both mirrors, the dial), the sun gate, the thornglass (Sunlens), the chasm (three hooks), shrine 2, the well and
## tide corridors, the Moon hall and its secret room, the span, the veil chasm (the lens shows the middle anchor; three hooks),
## the star corridors, the Star hall and its vault, the board room and its five hooks, the gate, the crown hall, shrine 3, the
## door and the arena.
func route() -> Array:
	var gl := layout.find("G")
	var kc := layout.room_center("K")
	var sp: Array[Vector2i] = layout.find("b")
	var out: Array = [
		{"at": layout.center_v(gl[0]) + Vector3(0, 0, 3.5)},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("n"), "action": "chests"},
		{"at": layout.room_center("n") + Vector3(0, 0, -3.5), "action": "urns"},
		{"at": layout.room_center("A")},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": posts[0].position + Vector3(0, 0, 1.6), "action": "mirror", "post": 0, "presses": 2},
		{"at": posts[1].position + Vector3(0, 0, 1.6), "action": "mirror", "post": 1, "presses": 3},
		{"at": layout.room_center("C") + Vector3(0, 0, 9.0), "action": "dial"},
		{"at": layout.center_v(layout.find("g")[0]) + Vector3(0, 0, 3.0), "action": "gate"},
		{"at": lens_front(), "action": "lens"},
		{"at": hook_start(), "action": "hook", "anchor": anchors[0]},
		{"action": "hook", "anchor": anchors[1], "at": anchors[1].position},
		{"action": "hook", "anchor": anchors[2], "at": anchors[2].position, "to": hook_landing()},
		{"at": shrine2.position + Vector3(2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": layout.room_center("B")},
		{"at": secret_front("X"), "action": "secret", "mark": "X"},
		{"at": layout.room_center("m") + Vector3(0, 0, 4.0), "action": "chests"},
		{"at": layout.center_v(sp[0]) + Vector3(0, 0, TileLayout.CELL * 1.5), "to": layout.center_v(sp[sp.size() - 1]) + Vector3(0, 0, -TileLayout.CELL * 1.5),
			"action": "span"},
		{"at": veil_anchors[0].position + Vector3(0, -ANCHOR_HEIGHT, 1.0), "action": "lens", "anchor": veil_anchors[1]},
		{"at": veil_anchors[0].position + Vector3(0, -ANCHOR_HEIGHT, 1.0), "action": "hook", "anchor": veil_anchors[0]},
		{"action": "hook", "anchor": veil_anchors[1]},
		{"action": "hook", "anchor": veil_anchors[2], "to": veil_anchors[2].position + Vector3(0, -ANCHOR_HEIGHT, -2.0)},
		{"at": layout.room_center("S")},
		{"at": secret_front("Z"), "action": "secret", "mark": "Z"},
		{"at": layout.room_center("v") + Vector3(0, 0, 2.0)},
		{"at": layout.room_center("v") + Vector3(0, 0, -3.0), "action": "chests"},
		{"at": layout.room_center("S") + Vector3(0, 0, -10.0)},
		{"at": kc + Vector3(0, 0, 8.0)},
	]
	for i in BOARD_ORDER:
		var n: Vector3 = BOARD_NODES[i]
		out.append({"at": kc + Vector3(n.x * 0.5, 0, 5.0), "action": "hook", "anchor": board.anchors[i],
			"to": kc + Vector3(n.x, 0, n.z), "board": true})
	out.append_array([
		{"at": layout.center_v(layout.find("k")[0]) + Vector3(0, 0, 5.0), "action": "board_gate"},
		{"at": layout.room_center("D")},
		{"at": shrine3.position + Vector3(2.5, 0, 0), "action": "shrine", "shrine": 2},
		{"at": layout.center_v(layout.find("d")[0]) + Vector3(0, 0, 5.0), "action": "door"},
		{"at": arena_center(), "action": "end"},
	])
	return out
