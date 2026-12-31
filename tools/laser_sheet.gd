extends SceneTree
## Step 648: every laser kind at the game camera under the Aetherworks' dungeon light, to check the look:
## live, warning, and the room patterns.   tools/sh/render.sh laser_sheet <out_dir>   (16 PNGs, named by cell)

const ROOM := Vector2(10, 9)
var out_dir := "user://laser_sheet"
var cell := 0
var frames := 0
var holder: Node3D
var hazards: Array = []
var times: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var env := WorldLook.build(root)
	WorldLook.apply(env.env, env.sun, 0.0, RegionDef.by_key("aetherworks").look)


func _slab(at: Vector3, p_size: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = p_size
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.material_override = mat
	m.position = at
	holder.add_child(m)


func _add(h: LaserHazard, t: float) -> void:
	h.active = true
	holder.add_child(h)
	h.set_process(false)
	h.set_physics_process(false)
	hazards.append(h)
	times.append(t)


func _sweep(kind: LaserHazard.Kind, u: float) -> void:
	var h := LaserHazard.security(kind, Vector3.ZERO, ROOM)
	_add(h, LaserHazard.SWEEP_WARN + h.travel_time() * u)


func _cells() -> Array:
	var two := func():
		_add(LaserHazard.sweeper(Vector3(-4, 0, -1), false, false, -0.2, 4.0), 0.0)
		_add(LaserHazard.sweeper(Vector3(4, 0, 1), false, false, PI - 0.2, 4.0), 0.0)
	var gate := func(t: float): _add(LaserHazard.gate(Vector3(-4, 0, 0), 0.0, 8.0), t)
	return [
		["live_scan", func(): _sweep(LaserHazard.Kind.SCAN, 0.27)],
		["live_twin", func(): _sweep(LaserHazard.Kind.TWIN, 0.27)],
		["live_gate", func(): gate.call(1.6 + 0.7 + 0.3)],
		["live_two_tall", two],
		["warn_scan_early", func(): _sweep(LaserHazard.Kind.SCAN, -0.3)],
		["warn_scan_late", func(): _sweep(LaserHazard.Kind.SCAN, -0.12)],
		["warn_gate", func(): gate.call(1.6 + 0.45)],
		["warn_ring", func(): _sweep(LaserHazard.Kind.RING, -0.2)],
		["cross", func(): _sweep(LaserHazard.Kind.CROSS, 0.3)],
		["ring", func(): _sweep(LaserHazard.Kind.RING, 0.45)],
		["rotor_bar", func(): _sweep(LaserHazard.Kind.ROTOR_BAR, 0.2)],
		["box", func(): _sweep(LaserHazard.Kind.BOX, 0.3)],
		["pair", func(): _sweep(LaserHazard.Kind.PAIR, 0.2)],
		["wire", func(): _add(LaserHazard.tripwire(Vector3(-4, 0, 0), 0.0, 8.0), 0.0)],
		["low_sweeper", func(): _add(LaserHazard.sweeper(Vector3(-3, 0, 0), true, true, -0.5, 5.0), 0.6)],
		["fences", func():
			_add(LaserHazard.sweeper(Vector3.ZERO, true, false, 0.3, OrdealColdCore.REACH), 0.0)
			_add(LaserHazard.sweeper(Vector3.ZERO, false, false, 2.6, OrdealColdCore.REACH), 0.0)],
	]


func _setup_cell() -> void:
	holder = Node3D.new()
	root.add_child(holder)
	hazards = []
	times = []
	_slab(Vector3(0, -0.5, 0), Vector3(30, 1, 30), Color(0.2, 0.23, 0.27))
	for i in range(-7, 8):
		_slab(Vector3(i * 2.0, 0.002, 0), Vector3(0.04, 0.004, 30), Color(0.13, 0.15, 0.18))
		_slab(Vector3(0, 0.003, i * 2.0), Vector3(30, 0.004, 0.04), Color(0.13, 0.15, 0.18))
	_cells()[cell][1].call()
	var body: Node3D = ModelLibrary.build(&"cindrel", Color(0.9, 0.45, 0.2), Enums.Element.FIRE)
	body.position = Vector3(1.2, 0, 3.4)
	holder.add_child(body)
	var cam := Camera3D.new()
	cam.fov = 45.0
	holder.add_child(cam)
	var p := deg_to_rad(55.0)
	cam.position = Vector3(0, sin(p) * 14.0, cos(p) * 14.0)
	cam.rotation = Vector3(-p, 0, 0)
	cam.current = true


func _process(_delta: float) -> bool:
	if holder == null:
		_setup_cell()
		frames = 0
	for i in hazards.size():
		var h: LaserHazard = hazards[i]
		h._t = times[i]
		h.advance(0.0, [])
		h._animate(0.0)
	frames += 1
	if frames < 8:
		return false
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, _cells()[cell][0]])
	holder.queue_free()
	holder = null
	cell += 1
	return cell >= _cells().size()
