class_name AmbientLife
extends RefCounted
## GDD 21 §3 E4: cheap ambient life with no gameplay effect. Each kind is one MultiMesh whose
## motion is done by the ambient_life shader from TIME, so the scripts only place instances once:
## no nodes per creature, no per-frame script cost, no collision, no sound, nothing for AI to see.
##   field  - gulls circling over the river and valley, dragonflies hovering at the shores,
##            fish shadows swimming under the river's surface
##   Spire  - drips falling from the walls onto the puddles (with the ripple they leave), and
##            floating aether motes in the rooms
## Colours stay in the approved look: lit materials (gulls, dragonflies), a dark soft shadow
## (fish) and a faint blue-white (aether motes, the one thing allowed to glow).

const SHADER := "res://scripts/visuals/shaders/ambient_life.gdshader"
const GULL := 0
const DRAGONFLY := 1
const FISH := 2
const DRIP := 3
const RIPPLE := 4
const MOTE := 5

static var _meshes := {}


## One batch of `items` (each {at, size, extent, speed}) drawn as `kind` under `parent`.
## Returns the node (null if there are none). `reach` bounds how far the shader moves a piece
## from its anchor, so the culling box can be set.
static func batch(parent: Node3D, id: String, kind: int, items: Array, color: Color, reach: float,
		emit: float = 0.0, rng: RandomNumberGenerator = null, range_end: float = 0.0) -> MultiMeshInstance3D:
	if items.is_empty() or OS.has_environment("SHARDFALL_NO_AMBIENT"):   # the env var is for A/B benchmarks
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh(kind)
	mm.instance_count = items.size()
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for i in items.size():
		var it: Dictionary = items[i]
		var at: Vector3 = it.at
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(it.get("size", 1.0))), at))
		var ph := rng.randf() if rng else float(i) / items.size()
		mm.set_instance_custom_data(i, Color(ph, float(it.get("extent", 1.0)), float(it.get("speed", 1.0)), 0.0))
		lo = lo.min(at)
		hi = hi.max(at)
	var pad := Vector3.ONE * (reach + 4.0)
	mm.custom_aabb = AABB(lo - pad, hi - lo + pad * 2.0)
	var inst := MultiMeshInstance3D.new()
	inst.name = id
	inst.multimesh = mm
	inst.material_override = _material(kind, color, emit)
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if range_end > 0.0:
		inst.visibility_range_end = range_end
	parent.add_child(inst)
	return inst


static func _material(kind: int, color: Color, emit: float) -> ShaderMaterial:
	return EnvMaterials.shader_material(SHADER, {"kind": kind, "color": color, "emit": emit})


static func _mesh(kind: int) -> Mesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var m: Mesh
	match kind:
		GULL:   # body, tail and two bent wings: 8 triangles
			m = _tris([
				Vector3(0.5, 0, 0), Vector3(-0.1, 0.06, 0.07), Vector3(-0.1, 0.06, -0.07),
				Vector3(-0.1, 0.06, 0.07), Vector3(-0.55, 0, 0), Vector3(-0.1, 0.06, -0.07),
				Vector3(0.3, 0, 0.02), Vector3(-0.2, 0, 0.02), Vector3(-0.05, 0, 1.5),
				Vector3(0.3, 0, -0.02), Vector3(-0.05, 0, -1.5), Vector3(-0.2, 0, -0.02),
				Vector3(-0.2, 0, 0.02), Vector3(-0.55, 0, 0), Vector3(-0.2, 0, -0.02)])
		DRAGONFLY:   # a thin body and two pairs of wings: 5 triangles
			m = _tris([
				Vector3(0.5, 0, 0), Vector3(-0.5, 0.02, 0.025), Vector3(-0.5, 0.02, -0.025),
				Vector3(0.3, 0.02, 0), Vector3(0.15, 0.02, 0.7), Vector3(0.0, 0.02, 0),
				Vector3(0.3, 0.02, 0), Vector3(0.0, 0.02, 0), Vector3(0.15, 0.02, -0.7),
				Vector3(0.1, 0.02, 0), Vector3(-0.2, 0.02, 0.6), Vector3(-0.2, 0.02, 0),
				Vector3(0.1, 0.02, 0), Vector3(-0.2, 0.02, 0), Vector3(-0.2, 0.02, -0.6)])
		FISH:   # a flat fish outline lying on the water: 6 triangles
			m = _tris([
				Vector3(0.5, 0, 0), Vector3(0.1, 0, 0.16), Vector3(0.1, 0, -0.16),
				Vector3(0.1, 0, 0.16), Vector3(-0.3, 0, 0.0), Vector3(0.1, 0, -0.16),
				Vector3(-0.3, 0, 0), Vector3(-0.5, 0, 0.14), Vector3(-0.5, 0, -0.14)])
		RIPPLE:   # a flat ring, 16 segments
			m = _ring(16, 0.5, 0.38)
		_:   # drip streak and mote: a unit quad in xy
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			m = q
	_meshes[kind] = m
	return m


static func _tris(points: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in points:
		st.set_normal(Vector3.UP)
		st.add_vertex(p)
	return st.commit()


static func _ring(n: int, outer: float, inner: float) -> ArrayMesh:
	var pts := []
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var o0 := Vector3(cos(a0), 0, sin(a0)) * outer
		var o1 := Vector3(cos(a1), 0, sin(a1)) * outer
		var i0 := Vector3(cos(a0), 0, sin(a0)) * inner
		var i1 := Vector3(cos(a1), 0, sin(a1)) * inner
		pts.append_array([o0, i0, o1, o1, i0, i1])
	return _tris(pts)


# --- The field -----------------------------------------------------------------------------------

## Gulls over the river, dragonflies at its shores, fish shadows under it. `f` is a built
## FieldArea (map, heights, water level known), `theme` unused for now (colours are natural).
## Counts come back for the tests and the docs.
static func field(f: FieldArea, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cell := TileLayout.CELL
	var runs := []   # river runs: {a: Vector3 centre of first cell, len: metres}
	var shores := []   # open cells beside water
	for r in f.layout.height:
		var c := 0
		while c < f.layout.width:
			if f.layout.at(c, r) != "~":
				if f.layout.at(c, r) in ".,s" and _beside_water(f, c, r):
					shores.append(f.layout.center(c, r))
				c += 1
				continue
			var start := c
			while c < f.layout.width and f.layout.at(c, r) == "~":
				c += 1
			if c - start >= 2:
				runs.append({"mid": (f.layout.center(start, r) + f.layout.center(c - 1, r)) * 0.5,
					"len": (c - start) * cell})
	var gulls := []
	var flies := []
	var fish := []
	for run in runs:
		var half: float = run.len * 0.5 - 4.0
		if half < 3.0:
			continue
		var want := clampi(int(run.len / 20.0), 1, 3)
		for i in want:
			fish.append({"at": run.mid + Vector3(0, -0.41, rng.randf_range(-1.2, 1.2)),
				"size": rng.randf_range(1.0, 1.7), "extent": half * rng.randf_range(0.5, 1.0),
				"speed": rng.randf_range(0.6, 1.0)})
		if gulls.size() < 6 and rng.randf() < 0.7:
			gulls.append({"at": run.mid + Vector3(0, rng.randf_range(9.0, 14.0), 0),
				"size": rng.randf_range(0.9, 1.15), "extent": rng.randf_range(10.0, 22.0),
				"speed": rng.randf_range(0.18, 0.28) * (1.0 if rng.randf() < 0.5 else -1.0)})
	# A couple more gulls over the marsh end of the valley so they aren't all at the river.
	while gulls.size() < 5 and not runs.is_empty():
		var run: Dictionary = runs[rng.randi() % runs.size()]
		gulls.append({"at": run.mid + Vector3(rng.randf_range(-30, 30), rng.randf_range(10.0, 15.0), rng.randf_range(-30, 30)),
			"size": 1.0, "extent": rng.randf_range(12.0, 20.0), "speed": rng.randf_range(0.18, 0.26)})
	for i in mini(shores.size(), 36):
		if flies.size() >= 14:
			break
		var p: Vector3 = shores[rng.randi() % shores.size()] + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))
		var cc: Vector2i = f.layout.cell_of(p)
		if not f.layout.at(cc.x, cc.y) in [".", ",", "s"]:   # not over rock, trees or water
			continue
		flies.append({"at": Vector3(p.x, f.height_at(p.x, p.z) + rng.randf_range(0.8, 1.6), p.z),
			"size": rng.randf_range(0.28, 0.4), "extent": rng.randf_range(1.0, 2.2), "speed": 1.0})
	# Gulls: white-grey, lit; dragonflies: teal-blue; fish: a soft dark shadow, not black.
	batch(f, "Gulls", GULL, gulls, Color(0.86, 0.87, 0.85), 24.0, 0.0, rng, 230.0)
	batch(f, "Dragonflies", DRAGONFLY, flies, Color(0.12, 0.45, 0.5), 3.0, 0.0, rng, 70.0)
	batch(f, "FishShadows", FISH, fish, Color(0.01, 0.05, 0.06, 0.5), 30.0, 0.0, rng, 120.0)
	return {"gulls": gulls.size(), "dragonflies": flies.size(), "fish": fish.size(),
		"fish_at": fish.map(func(x): return x.at)}


static func _beside_water(f: FieldArea, c: int, r: int) -> bool:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if f.layout.at(c + d.x, r + d.y) == "~":
			return true
	return false
