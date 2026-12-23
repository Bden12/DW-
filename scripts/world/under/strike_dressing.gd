class_name StrikeDressing
extends Node3D
## The Strike Floor's own props (step 438): anvils with their sledges, copper coils on stands, transformers, gauge boards, ingot carts and bells still
## in the rough, over DungeonDressing's walls and posts. Looks only: no collision, and clear of everything in `avoid`.

var rng := RandomNumberGenerator.new()
var avoid: Array[Vector3] = []
var layout: TileLayout
var counts := {}
var points: Array[Vector3] = []


static func build(parent: Node3D, p_layout: TileLayout, p_avoid: Array[Vector3], p_seed: int) -> StrikeDressing:
	var d := StrikeDressing.new()
	d.name = "StrikeProps"
	d.layout = p_layout
	d.avoid = p_avoid
	d.rng.seed = p_seed
	parent.add_child(d)
	d._corners()
	d._along_paths()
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
	var makers := [_anvil, _coils, _rough_bell, _transformer, _cart, _gauges]
	var k := 0
	for ch in layout.room_chars:
		if ch in ["M", "A"]:
			continue
		var c := layout.room_center(ch)
		var half := layout.room_size(ch) * 0.5 - Vector2(1.9, 1.9)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var at := c + Vector3(half.x * sx, 0, half.y * sz)
				if not _clear(at, 3.2):
					continue
				makers[k % makers.size()].call(at, Vector3(sx, 0, sz))
				k += 1


func _facing(n: Node3D, out: Vector3) -> void:
	n.rotation.y = atan2(-out.x, -out.z)   # its +z looks into the room


func _anvil(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "anvil")
	_facing(n, out)
	BellKit.part(n, StrikeKit.drum(0.75, 0.68, 0.6, 14), EnvMaterials.bark(Color(0.22, 0.16, 0.11)), Vector3(0, 0.3, 0))
	BellKit.ring(n, 0.74, 0.05, StrikeKit.iron(), Vector3(0, 0.45, 0))
	BellKit.box(n, Vector3(0.62, 0.3, 0.46), StrikeKit.iron(1.2), Vector3(0, 0.74, 0))
	BellKit.box(n, Vector3(1.15, 0.3, 0.5), StrikeKit.steel(), Vector3(0.05, 1.02, 0))
	BellKit.part(n, StrikeKit.drum(0.24, 0.03, 0.75, 12), StrikeKit.steel(), Vector3(-0.85, 1.06, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	BellKit.rod(n, Vector3(1.0, 0.05, 0.7), Vector3(0.62, 1.35, 0.3), 0.045, EnvMaterials.bark(Color(0.36, 0.25, 0.15)))   # a sledge leaning on it
	BellKit.box(n, Vector3(0.24, 0.24, 0.52), StrikeKit.iron(1.4), Vector3(1.0, 0.13, 0.72), Vector3(0, 0.4, 0.2))
	for i in 3:
		BellKit.box(n, Vector3(0.7, 0.12, 0.16), StrikeKit.copper(0.9), Vector3(-0.9 + 0.1 * i, 0.07 + 0.12 * i, 0.9), Vector3(0, 0.3 * i, 0))


func _coils(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "coils")
	_facing(n, out)
	BellKit.box(n, Vector3(2.6, 0.18, 1.3), StrikeKit.iron(), Vector3(0, 0.09, 0))
	for x in [-0.72, 0.72]:
		var high := 1.5 if x < 0.0 else 1.0
		BellKit.part(n, StrikeKit.drum(0.5, 0.5, high, 18), StrikeKit.copper(0.75), Vector3(x, 0.2 + high * 0.5, 0))
		for i in int(high / 0.16):
			BellKit.ring(n, 0.5, 0.06, StrikeKit.copper(1.1), Vector3(x, 0.3 + 0.16 * i, 0))
		for y in [0.2, 0.2 + high]:
			BellKit.part(n, StrikeKit.drum(0.66, 0.66, 0.08, 18), StrikeKit.iron(1.3), Vector3(x, y, 0))
		StrikeKit.insulator(n, Vector3(x, 0.24 + high, 0), 0.9, 2)


func _rough_bell(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "bell")
	_facing(n, out)
	for x in [-0.8, 0.8]:
		BellKit.box(n, Vector3(0.24, 0.3, 1.9), EnvMaterials.bark(Color(0.25, 0.18, 0.12)), Vector3(x, 0.15, 0))
	BellKit.part(n, BellKit.bell(), BellKit.bronze(0.0, 0.8), Vector3(0, 0.34, 0), Vector3.ONE * 0.95)
	StrikeKit.rivets(n, Vector3(0.5, 0.35, 1.1), Vector3(1.3, 0.35, 0.9), 3, 0.08)
	BellKit.part(n, BellKit.bell(), BellKit.bronze(0.0, 0.6), Vector3(1.5, 0.42, 0.9), Vector3.ONE * 0.42, Vector3(1.35, 0.4, 0))


func _transformer(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "transformer")
	_facing(n, out)
	BellKit.box(n, Vector3(2.0, 1.5, 1.2), StrikeKit.enamel(Color(0.2, 0.25, 0.24)), Vector3(0, 0.85, 0))
	BellKit.box(n, Vector3(2.2, 0.2, 1.4), StrikeKit.iron(), Vector3(0, 0.1, 0))
	BellKit.box(n, Vector3(2.12, 0.12, 1.32), StrikeKit.iron(1.4), Vector3(0, 1.62, 0))
	for i in 7:   # cooling fins
		BellKit.box(n, Vector3(0.08, 1.1, 0.22), StrikeKit.iron(1.3), Vector3(-0.78 + 0.26 * i, 0.82, 0.68))
	for x in [-0.6, 0.0, 0.6]:
		StrikeKit.insulator(n, Vector3(x, 1.66, 0), 0.85, 3)
	BellKit.rod(n, Vector3(-0.6, 2.7, 0), Vector3(0.6, 2.7, 0), 0.05, StrikeKit.copper())


func _cart(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "cart")
	_facing(n, out)
	n.rotation.y += rng.randf_range(-0.4, 0.4)
	BellKit.box(n, Vector3(1.9, 0.14, 1.2), StrikeKit.iron(1.2), Vector3(0, 0.5, 0))
	for x in [-0.65, 0.65]:
		for z in [-0.6, 0.6]:
			BellKit.part(n, StrikeKit.drum(0.27, 0.27, 0.12, 14), StrikeKit.steel(), Vector3(x, 0.27, z), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	BellKit.rod(n, Vector3(-0.95, 0.55, -0.4), Vector3(-1.45, 1.25, -0.4), 0.05, StrikeKit.iron())
	BellKit.rod(n, Vector3(-0.95, 0.55, 0.4), Vector3(-1.45, 1.25, 0.4), 0.05, StrikeKit.iron())
	BellKit.rod(n, Vector3(-1.45, 1.25, -0.4), Vector3(-1.45, 1.25, 0.4), 0.05, StrikeKit.iron())
	for i in 9:
		BellKit.box(n, Vector3(0.34, 0.18, 0.95), StrikeKit.copper(1.1) if i % 4 != 1 else StrikeKit.brass(), Vector3(-0.55 + 0.4 * (i % 4) + (0.2 if i >= 4 else 0.0) + (0.2 if i >= 7 else 0.0), 0.66 + 0.19 * (0 if i < 4 else (1 if i < 7 else 2)), 0), Vector3(0, rng.randf_range(-0.06, 0.06), 0))


func _gauges(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "gauges")
	_facing(n, out)
	for x in [-1.0, 1.0]:
		BellKit.box(n, Vector3(0.14, 2.3, 0.14), StrikeKit.iron(1.3), Vector3(x, 1.15, -0.3))
	BellKit.box(n, Vector3(2.3, 1.3, 0.12), StrikeKit.enamel(Color(0.16, 0.19, 0.2)), Vector3(0, 1.6, -0.3))
	StrikeKit.gauge(n, Vector3(-0.62, 1.72, -0.18), 0.42, 0.0, rng.randf())
	StrikeKit.gauge(n, Vector3(0.18, 1.85, -0.18), 0.28, 0.0, rng.randf())
	StrikeKit.gauge(n, Vector3(0.78, 1.85, -0.18), 0.28, 0.0, rng.randf())
	for i in 4:
		BellKit.part(n, BarrowKit.ball(), StrikeKit.lamp(StrikeKit.HOT, 1.6) if i % 2 == 0 else StrikeKit.iron(1.4), Vector3(0.0 + 0.28 * i, 1.32, -0.2), Vector3.ONE * 0.12)
	BellKit.box(n, Vector3(2.3, 0.1, 0.6), StrikeKit.iron(1.2), Vector3(0, 0.9, 0.0))
	StrikeKit.lever(n, Vector3(0.5, 0.0, 0.5))


## Work lamps on brackets, coiled cable and odd stock along the ways.
func _along_paths() -> void:
	var since := 0
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r) or layout.is_room(c, r):
				continue
			since += 1
			for d in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]:
				if layout.is_floor(c + d.x, r + d.y):
					continue
				var out := Vector3(d.x, 0, d.y)
				if since >= 3:
					var at := layout.center(c, r) + out * 2.3
					var n := _spot(at, "lamp")
					_facing(n, out)
					BellKit.rod(n, Vector3(0, 1.9, 0.0), Vector3(0, 2.05, 0.5), 0.05, StrikeKit.iron(1.3))
					StrikeKit.worklamp(n, Vector3(0, 1.85, 0.5))
					since = 0
				elif rng.randf() < 0.45:
					var at := layout.center(c, r) + out * 1.95 + Vector3(-d.y, 0, d.x) * rng.randf_range(-1.5, 1.5)
					if not _clear(at, 2.0):
						break
					var n := _spot(at, "stock")
					match rng.randi() % 3:
						0:
							for i in 4:
								BellKit.ring(n, 0.42 - 0.02 * i, 0.06, StrikeKit.copper(0.8), Vector3(0.02 * i, 0.07 + 0.11 * i, 0))
						1:
							for i in 5:
								BellKit.box(n, Vector3(0.3, 0.14, 0.8), StrikeKit.iron(1.5), Vector3(-0.33 + 0.33 * (i % 3) + (0.16 if i > 2 else 0.0), 0.08 + (0.15 if i > 2 else 0.0), 0), Vector3(0, rng.randf_range(-0.1, 0.1), 0))
						2:
							StrikeKit.insulator(n, Vector3.ZERO, 1.2, 3)
				break


## The hall Klaxon keeps: a proving ring, copper and brass let into the deck, a transformer in each corner feeding it.
func _boss_hall() -> void:
	var c := layout.room_center("M")
	for r in [[4.2, 0.1, StrikeKit.brass()], [10.9, 0.14, StrikeKit.copper()], [11.5, 0.06, StrikeKit.brass()]]:
		BellKit.ring(self, r[0], r[1], r[2], c + Vector3(0, 0.0, 0)).scale.y = 0.25
	for i in 24:
		var a := TAU * i / 24.0
		BellKit.box(self, Vector3(0.14, 0.05, 0.9 if i % 6 == 0 else 0.45), StrikeKit.brass(), c + Vector3(sin(a) * 10.2, -0.005, cos(a) * 10.2), Vector3(0, a, 0))
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		BellKit.box(self, Vector3(0.34, 0.04, 6.2), StrikeKit.copper(0.9), c + Vector3(sin(a) * 7.6, -0.005, cos(a) * 7.6), Vector3(0, a, 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var at := c + Vector3(sx * 13.6, 0, sz * 13.6)
			if sz < 0.0:
				_transformer(at, Vector3(sx, 0, sz))
			else:
				_coils(at, Vector3(sx, 0, sz))
