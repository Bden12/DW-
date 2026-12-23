class_name DeepSegment
extends Node3D
## Builds one trip's stretch of the Lantern Deep from a DeepMap (step 402, GDD 20; any map since step 408): the text map
## gives the floor and the colliders, DeepRock grows the cave round it, the mine kit dresses it. Without a map it builds
## the hand-made first one.

const LAMP_RADIUS := 4.5              # a waylamp's safe circle
const STEAD_RADIUS := 11.0            # the lampstead's, once the beetle has lit it

## Pieces you walk round: [radius, height] of their solid middle, at size 1.
const SOLID := {"column": [0.75, 3.0], "hoist": [1.15, 2.0], "cart": [0.8, 1.1], "cart_wreck": [0.75, 0.9]}
const SOLID_BOX := {"lamp_bench": Vector3(2.5, 1.6, 0.95)}      # those with a flat back: their size, standing out from z = 0
const BAND := 6                       # rows of map to a strip of rock and dressing: what is off screen is not drawn

var map := {}
var biome := &""                 # DeepBiome: from the map's depth, unless set first
var hazards: Array[Dictionary] = []      # DeepHazards.place: the dungeon makes them live
var layout: TileLayout
var rock: DeepRock
var light: DeepLight
var beetle: Glimmerwick
var road: Curve3D
var stead_lamps: Array[OmniLight3D] = []
var stead_circle := {}
var seams: Array[DeepSeam] = []
var waylamps: Array[DeepWaylamp] = []
var cracks: Array[DeepCrackedSeam] = []
var _batches := {}
var _points: Array[Vector3] = []


func _ready() -> void:
	prepare(map if not map.is_empty() else DeepMap.first())
	DeepKit.biome = biome
	_build_ground()
	light = DeepLight.new()
	add_child(light)
	_dress()
	_lamps()
	beetle = Glimmerwick.new()
	add_child(beetle)
	var halts: Array[float] = []
	for s: Vector2 in map.stops:
		halts.append(road.get_closest_offset(place(s)))
	beetle.set_road(road, halts, light)
	if not map.has("lair"):      # a colossus has to be beaten first (DeepDungeon._win)
		beetle.arrived.connect(light_stead)


func _exit_tree() -> void:
	DeepKit.biome = DeepBiome.WORKINGS


## The rules of a map, without building anything (tests): its layout, rock and road.
func prepare(p_map: Dictionary) -> void:
	map = p_map
	layout = TileLayout.new(map.rows, map.origin, 0.0)
	layout.open_south = ""
	rock = DeepRock.new(layout)
	_build_road()
	if biome == &"":
		biome = map.get("biome", DeepBiome.at(map.get("depth", 1)))
	hazards = DeepHazards.place(self)


## A map spot in metres. In map units a cell is 1 wide: (9.0, 3.0) is a corner, (9.5, 3.5) that cell's middle.
func spot(c: float, r: float) -> Vector3:
	var o := layout.center(0, 0)
	return Vector3(o.x + (c - 0.5) * TileLayout.CELL, 0.0, o.z + (r - 0.5) * TileLayout.CELL)


func place(v: Vector2) -> Vector3:
	return spot(v.x, v.y)


func _build_road() -> void:
	var way: Array = map.way
	road = Curve3D.new()
	road.bake_interval = 0.25
	for i in way.size():
		var t := (place(way[mini(i + 1, way.size() - 1)]) - place(way[maxi(i - 1, 0)])) / 6.0
		road.add_point(place(way[i]), -t, t)


func _build_ground() -> void:
	var pools := []
	for q in ([] if DeepBiome.is_dry(biome) else map.pools):
		pools.append([spot(q[0], q[1]), q[2]])
	road.get_baked_length()      # baked here, so the worker only reads it
	var img: Array[Image] = [null]
	var job := WorkerThreadPool.add_task(func() -> void: img[0] = rock.mask(road, pools))
	rock.pipes = biome == DeepBiome.BASALT
	var strips := rock.build(map.seed, BAND)
	WorkerThreadPool.wait_for_task_completion(job)
	var b := layout.bounds()
	var look := {"mask": ImageTexture.create_from_image(img[0]), "area": Vector4(b.position.x, b.position.y, b.size.x, b.size.y)}
	look.merge(DeepBiome.FLOOR[biome])
	var floor_mat := EnvMaterials.shader_material("res://scripts/visuals/shaders/deep_floor.gdshader", look)
	for f in layout.floor_runs(false):
		# Wider than its cells, so the skin's wandering foot always meets ground.
		LevelGeometry.floor_rect(self, f[0], f[1] + Vector2.ONE * 1.6, LevelGeometry.FLOOR_COLOR, floor_mat)
	for w in layout.wall_runs(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK) \
			+ layout.pillars(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK):
		var body := LevelGeometry.box(self, w[0], w[1], LevelGeometry.WALL_COLOR)
		body.get_child(0).free()     # the skin is what you see
	var skin_mat := DeepKit.rock(0.5)
	for strip in strips:
		var skin := MeshInstance3D.new()
		skin.name = "Rock"
		skin.mesh = strip
		skin.material_override = skin_mat
		add_child(skin)


func _on_hazard(at: Vector3) -> bool:
	return hazards.any(func(h: Dictionary) -> bool:
		return at.distance_to(h.at) < maxf(DeepHazards.REACH[h.what].x, DeepHazards.REACH[h.what].y) + 0.3)


# --- Dressing -------------------------------------------------------------------------------------

## What the biome grows out of its walls (its own dice, so the rest of the dressing is the same in every biome).
func _grow() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed + 422
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r):
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				if not layout._edge(c, r, d.x, d.y):
					continue
				for g: Array in DeepBiome.GROWTH[biome]:
					if rng.randf() > g[1]:
						continue
					var out := Vector3(d.x, 0, d.y)
					var k := rng.randf_range(g[2], g[3])
					var back: float = rng.randf() * g[5]
					if d.y > 0:      # the camera's side: small and low, so it hides nothing
						k *= 0.55
						back = 0.2
					var at := layout.center(c, r) + out * (TileLayout.CELL * 0.5 + 0.15 + back) + Vector3(-d.y, 0, d.x) * rng.randf_range(-2.2, 2.2)
					if not _points.all(func(q: Vector3) -> bool: return q.distance_to(at) > 1.5):
						continue
					_points.append(at)
					at.y = maxf(rock.height(at.x, at.z) - 0.2, 0.0) if g[4] > 0.0 else 0.0
					var lean := Basis(Vector3(-out.z, 0, out.x).normalized(), g[4] * rng.randf_range(0.6, 1.1))
					var spin := atan2(-out.x, -out.z) if g[4] == 0.0 else rng.randf() * TAU
					@warning_ignore("integer_division")
					(_batches.get_or_add([g[0], r / BAND], []) as Array).append(Transform3D(lean * Basis(Vector3.UP, spin) * Basis.from_scale(Vector3.ONE * k), at))


func _put(mine: StringName, at: Vector3, yaw: float, size: float) -> void:
	var stand: Array = DeepBiome.piece(biome, mine, at)
	var id: StringName = stand[0]
	var k: float = size * stand[1]
	@warning_ignore("integer_division")
	(_batches.get_or_add([id, layout.cell_of(at).y / BAND], []) as Array).append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * k), at))


func _dress() -> void:
	for p in map.pieces:
		var at := spot(p[1], p[2])
		_points.append(at)
		if not _live(StringName(p[0]), at, deg_to_rad(p[3]), p[4]):
			_put(StringName(p[0]), at, deg_to_rad(p[3]), p[4])
			if SOLID.has(p[0]):
				_solid(at, SOLID[p[0]][0] * p[4], SOLID[p[0]][1] * p[4])
			elif SOLID_BOX.has(p[0]):
				_solid_box(at, deg_to_rad(p[3]), SOLID_BOX[p[0]])
	if map.has("marrow"):
		_points.append(place(map.marrow))
	if map.has("gate"):      # nothing leans where the doors swing, nor on a gate lamp
		for l: Vector2 in map.gate.lamps:
			_points.append(place(l))
		for x: float in [-5.5, -3.0, 0.0, 3.0, 5.5]:
			for z: float in [-6.0, -3.5, -1.0, 1.0]:
				_points.append(place(map.gate.at) + Vector3(x, 0, z))
	for h in hazards:
		_points.append_array(DeepHazards.rim(h.what, h.at, h.along))
	var rng := RandomNumberGenerator.new()
	rng.seed = map.seed
	# Along the walls: fallen rock, stone teeth, props holding the roof.
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r):
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
				if not layout._edge(c, r, d.x, d.y):
					continue
				var out := Vector3(d.x, 0, d.y)
				var foot := layout.center(c, r) + out * TileLayout.CELL * 0.5 + Vector3(-d.y, 0, d.x) * rng.randf_range(-1.9, 1.9)
				var yaw := atan2(-out.x, -out.z)
				var roll := rng.randf()
				if not _points.all(func(q: Vector3) -> bool: return q.distance_to(foot) > 2.3):
					continue
				if roll < 0.2 and d.y <= 0:
					_put(&"half_frame", foot - out * 0.1, yaw, rng.randf_range(0.95, 1.1))
				elif roll < 0.48:
					_put(&"rubble", foot - out * 0.35, rng.randf() * TAU, rng.randf_range(0.8, 1.3))
				elif roll < 0.68:
					_put(&"stalagmites", foot - out * 0.25, rng.randf() * TAU, rng.randf_range(0.7, 1.25) * (0.7 if d.y > 0 else 1.0))
				elif roll < 0.86:
					_put(&"boulder", foot - out * 0.1, rng.randf() * TAU, rng.randf_range(0.6, 1.1))
				_points.append(foot)
	# Loose stone over the open ground, so no stretch of floor is bare.
	for i in roundi(layout.width * layout.height * 0.23):
		var at := spot(rng.randf_range(1.5, layout.width - 0.5), rng.randf_range(1.5, layout.height - 0.5))
		if rock.edge_distance(at.x, at.z) < -0.7 and road.get_closest_point(at).distance_to(at) > 2.0 and not _on_hazard(at):
			_put(&"rubble" if i % 3 else &"boulder", at, rng.randf() * TAU, rng.randf_range(0.22, 0.45))
	# The old sledge track beside the road, broken where it has been robbed.
	var s := 3.0
	while s < road.get_baked_length() - 20.0:
		if rng.randf() < 0.72:
			var a := road.sample_baked(s)
			var f := (road.sample_baked(s + 1.0) - a).normalized()
			var at := a + Vector3(-f.z, 0, f.x) * 2.7
			if rock.edge_distance(at.x, at.z) < -0.9 and not _on_hazard(at):
				_put(&"rail", at, atan2(-f.x, -f.z), 1.0)
		s += 2.5
	_grow()
	for key: Array in _batches:
		var mesh := DeepKit.mesh(key[0])
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = _batches[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _batches[key][i])
		var inst := MultiMeshInstance3D.new()
		inst.name = String(key[0])
		inst.multimesh = mm
		add_child(inst)


func _solid(at: Vector3, radius: float, high: float) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = high
	shape.shape = cyl
	shape.position.y = high * 0.5
	body.add_child(shape)
	body.position = at
	add_child(body)


func _solid_box(at: Vector3, yaw: float, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y * 0.5, size.z * 0.5)
	body.add_child(shape)
	body.position = at
	body.rotation.y = yaw
	add_child(body)


## Pieces you can use are nodes of their own; the rest is batched. True if `id` is one.
func _live(id: StringName, at: Vector3, yaw: float, k: float) -> bool:
	var n: Node3D
	if id == &"seam_cracked":
		n = DeepCrackedSeam.new()
		cracks.append(n)
	elif id == &"crook_lamp":
		var w := DeepWaylamp.new()
		w.light = light
		w.radius = LAMP_RADIUS
		w.omni = _omni(at + Vector3(0, 2.0, 0), DeepKit.WICK, 0.0, 7.5)
		waylamps.append(w)
		n = w
	elif String(id).begins_with("seam"):
		var s := DeepSeam.new()
		s.piece = id
		# Out in the pockets, away from the road, the seams are richer.
		var cell := layout.cell_of(at)
		s.rich = DeepMap.POCKETS.contains(layout.at(cell.x, cell.y)) or road.get_closest_point(at).distance_to(at) > 14.0
		s.amount = Tuning.DEEP_SEAM_GLASS[1 if s.rich else 0]
		s.glow = _omni(at + Basis(Vector3.UP, yaw) * Vector3(0, 0.9, 0.8), DeepKit.GLASS, 0.75, 4.2)
		seams.append(s)
		n = s
	else:
		return false
	n.position = at
	n.rotation.y = yaw
	if id != &"seam_cracked":
		n.scale = Vector3.ONE * k
	add_child(n)
	return true


## Real light only where a flame or a big seam is: small, shadowless, and few (docs/perf).
func _lamps() -> void:
	for l: Vector2 in map.lit:
		for w in waylamps:      # someone was here not long ago
			if w.position.distance_to(place(l)) < 0.5:
				w.kindle(true)
	if map.has("hall"):      # no lampstead: the hall has its own (LodeHall)
		return
	for k in 4:
		var a := deg_to_rad(45 + 90 * k)
		stead_lamps.append(_omni(place(map.stead) + Vector3(cos(a) * 2.3, 2.7, sin(a) * 2.3), DeepKit.WICK, 0.0, 9.0))
	stead_circle = light.add_lamp(null, STEAD_RADIUS, 0.0, place(map.stead))


func _omni(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.light_color = color
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.4
	o.light_volumetric_fog_energy = 0.6
	o.position = at
	add_child(o)
	return o


## The beetle has docked: the lampstead's four lamps catch, one after another, and its circle opens.
func light_stead() -> void:
	for i in stead_lamps.size():
		var t := create_tween()
		t.tween_interval(0.28 * i + 0.01)
		t.tween_callback(Sfx.play.bind("lamp_catch", stead_lamps[i].global_position, -3.0, 1.0 + 0.06 * i))
		t.tween_property(stead_lamps[i], "light_energy", 2.4, 0.5).set_trans(Tween.TRANS_BACK)
	if stead_circle.is_empty():
		return
	create_tween().tween_method(func(v: float) -> void: stead_circle.power = v, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_CUBIC)
