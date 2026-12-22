class_name DeepSegment
extends Node3D
## One stretch of the Lantern Deep between two stops (step 402, GDD 20 Step A): the first, hand-made one, "The Long
## Gallery". A text map gives the floor and the colliders; DeepRock grows the cave round it; the mine kit dresses it.
## Route: the arrival, a timbered gallery, the flooded cavern with its hoist, then the lampstead where the beetle halts.
##   . the lampway   s side passage   p flooded cavern   d deepglass pocket   k cache behind a cracked seam
##   L the lampstead   A where you arrive

const MAP := [
	"#####################",
	"#######LLLLL#########",
	"#######LLLLL###kkk###",
	"##dd###LLLLL###kkk###",
	"##dddssLLLLL####s####",
	"##dd###LLLLL####s####",
	"########LLL####ss####",
	"#########..####s##dd#",
	"#########..sssssssdd#",
	"###ppp###..########d#",
	"##pppp#p...##########",
	"##ppppppp..##########",
	"###pppp...####kk#####",
	"#######...####kk#####",
	"######..ssssssk######",
	"######..#############",
	"######AA#############",
	"######AA#############",
	"#####################",
]
const ORIGIN := 9
## The lampway's bends, in map units (a cell is 1 wide; 9.0, 3.0 is a corner, 9.5, 3.5 that cell's middle).
const WAY := [Vector2(6.75, 16.6), Vector2(7.0, 15.7), Vector2(7.3, 14.4), Vector2(8.4, 13.1), Vector2(9.2, 11.7),
	Vector2(9.9, 10.4), Vector2(10.0, 8.7), Vector2(9.8, 6.9), Vector2(9.5, 5.2), Vector2(9.5, 3.7)]
const STEAD := Vector2(9.5, 3.7)
## Where the beetle halts on the way (the nearest point of its road).
const STOPS := [Vector2(7.6, 14.1), Vector2(9.0, 12.0)]
## Standing water: [column, row, radius m].
const POOLS := [[4.1, 11.1, 5.6], [6.1, 12.1, 3.4], [5.0, 9.9, 2.6], [7.5, 10.9, 3.1], [7.9, 11.9, 1.9], [9.6, 13.7, 1.5], [12.9, 14.6, 1.8], [10.7, 8.1, 1.6],
	[14.9, 8.4, 1.7], [3.6, 3.9, 2.0], [7.8, 2.0, 2.0], [16.8, 2.9, 1.5], [6.5, 17.2, 1.1]]
## Set pieces: [piece, column, row, turn (deg), size]. Wall pieces face +z before the turn.
## No beam may cross over a stop: the camera looks down from the south, and it would hide the fight.
const PIECES := [
	["lampstead", 9.5, 3.7, 0, 1.0],
	["frame", 7.0, 15.9, 0, 1.75], ["frame", 10.0, 9.05, 0, 1.75], ["half_frame", 8.12, 6.1, 90, 1.5], ["half_frame", 10.88, 6.1, -90, 1.5],
	["frame", 8.2, 14.5, 90, 1.0], ["frame", 11.2, 8.5, 90, 1.0], ["frame", 6.9, 4.5, 90, 1.0],
	["hoist", 4.4, 10.7, 24, 1.25], ["cart_wreck", 9.35, 13.6, 200, 1.0], ["cart", 10.65, 10.6, 8, 1.0],
	["cart", 8.6, 6.55, -30, 1.0], ["stores", 6.06, 16.8, 90, 1.0], ["tools", 7.94, 17.0, -90, 1.0],
	["stores", 11.9, 5.5, -90, 1.0], ["tools", 8.3, 1.06, 0, 1.0],
	["crook_lamp", 7.75, 15.2, 205, 1.0], ["crook_lamp", 9.22, 9.6, 0, 1.0], ["crook_lamp", 9.8, 13.1, 150, 1.0],
	["crook_lamp", 7.55, 11.35, 160, 1.0], ["crook_lamp", 15.4, 8.2, 200, 1.0], ["crook_lamp", 5.6, 4.35, 150, 1.0],
	["planks", 7.0, 11.75, 82, 1.2], ["planks", 6.0, 11.5, 66, 1.2],
	["column", 5.5, 11.1, 20, 1.15], ["column", 7.7, 2.3, 0, 1.0], ["column", 11.4, 2.3, 40, 1.0],
	["seam_a", 3.6, 9.06, 0, 1.2], ["seam_b", 3.0, 3.06, 0, 1.2], ["seam_a", 2.06, 4.4, 90, 1.3], ["seam_b", 10.3, 1.06, 0, 1.15],
	["seam_c", 2.7, 5.4, 30, 1.2], ["seam_b", 19.94, 7.9, -90, 1.2], ["seam_c", 18.5, 7.5, 0, 1.0], ["seam_a", 6.06, 14.6, 90, 0.9],
	["seam_a", 15.0, 12.06, 0, 1.0], ["seam_a", 10.94, 11.3, -90, 1.0], ["seam_c", 11.5, 4.5, 0, 0.9],
	["seam_cracked", 16.5, 4.2, 0, 1.0], ["ribs", 16.5, 3.0, 70, 1.1], ["ribs", 3.6, 12.0, 120, 1.5],
	["glowmoss", 6.4, 14.2, 0, 1.2], ["glowmoss", 10.7, 12.4, 60, 1.1], ["glowmoss", 7.3, 10.3, 10, 1.3], ["glowmoss", 11.6, 1.5, 0, 1.2],
	["glowmoss", 7.4, 5.6, 90, 1.0], ["glowmoss", 12.4, 14.25, 40, 1.0], ["glowmoss", 5.7, 9.4, 0, 1.4],
]
const LIT := [[7.55, 11.35]]          # waylamps already burning
const LAMP_RADIUS := 4.5              # a waylamp's safe circle
const STEAD_RADIUS := 11.0            # the lampstead's, once the beetle has lit it

var layout: TileLayout
var rock: DeepRock
var light: DeepLight
var beetle: Glimmerwick
var road: Curve3D
var stead_lamps: Array[OmniLight3D] = []
var stead_circle := {}
var seams: Array[DeepSeam] = []
var waylamps: Array[DeepWaylamp] = []
var cracked: DeepCrackedSeam
var _batches := {}
var _points: Array[Vector3] = []


func _ready() -> void:
	layout = TileLayout.new(MAP, ORIGIN, 0.0)
	layout.open_south = ""
	rock = DeepRock.new(layout)
	_build_road()
	_build_ground()
	light = DeepLight.new()
	add_child(light)
	_dress()
	_lamps()
	beetle = Glimmerwick.new()
	add_child(beetle)
	var halts: Array[float] = []
	for s: Vector2 in STOPS:
		halts.append(road.get_closest_offset(spot(s.x, s.y)))
	beetle.set_road(road, halts, light)
	beetle.arrived.connect(light_stead)


## A map spot (in map units, see WAY) in metres.
func spot(c: float, r: float) -> Vector3:
	var o := layout.center(0, 0)
	return Vector3(o.x + (c - 0.5) * TileLayout.CELL, 0.0, o.z + (r - 0.5) * TileLayout.CELL)


func _build_road() -> void:
	road = Curve3D.new()
	road.bake_interval = 0.25
	for i in WAY.size():
		var a := spot(WAY[maxi(i - 1, 0)].x, WAY[maxi(i - 1, 0)].y)
		var b := spot(WAY[mini(i + 1, WAY.size() - 1)].x, WAY[mini(i + 1, WAY.size() - 1)].y)
		var t := (b - a) / 6.0
		road.add_point(spot(WAY[i].x, WAY[i].y), -t, t)


func _build_ground() -> void:
	var pools := []
	for q in POOLS:
		pools.append([spot(q[0], q[1]), q[2]])
	var b := layout.bounds()
	var floor_mat := EnvMaterials.shader_material("res://scripts/visuals/shaders/deep_floor.gdshader", {
		"mask": rock.mask(road, pools), "area": Vector4(b.position.x, b.position.y, b.size.x, b.size.y)})
	for f in layout.floor_runs(false):
		# Wider than its cells, so the skin's wandering foot always meets ground.
		LevelGeometry.floor_rect(self, f[0], f[1] + Vector2.ONE * 1.6, LevelGeometry.FLOOR_COLOR, floor_mat)
	for w in layout.wall_runs(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK) \
			+ layout.pillars(LevelGeometry.WALL_HEIGHT, LevelGeometry.WALL_THICK):
		var body := LevelGeometry.box(self, w[0], w[1], LevelGeometry.WALL_COLOR)
		body.get_child(0).free()     # the skin is what you see
	var skin := MeshInstance3D.new()
	skin.name = "Rock"
	skin.mesh = rock.build(402)
	skin.material_override = DeepKit.rock(0.5)
	add_child(skin)


# --- Dressing -------------------------------------------------------------------------------------

func _put(id: StringName, at: Vector3, yaw: float, k: float) -> void:
	(_batches.get_or_add(id, []) as Array).append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * k), at))


func _dress() -> void:
	for p in PIECES:
		var at := spot(p[1], p[2])
		_points.append(at)
		if not _live(StringName(p[0]), at, deg_to_rad(p[3]), p[4]):
			_put(StringName(p[0]), at, deg_to_rad(p[3]), p[4])
	var rng := RandomNumberGenerator.new()
	rng.seed = 402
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
	for i in 90:
		var at := spot(rng.randf_range(1.5, layout.width - 0.5), rng.randf_range(1.5, layout.height - 0.5))
		if rock.edge_distance(at.x, at.z) < -0.7 and road.get_closest_point(at).distance_to(at) > 2.0:
			_put(&"rubble" if i % 3 else &"boulder", at, rng.randf() * TAU, rng.randf_range(0.22, 0.45))
	# The old sledge track beside the road, broken where it has been robbed.
	var s := 3.0
	while s < road.get_baked_length() - 20.0:
		if rng.randf() < 0.72:
			var a := road.sample_baked(s)
			var f := (road.sample_baked(s + 1.0) - a).normalized()
			var at := a + Vector3(-f.z, 0, f.x) * 2.7
			if rock.edge_distance(at.x, at.z) < -0.9:
				_put(&"rail", at, atan2(-f.x, -f.z), 1.0)
		s += 2.5
	for id: StringName in _batches:
		var mesh := DeepKit.mesh(id)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = _batches[id].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _batches[id][i])
		var inst := MultiMeshInstance3D.new()
		inst.name = String(id)
		inst.multimesh = mm
		add_child(inst)


## Pieces you can use are nodes of their own; the rest is batched. True if `id` is one.
func _live(id: StringName, at: Vector3, yaw: float, k: float) -> bool:
	var n: Node3D
	if id == &"seam_cracked":
		cracked = DeepCrackedSeam.new()
		n = cracked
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
		s.amount = Tuning.DEEP_SEAM_GLASS[1 if road.get_closest_point(at).distance_to(at) > 14.0 else 0]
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
	for l in LIT:
		for w in waylamps:      # someone was here not long ago
			if w.position.distance_to(spot(l[0], l[1])) < 0.5:
				w.kindle(true)
	for k in 4:
		var a := deg_to_rad(45 + 90 * k)
		stead_lamps.append(_omni(spot(STEAD.x, STEAD.y) + Vector3(cos(a) * 2.3, 2.7, sin(a) * 2.3), DeepKit.WICK, 0.0, 9.0))
	stead_circle = light.add_lamp(null, STEAD_RADIUS, 0.0, spot(STEAD.x, STEAD.y))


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
	create_tween().tween_method(func(v: float) -> void: stead_circle.power = v, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_CUBIC)
