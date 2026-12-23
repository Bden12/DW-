class_name ThreeRings
extends Node3D
## The Three Rings (step 445, docs/PLAN-knellborn.md): an orrery laid in the floor round a star-lamp. Each ring carries one lens, and three levers each
## turn two rings by a sixth. Stand all three lenses to the north and the lamp's light runs out over them to the gate. The light always shows how far it
## gets, so every pull answers at once. Low comets run round on the rings' tracks while it is unsolved: jump them, or wait, on the way from one lever to the
## next. Composed by pulling the levers from the solved state, so it can always be done, and never starts done. It sleeps until the room's fight is won.
## Local space: the lamp's foot. Notch 0 is north (-z), and a ring turns clockwise seen from above.

signal said(text: String)
signal solved
signal hurt(player: PlayerController, amount: float)

const RADII := [4.6, 7.9, 11.2]                  # inner, middle, outer
const NOTCHES := 6
const PULLS := [[2, 1], [1, 0], [0, 2]]          # the rings each lever turns
const LEVERS := [Vector3(-14.6, 0, -4.0), Vector3(14.6, 0, -4.0), Vector3(0, 0, 1.9)]
const LABELS := ["Outer and middle", "Middle and inner", "Inner and outer"]
const GATE_Z := -15.0
const TURN_TIME := 0.55
const COMET_SPEED := [3.2, -4.0, 4.6]            # m/s along each track; a sign is a direction
const COMET_R := 0.75
const COMET_HIGH := 0.6                          # feet over this are clear of it
const COMET_AGAIN := 1.2

var mode: Enums.Mode = Enums.Mode.NORMAL
var board: Dictionary                            # compose()
var levers: Array[RingLever] = []
var awake := false
var done := false
var pulls := 0
var comets := [0.6, 2.7, 4.6]                    # angles
var _cool := 0.0
var _nodes: Array[Node3D] = []
var _angle := [0.0, 0.0, 0.0]                    # drawn, radians
var _heads: Array[Node3D] = []
var _beam: Node3D
var _lit := -1
var _hit_cd := {}


## {turn: each ring's notch, answer: pulls of each lever that solve it}. Four to eight pulls away, whichever way they are counted.
static func compose(rng: RandomNumberGenerator) -> Dictionary:
	while true:
		var a := [rng.randi_range(0, 4), rng.randi_range(0, 4), rng.randi_range(0, 4)]
		var b := a.map(func(k): return (k + 3) % NOTCHES)      # the only other way there: three more of each
		var least := mini(a[0] + a[1] + a[2], b[0] + b[1] + b[2])
		if least < 4 or least > 8:
			continue
		var best: Array = a if a[0] + a[1] + a[2] == least else b
		var turn := [0, 0, 0]
		for l in 3:
			for r in PULLS[l]:
				turn[r] = posmod(turn[r] - best[l], NOTCHES)
		return {"turn": turn, "answer": best}
	return {}


static func is_solved(turn: Array) -> bool:
	return turn.all(func(t): return t == 0)


## How many lenses the light passes, from the lamp outwards.
static func reach(turn: Array) -> int:
	for r in RADII.size():
		if turn[r] != 0:
			return r
	return RADII.size()


static func at(r: float, angle: float) -> Vector3:
	return Vector3(sin(angle), 0, -cos(angle)) * r


static func tone(ring: int) -> Material:
	return [NadirKit.gold(1.15), NadirKit.silver(1.1), NadirKit.star(0.9)][ring]


func _ready() -> void:
	for r in RADII.size():
		_build_ring(r)
	BellKit.part(self, StrikeKit.drum(1.0, 0.8, 0.5, 20), NadirKit.stone(1.3), Vector3(0, 0.25, 0))
	BellKit.ring(self, 0.95, 0.06, NadirKit.gold(), Vector3(0, 0.45, 0))
	BellKit.part(self, StrikeKit.drum(0.16, 0.1, 0.7, 10), NadirKit.gold(), Vector3(0, 0.85, 0))
	BellKit.part(self, BarrowKit.ball(), NadirKit.star(2.6), Vector3(0, 1.45, 0), Vector3.ONE * 0.8)
	BellKit.ring(self, 0.62, 0.05, NadirKit.gold(), Vector3(0, 1.45, 0), Vector3(0.4, 0, 0.3))
	NadirKit.glow(self, Vector3(0, 2.2, 0), NadirKit.STARLIGHT, 1.4, 11.0)
	BellKit.box(self, Vector3(0.16, 0.03, -GATE_Z), NadirKit.silver(), Vector3(0, 0.012, GATE_Z * 0.5))   # where the light has to go
	for i in LEVERS.size():
		var l := RingLever.new()
		l.number = i
		l.tones = PULLS[i].map(func(r): return tone(r))
		l.label_text = LABELS[i]
		l.position = LEVERS[i]
		l.enabled = false
		add_child(l)
		l.used.connect(func(_p): pull(i))
		levers.append(l)
	_show_beam()


func _build_ring(r: int) -> void:
	var rad: float = RADII[r]
	for e in [-0.55, 0.55]:
		BellKit.ring(self, rad + e, 0.05, tone(r), Vector3(0, 0.02, 0)).scale.y = 0.5
	for k in NOTCHES:                              # where a lens can stand; north is marked
		var p := at(rad, TAU * k / NOTCHES)
		BellKit.part(self, StrikeKit.drum(0.5, 0.5, 0.04, 16), NadirKit.stone(2.4) if k > 0 else NadirKit.star(0.9), p + Vector3(0, 0.02, 0))
	var n := Node3D.new()
	_angle[r] = TAU * int(board.turn[r]) / NOTCHES
	n.rotation.y = -_angle[r]
	add_child(n)
	_nodes.append(n)
	var stand := Node3D.new()
	stand.position = Vector3(0, 0, -rad)
	stand.scale = Vector3.ONE * 1.4
	n.add_child(stand)
	BellKit.part(stand, StrikeKit.drum(0.5, 0.34, 0.3, 14), tone(r), Vector3(0, 0.15, 0))
	BellKit.rod(stand, Vector3(0, 0.2, 0), Vector3(0, 0.85, 0), 0.07, NadirKit.silver())
	BellKit.ring(stand, 0.62, 0.075, tone(r), Vector3(0, 1.45, 0), Vector3(PI * 0.5, 0, 0))
	BellKit.part(stand, StrikeKit.drum(0.56, 0.56, 0.06, 20), NadirKit.glass(1.2), Vector3(0, 1.45, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	var c := Node3D.new()
	add_child(c)
	c.visible = false
	_heads.append(c)
	ThreeRings.comet(c, rad, signf(COMET_SPEED[r]))


## A low comet on a circle of `rad`, for a node posed with `at(rad, a)` and rotation.y = -a: its tail behind it, the floor it is about to cross red ahead.
static func comet(c: Node3D, rad: float, way: float) -> void:
	var red := SignalPalette.map_signal(AttackTelegraph.DANGER)
	BellKit.part(c, BarrowKit.ball(), EnvMaterials.flat(Color(1.0, 0.8, 0.7), red, 1.6), Vector3(0, 0.34, 0), Vector3.ONE * 0.66)
	for k in 5:                                    # its tail, and the red floor it is about to cross
		BellKit.part(c, BarrowKit.ball(), EnvMaterials.flat(red, red, 0.9), at(rad, -0.52 * (k + 1) / rad * way) - at(rad, 0.0) + Vector3(0, 0.32, 0), Vector3.ONE * (0.46 - 0.075 * k))
		BellKit.part(c, StrikeKit.drum(0.34 - 0.04 * k, 0.34 - 0.04 * k, 0.02, 12), EnvMaterials.flat(red, red, 0.7), at(rad, 0.84 * (k + 2) / rad * way) - at(rad, 0.0) + Vector3(0, 0.05, 0))
	for m in c.get_children():
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func wake() -> void:
	awake = true
	for l in levers:
		l.enabled = true
	for h in _heads:
		h.visible = true
	said.emit("The star-lamp opens. Turn the three rings until every lens stands north of it. Each lever turns two.")
	_show_beam()


func pull(i: int) -> void:
	if not awake or done or _cool > 0.0:
		return
	_cool = TURN_TIME
	pulls += 1
	for r in PULLS[i]:
		board.turn[r] = (board.turn[r] + 1) % NOTCHES
	board.answer[i] = posmod(board.answer[i] - 1, NOTCHES)
	if is_inside_tree():
		Sfx.play("valve_turn", to_global(LEVERS[i]), -2.0, 0.7)
		Sfx.play("moon_chime", global_position, -6.0, 1.0 + 0.12 * reach(board.turn))


## Draws the light as far as it gets: to the first ring whose lens is somewhere else, or to the gate.
func _show_beam() -> void:
	var n := reach(board.turn) if awake else -1
	if n == _lit:
		return
	_lit = n
	if _beam != null:
		_beam.queue_free()
		_beam = null
	if n < 0:
		return
	_beam = Node3D.new()
	add_child(_beam)
	var to: float = -RADII[n] if n < RADII.size() else GATE_Z
	BellKit.rod(_beam, Vector3(0, 1.45, 0), Vector3(0, 1.45, to), 0.07, NadirKit.star(3.0))
	BellKit.box(_beam, Vector3(0.7, 0.02, -to), EnvMaterials.flat(NadirKit.STARLIGHT * 0.5, NadirKit.STARLIGHT, 0.6), Vector3(0, 0.03, to * 0.5))
	BellKit.part(_beam, BarrowKit.ball(), NadirKit.star(2.5), Vector3(0, 1.45, to), Vector3.ONE * 0.34)


func _physics_process(delta: float) -> void:
	if awake and not done:
		advance(delta, get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead()))


func _process(delta: float) -> void:
	for r in _nodes.size():
		_angle[r] = lerp_angle(_angle[r], TAU * int(board.turn[r]) / NOTCHES, MoveFeel.smooth(9.0, delta))
		_nodes[r].rotation.y = -_angle[r]
	if awake and not done:
		for r in _heads.size():
			_heads[r].position = at(RADII[r], comets[r])
			_heads[r].rotation.y = -comets[r]


func advance(delta: float, who: Array) -> void:
	if not awake or done:
		return
	if _cool > 0.0:
		_cool -= delta
		if _cool <= 0.0:
			_show_beam()
			if is_solved(board.turn):
				_finish()
				return
	for r in comets.size():
		comets[r] = fposmod(comets[r] + COMET_SPEED[r] / RADII[r] * delta, TAU)
	for id in _hit_cd.keys():
		_hit_cd[id] -= delta
		if _hit_cd[id] <= 0.0:
			_hit_cd.erase(id)
	for p in who:
		var l: Vector3 = to_local(p.global_position) if is_inside_tree() else p.position
		if l.y >= COMET_HIGH or _hit_cd.has(p.get_instance_id()):
			continue
		for r in comets.size():
			if Vector2(l.x, l.z).distance_to(Vector2(at(RADII[r], comets[r]).x, at(RADII[r], comets[r]).z)) > COMET_R:
				continue
			_hit_cd[p.get_instance_id()] = COMET_AGAIN
			var dmg := NadirKit.hurt(p, Tuning.KB_RING_COMET, Enums.Element.THUNDER, mode)
			if is_inside_tree():
				ImpactFx.burst(self, p.global_position + Vector3(0, 0.4, 0), Vector3.UP, NadirKit.LAMP, 12)
				Sfx.play("shock_zap", p.global_position, -5.0, 1.2)
			hurt.emit(p, dmg)
			break


func _finish() -> void:
	done = true
	for l in levers:
		l.enabled = false
	for h in _heads:
		h.visible = false
	if is_inside_tree():
		Sfx.play("bell_toll", global_position + Vector3(0, 1.5, GATE_Z), 1.0, 1.25)
		Sfx.play("plate_solved", global_position, 1.0)
		WaveRing.pulse(self, global_position, 0.6, 14.0, 1.2, NadirKit.STARLIGHT, 0.4)
	solved.emit()
