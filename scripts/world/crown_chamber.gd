class_name CrownChamber
extends Node3D
## The Spire Leviathan's arena (GDD 18, "the Drowning Well"): a storm pylon of aether crystals
## on a stone plinth in the middle, and four flooded wells with stone rims round it
## (SpireLeviathan.well_centers). The wells block walking (shots fly over them,
## Projectile.SHOTS_PASS). The pylon pulses when the storm charges ("storm_pylon" group); in
## the Drowning the water rises along the walls ("crown_chamber" group: flood / calm).

const RIM_WIDTH := 0.55
const RIM_HEIGHT := 0.4

var center := Vector3.ZERO
var stone := Color(0.3, 0.31, 0.35)
var moss := Color(0.17, 0.27, 0.16)
var vein := Color(0.3, 0.65, 1.0)
var water_deep := Color(0.03, 0.11, 0.15)
var water_shallow := Color(0.07, 0.24, 0.26)

var _crystal_mat: StandardMaterial3D
var _light: OmniLight3D
var _charge := 0.0
var _charge_len := 1.0
var _flood: Array[MeshInstance3D] = []
var _flood_t := -1.0
var _t := 0.0
var _pipe_mats: Array[StandardMaterial3D] = []
var _pipe_glow: Array[float] = []


static func build(parent: Node, at: Vector3, theme: Dictionary) -> CrownChamber:
	var c := CrownChamber.new()
	c.center = at
	c.stone = theme.get("wall", c.stone)
	c.moss = theme.get("moss", c.moss)
	c.vein = theme.get("vein", c.vein)
	c.water_deep = theme.get("water_deep", c.water_deep)
	c.water_shallow = theme.get("water_shallow", c.water_shallow)
	parent.add_child(c)
	return c


func _ready() -> void:
	add_to_group("storm_pylon")
	add_to_group("crown_chamber")
	_build_pylon()
	for w in SpireLeviathan.well_centers(center):
		_build_well(w)
	for pp in SpireLeviathan.pipe_points(center):
		_build_pipe(pp)


func _stone_mat(top: float) -> Material:
	return EnvMaterials.stone_wall(stone, moss, vein, top, 0.06)


func _build_pylon() -> void:
	# A stepped plinth (the old obelisk's footprint, so nothing walks through it)...
	LevelGeometry.box(self, center + Vector3(0, 0.35, 0), Vector3(3.0, 0.7, 3.0), stone, _stone_mat(0.7))
	LevelGeometry.box(self, center + Vector3(0, 1.0, 0), Vector3(2.2, 0.6, 2.2), stone, _stone_mat(1.3))
	# ...and a cluster of aether crystals, the tallest in the middle, leaning out.
	_crystal_mat = StandardMaterial3D.new()
	_crystal_mat.albedo_color = Color(0.45, 0.75, 1.0)
	_crystal_mat.emission_enabled = true
	_crystal_mat.emission = Color(0.3, 0.65, 1.0)
	_crystal_mat.emission_energy_multiplier = 0.8
	_crystal_mat.roughness = 0.15
	_crystal_mat.metallic_specular = 0.8
	var specs := [[Vector3(0, 0, 0), 5.2, 0.55, Vector3.ZERO],
		[Vector3(0.6, 0, 0.3), 3.4, 0.38, Vector3(0, 0, -16)], [Vector3(-0.55, 0, 0.35), 3.0, 0.34, Vector3(14, 0, 12)],
		[Vector3(0.1, 0, -0.65), 3.8, 0.4, Vector3(-15, 0, 0)], [Vector3(-0.45, 0, -0.4), 2.2, 0.28, Vector3(-10, 0, 18)],
		[Vector3(0.55, 0, -0.35), 2.0, 0.26, Vector3(-12, 0, -20)]]
	for s in specs:
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.radial_segments = 6
		cyl.rings = 1
		cyl.height = s[1]
		cyl.bottom_radius = s[2]
		cyl.top_radius = 0.02
		m.mesh = cyl
		m.material_override = _crystal_mat
		add_child(m)
		m.position = center + s[0] + Vector3(0, 1.3 + s[1] * 0.5 - 0.2, 0)
		m.rotation_degrees = s[3]
	_light = OmniLight3D.new()
	_light.light_color = Color(0.5, 0.75, 1.0)
	_light.light_energy = 2.2
	_light.omni_range = 13.0
	add_child(_light)
	_light.position = center + Vector3(0, 6.0, 0)


## A big wall pipe (step 51): a flanged iron barrel in the wall whose mouth glows when it
## charges to blast a beam across the arena (SpireLeviathan._pipe_beam).
func _build_pipe(pp: Dictionary) -> void:
	var dir: Vector3 = pp.dir
	var pos: Vector3 = pp.pos
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.2, 0.24, 0.27)
	iron.metallic = 0.75
	iron.roughness = 0.45
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.55, 0.42, 0.22)
	brass.metallic = 0.8
	brass.roughness = 0.4
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.12, 0.2, 0.25)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.25, 0.12)   # red-hot while it charges
	glow.emission_energy_multiplier = 0.0
	var yaw := atan2(-dir.x, -dir.z)
	var cy := 2.1                      # the pipe's axis height
	var side := dir.cross(Vector3.UP).normalized()
	# A square mounting block in the wall, the barrel, two bands, the flared mouth and a dark bore.
	var block := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(4.2, 4.2, 1.2)
	block.mesh = bm
	block.material_override = iron
	add_child(block)
	block.position = pos + Vector3(0, cy, 0) + dir * 0.1
	block.rotation.y = yaw
	_pipe_part(CylinderMesh.new(), iron, pos + Vector3(0, cy, 0) + dir * 1.9, yaw, 1.5, 1.5, 3.4)
	for k in [0.9, 2.4]:
		_pipe_part(CylinderMesh.new(), brass, pos + Vector3(0, cy, 0) + dir * k, yaw, 1.72, 1.72, 0.32)
	_pipe_part(CylinderMesh.new(), iron, pos + Vector3(0, cy, 0) + dir * 3.6, yaw, 2.0, 1.55, 0.5)   # flared lip
	_pipe_part(CylinderMesh.new(), glow, pos + Vector3(0, cy, 0) + dir * 3.82, yaw, 1.25, 1.25, 0.08)   # the bore (glows)
	# bolts round the mounting block
	for bx in [-1.7, 1.7]:
		for by in [-1.7, 1.7]:
			_pipe_part(CylinderMesh.new(), brass, pos + Vector3(0, cy + by, 0) + side * bx + dir * 0.75, yaw, 0.22, 0.22, 0.2)
	_pipe_mats.append(glow)
	_pipe_glow.append(0.0)


func _pipe_part(mesh: CylinderMesh, mat: Material, at: Vector3, yaw: float, r_bottom: float, r_top: float, length: float) -> void:
	mesh.bottom_radius = r_bottom
	mesh.top_radius = r_top
	mesh.height = length
	mesh.radial_segments = 20
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	add_child(m)
	m.position = at
	m.rotation = Vector3(PI * 0.5, yaw, 0)


## Pipe `i`'s mouth glows red-hot for `seconds`, then fades.
func pipe_charge(i: int, seconds: float) -> void:
	if i >= 0 and i < _pipe_glow.size():
		_pipe_glow[i] = seconds


func _build_well(w: Vector3) -> void:
	var r := SpireLeviathan.WELL_RADIUS
	# The rim: a low stone ring.
	var rim := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = r
	tor.outer_radius = r + RIM_WIDTH
	tor.rings = 32
	tor.ring_segments = 8
	rim.mesh = tor
	rim.material_override = _stone_mat(0.4)
	add_child(rim)
	rim.position = w + Vector3(0, 0.05, 0)
	rim.scale = Vector3(1, 1.4, 1)   # a taller, squarer lip than a round tube
	# Dark, deep water inside it.
	var water := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = r + 0.05
	disc.bottom_radius = r + 0.05
	disc.height = 0.02
	disc.radial_segments = 32
	water.mesh = disc
	water.material_override = EnvMaterials.water(water_deep.darkened(0.4), water_shallow)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	water.position = w + Vector3(0, 0.06, 0)
	# A faint aether glow from below: something lives down there.
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.35, 0.7, 1.0)
	glow.light_energy = 0.6
	glow.omni_range = 4.0
	add_child(glow)
	glow.position = w + Vector3(0, 0.6, 0)
	# You can't walk into a well, but shots fly over it.
	var body := StaticBody3D.new()
	body.set_meta(Projectile.SHOTS_PASS, true)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r + RIM_WIDTH * 0.5
	shape.height = 3.0
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	body.position = w + Vector3(0, 1.5, 0)


## The storm is coming: the crystals brighten over `seconds`, then flash.
func charge(seconds: float) -> void:
	_charge = seconds
	_charge_len = maxf(seconds, 0.1)


## Drowning: the water rises along the walls (the mire bands the Leviathan lays).
func flood(_at: Vector3) -> void:
	if _flood_t >= 0.0:
		return
	_flood_t = 0.0
	var half := SpireLeviathan.ARENA_HALF
	var depth := SpireLeviathan.FLOOD_DEPTH
	var mat := EnvMaterials.water(water_deep, water_shallow)
	for spec in [[Vector3(0, 0, -half + depth * 0.5), Vector2(half * 2.0, depth)],
			[Vector3(0, 0, half - depth * 0.5), Vector2(half * 2.0, depth)],
			[Vector3(-half + depth * 0.5, 0, 0), Vector2(depth, half * 2.0 - depth * 2.0)],
			[Vector3(half - depth * 0.5, 0, 0), Vector2(depth, half * 2.0 - depth * 2.0)]]:
		var m := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = spec[1]
		m.mesh = plane
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		m.position = center + spec[0] + Vector3(0, -0.3, 0)
		_flood.append(m)


## The Leviathan is gone: the storm goes out of the crystals and the water drains.
func calm() -> void:
	_charge = 0.0
	_crystal_mat.emission_energy_multiplier = 0.4
	_light.light_energy = 1.2
	for m in _flood:
		var tw := create_tween()
		tw.tween_property(m, "position:y", -0.6, 3.0)


## A retry: the water is gone and the crystals are as they were (a new Leviathan may flood again).
func reset() -> void:
	_charge = 0.0
	_flood_t = -1.0
	for m in _flood:
		if is_instance_valid(m):
			m.queue_free()
	_flood.clear()


func _process(delta: float) -> void:
	_t += delta
	for i in _pipe_glow.size():
		if _pipe_glow[i] > 0.0:
			_pipe_glow[i] -= delta
			_pipe_mats[i].emission_energy_multiplier = 1.0 + 3.0 * (0.5 + 0.5 * sin(_t * 18.0))
		else:
			_pipe_mats[i].emission_energy_multiplier = 0.0
	if _flood_t >= 0.0 and _flood_t < 2.0:
		_flood_t += delta
		for m in _flood:
			m.position.y = lerpf(-0.3, 0.07, clampf(_flood_t / 2.0, 0.0, 1.0))
	if _charge > 0.0:
		_charge -= delta
		var k := 1.0 - _charge / _charge_len
		var flick := 0.5 + 0.5 * sin(_t * (12.0 + 30.0 * k))
		_crystal_mat.emission_energy_multiplier = 0.8 + 3.5 * k * k + flick * k * 1.5
		_light.light_energy = 2.2 + 5.0 * k * k * (0.6 + 0.4 * flick)
		if _charge <= 0.0:
			_crystal_mat.emission_energy_multiplier = 0.8
			_light.light_energy = 2.2
	else:
		_crystal_mat.emission_energy_multiplier = 0.8 + 0.15 * sin(_t * 1.3)
