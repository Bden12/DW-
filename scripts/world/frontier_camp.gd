class_name FrontierCamp
extends Node3D
## The Frontier Camp: the game's hub, a standalone walled outpost loaded on its own (never in
## the tree together with a region's field or dungeon). The stalls (shops, Shardkeeper, Forge,
## Evolution Shrine, Mode Stone) stand round it and the Realm Portal on its north side takes you
## to a region's field area. Dungeons aren't on the portal: you walk to them through their field.
## The look (art README 6, Camp; GDD 21 §2): an aether-tech outpost. Alloy deck and wall plating
## with glowing aether conduits, pylons with light strips, and pieces from the camp's prop kit
## (PropKit, built in Blender by tools/blender/build_props.py): a stall of its own shape for each
## service with a holo sign and a keeper, crates and canisters, conduit runs, a lit skirting.
## Step 309 made it a place: a deck laid out by district with the aether spring running under glass
## (camp_deck.gdshader), real planting, banners and pennants, the frontier outside the walls
## (CampDressing), service drones (CampDrones), people passing through (CampFolk), a map on the holo
## table, and the first things the camp gains as you progress.
## The layout, 56 x 54 m: a raised terrace along the north end (step 417) holds everything that takes you
## somewhere, side by side: the Distortion Engine, the Aether Fault gate and the Mode Stone, the Realm Portal in the
## middle (you arrive in front of it), the shaft into the Lantern Deep and The Long Wager. Three stairs lead down to
## the deck: the plaza with the holo table in its ring of light, the Market street to the west (Disk, Chip, Armory,
## Arms Dealer facing each other), the Services street to the east (Forge, Evolution Shrine, Blightwell, Curio
## Trader), the Shardkeeper's counter at the south end of the main walkway, planters and lamps between them.
## Progress hooks (C4/C5): named spots a later step fills as the camp grows (`hook`, `grow`,
## `apply_progress`).

## Far from any region's ground, so nothing of one could ever show here.
const ORIGIN := Vector3(0, 0, 1000)
const SIZE := Vector2(56, 40)
## The terrace (step 417): the raised north end, past the old north wall. Everything that takes you somewhere
## stands on it, side by side: the Realm Portal in the middle, the endgame's devices either side.
const RISE := 1.6
const TERRACE_D := 14.0
const TERRACE_Z := -20.0 - TERRACE_D * 0.5
## The stairs up to it: [x, width]. The middle one ends the main walkway, the others the two streets.
const STAIRS := [[0.0, 9.0], [-18.0, 4.0], [18.0, 4.0]]
const STAIR_RUN := 4.0
const RECT := Rect2(ORIGIN.x - 28.0, ORIGIN.z - 20.0 - TERRACE_D, 56, 40.0 + TERRACE_D)
## The Realm Portal, the centrepiece in the middle of the plaza (GDD 21 §2 C3), facing the camera
## (+z); you arrive just off its dais.
const PORTAL_AT := Vector3(ORIGIN.x, RISE, ORIGIN.z - 27.6)
## You arrive just off its dais, on the terrace: the gates to either side, the stalls down the stairs behind you.
const SPAWN := Vector3(ORIGIN.x, RISE + 0.1, ORIGIN.z - 22.2)
## The holo table, in the middle of the plaza, inside the deck's ring of light.
const TABLE_AT := Vector3(ORIGIN.x, 0, ORIGIN.z)
## Spots a later step fills as the camp grows (GDD 21 §2 C5), relative to ORIGIN.
const HOOKS := {
	"spire_banner": Vector3(0, RISE, -33.4),    # on the north wall, over the Realm Portal
	"trophy": Vector3(-4.5, 0, -12.5),          # the Leviathan's trophy, by the foot of the stairs
	"engine": Vector3(-22.5, RISE, -27.4),      # the Distortion Engine
	"blightwell": Vector3(13.4, 0, -6),         # the Blightwell, on the Services street with the Forge
	"plaque": Vector3(22.5, RISE, -33.3),       # the records plaque on the north wall (GDD 21 G4)
	"wager": Vector3(16.2, RISE, -26.8),        # The Long Wager's table (step 397)
	"fault": Vector3(-16.2, RISE, -27.4),       # the Aether Fault gate (step 401)
	"jobs": Vector3(6.6, 0, -13.2),             # the job board (step 467), by the foot of the stairs
	"deep": Vector3(9.8, RISE, -27.6),          # the shaft down into the Lantern Deep (step 417)
	"growth_lights": Vector3(0, 0, 0),          # lights that come on round the plaza
}
const WALL_H := 2.5
const DECK := "res://scripts/visuals/shaders/camp_deck.gdshader"
## Colours. The glow is aether blue (blue: safe and friendly); nothing glows red.
const THEME := {
	"deck": Color(0.5, 0.54, 0.58), "deck_dark": Color(0.43, 0.47, 0.52),
	"wall": Color(0.46, 0.5, 0.56), "wall_dark": Color(0.36, 0.4, 0.46),
	"apron": Color(0.27, 0.3, 0.34), "apron_dark": Color(0.23, 0.26, 0.3),
	"trim": Color(0.2, 0.22, 0.26), "glow": Color(0.3, 0.75, 1.0),
	"cargo": [Color(0.36, 0.46, 0.56), Color(0.62, 0.6, 0.52), Color(0.32, 0.4, 0.38)],
	"tower": Color(0.3, 0.33, 0.38),
}
## The relay towers outside the walls: [foot, size of the shaft].
const TOWERS := [
	[Vector3(-31, 0, -45), Vector3(5, 13, 5)], [Vector3(-13, 0, -49), Vector3(4.5, 19, 4.5)],
	[Vector3(10, 0, -47), Vector3(5.5, 12, 5)], [Vector3(26, 0, -50), Vector3(5, 17, 5)],
	[Vector3(-43, 0, -10), Vector3(4.5, 8, 5)], [Vector3(43, 0, -6), Vector3(4.5, 8, 4.5)],
]
## Who is passing through: [model, name, place, its companion's index, lines per camp stage]. Pairs
## face each other; the first of a pair starts the talking. A companion of -1: alone, looking up the walkway you come down.
const FOLK := [
	[&"scout_wren", "Wren", Vector3(-3.6, 0, -2.4), 1, [
		["The table draws what our scouts have walked. The tall spike is the Drowned Spire.", "Out past the portal it is all meadow and salt water. Keep to the track until you know the packs."],
		["You cleared the Spire? Look, the table redrew itself. That spike used to flicker.", "They hung a banner for it, right above us. Not bad for a newcomer."],
		["Hard mode, and back in one piece. I have stopped giving you directions."]]],
	[&"scout_imre", "Imre", Vector3(-2.5, 0, -3.4), 0, [
		["The waystone by the Spire's gate remembers whoever wins the siege there. Then the portal can take you straight back.", "Wren says the Spire hums. I say Wren needs sleep."],
		["The Leviathan's likeness stands over there. The real one was bigger, I hope.", "It does hum. I heard it stop the day you came back."],
		["New lights round the plaza. The Shardkeeper says the spring is running stronger."]]],
	[&"traveler", "Maro", Vector3(-17.2, 0, 5.4), 3, [
		["I trade a little, walk a lot. The stalls here are fairer than most.", "Sell what you do not carry. A full bag is a slow bag."],
		["Word travels. They were talking about you two valleys over."],
		["If you ever sell that gear, find me first."]]],
	[&"scout", "Tamsin", Vector3(-18.6, 0, 6.2), 2, [
		["Off duty. If something growls, ask Wren.", "Those drones have dropped one crate this month. It was mine."],
		["Off duty, and celebrating. The Spire has been a thorn in us for years."],
		["I used to guard this camp. Now I think you do."]]],
	[&"pell", "Pell", Vector3(4, 0, -6), -1, [   # step 469: saw you land (scripts/opening)
		["I told them all I saw you land. Nobody believes the part where you stood up.", "The Shardkeeper tends the spring, right at the south end. Go and say hello."],
		["The Spire went quiet and the moon-caps opened all at once. That was you, wasn't it?", "I still go up to the dell before dawn. No one else has stood up yet."],
		["When I tell it now, they all say they believed me from the start."]]],
]

var vendors: Array[Vendor] = []
var portal: RealmPortal
## Made with the camp (not in _ready) so the scene can wire it before the camp enters the tree.
var engine := DistortionEngine.new()
var blightwell := Blightwell.new()
var wager := WagerTable.new()
var wager_cup := WagerCup.new()
const CUP_AT := Vector3(-2.1, 0, 0.2)   # from the table
var fault_gate := FaultGate.new()
var plaque := RecordsPlaque.new()
var shaft := CampShaft.new()
var jobs := JobBoard.new()
var trophy := TrophyPlinth.new()
## Step 470: Trophies.BANNERS key -> the cloth on the north wall.
var region_banners := {}
## The four perimeter walls (collision), for tests.
var walls: Array[StaticBody3D] = []
var _plate: ShaderMaterial
var _trim: StandardMaterial3D
var _glow: StandardMaterial3D
## The player's progress (set by the scene); the camp re-reads it each time it is entered.
var progress: PlayerProgress
## How far the camp has grown (stage_of): 0 new, 1 Spire cleared, 2 cleared on Hard.
var stage := -1
var hooks := {}
var _growth: Array = []   # [node, min_stage]

signal grown(stage: int)
## Devices that slept the last time you were here and are awake now (their names).
signal woke(names: Array)
## Someone in camp said something (the scene shows it).
signal folk_spoke(text: String)

var folk: Array[CampFolk] = []
var _dress: CampDressing


func _ready() -> void:
	_plate = EnvMaterials.tech_panel(THEME.wall, THEME.wall_dark, THEME.glow, 1.25, 0.0, 0.0, 0.4)
	_trim = EnvMaterials.flat(THEME.trim, Color.BLACK, 0.0, 0.4, 0.2)
	_glow = EnvMaterials.flat(THEME.glow, THEME.glow, 2.6)
	var c := ORIGIN
	_dress = CampDressing.new(self)
	LevelGeometry.floor_rect(self, c, SIZE, THEME.deck, EnvMaterials.shader_material(DECK, {"origin": Vector2(c.x, c.z)}))
	_build_apron()
	_build_walls()
	_build_terrace()
	_build_centre()
	_build_greenery()
	_build_cargo()
	_build_towers()
	_build_street_signs()
	_build_kit()
	_build_hooks()
	_build_streets()
	_build_folk()
	_build_growth()
	_dress.motes(c)
	_dress.flush()
	var drones := CampDrones.new()
	drones.name = "Drones"
	drones.position = c
	add_child(drones)
	# Market: two rows facing each other across a street; Services the same on the east.
	var stalls := [
		[&"disk_shop", "Disk Shop", Color(0.4, 0.8, 0.4), c + Vector3(-23, 0, -6), PI / 2],
		[&"chip_shop", "Chip Shop", Color(0.4, 0.9, 0.8), c + Vector3(-23, 0, 5), PI / 2],
		[&"armory", "Armory", Color(0.75, 0.6, 0.4), c + Vector3(-13, 0, -6), -PI / 2],
		# Steel blue, not red: a red glow would read as danger.
		[&"arms_dealer", "Arms Dealer", Color(0.62, 0.72, 0.95), c + Vector3(-13, 0, 5), -PI / 2],
		[&"forge", "Forge", Color(0.9, 0.55, 0.25), c + Vector3(23, 0, -6), -PI / 2],
		[&"evolution", "Evolution Shrine", Color(0.95, 0.8, 0.4), c + Vector3(23, 0, 5), -PI / 2],
		[&"modes", "Mode Stone", Color(0.75, 0.55, 0.95), c + Vector3(-9.8, RISE, -27.6), 0.0],
		# Step 165 (B10): the Curio Trader, a themed stall that restocks on every return to camp. Gold, not red.
		[&"curio", "Curio Trader", Color(0.95, 0.78, 0.35), c + Vector3(13, 0, 5), PI / 2],
		[&"shardkeeper", "Shardkeeper", Color(0.3, 0.8, 0.9), c + Vector3(0, 0, 16), 0.0],
	]
	for st in stalls:
		var v := Vendor.new()
		v.vendor_id = st[0]
		v.display_name = st[1]
		v.color = st[2]
		v.position = st[3]
		v.rotation.y = st[4]
		add_child(v)
		vendors.append(v)
	# The Distortion Engine (GDD 22, plan row B13) at the west end of the terrace: aether
	# violet-blue, never red (it is a friendly device; the danger is in the dungeons it bends).
	engine.position = ORIGIN + HOOKS["engine"]
	add_child(engine)
	# The Blightwell (step 398): corruption, across the camp from the Engine.
	blightwell.position = ORIGIN + HOOKS["blightwell"]
	add_child(blightwell)
	wager.position = ORIGIN + HOOKS["wager"]   # step 397 (GDD 23)
	add_child(wager)
	wager_cup.position = wager.position + CUP_AT
	add_child(wager_cup)   # step 736
	fault_gate.position = ORIGIN + HOOKS["fault"]   # step 401 (GDD 11)
	add_child(fault_gate)
	shaft.position = ORIGIN + HOOKS["deep"]
	shaft.progress = progress
	add_child(shaft)
	jobs.position = ORIGIN + HOOKS["jobs"]
	add_child(jobs)
	portal = RealmPortal.new()
	portal.tech = true
	portal.position = PORTAL_AT
	add_child(portal)
	_build_plaque()
	apply_progress(progress)


func _enter_tree() -> void:
	if stage >= 0:
		apply_progress(progress)


# --- Progress hooks (GDD 21 §2 C4/C5) --------------------------------------------------------

## How far the camp has grown for this progress: 0 new, 1 the Spire cleared, 2 cleared on Hard.
static func stage_of(p: PlayerProgress) -> int:
	if p == null or not p.dungeon_records.has(&"drowned_spire"):
		return 0
	var rec = p.dungeon_records[&"drowned_spire"]
	return 2 if int(rec.best_mode) >= int(Enums.Mode.HARD) else 1


## A named spot (HOOKS) to put things on as the camp grows.
func hook(hook_name: String) -> Node3D:
	return hooks.get(hook_name)


## Shows node only from stage `min_stage` on (a banner, a trophy, a stall, a light).
func grow(node: Node3D, min_stage: int, at_hook: String = "") -> Node3D:
	if at_hook != "" and hooks.has(at_hook):
		hooks[at_hook].add_child(node)
	elif node.get_parent() == null:
		add_child(node)
	_growth.append([node, min_stage])
	node.visible = stage >= min_stage
	return node


## Re-reads the progress: what has grown shows, and `grown` tells anything listening.
func apply_progress(p: PlayerProgress) -> void:
	progress = p
	stage = stage_of(p)
	if plaque.plate:
		plaque.plate.text = RecordsPlaque.text(p)
	shaft.progress = p
	shaft.refresh()
	_wake_devices(p)
	if p != null and not jobs.asleep():
		var rng := RandomNumberGenerator.new()
		Sim.reseed(rng)
		Jobs.fill(p, rng)
	jobs.refresh(p)
	if portal:   # step 550: a region just opened glows in it until your first trip
		var calls := RegionDef.all().filter(func(r: RegionDef): return r.is_new(p))
		portal.call_to(calls[0] if not calls.is_empty() else null)
	trophy.refresh(p)
	wager_cup.refresh(p)
	for id in region_banners:
		region_banners[id].visible = Trophies.hangs(p, id)
	for f in folk:
		f.set_stage(stage)
	for g in _growth:
		if is_instance_valid(g[0]):
			(g[0] as Node3D).visible = stage >= int(g[1])
	grown.emit(stage)


## The devices a new player can't use yet sleep until they open (CampSleep, step 454).
func _wake_devices(p: PlayerProgress) -> void:
	var rows := [
		[engine, "Distortion Engine", CampSleep.any_clear(p), CampSleep.CLEAR_LINE],
		[blightwell, "Blightwell", CampSleep.any_clear(p), CampSleep.CLEAR_LINE],
		[wager, "Long Wager", CampSleep.wager_open(p), CampSleep.MASTER_LINE],
		[fault_gate, "Aether Fault gate", CampSleep.faults_open(p), CampSleep.NIGHTMARE_LINE],
		[jobs, "Job board", CampSleep.any_clear(p), CampSleep.CLEAR_LINE]]
	for v in vendors:
		if v.vendor_id == &"modes":
			rows.append([v, "Mode Stone", CampSleep.modes_open(p), CampSleep.MASTER_LINE])
	var names: Array = []
	for r in rows:
		if CampSleep.set_awake(r[0], r[2], r[3]):
			names.append(r[1])
	if not names.is_empty():
		woke.emit(names)


## The slab on the north wall; RecordsPlaque writes it and is what you use.
func _build_plaque() -> void:
	plaque.position = ORIGIN + HOOKS["plaque"]
	_mesh(plaque.position + Vector3(0, 1.75, 0), Vector3(3.6, 1.8, 0.1), _trim)
	plaque.color = THEME.glow.lightened(0.3)
	add_child(plaque)


func _build_hooks() -> void:
	for k in HOOKS:
		var m := Marker3D.new()
		m.name = "Hook_" + k
		m.position = ORIGIN + HOOKS[k]
		add_child(m)
		hooks[k] = m


## The camp as a minimap shape (always fully seen).
static func map_rects() -> Array:
	return [{"rect": RECT, "kind": "camp", "seen": true}]


## A box that's only seen (no collision).
func _mesh(pos: Vector3, size: Vector3, mat: Material, shadow := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.material_override = mat
	m.position = pos
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## A concrete footing round the walls, and the frontier beyond it.
func _build_apron() -> void:
	var apron := EnvMaterials.tech_panel(THEME.apron, THEME.apron_dark, THEME.glow, 3.0, 0.0, 0.0, 0.35)
	_mesh(ORIGIN + Vector3(0, -0.54, -TERRACE_D * 0.5), Vector3(SIZE.x + 9, 1.0, SIZE.y + 8 + TERRACE_D), apron, false)
	_dress.outskirts(ORIGIN)


func _build_walls() -> void:
	var c := ORIGIN
	var hx := SIZE.x * 0.5
	var hz := SIZE.y * 0.5
	var t := 1.0
	var sides := [
		[Vector3(0, 0, -hz - TERRACE_D - t * 0.5), Vector3(SIZE.x + t * 2, WALL_H + RISE, t)],
		[Vector3(0, 0, hz + t * 0.5), Vector3(SIZE.x + t * 2, WALL_H, t)],
		[Vector3(hx + t * 0.5, 0, 0), Vector3(t, WALL_H, SIZE.y)],
		[Vector3(-hx - t * 0.5, 0, 0), Vector3(t, WALL_H, SIZE.y)],
		[Vector3(hx + t * 0.5, 0, TERRACE_Z), Vector3(t, WALL_H + RISE, TERRACE_D)],
		[Vector3(-hx - t * 0.5, 0, TERRACE_Z), Vector3(t, WALL_H + RISE, TERRACE_D)],
	]
	for s in sides:
		var tall: float = s[1].y
		var at: Vector3 = c + s[0] + Vector3(0, tall * 0.5, 0)
		walls.append(LevelGeometry.box(self, at, s[1], THEME.wall, _plate))
		# A dark cap and a thin conduit along the top.
		var sz: Vector3 = s[1]
		_mesh(at + Vector3(0, tall * 0.5 + 0.06, 0), Vector3(sz.x + 0.1, 0.12, sz.z + 0.1), _trim)
		var line := Vector3(sz.x - 0.5, 0.04, 0.08) if sz.x > sz.z else Vector3(0.08, 0.04, sz.z - 0.5)
		_mesh(at + Vector3(0, tall * 0.5 + 0.13, 0), line, _glow, false)
	# Pylons at the corners and along the walls, each with a light strip facing in.
	for i in 8:
		var x := lerpf(-hx - 0.5, hx + 0.5, i / 7.0)
		_pylon(c + Vector3(x, 0, hz + 0.5), Vector3(0, 0, -1))
		_pylon(c + Vector3(x, RISE, -hz - TERRACE_D - 0.5), Vector3(0, 0, 1))
	for i in range(1, 5):
		var z := lerpf(-hz - 0.5, hz + 0.5, i / 5.0)
		for x in [-hx - 0.5, hx + 0.5]:
			_pylon(c + Vector3(x, 0, z), Vector3(-signf(x), 0, 0))


## The raised north end (step 417): a slab with a lit face, three stairs up to it, a rail along its edge, and a
## paved ring round the Realm Portal. The stairs are smooth ramps to walk on; the steps are only drawn.
func _build_terrace() -> void:
	var c := ORIGIN
	var hx := SIZE.x * 0.5
	var edge := -SIZE.y * 0.5
	var pale := EnvMaterials.tech_panel(Color(0.6, 0.62, 0.62), Color(0.45, 0.48, 0.52), THEME.glow, 2.2, 0.0, 0.0, 0.3)
	var runner := EnvMaterials.tech_panel(Color(0.31, 0.35, 0.41), Color(0.26, 0.3, 0.36), THEME.glow, 1.3, 0.0, 0.0, 0.4)
	LevelGeometry.box(self, c + Vector3(0, RISE * 0.5, TERRACE_Z), Vector3(SIZE.x, RISE, TERRACE_D), THEME.wall, _plate)
	_mesh(c + Vector3(0, RISE + 0.005, TERRACE_Z), Vector3(SIZE.x, 0.01, TERRACE_D), pale, false)
	# A walk along the row of gates, and one from each stair to it.
	# It stops at the portal's ring, so the middle stair leads onto the ring itself.
	for side in [-1.0, 1.0]:
		var x0 := 5.6
		var x1 := hx - 1.5
		var mid := c + Vector3(side * (x0 + x1) * 0.5, RISE, edge - 2.4)
		_mesh(mid + Vector3(0, 0.012, 0), Vector3(x1 - x0, 0.012, 2.4), runner, false)
		for dz in [-1.2, 1.2]:
			_mesh(mid + Vector3(0, 0.02, dz), Vector3(x1 - x0, 0.012, 0.05), _glow, false)
	for r in [[5.75, 5.95, _trim], [5.82, 5.88, _glow]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r[0]
		tm.outer_radius = r[1]
		tm.rings = 72
		tm.ring_segments = 4
		ring.mesh = tm
		ring.material_override = r[2]
		ring.scale.y = 0.2 if r[2] == _trim else 0.9
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = PORTAL_AT + Vector3(0, 0.02, 0)
		add_child(ring)
	# The face: a dark coping, and a line of light under it.
	var gaps := []
	for s in STAIRS:
		gaps.append([s[0] - s[1] * 0.5, s[0] + s[1] * 0.5])
		_stair(c + Vector3(s[0], 0, edge), s[1])
	gaps.sort_custom(func(a, b): return a[0] < b[0])
	var from := -hx
	for g in gaps + [[hx, hx]]:
		var w: float = g[0] - from
		if w > 0.1:
			var mid := c + Vector3(from + w * 0.5, 0, edge)
			_mesh(mid + Vector3(0, RISE + 0.05, -0.2), Vector3(w, 0.14, 0.5), _trim)
			_mesh(mid + Vector3(0, RISE - 0.22, 0.02), Vector3(w - 0.3, 0.06, 0.05), _glow, false)
			# The rail: posts, a top bar, a thin light in it.
			_solid(mid + Vector3(0, RISE + 0.5, -0.2), Vector3(w, 1.0, 0.16), 0.0)
			_mesh(mid + Vector3(0, RISE + 0.95, -0.2), Vector3(w, 0.08, 0.14), _trim)
			_mesh(mid + Vector3(0, RISE + 0.55, -0.2), Vector3(w, 0.04, 0.05), _glow, false)
			var posts := maxi(2, int(w / 1.8) + 1)
			for i in posts:
				_mesh(mid + Vector3(lerpf(-w * 0.5 + 0.08, w * 0.5 - 0.08, float(i) / (posts - 1)), RISE + 0.5, -0.2), Vector3(0.12, 0.92, 0.12), _trim)
		from = g[1]


## One stair, from the deck up to the terrace's edge at `top`.
func _stair(top: Vector3, w: float) -> void:
	var tread := EnvMaterials.flat(Color(0.5, 0.53, 0.56), Color.BLACK, 0.0, 0.6, 0.1)
	var n := 8
	for i in n:
		var h := RISE * (i + 1) / n
		var run := STAIR_RUN / n
		var z := STAIR_RUN - run * (i + 0.5)
		_mesh(top + Vector3(0, h * 0.5, z), Vector3(w, h, run), tread)
		_mesh(top + Vector3(0, h - 0.03, z + run * 0.5), Vector3(w - 0.5, 0.03, 0.02), _glow, false)
	var body := StaticBody3D.new()
	body.name = "Ramp"
	var cs := CollisionShape3D.new()
	var wedge := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for x in [-w * 0.5, w * 0.5]:
		pts.append_array([Vector3(x, 0, STAIR_RUN), Vector3(x, 0, 0), Vector3(x, RISE, 0)])
	wedge.points = pts
	cs.shape = wedge
	body.add_child(cs)
	body.position = top
	add_child(body)
	for s in [-1.0, 1.0]:   # a low cheek wall down each side, with a lamp at its foot
		LevelGeometry.box(self, top + Vector3(s * (w * 0.5 + 0.2), (RISE + 0.35) * 0.5, 1.0), Vector3(0.4, RISE + 0.35, 2.0), THEME.wall, _plate)
		LevelGeometry.box(self, top + Vector3(s * (w * 0.5 + 0.2), 0.55, 3.0), Vector3(0.4, 1.1, 2.0), THEME.wall, _plate)
		_mesh(top + Vector3(s * (w * 0.5 + 0.2), RISE + 0.4, 1.0), Vector3(0.5, 0.1, 2.05), _trim)
		_mesh(top + Vector3(s * (w * 0.5 + 0.2), 1.15, 3.0), Vector3(0.5, 0.1, 2.05), _trim)
		_mesh(top + Vector3(s * (w * 0.5 + 0.2), 1.3, 3.7), Vector3(0.24, 0.2, 0.24), _glow, false)


## How high the camp's ground is at a point (relative to ORIGIN).
static func floor_y(at: Vector3) -> float:
	if at.z <= -20.0:
		return RISE
	for s in STAIRS:
		if absf(at.x - s[0]) <= s[1] * 0.5 and at.z < -20.0 + STAIR_RUN:
			return RISE * (1.0 - (at.z + 20.0) / STAIR_RUN)
	return 0.0


func _pylon(at: Vector3, inward: Vector3) -> void:
	_mesh(at + Vector3(0, 1.75, 0), Vector3(1.3, 3.5, 1.3), _plate)
	_mesh(at + Vector3(0, 3.55, 0), Vector3(1.5, 0.15, 1.5), _trim)
	_mesh(at + Vector3(0, 3.7, 0), Vector3(0.5, 0.18, 0.5), _glow, false)
	var face := at + inward * 0.66
	var strip := Vector3(0.12, 2.4, 0.04) if absf(inward.z) > 0.5 else Vector3(0.04, 2.4, 0.12)
	_mesh(face + Vector3(0, 1.75, 0), strip, _glow, false)


## The holo table in the plaza, and the shards turning slowly round the portal.
func _build_centre() -> void:
	var c := ORIGIN
	var orbit := Node3D.new()
	orbit.name = "Shards"
	orbit.position = PORTAL_AT
	add_child(orbit)
	var shard := CylinderMesh.new()   # a shard is two of these, base to base
	shard.top_radius = 0.0
	shard.bottom_radius = 0.16
	shard.height = 0.62
	shard.radial_segments = 5
	shard.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = shard
	mm.instance_count = 18
	for i in 9:
		var a := TAU * i / 9.0
		var at := Vector3(cos(a) * 4.9, 2.4 + 1.1 * sin(a * 2.0) + 0.35 * (i % 2), sin(a) * 4.9)
		var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.3 * (1.0 if i % 2 == 0 else -1.0)) * Basis.from_scale(Vector3.ONE * (0.8 + 0.25 * (i % 3)))
		mm.set_instance_transform(i * 2, Transform3D(b, at + b * Vector3(0, 0.31, 0)))
		mm.set_instance_transform(i * 2 + 1, Transform3D(b * Basis(Vector3.RIGHT, PI), at - b * Vector3(0, 0.31, 0)))
	var shards := MultiMeshInstance3D.new()
	shards.multimesh = mm
	shards.material_override = PropKit.material("crystal")
	shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orbit.add_child(shards)
	orbit.create_tween().set_loops().tween_property(orbit, "rotation:y", TAU, 48.0).from(0.0)
	# The table, in the plaza on a raised pad: a short pedestal (solid) with a turning
	# hologram of a crystal above it.
	c = TABLE_AT
	PropKit.place(self, &"deck_plate", Transform3D(Basis.from_scale(Vector3(1.6, 1.0, 1.6)), c))
	var body := LevelGeometry.box(self, c + Vector3(0, 0.45, 0), Vector3(1.8, 0.9, 1.8), THEME.wall, _plate)
	body.rotation.y = PI / 4
	_mesh(c + Vector3(0, 0.92, 0), Vector3(1.86, 0.05, 1.86), _glow, false).rotation.y = PI / 4
	_mesh(c + Vector3(0, 0.95, 0), Vector3(1.78, 0.05, 1.78), _trim, false).rotation.y = PI / 4
	# The map it projects: a round of the frontier in relief, turning.
	var holo := MeshInstance3D.new()
	holo.name = "HoloMap"
	var pm := PlaneMesh.new()
	pm.size = Vector2(3.4, 3.4)
	pm.subdivide_width = 60
	pm.subdivide_depth = 60
	holo.mesh = pm
	holo.material_override = EnvMaterials.shader_material("res://scripts/visuals/shaders/holo_relief.gdshader", {})
	holo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holo.position = c + Vector3(0, 1.3, 0)
	add_child(holo)
	holo.create_tween().set_loops().tween_property(holo, "rotation:y", TAU, 40.0).from(0.0)
	var light := OmniLight3D.new()
	light.light_color = THEME.glow
	light.light_energy = 1.2
	light.omni_range = 5.0
	light.position = c + Vector3(0, 2.0, 0)
	add_child(light)


## Cargo crates stacked by the walls, clear of the stalls and the portal.
func _build_cargo() -> void:
	var c := ORIGIN
	var spots := [
		[Vector3(-25.6, 0, -18.4), Vector3(1.6, 1.3, 1.3), 0.0], [Vector3(-23.8, 0, -18.5), Vector3(1.2, 1.0, 1.0), 0.15],
		[Vector3(-25.2, 1.3, -18.4), Vector3(1.0, 0.8, 0.9), -0.2], [Vector3(-26.4, 0, -16.6), Vector3(1.0, 0.9, 1.0), 0.3],
		[Vector3(25.8, 0, -18.3), Vector3(1.4, 1.2, 1.2), -0.1], [Vector3(24.1, 0, -18.6), Vector3(1.0, 0.8, 0.9), 0.2],
		[Vector3(-26.0, 0, 18.3), Vector3(1.3, 1.1, 1.1), 0.25], [Vector3(25.9, 0, 18.2), Vector3(1.2, 1.2, 1.0), -0.25],
		[Vector3(24.2, 0, 18.5), Vector3(0.9, 0.8, 0.8), 0.1], [Vector3(25.9, 1.2, 18.2), Vector3(0.9, 0.7, 0.8), 0.3],
	]
	# Kit crates (small or long, whichever is nearer the stack's shape), sized to the spot and
	# drawn as one MultiMesh per kind; plain boxes underneath for collision.
	var kinds := {&"crate_small": [], &"crate_long": []}
	for s in spots:
		var size: Vector3 = s[1]
		var long := size.x / size.z > 1.25
		var base := Vector3(1.6, 0.8, 0.9) if long else Vector3(1.0, 0.9, 1.0)
		var b := Basis(Vector3.UP, s[2]) * Basis.from_scale(size / base)
		kinds[&"crate_long" if long else &"crate_small"].append(Transform3D(b, c + s[0]))
		_solid(c + s[0] + Vector3(0, size.y * 0.5, 0), size, s[2])
	for k in kinds:
		PropKit.multi(self, k, kinds[k])
	# Aether canisters beside the stacks.
	var cans := []
	for at in [Vector3(-23.0, 0, -18.9), Vector3(-22.2, 0, -18.7), Vector3(22.6, 0, -18.9), Vector3(-24.4, 0, 18.9),
			Vector3(22.7, 0, 18.8)]:
		cans.append(Transform3D(Basis.IDENTITY, c + at))
		_solid(c + at + Vector3(0, 0.6, 0), Vector3(0.8, 1.2, 0.8), 0.0)
	PropKit.multi(self, &"canister", cans)


## An unseen solid box (collision only), for kit pieces.
func _solid(at: Vector3, size: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = at
	body.rotation.y = yaw
	add_child(body)


## The rest of the kit: a lit skirting round the walls, conduit runs behind the stall rows with
## junction boxes, and floor vents on the plaza. Repeated pieces are one MultiMesh each.
func _build_kit() -> void:
	var c := ORIGIN
	var hx := SIZE.x * 0.5
	var hz := SIZE.y * 0.5
	var kerbs := []
	for i in int(SIZE.x / 2.0):
		var x := -hx + 1.0 + i * 2.0
		kerbs.append(Transform3D(Basis.IDENTITY, c + Vector3(x, 0, -hz + 0.11)))
		kerbs.append(Transform3D(Basis(Vector3.UP, PI), c + Vector3(x, 0, hz - 0.11)))
	for i in int(SIZE.y / 2.0):
		var z := -hz + 1.0 + i * 2.0
		kerbs.append(Transform3D(Basis(Vector3.UP, PI / 2), c + Vector3(-hx + 0.11, 0, z)))
		kerbs.append(Transform3D(Basis(Vector3.UP, -PI / 2), c + Vector3(hx - 0.11, 0, z)))
	PropKit.multi(self, &"deck_kerb", kerbs, PropKit.GLOW, false)
	# Conduits along the side walls, behind the stalls (pipes run along z).
	var pipes := []
	for sx in [-1.0, 1.0]:
		for i in 13:
			pipes.append(Transform3D(Basis(Vector3.UP, PI / 2), c + Vector3(sx * (hx - 0.6), 0, -12.0 + i * 2.0)))
	PropKit.multi(self, &"conduit", pipes)
	for at in [Vector3(-hx + 0.5, 0, -14.0), Vector3(hx - 0.5, 0, -14.0), Vector3(-hx + 0.5, 0, 14.6), Vector3(hx - 0.5, 0, 14.6)]:
		var yaw := PI / 2 if at.x < 0 else -PI / 2
		PropKit.place(self, &"conduit_box", Transform3D(Basis(Vector3.UP, yaw), c + at))
		_solid(c + at + Vector3(0, 0.5, 0), Vector3(0.8, 1.0, 0.8), yaw)
	var vents := []
	for at in [Vector3(-12.4, 0, -11.6), Vector3(12.4, 0, -11.6),   # clear of the spring
			Vector3(-13.0, 0, 11.0), Vector3(13.0, 0, 11.0)]:
		vents.append(Transform3D(Basis.IDENTITY, c + at))
	PropKit.multi(self, &"deck_vent", vents, PropKit.GLOW, false)


## The relay towers beyond the walls: a footing, a shaft stepped in twice, fins, a mast with a beacon.
## Seen over the north wall (the camera faces north, so they never hide the play area).
func _build_towers() -> void:
	var mat := EnvMaterials.tech_panel(THEME.tower, THEME.apron_dark, THEME.glow, 1.6, 0.05, 1.6, 0.4)
	for t in TOWERS:
		var size: Vector3 = t[1]
		var at: Vector3 = ORIGIN + t[0]
		_mesh(at + Vector3(0, 0.5, 0), Vector3(size.x + 1.6, 1.4, size.z + 1.6), _plate)
		var y := 1.0
		for tier in [[1.0, 0.55], [0.78, 0.3], [0.5, 0.15]]:
			var h: float = size.y * tier[1]
			var w := Vector3(size.x * tier[0], h, size.z * tier[0])
			_mesh(at + Vector3(0, y + h * 0.5, 0), w, mat)
			_mesh(at + Vector3(0, y + h, 0), Vector3(w.x + 0.4, 0.25, w.z + 0.4), _trim)
			_mesh(at + Vector3(0, y + h - 0.3, w.z * 0.5 + 0.02), Vector3(w.x * 0.7, 0.08, 0.04), _glow, false)
			y += h
		for sx in [-1.0, 1.0]:
			_mesh(at + Vector3(sx * size.x * 0.52, size.y * 0.3, 0), Vector3(0.35, size.y * 0.5, size.z * 0.5), _trim)
		_mesh(at + Vector3(0, y + 1.6, 0), Vector3(0.18, 3.2, 0.18), _trim)
		_mesh(at + Vector3(0, y + 2.1, 0), Vector3(1.6, 0.08, 0.08), _trim)
		_mesh(at + Vector3(0, y + 3.3, 0), Vector3(0.3, 0.3, 0.3), _glow, false)


## Planted beds (trees, grass, drifts of flowers) and lamp posts along the walkways.
func _build_greenery() -> void:
	var c := ORIGIN
	var soil := EnvMaterials.flat(Color(0.17, 0.2, 0.1))
	# [centre, size, trees]
	var planters := [
		[Vector3(-8, 0, -9), Vector2(5, 3), 2], [Vector3(8, 0, -9), Vector2(5, 3), 2],
		[Vector3(-8, 0, 9), Vector2(5, 3), 2], [Vector3(8, 0, 9), Vector2(5, 3), 2],
		[Vector3(-8, 0, -16.5), Vector2(6, 2), 2],
		[Vector3(8, 0, -16.5), Vector2(6, 2), 2], [Vector3(-9, 0, 17.5), Vector2(7, 2), 2],
		[Vector3(9, 0, 17.5), Vector2(7, 2), 2],
	]
	for pl in planters:
		var at: Vector3 = c + pl[0]
		var sz: Vector2 = pl[1]
		LevelGeometry.box(self, at + Vector3(0, 0.3, 0), Vector3(sz.x, 0.6, sz.y), THEME.wall, _plate)
		_mesh(at + Vector3(0, 0.61, 0), Vector3(sz.x - 0.3, 0.02, sz.y - 0.3), soil, false)
		# A dark coping to sit on, and a lit line under it on all four sides.
		for s in [-1.0, 1.0]:
			_mesh(at + Vector3(0, 0.63, s * (sz.y * 0.5 - 0.09)), Vector3(sz.x + 0.12, 0.1, 0.3), _trim)
			_mesh(at + Vector3(s * (sz.x * 0.5 - 0.09), 0.63, 0), Vector3(0.3, 0.1, sz.y - 0.3), _trim)
		_mesh(at + Vector3(0, 0.5, 0), Vector3(sz.x + 0.03, 0.04, sz.y + 0.03), _glow, false)
		_dress.bed(at + Vector3(0, 0.62, 0), sz, pl[2], 0.72 if sz.y > 2.5 else 0.62)
	# Lamp posts beside the walkways.
	for at in [Vector3(-3.2, 0, -11), Vector3(3.2, 0, -11), Vector3(-3.2, 0, 11), Vector3(3.2, 0, 11),
			Vector3(-11, 0, -3.2), Vector3(11, 0, -3.2), Vector3(-11, 0, 3.2), Vector3(11, 0, 3.2),
			Vector3(-21.2, 0, -14.4), Vector3(21.2, 0, -14.4), Vector3(-18, 0, 12.5), Vector3(18, 0, 12.5)]:
		_lamp(c + at)


## A slim post with a ring of light for a head: it reads as a lamp from above, where the camera is.
func _lamp(at: Vector3) -> void:
	LevelGeometry.box(self, at + Vector3(0, 1.6, 0), Vector3(0.14, 3.2, 0.14), THEME.trim, _trim)
	_mesh(at + Vector3(0, 0.14, 0), Vector3(0.46, 0.28, 0.46), _trim)
	for r in [[0.3, 0.4, _glow, 3.2], [0.4, 0.47, _trim, 3.22]]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r[0]
		tm.outer_radius = r[1]
		tm.rings = 20
		tm.ring_segments = 6
		ring.mesh = tm
		ring.material_override = r[2]
		ring.position = at + Vector3(0, r[3], 0)
		if r[2] == _glow:
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
	_mesh(at + Vector3(0, 3.2, 0), Vector3(0.66, 0.06, 0.08), _trim)
	var light := OmniLight3D.new()
	light.light_color = THEME.glow.lightened(0.3)
	light.light_energy = 0.9
	light.omni_range = 5.0
	light.position = at + Vector3(0, 2.9, 0)
	add_child(light)


## Holo banners over the street mouths: MARKET and SERVICES.
func _build_street_signs() -> void:
	for s in [[Vector3(-21.2, 0, -14.4), "MARKET", "gold"], [Vector3(21.2, 0, -14.4), "SERVICES", "upgrade"],
			[Vector3(-18, 0, 12.5), "MARKET", "gold"], [Vector3(18, 0, 12.5), "SERVICES", "upgrade"]]:
		# Over the lamp post: a panel projected between two rails.
		var at: Vector3 = ORIGIN + s[0]
		var board := HoloSign.make(s[1], s[2], UiStyle.AQUA, 2.6, false)
		board.height = 0.75
		board.position = at + Vector3(0, 4.4, 0)
		board.rotation.x = HoloSign.LEAN
		add_child(board)


## Over the streets: pennant lines between slim masts. On the walls: the camp's banners.
func _build_streets() -> void:
	var c := ORIGIN
	for side in [-1.0, 1.0]:
		var colors: Array = CampDressing.WARM if side < 0.0 else CampDressing.COOL
		for z in [-9.6, -2.9, 8.6]:
			var ends := []
			for dx in [-3.5, 3.5]:
				var foot := c + Vector3(side * 18.0 + dx, 0, z)
				LevelGeometry.box(self, foot + Vector3(0, 2.3, 0), Vector3(0.1, 4.6, 0.1), THEME.trim, _trim)
				_mesh(foot + Vector3(0, 0.1, 0), Vector3(0.36, 0.2, 0.36), _trim)
				ends.append(foot + Vector3(0, 4.55, 0))
			_dress.pennant_line(ends[0], ends[1], colors)
	for x in [-19.5, -13.0, -6.5, 6.5, 13.0, 19.5]:
		_dress.banner(c + Vector3(x, 2.62 + RISE, -SIZE.y * 0.5 - TERRACE_D + 0.14), 0.0, Color(0.16, 0.3, 0.44))
	for z in [-8.0, 0.0, 8.0]:
		_dress.banner(c + Vector3(-SIZE.x * 0.5 + 0.14, 2.62, z), PI / 2, Color(0.16, 0.3, 0.44))
		_dress.banner(c + Vector3(SIZE.x * 0.5 - 0.14, 2.62, z), -PI / 2, Color(0.16, 0.3, 0.44))


func _build_folk() -> void:
	for f in FOLK:
		var n := CampFolk.new()
		n.model_id = f[0]
		n.display_name = f[1]
		n.lines_at = f[4]
		n.position = ORIGIN + f[2]
		var to: Vector3 = FOLK[f[3]][2] - f[2] if f[3] >= 0 else Vector3.FORWARD
		n.rotation.y = atan2(-to.x, -to.z)
		n.spoke.connect(func(who: Npc, text: String): folk_spoke.emit("%s: %s" % [who.display_name, text]))
		add_child(n)
		folk.append(n)
	for i in FOLK.size():
		if FOLK[i][3] >= 0:
			folk[i].partner = folk[FOLK[i][3]]
			folk[i].leads = i % 2 == 0


## What the camp gains (GDD 21 C5). Stage 1, the Spire cleared: its banner on the north wall and the
## Leviathan's likeness on the trophy plinth (which stands empty until then). Stage 2, cleared on Hard:
## shards of light over the plaza's beds.
func _build_growth() -> void:
	var flag := CampDressing.banner_node(Vector2(2.6, 2.35), Color(0.1, 0.36, 0.38), 2)
	flag.position = Vector3(0, 2.75, -0.45)
	grow(flag, 1, "spire_banner")
	var plinth: Node3D = hooks["trophy"]
	LevelGeometry.box(plinth, Vector3(0, 0.3, 0), Vector3(1.5, 0.6, 1.5), THEME.wall, _plate)
	for r in [[Vector3(0, 0.62, 0), Vector3(1.56, 0.05, 1.56), _glow], [Vector3(0, 0.66, 0), Vector3(1.48, 0.06, 1.48), _trim]]:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = r[1]
		m.mesh = b
		m.material_override = r[2]
		m.position = r[0]
		plinth.add_child(m)
	plinth.add_child(trophy)
	for id in Trophies.BANNERS:   # step 470: over the plain blue ones that hang there
		var b: Array = Trophies.BANNERS[id]
		var hung := CampDressing.banner_node(Vector2(1.5, 2.6), b[1], b[2])
		hung.position = ORIGIN + Vector3(b[0], 2.7 + RISE, -SIZE.y * 0.5 - TERRACE_D + 0.3)
		hung.visible = false
		add_child(hung)
		region_banners[id] = hung
	var lights := Node3D.new()
	lights.name = "GrowthLights"
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var at := Vector3(sx * 5.9, 1.7, sz * 7.9)
			for flip in [0.0, PI]:
				var m := MeshInstance3D.new()
				var cone := CylinderMesh.new()
				cone.top_radius = 0.0
				cone.bottom_radius = 0.2
				cone.height = 0.55
				cone.radial_segments = 6
				m.mesh = cone
				m.material_override = PropKit.material("crystal")
				m.rotation.x = flip
				m.position = at + Vector3(0, 0.275 if flip == 0.0 else -0.275, 0)
				lights.add_child(m)
			var l := OmniLight3D.new()
			l.light_color = THEME.glow.lightened(0.3)
			l.light_energy = 1.1
			l.omni_range = 5.5
			l.position = at
			lights.add_child(l)
	grow(lights, 2, "growth_lights")
