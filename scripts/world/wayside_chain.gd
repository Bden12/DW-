class_name WaysideChain
extends Node3D
## A chain (step 568, GDD 09 "Waysides"): finishing a field event sometimes wakes one more wayside in ground the map hasn't uncovered,
## and a light runs there from the event, along the way you would walk. It waits when you fall behind, and goes on alone if you
## don't come. The map learns nothing from it: only your own walking uncovers cells.

var way: Wayside
var path: Array = []
## m run so far, of `length`.
var run := 0.0
var length := 0.0
var arrived := false
var waited := 0.0
var _orb: Node3D
var _tail: MultiMesh
var _trail: Array[Vector3] = []
var _t := 0.0
const TAIL := 14


## After `ev` was finished: rolls for a chain and starts it. Returns the light (null if none).
static func offer(f: FieldArea, ev: Dictionary) -> WaysideChain:
	if f.forced_chain == 0 or f.wayside_spares.is_empty() or not f.is_inside_tree():
		return null
	var rng := RandomNumberGenerator.new()   # its own: the field's rolls stay as they were
	rng.seed = hash([f.rng.seed, "chain", ev.cell])
	if f.forced_chain < 0 and rng.randf() >= Tuning.WAYSIDE_CHAIN_CHANCE:
		return null
	if is_instance_valid(f.chain) and not f.chain.arrived:
		return null   # one light at a time
	var got := pick(f, ev.at)
	if got.is_empty():
		return null
	f.wayside_spares.erase(got.spare)
	var c := WaysideChain.new()
	c.path = got.path
	f.add_child(c)
	c.way = Wayside.stand(f, got.spare, true)
	c._begin()
	if is_instance_valid(f.chain):
		f.chain.queue_free()
	f.chain = c
	return c


## The nearest place kept ready that the map hasn't uncovered and that can be walked to from `from`: {spare, path} or {}.
static func pick(f: FieldArea, from: Vector3) -> Dictionary:
	var near: Array = f.wayside_spares.filter(func(s):
		var d := Wayside.flat(from, s.layout.points[0])
		return d >= Tuning.WAYSIDE_CHAIN_REACH.x and d <= Tuning.WAYSIDE_CHAIN_REACH.y and hidden(f, s.layout.points))
	near.sort_custom(func(a, b): return Wayside.flat(from, a.layout.points[0]) < Wayside.flat(from, b.layout.points[0]))
	for s in near.slice(0, 3):
		var to: Vector3 = s.layout.points[0]
		var way_there := f.nav_path(from, to)
		if way_there.size() < 2:
			continue   # no way on foot (a siege's gate, another isle)
		var line: Array = [Vector3(from.x, 0, from.z)]
		line.append_array(way_there)
		if walk_of(line) <= Tuning.WAYSIDE_CHAIN_WALK:
			return {"spare": s, "path": line}
	return {}


static func hidden(f: FieldArea, pts: Array) -> bool:
	return not f.explored.is_valid() or not pts.any(func(p): return f.explored.call(p))


static func walk_of(line: Array) -> float:
	var d := 0.0
	for i in line.size() - 1:
		d += Wayside.flat(line[i], line[i + 1])
	return d


func _begin() -> void:
	length = walk_of(path)
	_orb = Node3D.new()
	add_child(_orb)
	var s := SphereMesh.new()
	s.radius = 0.24
	s.height = 0.48
	s.radial_segments = 10
	s.rings = 5
	var m := MeshInstance3D.new()
	m.mesh = s
	m.material_override = EnvMaterials.flat(Color(0.8, 0.95, 1.0), Wayside.BLUE, 2.4, 0.3)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.add_child(m)
	EventStage.light(_orb, Wayside.BLUE, 1.8, 6.0, 0.0)
	var bead := SphereMesh.new()
	bead.radius = 0.2
	bead.height = 0.4
	bead.radial_segments = 6
	bead.rings = 3
	_tail = MultiMesh.new()
	_tail.transform_format = MultiMesh.TRANSFORM_3D
	_tail.mesh = bead
	_tail.instance_count = TAIL
	var t := MultiMeshInstance3D.new()
	t.multimesh = _tail
	t.material_override = RewardFx._additive(Color(Wayside.BLUE, 0.4))
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(t)
	_orb.position = _here()
	for i in TAIL:
		_trail.append(_orb.position)
	_draw_tail()
	RewardFx.burst(self, _orb.global_position, Wayside.BLUE, 22, 4.0, 0.7)
	Sfx.play("aurora_chime", _orb.global_position, -4.0, 1.3)


## The point `d` m along the path.
func at_run(d: float) -> Vector3:
	var left := d
	for i in path.size() - 1:
		var leg := Wayside.flat(path[i], path[i + 1])
		if left <= leg and leg > 0.01:
			return (path[i] as Vector3).lerp(path[i + 1], left / leg)
		left -= leg
	return path[-1]


func _here() -> Vector3:
	return at_run(run) + Vector3(0, 1.5 + sin(_t * 3.0) * 0.18, 0)


func tick(delta: float, bodies: Array) -> void:
	if arrived:
		return
	_t += delta
	var near := INF
	for b in bodies:
		near = minf(near, Wayside.flat(Wayside.where(b), at_run(run)))
	# It leads: off at once, then never more than a few metres out of reach, until it has waited long enough.
	if near <= Tuning.WAYSIDE_CHAIN_AHEAD or waited >= Tuning.WAYSIDE_CHAIN_PATIENCE:
		run = minf(run + Tuning.WAYSIDE_CHAIN_PACE * delta, length)
		if near <= Tuning.WAYSIDE_CHAIN_AHEAD:
			waited = 0.0
	else:
		waited += delta
	var to := _here()
	_orb.position = _orb.position.lerp(to, MoveFeel.smooth(9.0, delta))
	_trail.push_front(_orb.position)
	_trail.resize(TAIL)
	_draw_tail()
	if run >= length:
		_arrive()


func _draw_tail() -> void:
	for i in TAIL:
		var k := 1.0 - float(i) / TAIL
		_tail.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(k, 0.05)), _trail[i]))


## It goes into the ground at the wayside's start, which answers.
func _arrive() -> void:
	arrived = true
	_orb.visible = false
	var at: Vector3 = path[-1]
	EventStage.payoff(self, at, Wayside.BLUE, 0)
	for i in TAIL:
		_tail.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), at))
