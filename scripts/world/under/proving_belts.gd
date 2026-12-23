class_name ProvingBelts
extends Node3D
## The Proving Belts (step 438, docs/PLAN-knellborn.md): a beam to be led to a glass eye over three prisms that never stand still, because each rides
## to and fro on its own belt. A belt's brake lets it run on to the next marked station (lit while it is coming) and holds it there; a blow or a hand
## turns the prism. Only a prism that stands still bends the light. The beam lies low: it shows a red line first, then burns, and it can be jumped.
## Hold it on the eye for a second. Any path of light that gets there counts; a belt stopped at the wrong mark is let go and tried again.
## It sleeps until the room's fight is won. Local space: the room's middle; the way through runs along z = 0. Directions as PrismRelay's: N E S W.

signal said(text: String)
signal solved
signal hurt(player: PlayerController, amount: float)

const STEP := 3.0                       # between two stations
const SPEED := FloorHazard.CONVEYOR_SPEED
const WARN := 0.8                       # red line first
const HALF := Vector2(17.5, 12.5)
const BEAM_Y := 0.45
const JUMP_Y := 0.5                     # feet above this clear it
const BEAM_R := 0.5
const HOLD := 1.0
const AGAIN := 1.5
const LANE := 1.9

var mode: Enums.Mode = Enums.Mode.NORMAL
var board: Dictionary                   # compose()
var facing: Array[int] = [0, 0, 0]
var along: Array[float] = [0.0, 0.0, 0.0]    # metres along each belt from its first station
var way: Array[int] = [1, 1, 1]
var braking: Array[bool] = [false, false, false]
var prisms: Array[BeltPrism] = []
var brakes: Array[BeltBrake] = []
var belts: Array[FloorHazard] = []
var awake := false
var done := false
var beams := {}                         # key -> {a, b, t (seconds shown), node}
var on_eye := 0.0
var _hit_cd := {}
var _marks: Array = []                  # per belt: its station plates
var _eye: MeshInstance3D


## Where the emitter, the belts and the eye are this time:
## {emitter, target, belts: [{from, dir, stations}], stop: [station of the answer], face: [facing of the answer], facing: [at the start]}
static func compose(rng: RandomNumberGenerator) -> Dictionary:
	var row: float = [-6.0, -3.0, 3.0, 6.0][rng.randi() % 4]      # never the way through (z 0)
	var a: float = [-10.0, -7.0][rng.randi() % 2]
	var b: float = [-9.0, 9.0][rng.randi() % 2]
	var c: float = [5.0, 8.0, 11.0][rng.randi() % 3]
	var up := b < 0.0
	return {
		"emitter": Vector3(-16.4, 0, row),
		"target": Vector3(c, 0, -signf(b) * 11.2),
		"belts": [{"from": Vector3(a, 0, -6.0), "dir": Vector3(0, 0, 1), "stations": 5},
			{"from": Vector3(-13.0, 0, b), "dir": Vector3(1, 0, 0), "stations": 5},
			{"from": Vector3(c, 0, -9.0), "dir": Vector3(0, 0, 1), "stations": 7}],
		"stop": [roundi((row + 6.0) / STEP), roundi((a + 13.0) / STEP), roundi((b + 9.0) / STEP)],
		"face": [0 if up else 2, 1, 2 if up else 0],
		"facing": [2 if up else 0, 3, rng.randi_range(0, 1) * 2 + 1],   # none of them right at the start
	}


func _ready() -> void:
	facing.assign(board.facing)
	for i in 3:
		var b: Dictionary = board.belts[i]
		along[i] = STEP * [2.0, 1.0, 3.0][i]
		var length: float = (b.stations - 1) * STEP + 2.2
		var belt := FloorHazard.make(FloorHazard.Kind.CONVEYOR, b.from + b.dir * (b.stations - 1) * STEP * 0.5,
			Vector2(length, LANE) if b.dir.x > 0.5 else Vector2(LANE, length), 0.0, mode)
		belt.heading = 0.0 if b.dir.x > 0.5 else PI * 0.5
		add_child(belt)
		belt.set_active(false)
		belts.append(belt)
		_build_bed(i, length)
		var p := BeltPrism.new()
		p.hall = self
		p.index = i
		p.enabled = false
		p.position = spot(i)
		add_child(p)
		prisms.append(p)
		var k := BeltBrake.new()
		k.hall = self
		k.index = i
		k.enabled = false
		k.position = brake_at(i)
		add_child(k)
		brakes.append(k)
	_build_ends()


## The iron bed of a belt, and a mark beside each station.
func _build_bed(i: int, length: float) -> void:
	var b: Dictionary = board.belts[i]
	var side: Vector3 = Vector3(b.dir.z, 0, b.dir.x)
	var mid: Vector3 = b.from + b.dir * (b.stations - 1) * STEP * 0.5
	for s in [-1.0, 1.0]:
		BellKit.box(self, Vector3(length, 0.14, 0.2) if b.dir.x > 0.5 else Vector3(0.2, 0.14, length), StrikeKit.iron(1.2), mid + side * s * (LANE * 0.5 + 0.02) + Vector3(0, 0.05, 0))
	var marks := []
	for k in b.stations:
		var at: Vector3 = b.from + b.dir * k * STEP
		var pair := []
		for s in [-1.0, 1.0]:
			pair.append(BellKit.part(self, StrikeKit.drum(0.26, 0.26, 0.07, 12), StrikeKit.brass(), at + side * s * (LANE * 0.5 + 0.42) + Vector3(0, 0.03, 0)))
		marks.append(pair)
	_marks.append(marks)


func _build_ends() -> void:
	var e: Vector3 = board.emitter
	BellKit.box(self, Vector3(1.5, 0.5, 1.5), StrikeKit.iron(), e + Vector3(-0.2, 0.25, 0))
	BellKit.part(self, StrikeKit.drum(0.42, 0.42, 1.3, 16), StrikeKit.brass(), e + Vector3(-0.1, 0.72, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	BellKit.part(self, StrikeKit.drum(0.3, 0.36, 0.2, 16), StrikeKit.lamp(Color(1.0, 0.5, 0.35), 2.4), e + Vector3(0.6, 0.72, 0), Vector3.ONE, Vector3(0, 0, PI * 0.5))
	StrikeKit.sign_text(self, "Lamp", 2.0).position = e + Vector3(0, 2.0, 0)
	var t: Vector3 = board.target
	BellKit.box(self, Vector3(1.9, 0.4, 1.0), StrikeKit.iron(), t + Vector3(0, 0.2, 0))
	BellKit.part(self, StrikeKit.drum(0.75, 0.75, 0.3, 24), StrikeKit.brass(), t + Vector3(0, 1.05, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	_eye = BellKit.part(self, StrikeKit.drum(0.58, 0.58, 0.4, 24), EnvMaterials.flat(Color(0.12, 0.14, 0.16), Color.BLACK, 0.0, 0.15), t + Vector3(0, 1.05, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	StrikeKit.sign_text(self, "Eye", 2.4).position = t + Vector3(0, 2.4, 0)


## A brake stands at the end of its belt nearest the way through, clear of the lane.
func brake_at(i: int) -> Vector3:
	var b: Dictionary = board.belts[i]
	if i == 1:
		return b.from + Vector3((b.stations - 1) * STEP + 2.6, 0, 0)
	return Vector3(b.from.x + 2.4, 0, 1.6)


func spot(i: int) -> Vector3:
	var b: Dictionary = board.belts[i]
	return b.from + b.dir * along[i]


func held(i: int) -> bool:
	return braking[i] and absf(along[i] - station(i) * STEP) < 0.001


func station(i: int) -> int:
	return roundi(along[i] / STEP)


## The mark this belt would stop at if it were braked now.
func next_station(i: int) -> int:
	var last: int = board.belts[i].stations - 1
	var at := along[i] / STEP
	var n := ceili(at - 0.02) if way[i] > 0 else floori(at + 0.02)
	return clampi(n, 0, last)


func wake() -> void:
	awake = true
	for i in 3:
		prisms[i].enabled = true
		brakes[i].enabled = true
		belts[i].set_active(true)
	said.emit("The belts start up. Brake each prism at the right mark and turn it, until the light reaches the eye. It burns: jump it.")


func brake(i: int) -> void:
	if not awake or done:
		return
	braking[i] = not braking[i]
	if not braking[i]:
		belts[i].set_active(true)
	if is_inside_tree():
		Sfx.play("valve_turn", brakes[i].global_position, -3.0, 0.8)


func turn(i: int) -> void:
	facing[i] = (facing[i] + 1) % 4


## The light now: only prisms that stand still bend it.
func trace() -> Dictionary:
	var at := []
	var face := []
	for i in 3:
		if held(i):
			at.append(spot(i))
			face.append(facing[i])
	var r := PrismRelay.trace(board.emitter, 1, at, face, board.target)
	for s in r.segments:   # as far as the wall
		s[1] = Vector3(clampf(s[1].x, -HALF.x, HALF.x), 0, clampf(s[1].z, -HALF.y, HALF.y))
	return r


func _physics_process(delta: float) -> void:
	if awake:
		advance(delta, get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead()))


func advance(delta: float, who: Array) -> void:
	if not awake:
		return
	if not done:
		for i in 3:
			_ride(i, delta)
	var r := trace()
	_show(r.segments, delta)
	if done:
		return
	_burn(delta, who)
	var lit: bool = r.hit and beams.values().all(func(b): return b.t >= WARN)
	on_eye = on_eye + delta if lit else 0.0
	if on_eye >= HOLD:
		_finish()


func _ride(i: int, delta: float) -> void:
	if held(i):
		if belts[i].active:
			belts[i].set_active(false)
			if is_inside_tree():
				Sfx.play("plate_step", prisms[i].global_position, 0.0, 0.9)
		return
	var goal := next_station(i)
	var last: float = (board.belts[i].stations - 1) * STEP
	if braking[i]:
		along[i] = move_toward(along[i], goal * STEP, SPEED * delta)
	else:
		along[i] += way[i] * SPEED * delta
		if along[i] >= last or along[i] <= 0.0:
			along[i] = clampf(along[i], 0.0, last)
			way[i] = -1 if along[i] > 0.0 else 1
			belts[i].reverse_conveyor()
	if prisms.size() > i:
		prisms[i].position = spot(i)
		for k in _marks[i].size():
			for m in _marks[i][k]:
				m.material_override = StrikeKit.live() if k == (station(i) if held(i) else next_station(i)) else StrikeKit.brass()


static func beam_key(a: Vector3, b: Vector3) -> String:
	return "%d %d %d %d" % [roundi(a.x), roundi(a.z), roundi(b.x), roundi(b.z)]


## Beams that are still there grow older (red line, then live); gone ones go out; new ones begin with their warning.
func _show(segments: Array, delta: float) -> void:
	var now := {}
	for s in segments:
		var key := beam_key(s[0], s[1])
		if (s[0] as Vector3).distance_to(s[1]) < 0.3:
			continue
		now[key] = beams.get(key, {"a": s[0], "b": s[1], "t": 0.0, "node": null})
	for key in beams:
		if not now.has(key) and is_instance_valid(beams[key].node):
			beams[key].node.queue_free()
	beams = now
	for b in beams.values():
		var was: float = b.t
		b.t += delta
		if not is_inside_tree():
			continue
		if b.node == null:
			b.node = _beam_node(b.a, b.b)
			AttackTelegraph.line(b.node, to_global(b.a), b.b - b.a, b.a.distance_to(b.b), BEAM_R * 2.0, WARN)
		if was < WARN and b.t >= WARN:
			b.node.get_child(0).visible = true
			Sfx.play("prism_beam", to_global((b.a + b.b) * 0.5), -8.0)


func _beam_node(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var up := Vector3(0, BEAM_Y, 0)
	var rod := StrikeKit.hot_beam(n, a + up, b + up, BEAM_R * 2.0)
	rod.visible = false
	return n


func _local(p: Node3D) -> Vector3:
	return to_local(p.global_position) if is_inside_tree() else p.position


## Whether a foot at `at` (local) stands in a live beam.
func burns(at: Vector3) -> bool:
	if at.y > JUMP_Y:
		return false
	var q := Vector2(at.x, at.z)
	for b in beams.values():
		if b.t >= WARN and q.distance_to(Geometry2D.get_closest_point_to_segment(q, Vector2(b.a.x, b.a.z), Vector2(b.b.x, b.b.z))) < BEAM_R:
			return true
	return false


func _burn(delta: float, who: Array) -> void:
	for p in who:
		var id: int = p.get_instance_id()
		_hit_cd[id] = maxf(float(_hit_cd.get(id, 0.0)) - delta, 0.0)
		if _hit_cd[id] > 0.0 or not burns(_local(p)):
			continue
		_hit_cd[id] = AGAIN
		var dmg := StrikeKit.hurt(p, Tuning.KB_PROVING_BEAM, Enums.Element.FIRE, mode)
		p.apply_status(Enums.Status.BURN, dmg)
		if is_inside_tree():
			Sfx.play("shock_zap", p.global_position, -2.0, 1.2)
		hurt.emit(p, dmg)


func _finish() -> void:
	done = true
	for i in 3:
		prisms[i].enabled = false
		brakes[i].enabled = false
	_eye.material_override = StrikeKit.live()
	if is_inside_tree():
		for b in beams.values():   # the light is let through: safe now, so blue
			if is_instance_valid(b.node):
				b.node.get_child(0).visible = false
				var up := Vector3(0, BEAM_Y, 0)
				BellKit.rod(b.node, b.a + up, b.b + up, 0.07, StrikeKit.live()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Sfx.play("plate_solved", global_position, 1.0)
		WaveRing.pulse(self, to_global(board.target), 0.6, 8.0, 1.0, StrikeKit.CURRENT, 0.4)
	solved.emit()
