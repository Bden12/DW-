class_name BelfryDressing
extends Node3D
## The Sunken Belfry's own props (step 427): bells that fell and bells that still hang, ropes going up into the dark, timber, coils of rope and
## shells, over DungeonDressing's walls and posts. Looks only: no collision, and clear of everything in `avoid`.

var rng := RandomNumberGenerator.new()
var avoid: Array[Vector3] = []
var layout: TileLayout
var counts := {}
var points: Array[Vector3] = []


static func build(parent: Node3D, p_layout: TileLayout, p_avoid: Array[Vector3], p_seed: int) -> BelfryDressing:
	var d := BelfryDressing.new()
	d.name = "BelfryProps"
	d.layout = p_layout
	d.avoid = p_avoid
	d.rng.seed = p_seed
	parent.add_child(d)
	d._corners()
	d._ropes()
	d._boss_hall()
	d._dial(p_layout.room_center("H"), 8.0, 12)
	d._dial(p_layout.room_center("R"), 5.5, 8)
	d._dial(p_layout.room_center("P") + SunkenBelfry.LISTEN, 1.9, 4)   # stand here: all four bells are on the screen
	return d


## Bronze let into the slate: two rings and the strokes of a clock face between them, the hour strokes longer.
func _dial(c: Vector3, r: float, strokes: int) -> void:
	var br := BellKit.bronze(0.0, 1.25)
	var w := 0.09 if r > 3.0 else 0.05
	for k in [r, r * 0.86, r * 0.34]:
		BellKit.ring(self, k, w, br, c + Vector3(0, -w * 0.45, 0))
	for i in strokes:
		var a := TAU * i / strokes
		var long := i % 3 == 0 or strokes < 9
		BellKit.box(self, Vector3(w * 1.6, 0.03, r * (0.3 if long else 0.12)), br, c + Vector3(sin(a), 0, cos(a)) * r * (0.7 if long else 0.93) + Vector3(0, 0.006, 0), Vector3(0, a, 0))


func _clear(at: Vector3, r: float) -> bool:
	return not avoid.any(func(a): return Vector2(a.x - at.x, a.z - at.z).length() < r)


func _spot(at: Vector3, kind: String) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	points.append(at)
	counts[kind] = counts.get(kind, 0) + 1
	return n


## A piece in each corner of a room that has no doorway beside it.
func _corners() -> void:
	var makers := [_fallen_bell, _hung_bell, _coil, _broken_beam, _fallen_bell]
	var k := 0
	for ch in layout.room_chars:
		if ch == "M":
			continue
		var c := layout.room_center(ch)
		var half := layout.room_size(ch) * 0.5 - Vector2(1.7, 1.7)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var at := c + Vector3(half.x * sx, 0, half.y * sz)
				if not _clear(at, 3.2):
					continue
				makers[k % makers.size()].call(at, Vector3(sx, 0, sz))
				k += 1


func _fallen_bell(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "fallen")
	var k := rng.randf_range(0.75, 1.05)
	var yaw := atan2(-out.x, -out.z) + rng.randf_range(-0.6, 0.6)
	BellKit.part(n, BellKit.bell(), BellKit.bronze(0.0, 1.1), Vector3(0, 0.72 * k, 0), Vector3.ONE * k, Vector3(PI * 0.5 - 0.22, yaw, 0))
	_shells(n, 4)


func _hung_bell(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "hung")
	n.rotation.y = atan2(-out.x, -out.z)
	var w := BellKit.wood()
	for s in [-1.0, 1.0]:
		BellKit.box(n, Vector3(0.18, 2.9, 0.18), w, Vector3(s * 0.85, 1.45, 0))
		BellKit.box(n, Vector3(0.1, 1.0, 0.1), w, Vector3(s * 0.55, 2.55, 0), Vector3(0, 0, s * 0.75))
	BellKit.box(n, Vector3(2.1, 0.2, 0.22), w, Vector3(0, 2.95, 0))
	BellKit.part(n, BellKit.bell(), BellKit.bronze(0.12), Vector3(0, 1.75, 0), Vector3.ONE * 0.55, Vector3(rng.randf_range(-0.08, 0.08), 0, 0))
	BellKit.rod(n, Vector3(0, 2.6, 0), Vector3(0, 2.9, 0), 0.05, BellKit.rope())


func _coil(at: Vector3, _out: Vector3) -> void:
	var n := _spot(at, "coil")
	for i in 4:
		BellKit.ring(n, 0.62 - 0.05 * i, 0.085, BellKit.rope(), Vector3(0.02 * i, 0.09 + 0.14 * i, 0))
	BellKit.rod(n, Vector3(0.5, 0.6, 0.1), Vector3(1.5, 0.06, 0.7), 0.07, BellKit.rope())
	var ball := SphereMesh.new()
	ball.radius = 0.34
	ball.height = 0.68
	BellKit.part(n, ball, BellKit.bronze(), Vector3(-0.9, 0.32, 0.5))
	BellKit.rod(n, Vector3(-0.9, 0.32, 0.5), Vector3(-1.5, 0.7, -0.5), 0.08, BellKit.bronze())
	_shells(n, 3)


func _broken_beam(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "beam")
	n.rotation.y = atan2(-out.x, -out.z)
	BellKit.box(n, Vector3(0.36, 3.4, 0.36), BellKit.wood(), Vector3(0.3, 1.0, 0.2), Vector3(1.05, 0.5, 0))
	BellKit.box(n, Vector3(0.32, 2.4, 0.32), BellKit.wood(), Vector3(-0.6, 0.35, -0.1), Vector3(1.45, -0.7, 0))
	BellKit.ring(n, 0.5, 0.07, BellKit.bronze(), Vector3(0.2, 0.5, 0.9), Vector3(1.2, 0.3, 0))
	_shells(n, 5)


func _shells(n: Node3D, count: int) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 8
	m.rings = 4
	for i in count:
		var a := rng.randf() * TAU
		var s := rng.randf_range(0.1, 0.22)
		BellKit.part(n, m, EnvMaterials.flat(Color(0.6, 0.57, 0.5).darkened(rng.randf() * 0.3)), Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.9, 1.4) + Vector3(0, s * 0.3, 0),
			Vector3(s, s * 0.7, s * 1.2), Vector3(0, a, 0))


## Bell ropes hang down along the ways, a knot at the end; the high camera sees them go up out of the light.
func _ropes() -> void:
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r) or layout.is_room(c, r) or layout.at(c, r) == "f" or rng.randf() > 0.3:
				continue
			for d in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]:
				if layout.is_floor(c + d.x, r + d.y):
					continue
				var at := layout.center(c, r) + Vector3(d.x, 0, d.y) * 2.05 + Vector3(-d.y, 0, d.x) * rng.randf_range(-1.5, 1.5)
				if not _clear(at, 2.0):
					break
				var n := _spot(at, "rope")
				var low := rng.randf_range(0.9, 1.7)
				BellKit.rod(n, Vector3(0, low, 0), Vector3(rng.randf_range(-0.15, 0.15), 6.5, 0), 0.045, BellKit.rope())
				BellKit.rod(n, Vector3(0, low - 0.28, 0), Vector3(0, low, 0), 0.09, EnvMaterials.flat(Color(0.45, 0.2, 0.16)))
				break


## The hall Tolmarrow keeps: the great bell's mouth inlaid in the floor, and the four chains it hung by, parted.
func _boss_hall() -> void:
	var c := layout.room_center("M")
	var br := BellKit.bronze(0.0, 1.1)
	for r in [11.5, 10.9, 4.2]:
		BellKit.ring(self, r, 0.07 if r > 5.0 else 0.05, br, c + Vector3(0, -0.02, 0))
	for i in 12:
		var a := TAU * i / 12.0
		BellKit.box(self, Vector3(0.12, 0.03, 0.9), br, c + Vector3(sin(a) * 11.2, 0.0, cos(a) * 11.2), Vector3(0, a, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var n := _spot(c + Vector3(sx * 14.1, 0, sz * 14.1), "chain")
			for k in 9:
				BellKit.ring(n, 0.26, 0.075, br, Vector3(0, 0.3 + k * 0.46, 0), Vector3(PI / 2, (k % 2) * PI / 2, 0))
			for k in 3:
				BellKit.ring(n, 0.26, 0.075, br, Vector3(-sx * (0.35 + 0.38 * k), 0.1, -sz * 0.2 * k), Vector3(0.2 * (k % 2), 0, 0))
