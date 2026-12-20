class_name CampDrones
extends Node3D
## The camp's service drones (GDD 01: "holo signs, service drones"; step 309): small alloy flyers that
## carry crates between the stalls on fixed rounds above head height, easing in and out of each stop,
## dipping to look it over and leaning into their moves. Scenery: no collision, nothing to use.

## Each round: stops in camp space (y = flying height), walked in a loop.
const ROUNDS := [
	[Vector3(-24, 3.9, -17), Vector3(-18, 3.6, -9.5), Vector3(-18, 3.9, 6), Vector3(-24.5, 3.6, 16)],
	[Vector3(24, 3.9, -17), Vector3(18, 3.7, -10), Vector3(18, 3.9, 7), Vector3(24.5, 3.6, 16)],
	[Vector3(-11, 4.6, -12), Vector3(11, 4.6, -12), Vector3(11, 4.4, 12.5), Vector3(-11, 4.4, 12.5)],
	[Vector3(5.5, 4.2, 13), Vector3(18, 4.0, 11), Vector3(12, 4.3, 1.5)],
]
const SPEED := 2.6        # m/s between stops, on average
const REST := 2.4         # seconds at a stop
const CARRIES := [true, true, false, true]

var _drones: Array = []   # {node, round, leg, t, yaw}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # moved every frame, not every tick
	for i in ROUNDS.size():
		var n := _build(CARRIES[i])
		add_child(n)
		_drones.append({"node": n, "round": ROUNDS[i], "leg": i % 3, "t": float(i) * 1.7, "yaw": 0.0})
	_fly(0.0)


func _process(delta: float) -> void:
	_fly(delta)


func _fly(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	for i in _drones.size():
		var d: Dictionary = _drones[i]
		var stops: Array = d.round
		var a: Vector3 = stops[d.leg % stops.size()]
		var b: Vector3 = stops[(d.leg + 1) % stops.size()]
		var fly := a.distance_to(b) / SPEED
		d.t += delta
		if d.t > REST + fly:
			d.t -= REST + fly
			d.leg = (d.leg + 1) % stops.size()
			a = stops[d.leg]
			b = stops[(d.leg + 1) % stops.size()]
			fly = a.distance_to(b) / SPEED
		var k := clampf((d.t - REST) / fly, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, k)
		var push := 6.0 * k * (1.0 - k) * (1.0 - 2.0 * k) * 2.0   # speeding up (+), slowing down (-)
		var rest := clampf(d.t / REST, 0.0, 1.0)
		var dip := sin(rest * PI) * 0.45 if k <= 0.0 else 0.0
		var at := a.lerp(b, e) + Vector3(0, sin(now * 1.7 + i * 2.1) * 0.08 - dip, 0)
		var dir := b - a
		# At a stop it turns to the next leg; on the way it faces where it goes.
		d.yaw = lerp_angle(d.yaw, atan2(-dir.x, -dir.z), 1.0 if delta == 0.0 else MoveFeel.smooth(2.5, delta))
		var n: Node3D = d.node
		n.transform = Transform3D(Basis(Vector3.UP, d.yaw) * Basis(Vector3.RIGHT, -push * 0.28), at)


func _build(carries: bool) -> Node3D:
	var root := Node3D.new()
	var hull := EnvMaterials.flat(Color(0.72, 0.74, 0.75), Color.BLACK, 0.0, 0.35, 0.3)
	var dark := EnvMaterials.flat(FrontierCamp.THEME.trim, Color.BLACK, 0.0, 0.4, 0.3)
	var glow := EnvMaterials.flat(FrontierCamp.THEME.glow, FrontierCamp.THEME.glow, 2.6)
	var body := SphereMesh.new()
	body.radius = 0.34
	body.height = 0.4
	body.radial_segments = 16
	body.rings = 8
	_part(root, body, hull, Vector3.ZERO)
	var band := TorusMesh.new()
	band.inner_radius = 0.31
	band.outer_radius = 0.38
	band.rings = 20
	band.ring_segments = 6
	_part(root, band, dark, Vector3.ZERO)
	var eye := SphereMesh.new()
	eye.radius = 0.1
	eye.height = 0.2
	eye.radial_segments = 10
	eye.rings = 5
	_part(root, eye, glow, Vector3(0, 0.02, -0.3), false)
	# Two lift rings on stub arms.
	var ring := TorusMesh.new()
	ring.inner_radius = 0.19
	ring.outer_radius = 0.26
	ring.rings = 16
	ring.ring_segments = 6
	var disc := CylinderMesh.new()
	disc.top_radius = 0.19
	disc.bottom_radius = 0.19
	disc.height = 0.02
	disc.radial_segments = 14
	var arm := BoxMesh.new()
	arm.size = Vector3(0.3, 0.06, 0.1)
	for sx in [-1.0, 1.0]:
		_part(root, arm, dark, Vector3(sx * 0.42, 0.06, 0.02))
		_part(root, ring, dark, Vector3(sx * 0.68, 0.08, 0.02))
		_part(root, disc, glow, Vector3(sx * 0.68, 0.07, 0.02), false)
	if carries:
		var grip := BoxMesh.new()
		grip.size = Vector3(0.1, 0.16, 0.5)
		_part(root, grip, dark, Vector3(0, -0.24, 0))
		PropKit.place(root, &"crate_small", Transform3D(Basis.from_scale(Vector3.ONE * 0.55), Vector3(0, -0.82, 0)))
	return root


func _part(root: Node3D, mesh: Mesh, mat: Material, at: Vector3, shadow := true) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	if not shadow:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
