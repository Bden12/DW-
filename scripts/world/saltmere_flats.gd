class_name SaltmereFlats
extends FieldArea
## The slice's field area (step 15): Saltmere, a windswept coastal moor, the Drowned Spire's
## region, reached from the Frontier Camp by the Realm Portal, after the homage's field areas (a region's open country, walked
## through on the way to its dungeons): one long valley, 225 by 200 m of map, that winds back
## and forth between rocky ridges, so you walk it more or less in order (step 17):
##   the portal home (a signpost and the Scout) → a canyon north → west along the first meadow, over
##   a chasm on a trestle bridge (a pack, a bloom, a chest in a nook) → north through the reed
##   marsh (pack, bloom, chest) → east along the river's south bank (pack, bloom, ruins; a pocket
##   with a pack and a chest) → the river bridge at the far east → back west along the north
##   bank (a pocket with a chest, a bloom, a pack), over a second chasm bridge (a pack), past the
##   lake (a bloom) → north and east through a narrow pass where Stormwings drop off the cliffs →
##   the Spire's gate: two old towers, ruined columns and the waystone.
## Nine event spots (five on the track, four in off-track nooks) roll something different each trip: a shard
## meteor, a lost traveller, an Elite-led pack, a rockslide, a burrow ambush, a colour pack, or one of the small
## ones (bloom surge, caged scout, cairn lights, wandering trader, fallen satchel, aether well); five spots each time. A trip zone on the lake path (z) is always there: step on it and Mirebulbs rise
## out of the mire while a Gristlehop burrows up (GDD 17 D).
## Beside the river bridge the drowned kingdom's broken aqueduct (step 567, SaltmereCourses) crosses the water: an
## optional jump course (`k`: river with no wall over it), its chest on the span that still stands.
## Packs and chests come back each time you set out from camp. The Spire is through the gate: a
## door cut into the cliff between the towers, which asks before it takes you in.
## The map's south edge is closed: the portal home at C is the way back to camp.

const ID := &"saltmere_flats"
const NAME := "Saltmere Flats"
## Enemy level band on Normal (step 209: 2 levels up, was 1–6); RegionDef.saltmere() reads it.
const ZONE_BAND := Vector2i(3, 8)
## The gate's waystone (its attunement is saved in progress.quests_done).
const WAYSTONE_ID := &"waystone_spire_gate"
const MAP := [
	"######################E######################",
	"####################S.,..S###################",
	"##################Sr.,,...w.222222222222M####",
	"##################.,,,.P.r.33....P.......####",
	"##########..M111111,1111111PT3.....P.....####",
	"##########..,,,a,,,,..........3333333333M####",
	"##########..z....P....#######################",
	"##########..,..#################.......######",
	"####ssssss.e,..#################....$..######",
	"####s~~~~s..,T.#######vv########.e.....######",
	"####s~~~~s..,..#######vv########.......######",
	"####s~~~~s..g.........vv.................e###",
	"####ssssss..,.........vv...........g....T.###",
	"####....r...,,p,,,,,,,==,,,,,,,p,,,,......###",
	"####.T...........e....vv...r.......,,,,,..###",
	"####e.................vv...............,..###",
	"####sssssssssssssssss####ssssssssssssss,ss###",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~kkkkkk~=~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~kkkkkk~=~~~~~",
	"###ssssssssssssssssssssssssssssssssssss,ss###",
	"###.$.......................r..........,..###",
	"###......,,,,,,,,,,,p,,,,,,,,,e,,,,,,,,,.T###",
	"##.......,.r...r..........g.........T.....###",
	"##sssss..,................................###",
	"##s~~~sp.,.##################........########",
	"##s~~~sss,.##################..p.....########",
	"##sssss~~,.##################.....$..########",
	"###g..sss,.##vv##############################",
	"###...e..,.##vv##############################",
	"#####....,...vv..........####################",
	"####..T..g...vv............##################",
	"####.....,,,,==,,,,p,,,....##################",
	"####.e.......vv..r....,....##################",
	"#####........vv.......,.T####################",
	"######......#vv#####..,..####################",
	"######..$...#vv#####..e..####################",
	"######......#########.,.#####################",
	"#####################.,N#####################",
	"#####################.,.#####################",
	"#####################.C.#####################",
]
const ORIGIN_COL := 22
## The top row's centre. The field lies a long way south of the Spire (whose mouth is at
## z = 12.5): the dungeon is a place of its own, not the far end of the field. The gate's door
## asks whether to go in, then takes you there (DungeonDoor).
const TOP_Z := 315.0
## Packs in reading order, each an encounter recipe (Encounter.RECIPES, GDD 17 G): the north
## bank's west and east halves (either side of the chasm bridge), the river's south bank, the
## marsh, the south pocket, and the first meadow. Walked in order they go skirmish (the first
## meadow) → kill zone (the marsh) → crossfire → guard → swarm (the bridge) → warband (the last,
## before the pass), so no two in a row ask the same question.
const WARBAND := 0
const PACKS := ["warband", "swarm", "crossfire", "kill_zone", "guard", "skirmish"]
## The kill zone's mire: cells (column, row) of the marsh track the Reedlashes cover.
const KILL_ZONE_MIRE := [Vector2i(9, 23), Vector2i(9, 24), Vector2i(9, 25), Vector2i(8, 23)]
const SCOUT_LINES: Array[String] = [
	"Scout Tamsin: The Drowned Spire's up north, but the valley winds: west, up past the marsh, east along the river, over the bridge and back. Follow the track.",
	"Scout Tamsin: Chasms cut the valley in two places. The old trestle bridges still hold; don't go looking for another way down.",
	"Scout Tamsin: Strange things happen out there: shard meteors, folk who've lost their way, Elites leading packs. Never the same twice.",
	"Scout Tamsin: Packs roam the grass. They mind their own business till you get close, then the whole lot comes at once.",
	"Scout Tamsin: Wake the waystone by the Spire's gate and win the siege it starts. After that, the Realm Portal in camp can set you down right beside it.",
	"Scout Tamsin: See the blue crystals growing out of the ground? Aether blooms. Pick them for shards; they grow back.",
]
## The look: grey-green moor, pale sand, weathered rock, the Spire's dark stone in the ruins.
const THEME := {
	"grass": Color(0.27, 0.4, 0.17), "dry": Color(0.5, 0.49, 0.27), "earth": Color(0.45, 0.37, 0.26),
	"sand": Color(0.62, 0.57, 0.43), "shore_grass": Color(0.42, 0.48, 0.3),
	"rock": Color(0.48, 0.46, 0.42), "strata": Color(0.38, 0.36, 0.34), "cliff_grass": Color(0.28, 0.4, 0.18),
	"water_deep": Color(0.05, 0.17, 0.2), "water_shallow": Color(0.13, 0.33, 0.33), "riverbed": Color(0.1, 0.12, 0.1),
	"wood": Color(0.47, 0.35, 0.22), "bark": Color(0.3, 0.23, 0.16),
	"leaves": [Color(0.22, 0.38, 0.18), Color(0.28, 0.42, 0.2), Color(0.32, 0.4, 0.17), Color(0.2, 0.33, 0.2)],
	"tuft": Color(0.38, 0.52, 0.24), "reeds": Color(0.5, 0.52, 0.3),
	## Flowers stay off red (red means danger).
	"flowers": [Color(0.95, 0.95, 0.88), Color(0.95, 0.85, 0.35), Color(0.65, 0.75, 1.0), Color(0.85, 0.7, 0.95)],
	"ruin": Color(0.4, 0.41, 0.43), "vein": Color(0.3, 0.65, 1.0),
	"cliff_tree_share": 0.32,
	## Heather and gorse: [leaves, flowers]. Heather stays dusty pink, never the violet of a summons.
	"moor": {&"heather": [Color(0.3, 0.33, 0.2), Color(0.6, 0.42, 0.47)], &"gorse": [Color(0.24, 0.34, 0.15), Color(0.8, 0.66, 0.2)]},
}

## The richer look (steps 628-629, PLAN-environments): relief, drifts and crags over the whole field and the rock round it.
const LOOK := Rect2(-200.0, TOP_Z - 90.0, 400.0, 400.0)
## Tall plants (step 634): the tints of a piece's grass, cap and bark.
const TALL := {&"fern": [Color(0.21, 0.37, 0.14)], &"drygrass": [Color(0.49, 0.48, 0.27), Color(0.6, 0.55, 0.37)],
	&"reed": [Color(0.42, 0.5, 0.25), Color.WHITE, Color(0.32, 0.2, 0.11)]}

## The kill zone's mire patches (harmless, but you wade at half speed under the Reedlashes' lashes).
var mire: Array[FloorHazard] = []
## The Broken Aqueduct (step 567).
var course: JumpCourse
## The doorway between the gate's towers (the scene asks, then sends you into the Spire).
## The Gate Siege (GDD 19): lanes, maws, the Wardheart (the waystone) and the waves. The gate's
## door stays shut until it is won.
const GATE_SHUT := "The Rotbloom smothers the gate. Wake the Wardheart at the waystone and hold it."


func map_rows() -> Array:
	return MAP


func origin_col() -> int:
	return ORIGIN_COL


func bottom_z() -> float:
	return TOP_Z + (MAP.size() - 1) * TileLayout.CELL


func _init() -> void:
	theme = THEME.duplicate()
	if rich_look:
		theme.relief = LOOK
		theme.cliffs = FieldKit.CRAGS
		theme.trees = FieldKit.WIND_TREES
		theme.tall = TALL
		theme.windy = true


static func make_layout() -> TileLayout:
	return TileLayout.new(MAP, ORIGIN_COL, TOP_Z + (MAP.size() - 1) * TileLayout.CELL, "")


func _populate() -> void:
	var packs := layout.find("p")
	for i in packs.size():
		_pack_recipe(layout.center_v(packs[i]), PACKS[i % PACKS.size()])
	for cell in KILL_ZONE_MIRE:
		var h := FloorHazard.make(FloorHazard.Kind.MIRE, layout.center_v(cell), Vector2(5.0, 5.0), 0.0, mode)
		# Open ground is the flat plane at 0; the hills' heightfield runs below it there.
		var top := 0.0
		for dx in [-0.45, 0.0, 0.45]:
			for dz in [-0.45, 0.0, 0.45]:
				top = maxf(top, height_at(h.position.x + dx * h.size.x, h.position.z + dz * h.size.y))
		h.position.y = top
		add_child(h)
		mire.append(h)
		_map_rect(h.position, h.size, "mire")
	for cell in layout.find("$"):
		var c := _chest(layout.center_v(cell), "field_chest")
		c.rotation.y = PI
	var shards := [16, 18, 20, 16, 18]
	var gs := layout.find("g")
	for i in gs.size():
		_bloom(layout.center_v(gs[i]), shards[i % shards.size()])
	_trigger(&"pass", layout.find("a")[0], Encounter.waves("pass", rng, mode, affinity_weights, &"field_event"))
	var zs := layout.find("z")
	for i in zs.size():
		_trip(StringName("trip%d" % i), zs[i], Encounter.waves("rise", rng, mode, affinity_weights, &"field_event"))
	_npc(layout.center_v(layout.find("N")[0]) + Vector3(0.5, 0, 0), "Scout Tamsin", Color(0.62, 0.55, 0.4), SCOUT_LINES, &"scout")
	waystone = Waystone.new()
	waystone.stone_id = WAYSTONE_ID
	waystone.display_name = "Waystone: Spire Gate"
	waystone.position = layout.center_v(layout.find("w")[0])
	add_child(waystone)
	waystone.attuned.connect(func(s, p): waystone_attuned.emit(s, p))
	waystone.travel.connect(func(s, p): waystone_travel.emit(s, p))
	_gate()
	_signpost()
	_build_course()
	_build_ordeal()
	_build_siege()
	_build_gate_chest(layout.center_v(Vector2i(24, 2)) + Vector3(0, 0.1, -1.5))


## Water you may fall in: the course's stretch of river (its own walls stand along the banks).
func is_blocked_char(ch: String) -> bool:
	return ch == "k" or super(ch)


## The track is painted on through the lake path's bloom (step 629; it stopped for one cell there).
func _track_painted(c: int, r: int) -> bool:
	if layout.at(c, r) == "g" and rich_look:
		var n := 0
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			n += 1 if _on_track(c + d.x, r + d.y) else 0
		return n >= 2
	return _on_track(c, r)


func _course_origin() -> Vector3:
	return layout.center_v(Vector2i(SaltmereCourses.SITE.cols[0], SaltmereCourses.SITE.rows[1])) + Vector3(-2.5, 0, 2.5)


func _build_course() -> void:
	course = SaltmereCourses.aqueduct()
	course.position = _course_origin()
	add_child(course)
	var o := course.position
	var c := _chest(o + SaltmereCourses.CHEST, "event")
	c.rotation.y = PI
	var g := SaltmereCourses.GROUND
	keep_waysides_out(Rect2(g.position + Vector2(o.x, o.z), g.size))
	# No reeds or tufts through the ledges, the ramp or the span.
	for at in [Vector3(26, 0, 2.5), Vector3(28, 0, 2.5), Vector3(26, 0, 4.8), Vector3(28, 0, 4.8), Vector3(27, 0, 7.0), Vector3(27, 0, 9.0),
			Vector3(21.8, 0, 3.0), Vector3(1, 0, -10.8), Vector3(3, 0, -10.8)]:
		_keep.append(o + at)
	var stone := o + Vector3(30.4, 0, 8.6)   # a milestone by the ramp, with its name
	_solid_cylinder(stone, 0.4, 1.3)
	_mesh_box("milestone", SaltmereCourses._stone(), stone + Vector3(0, 0.6, 0), Vector3(0.7, 1.3, 0.4))
	_keep.append(stone)
	var l := Interactable.label(self, "The Broken Aqueduct", Color(0.95, 0.9, 0.75), 2.0, 40)
	l.position = stone + Vector3(0, 1.9, 0)


## The Tide Bell (step 571): its broken arch stands where the river's bank meets the track, west of the bridge.
const ORDEAL_CELL := Vector2i(14, 20)
func _build_ordeal() -> void:
	place_ordeal(OrdealTideBell.new(), layout.center_v(ORDEAL_CELL) + Vector3(0, 0, -1.4), Vector2(14, 11))


## The optional course, out and home, for route(): up the ramp and over, the chest, off the span's north end, then
## back south by the bridge.
func _course_stops() -> Array:
	if course == null:
		return []
	var o := course.position
	var out: Array = [{"at": o + SaltmereCourses.RAMP_BASE, "action": "walk"}]
	out.append_array(course.bot_waypoints())
	out.append({"at": o + SaltmereCourses.CHEST + Vector3(0, 0, 1.6), "action": "chests"})
	for at in [Vector3(0.9, 0, -8.8), Vector3(0.9, 0, -14.0), Vector3(2.5, 0, -17.5), Vector3(37.5, 0, -17.5), Vector3(37.5, 0, 12.5)]:
		out.append({"at": o + at, "action": "walk"})
	return out


## The Spire's gate (GDD 21 §3 E1): the front of a drowned tower from the field kit, a tall pointed
## doorway in its middle, a crumbled wing, a broken stair, arches and kelp, an aether crystal
## crowning it as a beacon, and a pair of braziers either side of the way in.
const GATE_FRONT := 1.2   ## where the kit piece's front plane stands, south of the door cell's centre
func face_keep_out() -> Rect2:
	var e := layout.center_v(layout.find("E")[0])
	return Rect2(e.x - 17.0, e.z - 8.0, 35.0, 11.0)


func _gate() -> void:
	var e := layout.center_v(layout.find("E")[0])
	if FieldKit.has(&"spire_gate"):
		var front := MeshInstance3D.new()
		front.name = "GateFront"
		front.mesh = FieldKit.mesh(&"spire_gate", THEME)
		front.position = e + Vector3(0, 0, GATE_FRONT)
		add_child(front)
		# The stair is solid to walk into (the wings are rock cells, already walled).
		_wall(e + Vector3(12.9, 4.0, GATE_FRONT + 1.9), Vector3(9.0, 8.0, 2.4), true)
		# The tower's face is solid too: each pier-and-wing block either side of the doorway
		# (kit x 3.7..15.5, the plinth stands out to z 1.3) and the doorway's back, so you stop at
		# the stone you see instead of walking through it.
		for s in [-1.0, 1.0]:
			_wall(e + Vector3(9.6 * s, 6.0, GATE_FRONT - 0.4), Vector3(11.8, 12.0, 3.4), true)
			# The broken pillar stump either side of the way in.
			_solid_cylinder(e + Vector3(5.7 * s, 0, GATE_FRONT + 4.0), 0.65, 2.0)
		_wall(e + Vector3(0, 6.0, GATE_FRONT - 3.4), Vector3(8.0, 12.0, 0.6), true)
		var crown := OmniLight3D.new()
		crown.light_color = Color(0.45, 0.75, 1.0)
		crown.light_energy = 3.0
		crown.omni_range = 18.0
		crown.position = e + Vector3(0, 22.0, GATE_FRONT + 2.5)
		add_child(crown)
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.45, 0.75, 1.0)
		glow.light_energy = 2.0
		glow.omni_range = 10.0
		glow.position = e + Vector3(0, 6.0, 3.0)
		add_child(glow)
	for s in [-1.0, 1.0]:
		_brazier(e + Vector3(2.0 * s, 0, 2.2))
	# The way in: a door cut into the cliff between the towers. Walk into it and you're asked.
	gate_door = DungeonDoor.new()
	gate_door.action_text = "enter the Drowned Spire"
	gate_door.title = "Drowned Spire"
	gate_door.frame_color = THEME.ruin
	if FieldKit.has(&"spire_gate"):
		# The kit's pointed doorway is the frame: the void fills it (7.8 m wide, springing at 8 m,
		# 12.7 m to the apex), set 1.3 m back inside its jambs so it reads as a hole going in.
		gate_door.stone_frame = false
		gate_door.width = 7.8
		gate_door.height = 12.7
		gate_door.arch_spring = 8.0 / 12.7
		gate_door.title_height = 3.2
		gate_door.position = e + Vector3(0, 0, 0.5)
		gate_door.depth = 0.75
	else:
		gate_door.position = e + Vector3(0, 0, -0.6)
		gate_door.depth = 1.7
	add_child(gate_door)
	_keep.append(e)


## The siege (step 8): built from the map's lane, maw, plinth and pod cells. The waystone is the
## Wardheart: touching it wakes the Rotbloom until the siege is won, and the door is shut till then.
func _build_siege() -> void:
	siege = GateSiege.new()
	siege.mode = mode
	siege.zone_min = zone_min
	siege.zone_max = zone_max
	siege.entry_level = entry_level
	if def != null:
		siege.waves = def.siege.waves
		siege.phase_elites = def.siege.phase_elites
		siege.heart_kind = def.siege.heart
		siege.expected_lanes = def.siege.lanes
	siege.rng.seed = rng.randi()
	siege.build(layout, waystone.position)
	add_child(siege)
	siege.enemy_spawned.connect(func(e): enemy_spawned.emit(e))
	waystone.before_attune = siege.touch
	waystone.prompt_override = siege.prompt_text
	waystone.early_prompt = siege.call_text
	waystone.early_call = siege.use_stone
	gate_door.set_lock(GATE_SHUT)
	# Once won, the door stays open: a lost replay must not shut it again.
	siege.state_changed.connect(func(_s):
		gate_door.set_lock("" if siege.gate_open else GATE_SHUT))


func _brazier(at: Vector3) -> void:
	LevelGeometry.box(self, at + Vector3(0, 0.5, 0), Vector3(0.5, 1.0, 0.5), Color(0.25, 0.24, 0.24))
	var fire := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.5
	fire.mesh = sm
	fire.material_override = EnvMaterials.flat(Color(1.0, 0.7, 0.3), Color(1.0, 0.55, 0.2), 3.0)
	fire.position = at + Vector3(0, 1.2, 0)
	add_child(fire)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.light_energy = 1.6
	light.omni_range = 7.0
	light.position = at + Vector3(0, 1.6, 0)
	add_child(light)


## A signpost where the track sets off from the portal home.
func _signpost() -> void:
	var c := layout.center_v(layout.find("C")[0])
	var at := c + Vector3(-2.0, 0, -1.0)
	var wood := EnvMaterials.flat(THEME.wood)
	_mesh_box("post", wood, at + Vector3(0, 1.1, 0), Vector3(0.18, 2.2, 0.18))
	_mesh_box("sign", wood, at + Vector3(0.1, 1.85, 0), Vector3(1.5, 0.4, 0.08))
	var l := Interactable.label(self, "%s · north to the Drowned Spire" % NAME, Color(0.95, 0.9, 0.75), 2.5, 40)
	l.position = at + Vector3(0, 2.5, 0)
	_brazier(c + Vector3(3.2, 0, 1.0))


## Where you stand on coming back out of the Spire: a step south of the gate's door.
func return_point() -> Vector3:
	return layout.center_v(layout.find("E")[0]) + Vector3(0, 0.1, 4.5)


## Where the bot (and a thorough player) goes, in order along the winding valley: the Scout,
## the first meadow (pack, chasm bridge, bloom, the nook's chest), the marsh (event, bloom,
## pack, chest), the river's south bank (pack, bloom, event, the pocket's pack and chest), over
## the river bridge to the north bank (the pocket's chest, a bloom, a pack), over the chasm
## bridge (event, pack, the lake's bloom), the event by the lake path and its trip zone, then
## the pass, the waystone and the gate (the first event spot is by the portal home; four more sit in nooks, each a short detour). Walk between them with nav_path(); "event" stops at an event spot.
func route() -> Array:
	var l := layout
	var packs := l.find("p")
	var gs := l.find("g")
	var cs := l.find("$")
	var es := l.find("e")
	var west := Vector3(-1.4, 0, 0)
	var front := Vector3(0, 0, 1.6)
	var stops: Array = [
		{"at": l.center_v(l.find("N")[0]) + Vector3(-1.2, 0, 0.6), "action": "talk"},
		{"at": l.center_v(es[8]), "action": "event"},
		{"at": l.center_v(packs[5]), "action": "pack"},
		{"at": l.center_v(gs[4]) + west, "action": "bloom"},
		{"at": l.center_v(es[7]), "action": "event"},
		{"at": l.center_v(cs[3]) + front, "action": "chests"},
		{"at": l.center_v(es[6]), "action": "event"},
		{"at": l.center_v(gs[3]) + Vector3(1.4, 0, 0), "action": "bloom"},
		{"at": l.center_v(packs[3]), "action": "pack"},
		{"at": l.center_v(cs[1]) + front, "action": "chests"},
		{"at": l.center_v(packs[2]), "action": "pack"},
		{"at": l.center_v(gs[2]) + west, "action": "bloom"},
		{"at": l.center_v(es[5]), "action": "event"},
		{"at": l.center_v(packs[4]), "action": "pack"},
		{"at": l.center_v(cs[2]) + front, "action": "chests"},
		{"at": l.center_v(cs[0]) + front, "action": "chests"},
		{"at": l.center_v(es[1]), "action": "event"},
		{"at": l.center_v(gs[1]) + west, "action": "bloom"},
		{"at": l.center_v(es[2]), "action": "event"},
		{"at": l.center_v(packs[1]), "action": "pack"},
		{"at": l.center_v(es[3]), "action": "event"},
		{"at": l.center_v(es[4]), "action": "event"},
		{"at": l.center_v(packs[0]), "action": "pack"},
		{"at": l.center_v(gs[0]) + west, "action": "bloom"},
		{"at": l.center_v(es[0]), "action": "event"},
		{"at": l.center_v(l.find("z")[0]), "action": "trip"},
		{"at": l.center_v(l.find("a")[0])},
		{"at": waystone.position + Vector3(0, 0, 2.2), "action": "waystone"},
		{"at": l.center_v(l.find("E")[0]), "action": "gate"},
	]
	for i in stops.size():
		if stops[i].at == l.center_v(es[5]):
			var out := stops.slice(0, i + 1)
			out.append_array(_course_stops())
			out.append_array(stops.slice(i + 1))
			return out
	return stops
