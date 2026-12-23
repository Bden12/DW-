class_name BarrowDressing
extends Node3D
## The Wether Barrow's own props (step 434): standing stones, cairns of rams' skulls, hurdles with wool caught in them, grave candles, bones and the
## roots that came through the roof, over DungeonDressing's walls and posts. Looks only: no collision, and clear of everything in `avoid`.

var rng := RandomNumberGenerator.new()
var avoid: Array[Vector3] = []
var layout: TileLayout
var counts := {}
var points: Array[Vector3] = []


static func build(parent: Node3D, p_layout: TileLayout, p_avoid: Array[Vector3], p_seed: int) -> BarrowDressing:
	var d := BarrowDressing.new()
	d.name = "BarrowProps"
	d.layout = p_layout
	d.avoid = p_avoid
	d.rng.seed = p_seed
	parent.add_child(d)
	d._corners()
	d._along_paths()
	d._plot()
	d._boss_hall()
	return d


func _clear(at: Vector3, r: float) -> bool:
	return not avoid.any(func(a): return Vector2(a.x - at.x, a.z - at.z).length() < r)


func _spot(at: Vector3, kind: String) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	points.append(at)
	counts[kind] = counts.get(kind, 0) + 1
	return n


## A piece in each corner of a room that has nothing to keep clear of.
func _corners() -> void:
	var makers := [_stones, _skull_cairn, _woolly_hurdle, _roof_fall, _stones, _candles]
	var k := 0
	for ch in layout.room_chars:
		if ch in ["M", "L"]:
			continue
		var c := layout.room_center(ch)
		var half := layout.room_size(ch) * 0.5 - Vector2(1.8, 1.8)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var at := c + Vector3(half.x * sx, 0, half.y * sz)
				if not _clear(at, 3.2):
					continue
				makers[k % makers.size()].call(at, Vector3(sx, 0, sz))
				k += 1


func _stones(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "stones")
	var k := rng.randi() % 6
	BarrowKit.upright(n, out * 0.4, Vector3(1.5, rng.randf_range(2.6, 3.3), 1.5), k, rng.randf() * TAU, rng.randf_range(-0.08, 0.08))
	BarrowKit.upright(n, Vector3(-out.x * 1.0, 0, out.z * 0.6), Vector3(1.1, rng.randf_range(1.4, 2.0), 1.1), k + 1, rng.randf() * TAU, 0.12)
	BarrowKit.upright(n, Vector3(out.x * 0.5, 0.1, -out.z * 1.2), Vector3(0.9, 1.7, 1.0), k + 2, rng.randf() * TAU, PI * 0.5)
	_bones(n, 3)


func _skull_cairn(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "skulls")
	for i in 9:
		var a := TAU * i / 6.0
		var r := 0.85 if i < 6 else 0.35
		BellKit.part(n, BarrowKit.ball(), BarrowKit.stone(0.9), Vector3(cos(a) * r, 0.2 if i < 6 else 0.6, sin(a) * r), Vector3(0.95, 0.55, 0.8), Vector3(0.1, a, 0.1))
	var yaw := atan2(out.x, out.z)
	BarrowKit.skull(n, Vector3(0, 0.88, 0), 1.7, yaw)
	BarrowKit.skull(n, Vector3(-out.x * 1.3, 0.05, 0.2), 1.2, yaw + 0.8)
	BarrowKit.skull(n, Vector3(0.1, 0.05, -out.z * 1.4), 1.1, yaw - 0.7)


func _woolly_hurdle(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "hurdle")
	n.rotation.y = atan2(-out.x, -out.z)
	BarrowKit.hurdle(n, Vector3(-1.5, 0, 0.3), Vector3(1.5, 0, 0.5), 1.15)
	for i in 5:
		BellKit.part(n, BarrowKit.ball(), BarrowKit.wool(), Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(0.3, 1.1), 0.42), Vector3(0.3, 0.2, 0.22) * rng.randf_range(0.7, 1.3))
	var prev := Vector3(1.1, 0.02, -0.4)   # a crook left leaning
	BellKit.rod(n, prev, Vector3(0.7, 2.0, 0.35), 0.05, BarrowKit.root())
	_bones(n, 2)


func _candles(at: Vector3, _out: Vector3) -> void:
	var n := _spot(at, "candles")
	BarrowKit.upright(n, Vector3(0, 0, 0), Vector3(1.8, 0.5, 2.4), 2, 0.5)
	for i in 7:
		var a := TAU * i / 7.0
		var p := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.2, 0.85)
		var y := 0.42 if p.length() < 0.6 else 0.0
		var h := rng.randf_range(0.18, 0.42)
		BellKit.rod(n, p + Vector3(0, y, 0), p + Vector3(0, y + h, 0), 0.075, EnvMaterials.flat(Color(0.8, 0.74, 0.58)))
		BellKit.part(n, BarrowKit.ball(), EnvMaterials.flat(Color(1.0, 0.75, 0.35), Color(1.0, 0.65, 0.25), 2.4), p + Vector3(0, y + h + 0.09, 0), Vector3(0.09, 0.18, 0.09))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 0.9
	l.omni_range = 6.0
	l.position.y = 1.3
	n.add_child(l)


func _roof_fall(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "roof")
	var r := BarrowKit.root()
	for i in 4:
		var a := rng.randf_range(-0.7, 0.7)
		var foot := Vector3(-out.x * rng.randf_range(0.2, 1.4), 0, -out.z * rng.randf_range(0.2, 1.4))
		var mid := Vector3(out.x * 0.5 + a, 1.7, out.z * 0.5 - a)
		BellKit.rod(n, foot, mid, 0.13 - 0.015 * i, r)
		BellKit.rod(n, mid, Vector3(out.x * 1.3 + a, 3.4, out.z * 1.3), 0.17 - 0.015 * i, r)
	for i in 5:
		BellKit.part(n, BarrowKit.ball(), BarrowKit.stone(0.85), Vector3(rng.randf_range(-1.2, 1.2), 0.1, rng.randf_range(-1.2, 1.2)), Vector3(0.8, 0.45, 0.6) * rng.randf_range(0.6, 1.2), Vector3(0, rng.randf() * TAU, 0))


func _bones(n: Node3D, count: int) -> void:
	for i in count:
		var p := Vector3(rng.randf_range(-1.4, 1.4), 0.05, rng.randf_range(-1.4, 1.4))
		var d := Vector3(1, 0, 0).rotated(Vector3.UP, rng.randf() * TAU) * 0.28
		BellKit.rod(n, p - d, p + d, 0.04, BarrowKit.bone())
		for e in [p - d, p + d]:
			BellKit.part(n, BarrowKit.ball(), BarrowKit.bone(), e, Vector3(0.13, 0.1, 0.13))


## Roots down the walls of the ways, and small stones at their feet.
func _along_paths() -> void:
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r) or layout.is_room(c, r) or rng.randf() > 0.42:
				continue
			for d in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]:
				if layout.is_floor(c + d.x, r + d.y):
					continue
				var at := layout.center(c, r) + Vector3(d.x, 0, d.y) * 2.0 + Vector3(-d.y, 0, d.x) * rng.randf_range(-1.5, 1.5)
				if not _clear(at, 2.0):
					break
				if rng.randf() < 0.55:
					var n := _spot(at, "marker")
					BarrowKit.upright(n, Vector3.ZERO, Vector3(0.8, rng.randf_range(0.9, 1.7), 0.8), rng.randi() % 6, rng.randf() * TAU, rng.randf_range(-0.15, 0.15))
				else:
					BarrowKit.skull(_spot(at, "skull"), Vector3.ZERO, rng.randf_range(0.9, 1.3), rng.randf() * TAU)
				break


## Headstones down both sides of the plot, where no safe slab ever lies.
func _plot() -> void:
	var c := layout.room_center("L")
	var half := layout.room_size("L") * 0.5
	for i in 15:
		for s in [-1.0, 1.0]:
			var at := c + Vector3(-half.x + 3.0 + i * 2.8 + rng.randf_range(-0.4, 0.4), 0, s * (half.y - 0.9))
			var n := _spot(at, "headstone")
			BarrowKit.upright(n, Vector3.ZERO, Vector3(0.95, rng.randf_range(0.8, 1.5) if s < 0.0 else rng.randf_range(0.5, 0.8), 0.6), rng.randi() % 6, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.12, 0.12))


## The hall Bellwether keeps: a ring of kerbstones let into the turf, a stone fallen in each corner, and skulls at the wall.
func _boss_hall() -> void:
	var c := layout.room_center("M")
	for i in 40:
		var a := TAU * i / 40.0
		BellKit.box(self, Vector3(1.55, 0.05, 0.5), BarrowKit.stone(1.05 if i % 2 == 0 else 0.92), c + Vector3(sin(a) * 11.0, -0.005, cos(a) * 11.0), Vector3(0, a, 0))
	for i in 12:
		var a := TAU * i / 12.0
		BellKit.box(self, Vector3(0.45, 0.05, 1.3), BarrowKit.stone(0.96), c + Vector3(sin(a) * 4.2, -0.005, cos(a) * 4.2), Vector3(0, a, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var n := _spot(c + Vector3(sx * 14.0, 0, sz * 14.0), "stones")
			BarrowKit.upright(n, Vector3.ZERO, Vector3(1.6, 3.4 if sz < 0.0 else 1.6, 1.5), int(sx + 2.0 * sz + 3.0), PI * 0.25 * sx * sz)
			BarrowKit.skull(n, Vector3(-sx * 1.2, 0, 0.2), 1.3, atan2(sx, sz))
