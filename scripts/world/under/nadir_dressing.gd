class_name NadirDressing
extends Node3D
## The Nadir's own props (step 445): armillary spheres, telescopes that look down, star charts, shelves of bobs, hung roosts and glass globes, over
## DungeonDressing's walls and posts; plumb bobs over the ways. Looks only: no collision, and clear of everything in `avoid`.

var rng := RandomNumberGenerator.new()
var avoid: Array[Vector3] = []
var layout: TileLayout
var counts := {}
var points: Array[Vector3] = []
var _turning: Array[Node3D] = []


static func build(parent: Node3D, p_layout: TileLayout, p_avoid: Array[Vector3], p_seed: int) -> NadirDressing:
	var d := NadirDressing.new()
	d.name = "NadirProps"
	d.layout = p_layout
	d.avoid = p_avoid
	d.rng.seed = p_seed
	parent.add_child(d)
	d._corners()
	d._along_paths()
	d._boss_hall()
	return d


func _process(delta: float) -> void:
	for i in _turning.size():
		_turning[i].rotate_y(delta * (0.25 + 0.07 * (i % 3)))


func _clear(at: Vector3, r: float) -> bool:
	return not avoid.any(func(a): return Vector2(a.x - at.x, a.z - at.z).length() < r)


func _spot(at: Vector3, kind: String) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	points.append(at)
	counts[kind] = counts.get(kind, 0) + 1
	return n


func _facing(n: Node3D, out: Vector3) -> void:
	n.rotation.y = atan2(-out.x, -out.z)   # its +z looks into the room


## A piece in each corner of a room that has nothing to keep clear of.
func _corners() -> void:
	var makers := [_armillary, _chart, _telescope, _bobs, _roost, _globe]
	var k := 0
	for ch in layout.room_chars:
		if ch in ["M", "A"]:
			continue
		var c := layout.room_center(ch)
		var half := layout.room_size(ch) * 0.5 - Vector2(1.7, 1.7)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var at := c + Vector3(half.x * sx, 0, half.y * sz)
				if not _clear(at, 3.0):
					continue
				makers[k % makers.size()].call(at, Vector3(sx, 0, sz))
				k += 1


func _armillary(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "armillary")
	_facing(n, out)
	BellKit.part(n, StrikeKit.drum(0.85, 0.6, 0.35, 8), NadirKit.stone(1.3), Vector3(0, 0.17, 0))
	for i in 3:
		var a := TAU * i / 3.0
		BellKit.rod(n, Vector3(cos(a) * 0.5, 0.3, sin(a) * 0.5), Vector3(cos(a) * 0.95, 1.55, sin(a) * 0.95), 0.05, NadirKit.gold(0.9))
	_turning.append(NadirKit.armillary(n, Vector3(0, 1.75, 0), 1.0))
	NadirKit.glow(n, Vector3(0, 2.2, 0.6), NadirKit.STARLIGHT, 0.8, 6.0)


func _chart(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "chart")
	_facing(n, out)
	BellKit.box(n, Vector3(2.3, 0.12, 1.4), NadirKit.wood(), Vector3(0, 0.92, 0), Vector3(0.12, 0, 0))
	for x in [-0.95, 0.95]:
		BellKit.box(n, Vector3(0.14, 0.9, 1.0), NadirKit.wood(), Vector3(x, 0.45, 0))
	BellKit.box(n, Vector3(1.9, 0.03, 1.1), EnvMaterials.flat(Color(0.12, 0.16, 0.34), Color.BLACK, 0.0, 0.9), Vector3(0, 1.0, 0), Vector3(0.12, 0, 0))
	var last := Vector3.ZERO
	for i in 6:                                    # a constellation inked on it
		var p := Vector3(-0.75 + 0.3 * i, 0, rng.randf_range(-0.36, 0.36))
		p.y = 1.03 - 0.12 * p.z
		NadirKit.pin(n, p, 0.035)
		if i > 0:
			BellKit.rod(n, last, p, 0.01, NadirKit.silver())
		last = p
	BellKit.part(n, StrikeKit.drum(0.06, 0.06, 1.0, 8), EnvMaterials.flat(Color(0.7, 0.66, 0.55)), Vector3(0.4, 0.12, 0.95), Vector3.ONE, Vector3(0, 0.4, PI * 0.5))
	NadirKit.armillary(n, Vector3(-0.8, 1.3, -0.35), 0.22)


## It points at the nadir: down, through a well of glass in the floor.
func _telescope(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "telescope")
	_facing(n, out)
	BellKit.ring(n, 0.62, 0.07, NadirKit.gold(), Vector3(0, 0.03, 0.55))
	BellKit.part(n, StrikeKit.drum(0.56, 0.56, 0.04, 20), NadirKit.glass(1.1), Vector3(0, 0.03, 0.55))
	for x in [-0.55, 0.55]:
		BellKit.rod(n, Vector3(x * 1.5, 0, -0.6), Vector3(x, 1.7, -0.1), 0.06, NadirKit.silver(0.9))
	BellKit.rod(n, Vector3(-0.6, 1.7, -0.1), Vector3(0.6, 1.7, -0.1), 0.06, NadirKit.silver(0.9))
	var tube := Node3D.new()
	tube.position = Vector3(0, 1.7, -0.1)
	tube.rotation.x = -0.42
	n.add_child(tube)
	BellKit.part(tube, StrikeKit.drum(0.27, 0.2, 1.7, 16), NadirKit.gold(), Vector3(0, -0.35, 0))
	BellKit.part(tube, StrikeKit.drum(0.14, 0.14, 0.8, 14), NadirKit.silver(), Vector3(0, 0.85, 0))
	for y in [-1.15, -0.4, 0.45]:
		BellKit.ring(tube, 0.27 - 0.03 * (y + 1.15), 0.035, NadirKit.silver(1.1), Vector3(0, y, 0))


func _bobs(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "bobs")
	_facing(n, out)
	for x in [-1.05, 1.05]:
		BellKit.rod(n, Vector3(x, 0, -0.2), Vector3(x, 2.3, -0.2), 0.06, NadirKit.wood())
	BellKit.rod(n, Vector3(-1.2, 2.25, -0.2), Vector3(1.2, 2.25, -0.2), 0.06, NadirKit.wood())
	for i in 4:
		var size: float = [0.5, 0.75, 0.6, 0.42][i]
		var y: float = [1.1, 0.5, 0.85, 1.3][i]
		NadirKit.bob(n, Vector3(-0.75 + 0.5 * i, y, -0.2), size, 2.25 - y - 1.3 * size)


## Where something sleeps with its wings shut: bars hung from a frame, bells among them.
func _roost(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "roost")
	_facing(n, out)
	for x in [-1.0, 1.0]:
		BellKit.rod(n, Vector3(x, 0, -0.4), Vector3(x * 0.85, 2.9, -0.2), 0.09, NadirKit.stone(1.4))
	BellKit.rod(n, Vector3(-1.1, 2.8, -0.2), Vector3(1.1, 2.8, -0.2), 0.08, NadirKit.silver(0.8))
	for i in 3:
		var x := -0.55 + 0.55 * i
		var s: float = [0.42, 0.6, 0.36][i]
		BellKit.rod(n, Vector3(x, 2.8, -0.2), Vector3(x, 2.05, -0.2), 0.02, NadirKit.silver())
		BellKit.part(n, BellKit.bell(), NadirKit.silver(0.95), Vector3(x, 2.05 - 1.75 * s, -0.2), Vector3.ONE * s)


func _globe(at: Vector3, out: Vector3) -> void:
	var n := _spot(at, "globe")
	_facing(n, out)
	BellKit.part(n, StrikeKit.drum(0.6, 0.45, 0.4, 10), NadirKit.stone(1.3), Vector3(0, 0.2, 0))
	BellKit.part(n, BarrowKit.ball(), NadirKit.glass(0.6), Vector3(0, 1.25, 0), Vector3.ONE * 1.5)
	BellKit.ring(n, 0.85, 0.06, NadirKit.gold(), Vector3(0, 1.25, 0), Vector3(PI * 0.5, 0, 0.4))
	for i in 9:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.7, 1), rng.randf_range(-0.6, 1)).normalized()
		NadirKit.pin(n, Vector3(0, 1.25, 0) + d * 0.75, 0.035)


## Star-lamps on brackets and bobs hung at the walls along the ways.
func _along_paths() -> void:
	var since := 0
	for r in layout.height:
		for c in layout.width:
			if not layout.is_floor(c, r) or layout.is_room(c, r) or layout.at(c, r) == "f":
				continue
			since += 1
			for d in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT]:
				if layout.is_floor(c + d.x, r + d.y):
					continue
				var out := Vector3(d.x, 0, d.y)
				if since >= 3:
					var n := _spot(layout.center(c, r) + out * 2.3, "lamp")
					_facing(n, out)
					BellKit.rod(n, Vector3(0, 2.0, 0.0), Vector3(0, 2.1, 0.5), 0.04, NadirKit.silver())
					BellKit.part(n, BarrowKit.ball(), NadirKit.lamp(2.0), Vector3(0, 1.8, 0.5), Vector3.ONE * 0.26)
					BellKit.ring(n, 0.24, 0.03, NadirKit.gold(), Vector3(0, 1.8, 0.5), Vector3(0.4, 0, 0.5))
					BellKit.ring(n, 0.24, 0.03, NadirKit.gold(), Vector3(0, 1.8, 0.5), Vector3(1.5, 0, -0.4))
					NadirKit.glow(n, Vector3(0, 1.8, 0.6), NadirKit.LAMP, 1.1, 7.5)
					since = 0
				elif rng.randf() < 0.4:
					var at := layout.center(c, r) + out * 1.95 + Vector3(-d.y, 0, d.x) * rng.randf_range(-1.4, 1.4)
					if not _clear(at, 1.6):
						break
					NadirKit.bob(_spot(at, "bob"), Vector3(0, 0.5, 0), 0.7, 4.0)
				break


## The circles let into Vesper's floor, the two its comets run on among them (Vesper.COMET_RINGS); a Fault lays them in its Warden's hall.
static func circles(parent: Node3D, c: Vector3) -> void:
	for r in [[3.6, 0.08, NadirKit.gold()], [8.0, 0.07, NadirKit.silver()], [11.4, 0.13, NadirKit.gold()], [12.0, 0.06, NadirKit.silver()]]:
		BellKit.ring(parent, r[0], r[1], r[2], c).scale.y = 0.25


## The hall Vesper keeps: a great compass let into the floor, silver and gold, and a roost of dead bells in each corner.
func _boss_hall() -> void:
	var c := layout.room_center("M")
	circles(self, c)
	for i in 36:
		var a := TAU * i / 36.0
		BellKit.box(self, Vector3(0.1, 0.04, 0.8 if i % 9 == 0 else 0.4), NadirKit.silver(), c + Vector3(sin(a) * 10.9, -0.005, cos(a) * 10.9), Vector3(0, a, 0))
	for i in 8:                                    # the compass star
		var a := TAU * i / 8.0
		BellKit.box(self, Vector3(0.12, 0.04, 4.2 if i % 2 == 0 else 2.6), NadirKit.gold(0.9) if i % 2 == 0 else NadirKit.silver(0.9), c + Vector3(sin(a), 0, cos(a)) * (5.8 if i % 2 == 0 else 5.0) + Vector3(0, -0.005, 0), Vector3(0, a, 0))
		NadirKit.pin(self, c + Vector3(sin(a), 0, cos(a)) * 8.0, 0.13)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_roost(c + Vector3(sx * 13.6, 0, sz * 13.6), Vector3(sx, 0, sz))
