class_name MoonwellSanctum
extends DungeonBase
## The Moonwell Sanctum (docs/PLAN-region4.md row R4-17, step 323): the Moon sanctum of the Skyreach Isles, a small
## dungeon over the cloud sea (~15-20 min). Map source and reach check: tools/moonwell_map.py. The route, south to north:
##   entrance → a gravity well alone (g) → Ambush A (wells in its corners) ─┬─ west: secret Y → a nook (n)
##                                                                          └─ east: a lone moonlight bridge → chest room c
##   north: a tide ring alone (t) → a patrol → shrine q and the event spot (e) → low gravity alone (l)
##   → THE PHASE SPAN: a span, the plate ledge p (the moon-phase plate; secret V → room m), a span
##   → THE VEIL CHASM (v, no floor): only the Sunlens' hidden anchor and the Starhook cross it
##   → shrine z → the entrance bridge → the Royal arena: five isles (L centre, N, S, W, R) joined by 2-cell fading
##     moonlight bridges with star anchors on the rims. It is EMPTY until row R4-18 brings the Lunarch.
## The twist: the plate turns the moon's phase for the whole floor (every bridge moves half a cycle), and a phase that
## catches you mid-span is what the Starhook is for. The Sunlens is required: the chasm's middle anchor shows itself only
## under its beam (StarAnchor.hidden_until_lens).

const ID := SkyreachField.MOONWELL_ID
const NAME := "Moonwell Sanctum"
const ZONE_MIN := SkyreachField.MOONWELL_BAND.x
const ZONE_MAX := SkyreachField.MOONWELL_BAND.y
const ENTRANCE_Z := 13.0

## Rooms: A ambush hall, q z shrines, p the plate ledge, c chest room, n m secret rooms, L N S W R the arena's isles.
## Markers: E entrance, g gravity well, t tide ring, l low gravity, b moonlight bridge, v veil chasm, Y V secret
## walls, e event spot, P patrol. Bridges and the chasm have no floor (`gap_marks`): the hazard is the surface.
const MAP := [
	"##############NNN##############",
	"##############NNN##############",
	"##############NNN##############",
	"###############b###############",
	"###############b###############",
	"#############LLLLL#############",
	"########WWW##LLLLL##RRR########",
	"########WWWbbLLLLLbbRRR########",
	"########WWW##LLLLL##RRR########",
	"#############LLLLL#############",
	"###############b###############",
	"###############b###############",
	"##############SSS##############",
	"##############SSS##############",
	"##############SSS##############",
	"###############b###############",
	"###############b###############",
	"#############zzzzz#############",
	"#############zzzzz#############",
	"#############zzzzz#############",
	"###############.###############",
	"###############v###############",
	"###############v###############",
	"###############v###############",
	"###############v##...##########",
	"###############....e.##########",
	"###############.##...##########",
	"###############b###############",
	"###############b###############",
	"#############ppppp#mmm#########",
	"#############pppppVmmm#########",
	"#############ppppp#mmm#########",
	"###############b###############",
	"###############b###############",
	"###############l###############",
	"###############l###############",
	"#########qqqqq#.#...###########",
	"#########qqqqq....e.###########",
	"#########qqqqq#.#...###########",
	"###############.###############",
	"###############t###############",
	"###############P###############",
	"#######???#####.###############",
	"#######???#AAAAAAAAA###########",
	"#######???#AAAAAAAAA###########",
	"#nnn####?##AAAAAAAAA#######ccc#",
	"#nnn.Y.....AAAAAAAAA.....bbccc#",
	"#nnn#######AAAAAAAAA##?####ccc#",
	"###########AAAAAAAAA#???#######",
	"###########AAAAAAAAA#???#######",
	"###############.#####???#######",
	"###############.###############",
	"###############g###############",
	"###############.##...##########",
	"###############....e.##########",
	"###############.##...##########",
	"###############E###############",
]
const ORIGIN_COL := 15
const BOTTOM_Z := 10.0
const ROOM_CHARS := "ALNSWRzqpncm"
const SECRETS := {"Y": "n", "V": "m"}
const SECRET_MARKS := "YV"
const GAP_MARKS := "bv"
## Span names, by the cell of their first (north-most, then west-most) bridge cell: see `_build_spans`.
const SPAN_NAMES := {
	Vector2i(15, 3): "arena_n", Vector2i(11, 7): "arena_w", Vector2i(18, 7): "arena_r", Vector2i(15, 10): "arena_s",
	Vector2i(15, 15): "entry", Vector2i(15, 27): "phase_b", Vector2i(15, 32): "phase_a", Vector2i(25, 46): "east",
}
## Spans that carry star anchors on both rims: the Phase Span's two and the arena's (the east span is the lesson
## taught alone, with no anchors; the entrance bridge into the arena is a plain crossing).
const ANCHORED_SPANS := ["phase_a", "phase_b", "arena_n", "arena_w", "arena_r", "arena_s"]
const ANCHOR_HEIGHT := 3.0
## Where a hook-chain anchor sits past a span's edge, on the ledge (Starhook.validate wants gaps <= 14 m).
const RIM_INSET := 1.0
## Wave kinds (Encounter.REGION4_KINDS; costs in Encounter.THREAT): the hall's three waves, each within 11 points.
const HALL_WAVES := [
	[{"kind": "Starshell Sentinel", "count": 1}, {"kind": "Skyrake", "count": 4}, {"kind": "Tidemoth", "count": 1}],
	[{"kind": "Comet Toad", "count": 1}, {"kind": "Starmote", "count": 4}, {"kind": "Tidemoth", "count": 1},
		{"kind": "Cloudmaw", "count": 1}],
	[{"kind": "Zenith Marshal", "count": 1}, {"kind": "Voidstalker", "count": 2}, {"kind": "Skyrake", "count": 3}],
]
const HARD_EXTRAS := ["Skyrake", "Starmote", "Aurorawing", "Cloudmaw", "Voidstalker", "Comet Toad"]
const PATROLS := ["Starshell Sentinel"]
## The look: sky-white stone, pale moonstone, gold seams (SkyKit palette); the moon set stays silver-violet on top.
const DRESSING := {
	"floor": Color(0.5, 0.52, 0.58), "room_floor": Color(0.62, 0.63, 0.68),
	"wall": Color(0.66, 0.67, 0.72), "trim": Color(0.55, 0.57, 0.64),
	"moss": Color(0.68, 0.7, 0.78), "vein": Color(1.0, 0.74, 0.28),
	"water_deep": Color(0.42, 0.5, 0.66), "water_shallow": Color(0.62, 0.7, 0.82),
	"puddle": Color(0.5, 0.58, 0.72), "weed": Color(0.68, 0.7, 0.78),
	"coral": [Color(0.86, 0.88, 0.96), Color(0.78, 0.8, 0.94), Color(0.94, 0.9, 0.78)],
	"corner_props": ["column", "rubble", "column"],
	"room_light": Color(0.78, 0.82, 1.0), "room_light_energy": 1.0,
	"room_lights": {"q": Color(1.0, 0.85, 0.6), "z": Color(1.0, 0.85, 0.6), "L": Color(0.75, 0.8, 1.0)},
	"bare_rooms": "LNSWR",
	"weed_share": 0.0, "sconce_share": 0.08, "rubble_share": 0.06, "ruin_share": 0.07,
	"room_themes": {"A": "hall", "c": "vault", "q": "shrine", "z": "shrine", "p": "shrine"},
	"signatures": {
		"hall": [["pillar", 2], ["wall_broken", 2]],
		"vault": [["wall_trim", 4], ["rubble", 2]],
		"shrine": [["arch", 3], ["pillar", 1]],
	},
}

## Gaps in cells where one span (a run of bridge cells) lies, by name; the chasm is its own hazard.
var spans := {}
var chasm: MoonHazard
var plate: MoonPlate
var anchors: Array[StarAnchor] = []
## The chasm's anchors in order: the ledge's, the hidden middle one (the Sunlens shows it), the far one.
var chasm_anchors: Array[StarAnchor] = []
var hall: AmbushRoom
var lunarch_room: AmbushRoom   # step 330 (R4-18): the Lunarch, on the centre isle
var secret_chest_n: Chest
var secret_chests_m: Array[Chest] = []
var sea: MeshInstance3D
var murals: Array[LabTerminal] = []


func _init() -> void:
	dungeon_id = ID
	dungeon_name = NAME
	zone_min = ZONE_MIN
	zone_max = ZONE_MAX
	entrance_z = ENTRANCE_Z
	secrets = SECRETS
	secret_marks = SECRET_MARKS
	gap_marks = GAP_MARKS
	secret_hint = "The moonlit stone sounds hollow..."
	theme = DRESSING
	affinity = Tuning.AFFINITY_WEIGHTS.default
	hard_extras = HARD_EXTRAS
	event_set = "skyreach"   # step 514: it never named one, so its event spot stayed empty
	event_backtrack = [Vector2i(15, 40), Vector2i(15, 38)]
	key_line = ""
	boss_title = "The Lunarch"


static func make_layout(_p_mode: Enums.Mode) -> TileLayout:
	var l := TileLayout.new(MAP, ORIGIN_COL, BOTTOM_Z, ROOM_CHARS)
	l.open_south = ""   # walled: the way out is a door, like every dungeon (DungeonDoor)
	return l


func _build() -> void:
	if run == null:
		run = DungeonRun.new(ID, mode)
	layout = make_layout(mode)
	_build_geometry()
	_build_sea()
	exit_door = DungeonDoor.new()
	exit_door.action_text = "leave the %s" % NAME
	exit_door.title = "Way out"
	exit_door.frame_color = DRESSING.trim
	exit_door.glow_color = Color(0.8, 0.85, 1.0)
	exit_door.height = 3.6
	exit_door.depth = 2.4
	exit_door.position = entrance_point() + Vector3(0, 0, 0.4)
	exit_door.rotation.y = PI
	add_child(exit_door)
	exit_door.used.connect(func(p): exit_requested.emit(p))
	for cell in layout.find("P"):
		_patrol(PATROLS[0], layout.center_v(cell) + Vector3(0, 0.1, 0))
	murals = SkyMurals.place_in(self, SkyMurals.for_dungeon(ID))   # step 346: the star murals

	# The one ambush: the hall, three waves, the moon's wells in its corners (combined, GDD 14).
	hall = _ambush("A", &"hall", HALL_WAVES)
	# West: the secret nook. East: the lone bridge's chest room.
	_plain("n")
	secret_chest_n = _chest(layout.room_center("n") + Vector3(-2.5, 0, 0), "hidden_chest")
	_plain("c")
	for off in [Vector3(0, 0, -4.0), Vector3(0, 0, 4.0)]:
		_chest(layout.room_center("c") + off, "chest")
	_plain("m")
	for off in [Vector3(-3.0, 0, -3.5), Vector3(3.0, 0, 3.5)]:
		secret_chests_m.append(_chest(layout.room_center("m") + off, "hidden_chest"))
	# Shrines: before the Phase Span, and before the arena.
	_plain("q")
	shrine = _shrine(layout.room_center("q") + Vector3(5.0, 0, 0), &"shrine")
	_plain("z")
	shrine2 = _shrine(layout.room_center("z") + Vector3(5.0, 0, 0), &"shrine2")
	_plain("p")
	for ch in "NSWR":
		_plain(ch)
	# The Lunarch (step 330, R4-18; GDD 18): the centre isle is its arena. A path ambush (no gates: the isles are open
	# over the cloud sea); it flies between the isles itself and the sanctum gives it their rectangles (lunarch_arena).
	lunarch_room = _ambush("L", &"boss", [
		[{"kind": "Lunarch", "count": 1, "at": Vector3(0, 0, -3.0), "variant": Enums.Variant.NORMAL}],
	], "boss")
	lunarch_room.level_bonus = 3
	lunarch_room.seals = false
	_build_hazards()
	_build_anchors()
	_build_plate()
	_seal_secrets()
	rooms = [hall, lunarch_room]
	_build_look()
	dressing = DungeonDressing.build(self, layout, DRESSING, _keep_clear(), hash(ID) + int(mode))


# --- The cloud sea ------------------------------------------------------------------------------

## A cloud sea far under the floor: what a bridge's gap shows, and where a fall is headed.
func _build_sea() -> void:
	var bb := layout.bounds().grow(120.0)
	sea = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = bb.size
	sea.mesh = plane
	sea.material_override = SkyKit.material("void")   # the starry deep (step 349)
	sea.position = Vector3(bb.get_center().x, -40.0, bb.get_center().y)
	add_child(sea)


# --- Hazards ---------------------------------------------------------------------------------------

func _build_hazards() -> void:
	# The well alone, on the entrance corridor; two more in the hall's corners (the fight's own floor).
	for cell in layout.find("g"):
		_moon(MoonHazard.well(layout.center_v(cell), 0.0, mode))
	var ac := layout.room_center("A")
	_moon(MoonHazard.well(ac + Vector3(-12.0, 0, -6.0), 0.0, mode))
	_moon(MoonHazard.well(ac + Vector3(12.0, 0, 6.0), 2.2, mode))
	# The tide ring alone, on a quiet corridor.
	for cell in layout.find("t"):
		_moon(MoonHazard.tide(layout.center_v(cell), 0.0, mode))
	# Low gravity alone: the two cells north of the Phase Span's south end; then over the plate ledge (combined).
	_moon(MoonHazard.low_gravity(_cells_centre(layout.find("l")), _cells_size(layout.find("l"))))
	_moon(MoonHazard.low_gravity(layout.room_center("p"), layout.room_size("p")))
	_build_spans()
	# The veil chasm: no floor, never a span, still a fall back to the ledge.
	var vc: Array[Vector2i] = layout.find("v")
	chasm = MoonHazard.bridge(_cells_centre(vc), _cells_size(vc), 0.0, mode)
	chasm.chasm = true
	_moon(chasm)


## Every run of bridge cells is one span (a MoonHazard BRIDGE); each begins a cycle apart so no two agree.
func _build_spans() -> void:
	var done := {}
	var i := 0
	for cell in layout.find("b"):
		if done.has(cell):
			continue
		var run_cells: Array[Vector2i] = []
		var todo: Array[Vector2i] = [cell]
		while not todo.is_empty():
			var v: Vector2i = todo.pop_back()
			if done.has(v) or layout.at(v.x, v.y) != "b":
				continue
			done[v] = true
			run_cells.append(v)
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				todo.append(v + d)
		var first: Vector2i = run_cells[0]
		for c in run_cells:
			if c.y < first.y or (c.y == first.y and c.x < first.x):
				first = c
		var h := MoonHazard.bridge(_cells_centre(run_cells), _cells_size(run_cells), 2.5 * (i % 3), mode)
		h.tag = StringName(SPAN_NAMES.get(first, "span%d" % i))
		_moon(h)
		spans[String(h.tag)] = h
		i += 1


func _cells_centre(cells: Array) -> Vector3:
	var sum := Vector3.ZERO
	for c in cells:
		sum += layout.center_v(c)
	return sum / float(maxi(cells.size(), 1))


## World (x, z) size of a rectangular run of cells.
func _cells_size(cells: Array) -> Vector2:
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := Vector2i(-(1 << 20), -(1 << 20))
	for c in cells:
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	return Vector2(hi.x - lo.x + 1, hi.y - lo.y + 1) * TileLayout.CELL


# --- Star anchors (Starhook) ----------------------------------------------------------------------

func _anchor(at: Vector3, hidden := false) -> StarAnchor:
	var a := StarAnchor.new()
	a.hidden_until_lens = hidden
	a.position = at + Vector3(0, ANCHOR_HEIGHT, 0)
	add_child(a)
	anchors.append(a)
	return a


## Past both ends of a span, on the ledge or isle rim, along its length (spans here run north-south or east-west).
func span_rims(h: MoonHazard) -> Array[Vector3]:
	var half := Vector3(h.size.x, 0, h.size.y) * 0.5
	var c := h.position
	if h.size.y >= h.size.x:
		return [c + Vector3(0, 0, -(half.z + RIM_INSET)), c + Vector3(0, 0, half.z + RIM_INSET)]
	return [c + Vector3(-(half.x + RIM_INSET), 0, 0), c + Vector3(half.x + RIM_INSET, 0, 0)]


func _build_anchors() -> void:
	for nm in ANCHORED_SPANS:
		var rims := span_rims(spans[nm])
		_anchor(rims[0])
		_anchor(rims[1])
	# The chasm: the ledge's anchor, the Sunlens' hidden middle one, the far side's.
	var edge := chasm.size.y * 0.5
	var south := chasm.position + Vector3(0, 0, edge + RIM_INSET)
	var north := chasm.position + Vector3(0, 0, -(edge + RIM_INSET))
	chasm_anchors = [_anchor(south), _anchor(chasm.position, true), _anchor(north)]
	chasm_anchors[1].thread(chasm_anchors[0].position)


## The anchors of every chain the dungeon asks the Starhook for, as positions (the unit test sizes them).
func hook_chains() -> Array:
	var out: Array = []
	for nm in ANCHORED_SPANS:
		var rims := span_rims(spans[nm])
		out.append([rims[0] + Vector3(0, ANCHOR_HEIGHT, 0), rims[1] + Vector3(0, ANCHOR_HEIGHT, 0)])
	var chain: Array = []
	for a in chasm_anchors:
		chain.append(a.position)
	out.append(chain)
	return out


# --- The moon-phase plate ---------------------------------------------------------------------------

func _build_plate() -> void:
	plate = MoonPlate.new()
	plate.position = layout.room_center("p") + Vector3(-6.0, 0, 0)
	for h in spans.values():
		plate.bridges.append(h)
	add_child(plate)


# --- Look -----------------------------------------------------------------------------------------------

## Gold-seamed crystals in the rooms' corners (SkyKit, the region 4 look kit), clear of every objective.
func _build_look() -> void:
	if not SkyKit.has(&"vein_crystal"):
		return
	var m := SkyKit.mesh(&"vein_crystal")
	for ch in "AqzpcLNSWR":
		var c := layout.room_center(ch)
		var s := layout.room_size(ch) * 0.5 - Vector2(1.6, 1.6)
		for corner in [Vector2(-1, -1), Vector2(1, 1)]:
			var mi := MeshInstance3D.new()
			mi.mesh = m
			mi.position = c + Vector3(s.x * corner.x, 0.0, s.y * corner.y)
			mi.scale = Vector3.ONE * 1.4
			add_child(mi)


## Points the dressing keeps props away from: anything you need to see or reach.
func _keep_clear() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for h in moons:
		out.append(h.position)
	for n in chests + [shrine, shrine2, plate]:
		out.append(n.position)
	for w in secret_walls.values():
		out.append(w.position)
	for a in anchors:
		out.append(Vector3(a.position.x, 0, a.position.z))
	for t in murals:
		out.append(t.position)
	for r in rooms:
		out.append_array(r.emergence_spots())
	for ch in "LNSWR":
		out.append(layout.room_center(ch))
	out.append(exit_door.position)
	for cell in layout.find("e"):
		out.append(layout.center_v(cell))
	return out


# --- Run events -------------------------------------------------------------------------------------------

## The five isles are the Lunarch's arena (R4-18): their world rectangles and the four arena bridges, for the boss to
## move on and to keep every shove inside.
func lunarch_arena() -> Dictionary:
	var at := global_position if is_inside_tree() else position
	var rects: Array = []
	for ch in "LNSWR":
		var c := layout.room_center(ch)
		var s := layout.room_size(ch)
		rects.append(Rect2(at.x + c.x - s.x * 0.5, at.z + c.z - s.y * 0.5, s.x, s.y))
	var sp: Array = []
	for nm in ["arena_n", "arena_w", "arena_r", "arena_s"]:
		sp.append(spans[nm])
	return {"isles": rects, "spans": sp}


func in_boss_arena(p: Vector3) -> bool:
	var c := layout.cell_of(p)
	return "LNSWR".contains(layout.at(c.x, c.y))


## The return portal (the Lunarch's death opens it, R4-18): on the centre isle.
func open_portal() -> ReturnPortal:
	portal = ReturnPortal.new()
	portal.position = layout.room_center("L") + Vector3(0, 0, 7.0)
	add_child(portal)
	portal.used.connect(func(p): portal_used.emit(p))
	return portal


func checkpoint_position() -> Vector3:
	var s := shrine2 if run and run.checkpoint == &"shrine2" else shrine
	var at := s.global_position if s.is_inside_tree() else position + s.position
	return at + Vector3(-2.5, 0.1, 0)


## Cells a walker can't pass: the veil chasm and the secret walls. Bridges stay open (walkers on them is the span's risk).
func is_blocked(cell: Vector2i) -> bool:
	var ch := layout.at(cell.x, cell.y)
	if ch == "v":
		return true
	if ch == TileLayout.SEALED:
		return sealed_blocked(cell)
	if SECRETS.has(ch):
		var w: BreakableWall = secret_walls.get(ch)
		return w == null or not w.is_broken
	return false


## The bot's route, in order: the hall, the nook, the east bridge and its chests, shrine q, the event spot, the Phase Span
## (its plate turned once), the secret room m, the Sunlens and the Starhook over the chasm, shrine z, the entrance bridge
## and the arena's centre. A "span" step waits for the bridge's solid window and walks across ("at" to "to").
func route() -> Array:
	var ledge: Vector3 = chasm.position + Vector3(0, 0, chasm.size.y * 0.5 + 4.0)   # the ledge, south of the chasm
	var far: Vector3 = chasm.position + Vector3(0, 0, -(chasm.size.y * 0.5 + 2.0))
	return [
		{"at": layout.room_center("A")},
		{"at": secret_front("Y"), "action": "secret", "mark": "Y"},
		{"at": layout.room_center("n"), "action": "chests"},
		span_step("east", false, layout.center(24, 46), layout.center(27, 46)),
		{"at": layout.room_center("c"), "action": "chests"},
		span_step("east", true, layout.center(27, 46), layout.center(24, 46)),
		{"at": layout.center(15, 38)},
		{"at": shrine.position + Vector3(-2.5, 0, 0), "action": "shrine"},
		{"at": layout.center(16, 37), "action": "event"},   # the alcove's mouth: its event may raise a course on the spot
		{"at": layout.center(15, 34)},
		span_step("phase_a", false, layout.center(15, 34), layout.center(15, 31)),
		{"at": secret_front("V"), "action": "secret", "mark": "V"},
		{"at": layout.room_center("m"), "action": "chests"},
		{"at": plate.position + Vector3(2.0, 0, 0), "action": "plate"},
		span_step("phase_b", false, layout.center(15, 29), layout.center(15, 26)),
		{"at": ledge, "action": "lens", "anchor": chasm_anchors[1]},
		{"at": chasm_anchors[0].position + Vector3(0, -ANCHOR_HEIGHT, 1.0), "action": "hook", "anchor": chasm_anchors[0]},
		{"action": "hook", "anchor": chasm_anchors[1]},
		{"action": "hook", "anchor": chasm_anchors[2], "to": far},
		{"at": shrine2.position + Vector3(-2.5, 0, 0), "action": "shrine2"},
		span_step("entry", false, layout.center(15, 17), layout.center(15, 14)),
		{"at": layout.room_center("L"), "action": "end"},
	]


## One "span" step: walk from `from` over bridge `name` to `to` once the span has time left to be walked.
func span_step(span_name: String, _back: bool, from: Vector3, to: Vector3) -> Dictionary:
	return {"at": from, "to": to, "action": "span", "span": span_name}
