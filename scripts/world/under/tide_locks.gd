class_name TideLocks
extends Node3D
## The Tide Locks (step 427, docs/PLAN-knellborn.md): a flooded hall crossed on two sets of floats. Bronze floats (round) stand while the tide is
## high, stone ones (square) while it is low; a wheel on an isle turns it. The way over needs four turns in the right places; the third isle has no
## wheel, so how you come to it decides how you can leave. Taking the short way there leads only to a chest. Floats leave a mark on the water while they are under.
## A JumpCourse does the falls and holds the sizes to the jump rules; a fall puts you on the last isle you stood on.

signal said(text: String)
signal turned(high: bool)

const ISLE := Vector2(4.0, 4.0)
const FLOAT := Vector2(2.7, 2.7)
const DROP := -0.8          # the pool's bed; the fall line is 0.3 over it
const GAP_MAX := 3.2
## The isles, local to the pool's north-west corner (the pool is 40 x 35 m). W: has a wheel.
const ISLES := {"start": Vector3(1.6, 0, 17.5), "north": Vector3(12, 0, 5.5), "south": Vector3(12, 0, 29.5), "middle": Vector3(22.5, 0, 17.5),
	"east": Vector3(31, 0, 6), "chest": Vector3(31, 0, 30), "far": Vector3(38.4, 0, 17.5)}
const WHEELS := ["start", "north", "south", "east"]
## [from, to, the tide it needs]. The way over: north (high), turn, south (low), turn, middle (high), east (high), turn, far (low).
const WAYS := [["start", "north", true], ["north", "south", false], ["south", "middle", true], ["middle", "east", true], ["east", "far", false],
	["north", "middle", false], ["middle", "chest", false]]

var pool_size := Vector2(40, 35)
var course: JumpCourse
var high := true
var open_for_good := false   # the chime has been rung: every float stands
var isles := {}              # name -> platform index
var floats: Array = []       # [platform index, needs high, mark]
var wheels: Array[TideWheel] = []
var way_links := {}          # "from>to" -> its links, in order
var _cool := 0.0
var _water: MeshInstance3D


func _ready() -> void:
	course = JumpCourse.new()
	add_child(course)
	course.set_pool(Rect2(Vector2.ZERO, pool_size), DROP)
	for c in course.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is PlaneMesh:
			_water = c
			_water.material_override = EnvMaterials.water(Color(0.02, 0.09, 0.12), Color(0.05, 0.2, 0.22))
	for n in ISLES:
		var p := _pad(ISLES[n], ISLE if n not in ["start", "far"] else Vector2(3.2, 5.0), "isle")
		isles[n] = course.add(p)
	for w in WAYS:
		_way(w[0], w[1], w[2])
	for n in WHEELS:
		var wh := TideWheel.new()
		wh.position = ISLES[n] + (Vector3(-0.9, 0, -1.9) if n == "start" else Vector3(0, 0, -1.35 if n != "south" else 1.35))
		add_child(wh)
		wh.used.connect(func(_p): turn())
		wheels.append(wh)


func _pad(at: Vector3, sz: Vector2, skin: String) -> JumpPlatform:
	var p := JumpPlatform.make(JumpPlatform.Kind.STATIC, at, sz, 0.5)
	p.skin = skin
	return p


## The floats between two isles: as few as keep every gap a plain jump, stepping a little to either side and up and down.
func _way(a: String, b: String, needs_high: bool) -> void:
	var from: Vector3 = ISLES[a]
	var to: Vector3 = ISLES[b]
	var n := 1
	var pts := _row(from, to, n)
	while _widest(from, to, pts) > GAP_MAX:
		n += 1
		pts = _row(from, to, n)
	var prev: int = isles[a]
	var links := []
	var back := []
	for at in pts:
		var p := _pad(at, FLOAT, "bronze" if needs_high else "slate")
		p.raised = needs_high == high
		var i := course.add(p)
		floats.append([i, needs_high, _mark(at, needs_high)])
		course.link(prev, i)
		links.append(course.links.size() - 1)
		course.link(i, prev)
		back.push_front(course.links.size() - 1)
		prev = i
	course.link(prev, isles[b])
	links.append(course.links.size() - 1)
	course.link(isles[b], prev)
	back.push_front(course.links.size() - 1)
	way_links["%s>%s" % [a, b]] = links
	way_links["%s>%s" % [b, a]] = back


static func _row(from: Vector3, to: Vector3, n: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var side := (to - from).normalized().cross(Vector3.UP)
	for i in n:
		var at := from.lerp(to, float(i + 1) / (n + 1)) + side * (0.7 if i % 2 == 0 else -0.7)
		at.y = 0.45 if i % 2 == 0 else 0.0
		out.append(at)
	return out


static func _widest(from: Vector3, to: Vector3, pts: Array[Vector3]) -> float:
	var most := 0.0
	var prev := Rect2(from.x - ISLE.x * 0.5, from.z - ISLE.y * 0.5, ISLE.x, ISLE.y)
	for i in pts.size() + 1:
		var c: Vector3 = pts[i] if i < pts.size() else to
		var sz := FLOAT if i < pts.size() else ISLE
		var r := Rect2(c.x - sz.x * 0.5, c.z - sz.y * 0.5, sz.x, sz.y)
		most = maxf(most, JumpCourse.rect_gap(prev, r))
		prev = r
	return most


## Where a float will come up: its outline on the water, round for bronze, square for stone.
func _mark(at: Vector3, round_one: bool) -> MeshInstance3D:
	var m: MeshInstance3D
	if round_one:
		m = BellKit.ring(self, FLOAT.x * 0.42, 0.05, EnvMaterials.flat(Color(0.5, 0.38, 0.2), Color(0.8, 0.6, 0.3), 0.35), Vector3(at.x, DROP + 0.4, at.z))
	else:
		m = MeshInstance3D.new()
		add_child(m)
		m.position = Vector3(at.x, DROP + 0.4, at.z)
		for i in 4:
			var along := i < 2
			var s := -1.0 if i % 2 == 0 else 1.0
			var e := FLOAT.x * 0.42
			BellKit.box(m, Vector3(e * 2.0 if along else 0.1, 0.06, 0.1 if along else e * 2.0), EnvMaterials.flat(Color(0.5, 0.54, 0.58), Color(0.5, 0.6, 0.7), 0.25),
				Vector3(0.0 if along else s * e, 0, s * e if along else 0.0))
	m.visible = round_one != high
	return m


func turn() -> void:
	if open_for_good or _cool > 0.0:
		return
	_cool = 1.6
	high = not high
	if is_inside_tree():
		Sfx.play("geyser_burst", global_position + Vector3(pool_size.x * 0.5, 0, pool_size.y * 0.5), -2.0, 0.7)
	_apply()
	said.emit("The tide comes in: the bronze floats rise." if high else "The tide goes out: the stone floats stand.")
	turned.emit(high)


func _apply() -> void:
	for f in floats:
		var p: JumpPlatform = course.platforms[f[0]]
		var up: bool = open_for_good or f[1] == high
		(f[2] as Node3D).visible = not up
		if up:
			p.rise()
		else:
			p.sink(0.5)
	if is_inside_tree() and _water != null:
		_water.create_tween().tween_property(_water, "position:y", DROP + (0.42 if high else 0.28), 1.4).set_trans(Tween.TRANS_SINE)


## The chime past it is rung: every float stands from now on.
func open_all() -> void:
	open_for_good = true
	_apply()
	for w in wheels:
		w.enabled = false


## An isle is where a fall puts you (JumpCourse would take a float too, and that may be under by then).
func _physics_process(delta: float) -> void:
	_cool = maxf(_cool - delta, 0.0)
	for id in course.safe:
		if not isles.values().has(course.safe[id]):
			course.safe[id] = _last.get(id, isles.start)
		else:
			_last[id] = course.safe[id]


var _last := {}


func over(p: Vector3) -> bool:
	return Rect2(global_position.x, global_position.z, pool_size.x, pool_size.y).has_point(Vector2(p.x, p.z))
