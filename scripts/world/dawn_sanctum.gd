class_name DawnSanctum
extends DungeonBase
## Region 4's first sanctum (PLAN-region4 row R4-15, step 322): the Dawn Sanctum, the Sun set, always the first. Text map and
## checks: tools/dawn_map.py (its docstring is the key and the route). One ambush, two shrines, two secret walls, one event
## spot, the Sun set's hazards taught alone and then combined, two mirror-and-dial puzzles, a Starhook chain across the
## chasm, and an EMPTY Royal arena (M): a round sun-court with four shade pillars and four turnable mirrors, where the
## Solarch's row (R4-16) adds the fight. The twist: the Sunlens is won from the Solarch and the way out is a lens puzzle.
##   glare corridor G (taught alone) -> hall A (a Dawn Lion patrol) -> shrine q -> sunbeam corridor b (taught alone)
##   -> the Sun Hall B (the ambush: glare, a beam and flares together) -> west to the mirror room C (puzzle 1: the sun-eye's
##   own beam, two mirrors, a dial; the gate g) -> the south bank H -> the chasm f (three star anchors) -> the north bank N
##   (shrine 2) -> the court M. Exit: M east -> the lens room L (puzzle 2) -> the portal alcove P.
## Secrets: Y (near the start; urns and a chest) and X (a flare run to a chest).

const ID := SkyreachField.DAWN_ID
const NAME := "Dawn Sanctum"
const ZONE_MIN := 35
const ZONE_MAX := 40
const ENTRANCE_Z := 13.0
## Glyphs as in tools/dawn_map.py: rooms M L P N H B A q C n m; f the chasm, g the gate puzzle 1 opens, G the glare corridor,
## b the sunbeam corridor, e the event spot, Y / X the secret passages, E the entrance.
const MAP := [
	"#############################################",
	"##################MMMMMMMMM##################",
	"##################MMMMMMMMM##################",
	"##################MMMMMMMMM##LLLLL###########",
	"##################MMMMMMMMM##LLLLL###########",
	"##################MMMMMMMMM..LLLLL###########",
	"##################MMMMMMMMM##LLLLL#PPP#######",
	"##################MMMMMMMMM##LLLLL.PPP#######",
	"##################MMMMMMMMM########PPP#######",
	"##################MMMMMMMMM##################",
	"######################.######################",
	"####################NNNNN####################",
	"####################NNNNN####################",
	"####################NNNNN####################",
	"####################fffff####################",
	"####################fffff####################",
	"####################fffff####################",
	"####################fffff####################",
	"####################HHHHH####################",
	"####################HHHHH####################",
	"#####CCCCCCC########HHHHH####################",
	"#####CCCCCCC##########g######################",
	"#####CCCCCCC######BBBBBBBBB#mmm##############",
	"#####CCCCCCC......BBBBBBBBBXmmm##############",
	"#####CCCCCCC#...##BBBBBBBBB#mmm##############",
	"#####CCCCCCC#.e.##BBBBBBBBB##################",
	"#####CCCCCCC#...######.######################",
	"######################.######################",
	"######################b######################",
	"######################.######################",
	"###################AAAAAAA###################",
	"###################AAAAAAA#qqq###############",
	"###################AAAAAAA.qqq###############",
	"###################AAAAAAA#qqq###############",
	"###################AAAAAAA###################",
	"######################.######################",
	"######################G#nnn##################",
	"######################GYnnn##################",
	"######################G#nnn##################",
	"######################.######################",
	"######################.######################",
	"######################.######################",
	"######################.######################",
	"######################E######################",
]
const ORIGIN_COL := 22
const BOTTOM_Z := 10.0
const ROOM_CHARS := "MLPNHBAqCnm"
## Secret passage -> the room it hides: the urn vault (near the start) and the flare run.
const SECRETS := {"Y": "n", "X": "m"}
const SECRET_MARKS := "YX"
const HARD_EXTRAS := ["Skyrake", "Starmote", "Aurorawing", "Cloudmaw"]
const PATROL := "Dawn Lion"
const URNS := {"n": [Vector3(-3.5, 0, -4.5), Vector3(3.4, 0, -4.6), Vector3(3.5, 0, 4.2)]}

## The Sun Hall's two waves (Normal budget 11 each: 7.0 and 8.0). Skyrake and Starmote swarm, Aurorawing and Prism Sentry
## shoot, the Sentinel and the Comet Toad are the heavy ones, the Cloudmaw rises from the floor.
const HALL_WAVES := [
	[{"kind": "Skyrake", "count": 4}, {"kind": "Aurorawing", "count": 2}, {"kind": "Starshell Sentinel", "count": 1}],
	[{"kind": "Comet Toad", "count": 1}, {"kind": "Prism Sentry", "count": 2}, {"kind": "Starmote", "count": 4},
		{"kind": "Cloudmaw", "count": 1, "style": "burrow"}],
]

## Puzzle 1 (the mirror room C), local to the room's middle: the sun-eye on the north side shoots south; mirror 1 sends it
## east, mirror 2 north onto the dial. Start yaws are two and three presses short of the solution.
const EYE_AT := Vector3(-6, 0, -13.5)
const MIRROR_1 := {"at": Vector3(-6, 0, 4), "start": 225.0, "solved": 315.0}
const MIRROR_2 := {"at": Vector3(4, 0, 4), "start": 270.0, "solved": 45.0}
const DIAL_1_AT := Vector3(4, 0, -6)
## Puzzle 2 (the lens room L), local to the room's middle: a wall at x = WALL_X splits it. The east half holds the dial and
## the way to the portal. The only gap in the wall is a glass pane (shots pass, you do not) at z -7..-5 and the gate (z 7.4..12.6).
## From LENS_STAND aim up-right (north-east): the beam meets the mirror, turns south-east through the pane and lights the dial.
const WALL_X := 4.0
const PANE_Z := Vector2(-7.0, -5.0)
const LENS_STAND := Vector3(-2, 0, -6)
const LENS_AIM := Vector3(1, 0, -1)
const LENS_MIRROR := {"at": Vector3(1, 0, -9), "start": 90.0, "solved": 180.0}
const LENS_DIAL_AT := Vector3(7, 0, -3)
const LENS_DIAL_RADIUS := 1.2
const LENS_GATE_Z := 10.0
## The chasm's three star anchors, metres in from the south bank along the spine (the last hangs over the north bank).
const ANCHOR_AT := [7.0, 14.0, 21.0]
const ANCHOR_Y := 2.4
## The court: four shade pillars on the diagonals and four mirrors on the axes (local to the court's middle).
const COURT_PILLAR := 10.0
const COURT_MIRROR := 17.0
const COURT_SHADE := 6.0
## Where the court's flares strike (local to its middle), in the order they wake: clear of the mirrors and of every pillar's
## shade, so a Glare always has a cool place no flare reaches. `FLARE_SHARE_AT` staggers them (how far into its rest each wakes).
const FLARE_AT := [Vector3(-6.5, 0, 3.5), Vector3(6.5, 0, 3.5), Vector3(0, 0, -8), Vector3(0, 0, 12.5),
	Vector3(-14, 0, -3.5), Vector3(14, 0, -3.5)]
const FLARE_SHARE_AT := [0.5, 0.0, 0.8, 0.25, 0.65, 0.1]
## The court's two sun-eyes on the rim (step 365): each shoots at a court mirror across the middle, so where the mirrors have
## turned decides where the light goes on. The first leg crosses no pillar's shade.
const COURT_EYE_RANGE := 80.0   # across the court and back off a mirror
const COURT_EYES := [{"at": Vector3(-19, 0, -5), "to": Vector3(COURT_MIRROR, 0, 0)},
	{"at": Vector3(5, 0, 19), "to": Vector3(0, 0, -COURT_MIRROR)}]

const DRESSING := {
	"floor": Color(0.5, 0.49, 0.45), "room_floor": Color(0.62, 0.6, 0.54),
	"wall": Color(0.7, 0.69, 0.64), "trim": Color(0.55, 0.54, 0.5),
	"moss": Color(0.74, 0.66, 0.42), "vein": Color(1.0, 0.74, 0.28),
	"water_deep": Color(0.62, 0.7, 0.82), "water_shallow": Color(0.78, 0.84, 0.92),
	"puddle": Color(0.7, 0.74, 0.8), "weed": Color(0.74, 0.66, 0.42),
	"coral": [Color(1.0, 0.85, 0.5), Color(0.93, 0.88, 0.7)],
	"corner_props": ["crystals", "column", "crystals", "rubble"],
	"room_light": Color(1.0, 0.9, 0.65), "room_light_energy": 1.2,
	"room_lights": {"q": Color(1.0, 0.82, 0.55), "N": Color(1.0, 0.82, 0.55), "M": Color(1.0, 0.92, 0.7)},
	"bare_rooms": "ML",
	"weed_share": 0.1, "sconce_share": 0.1, "rubble_share": 0.06, "ruin_share": 0.05,
	"room_themes": {"A": "hall", "B": "hall", "C": "hall", "H": "bank", "N": "shrine", "q": "shrine", "P": "shrine"},
	"signatures": {
		"hall": [["pillar", 2], ["wall_broken", 2]],
		"bank": [["arch", 1], ["rubble", 2]],
		"shrine": [["arch", 3], ["pillar", 1]],
	},
}

signal lens_granted(player: PlayerController)
signal solarch_fell

var gate_g: PuzzleGate
var lens_gate: PuzzleGate
var north_shrine: Shrine
var puzzle_store := {}
## Puzzle 1: the sun-eye, its two mirrors and its dial.
var eye: SunHazard
var posts: Array[MirrorPost] = []
var dial: SunDial
## Puzzle 2: the lens room.
var lens_post: MirrorPost
var lens_dial: SunDial
var lens_origin := Vector3.ZERO     # the middle of room L
var chasm: JumpCourse
var anchors: Array[StarAnchor] = []
var court_posts: Array[MirrorPost] = []
var court_pillars: Array[Vector3] = []
var court_shades: Array[Rect2] = []
var court_pillar_nodes: Array[StaticBody3D] = []
var court_live: Array[bool] = []          # a pillar that has fallen casts no shade (the Solarch's phase 3)
var court_flares: Array[SunHazard] = []   # asleep until the Solarch's phases wake them
var court_eyes: Array[SunHazard] = []     # the sun-eyes, the same
var solarch_room: AmbushRoom
var hall: AmbushRoom
var teach_glare: SunHazard
var teach_beam: SunHazard
var hall_glare: SunHazard
var hall_beam: SunHazard
var run_flares: Array[SunHazard] = []
var sunlens_won := false
var _lens := SunLens.new()


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = ZONE_MIN
	zone_max = ZONE_MAX
	entrance_z = ENTRANCE_Z
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	secret_hint = "The white stone here rings hollow..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.default
	hard_extras = HARD_EXTRAS
	urn_spots = URNS
	boss_title = "The Solarch"
	room_frame = Tuning.CAMERA_ROOM_FRAME
	event_set = "aetherworks"   # a stand-in until Region 4's own event set (as RegionDef.skyreach's recipes)


static func make_layout(_p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""   # a place of its own: the way out is a door in the walled mouth
	return l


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
	_build_teaching()
	SkyMurals.place_in(self, SkyMurals.for_dungeon(ID))   # step 346: the star murals
	# The hall: a Dawn Lion on watch (a royal guard of the Solarch, R4-09).
	_patrol(PATROL, layout.room_center("A") + Vector3(6.0, 0.1, 0.0))
	shrine = _shrine(layout.room_center("q") + Vector3(3.0, 0, 0), &"shrine")
	_plain("q")
	_plain("A")
	_build_sun_hall()
	_build_puzzle_one()
	_build_chasm()
	north_shrine = _shrine(layout.room_center("N") + Vector3(-8.0, 0, 0), &"shrine2")
	shrine2 = north_shrine
	_plain("N")
	_plain("H")
	_build_court()
	_build_lens_room()
	_plain("P")
	_build_secret_content()
	for room in URNS:
		_urns(String(room))
	_seal_secrets()
	rooms = [hall, solarch_room]
	var bb := layout.bounds().grow(30.0)
	_water(Vector3(bb.get_center().x, 0, bb.get_center().y), bb.size)
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))
	_sky_dress()


## The return portal: in the alcove P (the real fight, R4-16, opens it when the Solarch falls).
func open_portal() -> ReturnPortal:
	if is_instance_valid(portal):
		return portal
	portal = ReturnPortal.new()
	portal.position = layout.room_center("P")
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


# --- Sun set: taught alone, then together -----------------------------------------------------------------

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


func _build_teaching() -> void:
	# The glare corridor alone: three cells of sunlight with one cool spot in the middle (stop in it; shade cools you).
	var cells := layout.find("G")
	var mid := layout.center_v(cells[cells.size() / 2])
	var shade := _shade_spot(mid, Vector2(3.6, 3.6))
	teach_glare = _sun(SunHazard.glare(mid, Vector2(5.0, 5.0 * cells.size()), [shade], mode))
	# The sunbeam corridor alone: a sun-eye in the wall, one line across the corridor on a slow cycle.
	var b := layout.center_v(layout.find("b")[0])
	teach_beam = _sun(SunHazard.beam(b + Vector3(-2.4, 0, 0), -PI * 0.5, 0.0, mode))


func _build_sun_hall() -> void:
	hall = _ambush("B", &"sun_hall", HALL_WAVES, "room", [{"wave": 1, "down": 0.5, "style": "rise",
		"at": layout.room_center("B") + Vector3(-12, 0, 4), "entries": [{"kind": "Starmote", "count": 3}]}])
	var c := layout.room_center("B")
	var s1 := _shade_spot(c + Vector3(-10, 0, 3), Vector2(5, 5))
	var s2 := _shade_spot(c + Vector3(10, 0, 3), Vector2(5, 5))
	var shades: Array[Rect2] = [s1, s2]
	hall_glare = _sun(SunHazard.glare(c + Vector3(0, 0, 2), Vector2(34, 14), shades, mode))
	hall_glare.set_active(false)
	hall_beam = _sun(SunHazard.beam(c + Vector3(22.2, 0, -7.5), PI * 0.5, 1.2, mode))
	hall_beam.set_active(false)
	var flares: Array[SunHazard] = [_sun(SunHazard.flare(c + Vector3(-1, 0, 5), 0.0, mode)),
		_sun(SunHazard.flare(c + Vector3(1, 0, -3), 1.5, mode))]
	for f in flares:
		f.set_active(false)
	# The hazards sleep until the doors slam (so they never hurt before the fight, and the room starts quiet).
	hall.sealed.connect(func(_r):
		hall_glare.set_active(true)
		hall_beam.set_active(true)
		for f in flares:
			f.set_active(true))
	hall.cleared.connect(func(_r):
		hall_glare.set_active(false)
		hall_beam.set_active(false)
		for f in flares:
			f.set_active(false))


func reset_unfinished_rooms() -> void:
	super.reset_unfinished_rooms()
	if hall_glare:
		hall_glare.set_active(false)
		hall_beam.set_active(false)
	wake_court(0)


# --- Puzzle 1: the mirror room ---------------------------------------------------------------------------

func _post(at: Vector3, d: Dictionary, label_text: String) -> MirrorPost:
	var p := MirrorPost.new()
	p.mirror_name = label_text
	p.start_yaw = d.start
	p.position = at
	add_child(p)
	return p


func _persist(piece: Node, id: StringName) -> void:
	if "save_id" in piece:
		piece.save_id = id
	piece.save_key = PuzzleSave.key(ID, id)
	piece.store = puzzle_store


func _build_puzzle_one() -> void:
	var c := layout.room_center("C")
	_plain("C")
	var m1 := _post(c + MIRROR_1.at, MIRROR_1, "mirror")
	var m2 := _post(c + MIRROR_2.at, MIRROR_2, "mirror")
	posts = [m1, m2]
	dial = SunDial.new()
	dial.position = c + DIAL_1_AT
	_persist(dial, &"dial1")
	add_child(dial)
	eye = _sun(SunHazard.beam(c + EYE_AT, PI, 0.0, mode))
	eye.mirrors_override = [m1.mirror, m2.mirror]
	eye.rest_mult = 0.8
	gate_g = PuzzleGate.new()
	gate_g.width = 5.2
	gate_g.key_name = "Sun gate"
	gate_g.hint = "Barred. A sun-dial to the west opens it: turn the mirrors so the sunbeam lands on it."
	_place_across(gate_g, layout.find("g")[0])
	add_child(gate_g)
	dial.lit_changed.connect(func(dl: SunDial):
		run.add_key(StringName(dl.save_key))
		gate_g.open()
		solved_beat("C", gate_g, "The dial locks. The Sun gate opens, north of the great hall."))
	var sign := Interactable.label(self, "Turn the mirrors: send the sunbeam to the dial", Color(1.0, 0.85, 0.4), 3.0, 40)
	sign.position = c + Vector3(0, 3.0, 14.0)


## Step 355 (playtest 4, S1): a dial room's one clear "solved" beat. Blue-white light floods the room (and stays a little,
## so a solved room reads as solved), a pillar of light rises at the gate it opened (gate g is out of sight of the dial,
## so the pillar shows over the walls where to go), and a short HUD line says so. `quiet` (a restored run) skips the flare,
## the pillar and the line. Once per room.
var _solved_rooms: Dictionary = {}


func solved_beat(room: String, gate: Node3D, line: String, quiet: bool = false) -> void:
	if _solved_rooms.has(room):
		return
	var flood := OmniLight3D.new()
	flood.light_color = SunDial.LOCK_GLOW
	flood.omni_range = 20.0
	flood.shadow_enabled = false
	flood.position = layout.room_center(room) + Vector3(0, 6.0, 0)
	add_child(flood)
	_solved_rooms[room] = flood
	flood.light_energy = 0.8
	if quiet or not is_inside_tree():
		return
	flood.light_energy = 0.0
	var tw := flood.create_tween()
	tw.tween_property(flood, "light_energy", 8.0, 0.35)
	tw.tween_property(flood, "light_energy", 0.8, 2.5)
	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.4
	cm.height = 14.0
	pillar.mesh = cm
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_color = Color(SunDial.LOCK_GLOW, 0.45)
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pillar.material_override = pm
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.position = gate.position + Vector3(0, 7.0, 0)
	add_child(pillar)
	var pt := pillar.create_tween()
	pt.tween_interval(6.0)
	pt.tween_property(pm, "albedo_color:a", 0.0, 2.0)
	pt.tween_callback(pillar.queue_free)
	Sfx.play("plate_solved", gate.global_position, -2.0)
	var p := get_tree().get_first_node_in_group("players") as PlayerController
	if p != null and line != "":
		p.notify.emit(line)


## Puzzle 1's beam resting on the dial: while the eye is live and its path crosses the dial, the dial warms (SunDial.sun_hit).
func _physics_process(delta: float) -> void:
	if eye != null and dial != null and not dial.is_lit and eye.look() == &"live":
		var path := eye.beam_path()
		if SunHazard.path_hits(path, dial.global_position):
			dial.sun_hit(delta)
	if lens_dial != null:
		_lens.tick(delta)


# --- The chasm (the Starhook) ------------------------------------------------------------------------------

func _build_chasm() -> void:
	var cells := layout.find("f")
	var x0 := 99999.0
	var x1 := -99999.0
	var z0 := 99999.0
	var z1 := -99999.0
	for cl in cells:
		var cc := layout.center_v(cl)
		x0 = minf(x0, cc.x - 2.5)
		x1 = maxf(x1, cc.x + 2.5)
		z0 = minf(z0, cc.z - 2.5)
		z1 = maxf(z1, cc.z + 2.5)
	chasm = JumpCourse.new()
	chasm.position = Vector3(x0, 0, z1)   # local (0,0) = the south-west corner of the chasm; local z grows north as -z
	# One static pad on the south bank is where a fall returns you (it sits just under the floor, so it shows nothing).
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


## Where you stand on the south bank to start the chain, and where the last hook sets you down (north bank).
func hook_start() -> Vector3:
	return Vector3(anchors[0].position.x, 0.1, anchors[0].position.z + ANCHOR_AT[0] + 2.0)


func hook_landing() -> Vector3:
	return layout.room_center("N") + Vector3(0, 0.1, 3.5)


# --- The Royal's court (empty until R4-16) --------------------------------------------------------------------

func court_center() -> Vector3:
	return layout.room_center("M")


func _build_court() -> void:
	var c := court_center()
	_plain("M")
	# A pale disc and a gold ring: a round sun-court inside the square room.
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 20.0
	cm.bottom_radius = 20.0
	cm.height = 0.02   # its top stays at 1 cm: any higher hides the red tells drawn on the floor (step 365)
	disc.mesh = cm
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.82, 0.8, 0.72)
	disc.material_override = dm
	disc.position = c
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 19.4
	tm.outer_radius = 20.0
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.74, 0.28)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.74, 0.28)
	rm.emission_energy_multiplier = 0.5
	ring.material_override = rm
	ring.scale = Vector3(1, 0.05, 1)
	ring.position = c + Vector3(0, 0.05, 0)
	add_child(ring)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var at: Vector3 = c + Vector3(sx * COURT_PILLAR, 0, sz * COURT_PILLAR)
			court_pillar_nodes.append(LevelGeometry.box(self, at + Vector3(0, 2.5, 0), Vector3(2.4, 5.0, 2.4), Color(0.7, 0.68, 0.62)))
			court_live.append(true)
			court_pillars.append(at)
			court_shades.append(Rect2(at.x - COURT_SHADE * 0.5, at.z - COURT_SHADE * 0.5, COURT_SHADE, COURT_SHADE))
	# The four mirrors face the middle (yaw: 90 faces west, -90 east, 0 north, 180 south).
	for e in [[Vector3(COURT_MIRROR, 0, 0), 90.0], [Vector3(-COURT_MIRROR, 0, 0), -90.0],
			[Vector3(0, 0, COURT_MIRROR), 0.0], [Vector3(0, 0, -COURT_MIRROR), 180.0]]:
		var p := MirrorPost.new()
		p.mirror_name = "court mirror"
		p.start_yaw = e[1]
		p.half_width = 2.0
		p.position = c + e[0]
		add_child(p)
		court_posts.append(p)
	# The Solarch (step 329, R4-16; GDD 18): alone in the court (a placed entry, no adds), built without moving the dungeon's
	# random stream so every later roll stays as R4-15 tuned it. Its flares sleep until its phases wake them.
	var rng_state := rng.state
	solarch_room = _ambush("M", &"boss", [
		[{"kind": "Solarch", "count": 1, "at": Solarch.START, "variant": Enums.Variant.NORMAL}],
	], "boss")
	rng.state = rng_state
	solarch_room.level_bonus = 3
	for at in FLARE_AT:
		var f := _sun(SunHazard.flare(c + at, 0.0, mode))
		f.set_active(false)
		court_flares.append(f)
	var mirrors: Array = court_posts.map(func(p): return p.mirror)
	for e in COURT_EYES:
		var d: Vector3 = e.to - e.at
		var h := _sun(SunHazard.beam(c + e.at, atan2(-d.x, -d.z), 0.0, mode))
		h.mirrors_override = mirrors
		h.range_m = COURT_EYE_RANGE
		h.set_active(false)
		court_eyes.append(h)


## The court's shade right now: one rect per pillar still standing.
func live_shades() -> Array:
	var out: Array = []
	for i in court_shades.size():
		if court_live[i]:
			out.append(court_shades[i])
	return out


## Phase 3: pillar `i` falls (its stone and its shade go). Never the last one: a Glare always has one cool place.
func fall_pillar(i: int) -> void:
	if i < 0 or i >= court_live.size() or not court_live[i] or court_live.count(true) <= 1:
		return
	court_live[i] = false
	var n := court_pillar_nodes[i]
	if is_instance_valid(n):
		n.queue_free()


func pillars_standing() -> int:
	return court_live.count(true)


## The sanctum's own hazards join the fight as it goes on (step 365): `level` is the Solarch's phase, 0 puts them all to sleep.
## `beams` false rests the sun-eyes alone (a Glare: their bounces could cross the shade you must stand in). One that wakes
## always starts with its quiet part, then its whole warning (SunHazard.wake).
func wake_court(level: int, beams: bool = true) -> void:
	for i in court_flares.size():
		if i < Tuning.SOL_FLARES[level]:
			court_flares[i].wake(FLARE_SHARE_AT[i])
		else:
			court_flares[i].set_active(false)
	for i in court_eyes.size():
		if beams and i < Tuning.SOL_EYES[level]:
			court_eyes[i].wake(0.5 * i)
		else:
			court_eyes[i].set_active(false)


func in_boss_arena(p: Vector3) -> bool:
	return layout.room_rect("M").has_point(layout.cell_of(p))


# --- Puzzle 2: the lens room (the way out) --------------------------------------------------------------------

func _build_lens_room() -> void:
	_plain("L")
	lens_origin = layout.room_center("L")
	var c := lens_origin
	var wall_col := Color(0.7, 0.69, 0.64)
	var half := layout.room_size("L").y * 0.5
	# The dividing wall: rock to the north of the pane, rock between pane and gate, and the gate itself.
	var z0 := -half
	LevelGeometry.box(self, c + Vector3(WALL_X, 1.6, (z0 + PANE_Z.x) * 0.5), Vector3(0.8, 3.2, PANE_Z.x - z0), wall_col)
	var pane := LevelGeometry.box(self, c + Vector3(WALL_X, 1.6, (PANE_Z.x + PANE_Z.y) * 0.5),
		Vector3(0.5, 3.2, PANE_Z.y - PANE_Z.x), Color(0.85, 0.9, 1.0, 0.35))
	pane.set_meta(Projectile.SHOTS_PASS, true)
	var pm := (pane.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var gate_z0 := LENS_GATE_Z - 2.6
	LevelGeometry.box(self, c + Vector3(WALL_X, 1.6, (PANE_Z.y + gate_z0) * 0.5), Vector3(0.8, 3.2, gate_z0 - PANE_Z.y), wall_col)
	lens_gate = PuzzleGate.new()
	lens_gate.width = 5.2
	lens_gate.key_name = "Lens gate"
	lens_gate.hint = "Barred. The sun-dial behind the glass opens it. Send the Sunlens' light through the pane."
	lens_gate.position = c + Vector3(WALL_X, 0, LENS_GATE_Z)
	lens_gate.rotation.y = PI * 0.5
	add_child(lens_gate)
	lens_post = _post(c + LENS_MIRROR.at, LENS_MIRROR, "mirror")
	lens_dial = SunDial.new()
	lens_dial.position = c + LENS_DIAL_AT
	lens_dial.sun_radius = LENS_DIAL_RADIUS
	lens_dial.plate_radius = 1.2   # the bigger dial, read through the glass
	_persist(lens_dial, &"dial_lens")
	add_child(lens_dial)
	lens_dial.lit_changed.connect(func(dl: SunDial):
		run.add_key(StringName(dl.save_key))
		lens_gate.open()
		solved_beat("L", lens_gate, "The dial locks. The Lens gate opens."))
	var sign := Interactable.label(self, "The light bends where the mirror turns", Color(1.0, 0.85, 0.4), 3.0, 40)
	sign.position = c + Vector3(-6.0, 3.0, 8.0)


## Where the Sunlens' beam begins when you stand at LENS_STAND (the player's lens height) and its flat direction.
func lens_origin_point() -> Vector3:
	return lens_origin + LENS_STAND + Vector3(0, Tuning.LENS_HEIGHT, 0)


## The beam as the bot (and the tests) trace it from the stand spot toward `dir`; applies it for `seconds`.
func fire_lens(dir: Vector3, seconds: float = 0.0) -> Dictionary:
	var mirrors: Array = [lens_post.mirror]
	var res := SunLens.trace(get_world_3d() if is_inside_tree() else null, lens_origin_point(), dir, mirrors, [lens_dial], [])
	if seconds > 0.0:
		var t := 0.0
		while t < seconds:
			_lens.apply(res, 1.0 / 60.0)
			t += 1.0 / 60.0
	return res


## The Solarch's fall (step 329, R4-16) gives the Sunlens and opens the portal's alcove. Once only.
func grant_sunlens(p: PlayerController = null) -> void:
	if sunlens_won:
		return
	sunlens_won = true
	wake_court(0)
	solarch_fell.emit()
	lens_granted.emit(p)
	open_portal()


## Tests and tools that need the lens without the fight (the bot of the Moon and Star sanctums, unit tests).
func debug_grant_sunlens(p: PlayerController = null) -> void:
	grant_sunlens(p)


# --- Secrets ---------------------------------------------------------------------------------------------------

func _build_secret_content() -> void:
	# Y: the urn vault by the start (its urns are all real, and a chest).
	_plain("n")
	_chest(layout.room_center("n") + Vector3(0, 0, 0.5), "hidden_chest")
	# X: the flare run. Three flares stagger across the room; the chest sits at the far end.
	_plain("m")
	var mc := layout.room_center("m")
	_chest(mc + Vector3(4.0, 0, 0), "hidden_chest")
	for i in 3:
		var f := _sun(SunHazard.flare(mc + Vector3(-3.0 + 3.0 * i, 0, (-1.0 if i % 2 == 0 else 1.0) * 2.5), 0.9 * i, mode))
		run_flares.append(f)
	var sign := Interactable.label(self, "Flare run", Color(1.0, 0.85, 0.3), 3.0, 56)
	sign.position = mc + Vector3(0, 3.0, -6.0)


# --- Look: the R4-05 kit ------------------------------------------------------------------------------------------

func _sky_prop(id: StringName, at: Vector3, scale: float, yaw: float = 0.0) -> void:
	if not SkyKit.has(id):
		return
	var m := SkyKit.mesh(id)
	if m == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.scale = Vector3.ONE * scale
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)


func _sky_dress() -> void:
	for ch in ["N", "H", "q"]:
		var c := layout.room_center(ch)
		var hs := layout.room_size(ch) * 0.5 - Vector2(2.0, 2.0)
		_sky_prop(&"star_sapling", c + Vector3(-hs.x, 0, -hs.y), 1.4, 0.4)
		_sky_prop(&"star_sapling", c + Vector3(hs.x, 0, -hs.y), 1.2, 2.1)
	var a := layout.room_center("A")
	_sky_prop(&"vein_crystal", a + Vector3(-14, 0, -7), 1.5, 0.3)
	_sky_prop(&"vein_crystal", a + Vector3(14, 0, 7), 1.3, 1.9)
	var mc := court_center()
	_sky_prop(&"star_tree_b", mc + Vector3(-19, 0, -19), 1.6, 0.8)
	_sky_prop(&"star_tree_a", mc + Vector3(19, 0, -19), 1.6, 2.4)
	if chasm != null:   # a few cloud banks lie in the chasm: the cloud sea below
		for i in 4:
			_sky_prop(&"cloud_bank", chasm.position + Vector3(12.5, 0.45, -3.0 - 5.0 * i), 1.1, float(i))


func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for s in suns:
		out.append(s.position)
	var nodes: Array = [shrine, shrine2, gate_g, lens_gate, exit_door, dial, lens_dial, lens_post, portal]
	nodes.append_array(chests + posts + court_posts + anchors + secret_walls.values() + urns + triggers)
	for nd in nodes:
		if is_instance_valid(nd):
			out.append(nd.position)
	out.append_array(court_pillars)
	for r in rooms:
		out.append_array(r.emergence_spots())
	for cell in layout.find("e"):
		out.append(layout.center_v(cell))
	for ch in "HNLP":
		out.append(layout.room_center(ch))
	return out


# --- Run -------------------------------------------------------------------------------------------------------

func restore_run() -> void:
	for k in run.keys:
		if String(k).begins_with(String(ID) + "/"):
			puzzle_store[String(k)] = true
	dial.apply_solved()
	lens_dial.apply_solved()
	if dial.is_lit:
		gate_g.open_now()
		solved_beat("C", gate_g, "", true)
	if lens_dial.is_lit:
		lens_gate.open_now()
		solved_beat("L", lens_gate, "", true)


func is_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	match ch:
		"f": return true   # the chasm: the Starhook crosses it
		"g": return not gate_g.is_open
	if secrets.has(ch):
		var w: BreakableWall = secret_walls.get(ch)
		return w == null or not w.is_broken
	return false


## Where a knock-out sends you: the last shrine you rested at.
func checkpoint_position() -> Vector3:
	var s := shrine
	if run and run.checkpoint == &"shrine2":
		s = shrine2
	var at := s.global_position if s.is_inside_tree() else position + s.position
	return at + Vector3(-2.5, 0.1, 0)


## Where the bot (and a curious player) should go, in order: the glare corridor, the vault secret, the hall, shrine 1, the
## beam corridor, the Sun Hall, the flare-run secret, the mirror room (turn both mirrors, light the dial), the gate, the
## chasm (three hooks), shrine 2, the court, then (once the Sunlens is won) the lens room and the portal.
func route() -> Array:
	var gl := layout.find("G")
	var out: Array = [
		{"at": layout.center_v(gl[0]) + Vector3(0, 0, 3.5)},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("n"), "action": "chests"},
		{"at": layout.room_center("n") + Vector3(0, 0, -3.5), "action": "urns"},
		{"at": layout.room_center("A")},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine", "shrine": 0},
		{"at": layout.center_v(layout.find("b")[0]) + Vector3(0, 0, 5.5)},
		{"at": layout.room_center("B")},
		{"at": secret_front("X"), "action": "secret", "mark": "X"},
		{"at": layout.room_center("m") + Vector3(0, 0, 4.0), "action": "chests"},
		{"at": posts[0].position + Vector3(0, 0, 1.6), "action": "mirror", "post": 0, "presses": 2},
		{"at": posts[1].position + Vector3(0, 0, 1.6), "action": "mirror", "post": 1, "presses": 3},
		{"at": layout.room_center("C") + Vector3(0, 0, 9.0), "action": "dial"},
		{"at": layout.center_v(layout.find("g")[0]) + Vector3(0, 0, 3.0), "action": "gate"},
		{"at": hook_start(), "action": "hook", "anchor": anchors[0]},
		{"action": "hook", "anchor": anchors[1], "at": anchors[1].position},
		{"action": "hook", "anchor": anchors[2], "at": anchors[2].position, "to": hook_landing()},
		{"at": north_shrine.position + Vector3(2.5, 0, 0), "action": "shrine", "shrine": 1},
		{"at": court_center() + Vector3(0, 0, 9.0), "action": "court"},
		{"at": lens_origin + LENS_MIRROR.at + Vector3(-1.6, 0, 1.4), "action": "lens_mirror"},
		{"at": lens_origin + LENS_STAND, "action": "lens"},
		{"at": lens_origin + Vector3(WALL_X - 3.0, 0, LENS_GATE_Z), "action": "lens_gate"},
		{"at": lens_origin + Vector3(WALL_X + 3.0, 0, LENS_GATE_Z)},
		{"at": layout.room_center("P") + Vector3(-5.0, 0, 0), "action": "portal"},   # the bot stops short of the portal itself
	]
	return out
