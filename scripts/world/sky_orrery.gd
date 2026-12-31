class_name SkyOrrery
extends Node3D
## The great orrery behind the citadel's gate on the Skyreach hub (step 673): a core and three rings, the gold Sun's, the silver Moon's and
## the white Star's, each with its planets. Asleep the rings hang still and askew, grey; each one lights with its seal's colour (`wake`); aligned
## they stand upright round the core as one great dial and turn. The field and the citadel's opening film (CitadelFilm) use the same one.

const COLORS := [Color(1.0, 0.76, 0.28), Color(0.62, 0.74, 1.0), Color(1.0, 0.97, 0.88)]
const RADII := [4.9, 7.5, 10.2]
const PLANETS := [[0.0], [0.4, 3.3], [0.9, 2.6, 4.7]]
## How each ring hangs asleep (radians about x and z), before they are drawn into one plane.
const ASKEW := [Vector2(0.35, 0.5), Vector2(-0.55, -0.3), Vector2(0.15, 0.95)]
const TURN := [0.5, -0.3, 0.18]   # radians a second, awake

var wake := [0.0, 0.0, 0.0]       # 0..1: how far each ring is lit
var align := 0.0                  # 0 askew, 1 one upright dial
var heart := 0.0                  # 0..1: the core's light
var speed := 1.0

var _rings: Array[Node3D] = []
var _mats: Array[StandardMaterial3D] = []
var _core: StandardMaterial3D
var _angle := [0.0, 2.1, 4.0]


func _init() -> void:
	name = "Orrery"
	_core = _glowing(Color(1.0, 0.85, 0.5))
	var ball := SphereMesh.new()
	ball.radius = 1.7
	ball.height = 3.4
	ball.radial_segments = 32
	ball.rings = 16
	_piece(self, ball, _core)
	for i in 3:
		var ring := Node3D.new()
		ring.name = "Ring%d" % i
		add_child(ring)
		_rings.append(ring)
		var m := _glowing(COLORS[i])
		_mats.append(m)
		var stone := EnvMaterials.flat(SkyKit.STONE_SHADE, Color.BLACK, 0.0, 0.7)
		var r: float = RADII[i]
		_piece(ring, CitadelGate.slab(CitadelGate.band(r - 0.34, r + 0.34, 0.0, TAU, 72), -0.2, 0.2, 0.08), stone)
		for s in [-1.0, 1.0]:   # an inlaid line of the ring's own light on both faces
			_piece(ring, CitadelGate.slab(CitadelGate.band(r - 0.12, r + 0.12, 0.0, TAU, 72), 0.18 * s - 0.05, 0.18 * s + 0.05, 0.0), m)
		var ticks := 12 + 12 * i
		var tick := CitadelGate.slab(CitadelGate.band(r + 0.3, r + 0.62, -0.02, 0.02, 1), -0.09, 0.09, 0.0)
		for k in ticks:
			_piece(ring, tick, stone).rotation.z = TAU * k / ticks
		for a: float in PLANETS[i]:
			var p := SphereMesh.new()
			p.radius = 0.62 - 0.08 * i
			p.height = p.radius * 2.0
			p.radial_segments = 20
			p.rings = 10
			_piece(ring, p, m).position = Vector3(cos(a), sin(a), 0) * r
	pose()


## Moves on by `delta`: a ring turns as far as it is awake.
func tick(delta: float) -> void:
	for i in 3:
		_angle[i] += TURN[i] * delta * speed * wake[i]
	pose()


func pose() -> void:
	_core.emission_energy_multiplier = 0.12 + 1.9 * heart
	for i in 3:
		var k := 1.0 - smoothstep(0.0, 1.0, align)
		var lean: Vector2 = ASKEW[i] * k
		_rings[i].basis = Basis.from_euler(Vector3(lean.x, lean.y, 0)) * Basis(Vector3.BACK, _angle[i])
		_mats[i].emission_energy_multiplier = 0.03 + 1.7 * float(wake[i])


func _glowing(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.35)
	m.roughness = 0.35
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = c
	return m


func _piece(on: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	on.add_child(mi)
	return mi
