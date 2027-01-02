extends SceneTree
## A lineup of every weapon family's stand-in model (docs/art/README.md §7, Weapon models):
## a column per family; rows: side view (axe blades), top view (sword flats, barrels), and the
## weapon in Pyrefang's hand from the game camera. Families wrap COLS to a band of three rows.
##   xvfb-run godot --path . --rendering-driver vulkan --script res://tools/weapon_sheet.gd -- <out.png> [family ...]
## GRADES=1 (environment): the grade ladder instead, one band per family, Alpha → Omega across (step 138).

## LAYERS=1: an Omega bare, Aetherforged, Ascended (two powers), then both (two powers) (step 419).
## LAYERS=deep: Alpha, Gamma and Omega, bare and as Lantern Deep gear (Longblade, Warhammer, Rifle; step 676).
## LAYERS=prime: Gamma plain, then as a Prime at +0, +3, +10, and +10 with its blow ready (step 730).
## PANEL_SCALE=2 (environment) draws bigger panels, to judge a model rather than a lineup.
var PANEL := Vector2i(220, 240) * maxi(1, int(OS.get_environment("PANEL_SCALE"))) if true else Vector2i(220, 240)
const BG := Color(0.86, 0.87, 0.89)
var COLS := 7 if OS.get_environment("GRADES") != "" else (5 if OS.get_environment("LAYERS") == "prime" else 6)
## [camera direction, ortho size, show the creature]
const ROWS := [[Vector3(1, 0.05, 0), 1.9, false], [Vector3(0.001, 1, 0), 1.9, false], [Vector3(0.35, 1.2, 0.8), 2.9, true]]

var form := StringName(OS.get_environment("FORM")) if OS.get_environment("FORM") != "" else &"pyrefang"   # whose hand
var out := "res://docs/art/weapons.png"
var vp: SubViewport
var cam: Camera3D
var stage: Node3D
var _jobs: Array = []
var _cur: Node3D
var _wait := 0
var _sheet: Image
var _job: Array
## The families on the sheet (all of them unless named on the command line).
var families: Array = []
## One [family, grade] per column slot (every family at Alpha, or with GRADES each family's ladder).
var entries: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	families = args.slice(1) if args.size() > 1 else SliceContent.FAMILIES.duplicate()
	for f in families:
		if OS.get_environment("GRADES") != "":
			for g in Enums.GRADE_NAMES.size():
				entries.append([f, g])
		elif OS.get_environment("LAYERS") == "deep":   # step 676: Alpha, Gamma and Omega, bare and as Deep gear
			for g in [0, 2, 6]:
				entries.append([f, g])
				entries.append([f, g, &"", false, true])
		elif OS.get_environment("LAYERS") == "prime":   # step 730: plain, Prime, +3, +10, and +10 with its blow ready
			for l in [[-1, 0.0], [0, 0.0], [3, 0.0], [10, 0.0], [10, 1.0]]:
				entries.append([f, Enums.Grade.GAMMA] + l)
		elif OS.get_environment("LAYERS") != "":
			for l in [[&"", false], [&"", true], [&"stormcaller", false], [&"quaking", false], [&"hungering", true], [&"searing", true]]:
				entries.append([f, Enums.Grade.OMEGA] + l)
		else:
			entries.append([f, 0])
	vp = SubViewport.new()
	vp.size = PANEL
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	stage = Node3D.new()
	vp.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = BG
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.6
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	stage.add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(cam)
	cam.current = true
	var cols := mini(entries.size(), COLS)
	var bands := ceili(entries.size() / float(COLS))
	_sheet = Image.create(PANEL.x * cols, PANEL.y * ROWS.size() * bands, false, Image.FORMAT_RGB8)
	_sheet.fill(BG)
	for r in ROWS.size():
		for c in entries.size():
			_jobs.append([r, c])


func _shape(w: WeaponDef, e: Array) -> Node3D:
	var g := GearItem.of_weapon(w)
	if OS.get_environment("LAYERS") == "prime":
		g.prime = e[2] >= 0
		g.prime_level = maxi(e[2], 0)
		var shape := ModelLibrary.item_shape(g)
		if g.prime:
			ModelLibrary.layer_material(shape).set_shader_parameter("ready", e[3])
		return shape
	if e.size() > 2:
		g.implicit = e[2]
		g.aetherforged = e[3]
	if e.size() > 4:
		g.perk = DeepGear.ROWS.keys().filter(func(id): return DeepGear.ROWS[id].family == w.family)[0]
	return ModelLibrary.item_shape(g)


func _show(job: Array) -> void:
	if _cur:
		_cur.queue_free()
	var row: Array = ROWS[job[0]]
	var w := SliceContent.weapon(entries[job[1]][0], entries[job[1]][1])
	var at := Vector3.ZERO
	var size: float = row[1]
	if row[2]:
		var m := ModelLibrary.build(form, SliceContent.form(form).color, Enums.Element.FIRE)
		stage.add_child(m)
		m.set_process(false)
		m.hold(_shape(w, entries[job[1]]))
		m.hold_off(_shape(w, entries[job[1]]) if MoveSets.of(w.family).get("dual", false) else null)
		_cur = m
		at = Vector3(0, 0.9, -0.3)
	else:
		var wp := _shape(w, entries[job[1]])
		stage.add_child(wp)
		_cur = wp
		# Framed on the weapon itself, zoomed out for the long ones (spear, lance).
		var box := AABB()
		var first := true
		for n in wp.get_children():
			var mi := n as MeshInstance3D
			if mi == null:
				continue   # Omega's aura
			var b: AABB = mi.transform * mi.mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
		at = box.get_center()
		size = maxf(size, box.size.z * 1.12)
	var dir: Vector3 = (row[0] as Vector3).normalized()
	if not row[2] and job[0] == 1 and w.family in ["Gauntlets", "Talons", "Breakers"]:
		dir = Vector3(0, 0.15, 1).normalized()   # worn: seen on the back of the hand, not down the cuff (step 635)
		size = 1.2
	cam.size = size
	cam.position = at + dir * 10.0
	cam.look_at(at, Vector3.UP if absf(dir.y) < 0.99 else Vector3(0, 0, -1))


func _process(_d: float) -> bool:
	if _wait > 0:
		_wait -= 1
		return false
	if _job:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var band: int = _job[1] / COLS
		_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, PANEL),
			Vector2i(PANEL.x * (_job[1] % COLS), PANEL.y * (band * ROWS.size() + _job[0])))
	if _jobs.is_empty():
		_sheet.save_png(out)
		print("weapons → ", out)
		return true
	_job = _jobs.pop_front()
	_show(_job)
	_wait = 3
	return false
