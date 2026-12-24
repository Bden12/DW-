class_name HoardRunner
extends Node3D
## Step 513: the runaway hoard, which replaced the fallen satchel's three dotted trails. A chest lies half
## buried; come close and whatever is under it drags it off through the ground. A mound of earth races
## about, stops, and the chest shows for a moment: hit it before it dives. Three hits and it lets go.
##   1st catch  one mound, the chest riding on it
##   2nd catch  two mounds cross paths; only the true one spills gold as it runs
##   3rd catch  three mounds
## A wrong mound is a digger's burrow (`decoy`: the owner lets something out). Each hit spills coins
## (`spilled`), so even one that gets away after MAX_RUNS has paid something. Used in the fields and in the
## dungeons; `tick` takes the delta and where the players stand, so tests step it without a scene.

signal woke
signal spilled(left: int, at: Vector3)
signal decoy(at: Vector3)
signal caught(at: Vector3)
signal escaped

enum Phase { BAIT, RUN, PEEK, CAUGHT, GONE }

const HITS := 3
const WAKE := 3.4
const MOUNDS := [1, 2, 3]
const RUN_TIME := [1.5, 2.1, 2.7]
const PEEK_TIME := [3.4, 3.1, 2.8]
const MAX_RUNS := 9
const MOUND_R := 0.85

var ring := 5.0
var earth := EventStage.EARTH   # what it digs through
var phase := Phase.BAIT
var grabs := 0
var runs := 0
## Where a mound may come up (world position -> bool); left empty, anywhere on the ring.
var open_at := Callable()
var rng := RandomNumberGenerator.new()
## {"node", "from", "mid", "to", "real", "gone"} per mound of this run.
var mounds: Array[Dictionary] = []
var _t := 0.0
var _puff := 0.0
var _bait: Node3D
var _at := Vector3.ZERO        # where the true mound last was (local)
var _halo: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_bait = Node3D.new()
	add_child(_bait)
	EventStage.mound(_bait, 1.05, earth)
	_ride(_bait, 0.36)
	for i in 5:   # coins shaken loose already: the lure
		var a := i * 2.4
		_coin(_bait, Vector3(cos(a), 0.03, sin(a)) * (1.2 + 0.22 * i))
	_halo = EventStage.beacon(self, Vector3.ZERO, EventStage.GOLD, 7.0)


## The chest as it rides: tipped, sunk to the lid.
func _ride(parent: Node3D, up: float) -> Node3D:
	var c := Node3D.new()
	c.name = "Ride"
	Chest.build_look(c)
	c.position.y = up
	c.rotation = Vector3(0.16, 0.5, -0.2)
	c.scale = Vector3.ONE * 0.92
	parent.add_child(c)
	return c


static func _coin(parent: Node3D, at: Vector3) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.11
	c.bottom_radius = 0.11
	c.height = 0.035
	c.radial_segments = 10
	m.mesh = c
	m.material_override = EnvMaterials.flat(EventStage.GOLD, EventStage.GOLD, 0.7, 0.3, 0.8)
	m.position = at
	m.rotation = Vector3(at.x, 0, at.z) * 0.25
	parent.add_child(m)


func is_over() -> bool:
	return phase == Phase.CAUGHT or phase == Phase.GONE


## Which mound carries the chest now (null between runs).
func true_mound() -> StrikeProp:
	for m in mounds:
		if m.real:
			return m.node
	return null


func wake() -> void:
	if phase != Phase.BAIT:
		return
	_bait.queue_free()
	_bait = null
	if _halo:
		_halo.queue_free()
		_halo = null
	if is_inside_tree():
		EventStage.thud(self, Vector3.ZERO, 1.6)
		Sfx.play("burrow_rumble", global_position, 0.0)
	woke.emit()
	_run()


func tick(delta: float, players: Array[Vector3]) -> void:
	if is_over():
		return
	if phase == Phase.BAIT:
		var here := WorldPos.of(self)
		for p in players:
			if EventStage.flat(p, here) <= WAKE:
				wake()
				return
		return
	_t += delta
	var i := mini(grabs, HITS - 1)
	if phase == Phase.RUN:
		var k := clampf(_t / RUN_TIME[i], 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		_puff += delta
		var puff := _puff >= 0.11
		if puff:
			_puff = 0.0
		for m in mounds:
			var a: Vector3 = (m.from as Vector3).lerp(m.mid, e)
			var b: Vector3 = (m.mid as Vector3).lerp(m.to, e)
			var at := a.lerp(b, e)
			var node: StrikeProp = m.node
			node.position = at + Vector3(0, -0.28 + 0.06 * sin(_t * 30.0), 0)
			if puff and is_inside_tree():
				EventStage.dust(self, at, 0.8)
				if m.real:
					RewardFx.burst(self, to_global(at + Vector3(0, 0.3, 0)), EventStage.GOLD, 5, 2.4, 0.6)
		if k >= 1.0:
			_peek()
	elif phase == Phase.PEEK:
		var left: float = PEEK_TIME[i] - _t
		for m in mounds:
			if m.gone:
				continue
			var node: StrikeProp = m.node
			# Up with a jolt, then trembling harder as the moment runs out.
			node.position.y = lerpf(-0.28, 0.0, clampf(_t / 0.18, 0.0, 1.0)) - 0.5 * clampf(1.0 - left / 0.25, 0.0, 1.0)
			node.rotation.x = 0.03 * sin(_t * 26.0) * (1.6 if left < 0.9 else 0.6)
			if m.ring:
				EventStage.warn_to(m.ring, 1.0 - left / PEEK_TIME[i])
			if m.real:
				_at = Vector3(m.to.x, 0, m.to.z)
		if left <= 0.0:
			if runs >= MAX_RUNS:
				_finish(false)
			else:
				_run()


## Down again and off: this run's mounds cross the middle to fresh places on the ring.
func _run() -> void:
	_clear()
	runs += 1
	_t = 0.0
	phase = Phase.RUN
	var n: int = MOUNDS[mini(grabs, HITS - 1)]
	var turn := rng.randf() * TAU
	var real := rng.randi() % n
	for i in n:
		var to := _spot(turn + TAU * i / n)
		var node := StrikeProp.make(self, _at, 1, MOUND_R + 0.15, "impact_earth")
		node.height = 1.2
		node.note = "caught!" if i == real else "a burrow!"
		node.break_sound = "urn_smash" if i == real else "burrow_burst"
		node.live = false
		EventStage.mound(node, MOUND_R, earth)
		if i == real and n == 1:
			_ride(node, 0.32)
		var side := Vector3(-to.z, 0, to.x).normalized() * rng.randf_range(-3.0, 3.0)
		mounds.append({"node": node, "from": _at, "mid": side, "to": to, "real": i == real, "gone": false, "ring": null})
		node.broken.connect(_hit.bind(mounds.back()))
	if is_inside_tree():
		Sfx.play("burrow_rumble", to_global(_at), -3.0, 1.1 + 0.12 * grabs)


func _spot(a: float) -> Vector3:
	for k in 12:
		var at := Vector3(cos(a + k * 0.5), 0, sin(a + k * 0.5)) * ring * (1.0 if k < 6 else 0.6)
		if not open_at.is_valid() or open_at.call(WorldPos.of(self) + at):
			return at
	return Vector3(cos(a), 0, sin(a)) * 2.0


func _peek() -> void:
	phase = Phase.PEEK
	_t = 0.0
	for m in mounds:
		m.node.live = true
		m["ring"] = EventStage.safe_ring(self, m.to, MOUND_R + 0.7, EventStage.GOLD)
		if is_inside_tree():
			EventStage.dust(self, m.to, 1.1)
	if is_inside_tree():
		Sfx.play("mud_surge", to_global(_at), -5.0)


func _hit(m: Dictionary) -> void:
	if phase != Phase.PEEK or m.gone:
		return
	m.gone = true
	var at: Vector3 = WorldPos.of(self) + (m.to as Vector3)
	if is_inside_tree():
		EventStage.thud(self, m.to, 1.5)
	if not m.real:
		(m.node as Node3D).visible = false
		if m.ring:
			m.ring.visible = false
		decoy.emit(at)
		return
	grabs += 1
	_at = m.to
	if is_inside_tree():
		RewardFx.burst(self, at + Vector3(0, 0.6, 0), EventStage.GOLD, 30, 5.5, 0.9)
	spilled.emit(HITS - grabs, at)
	if grabs >= HITS:
		_finish(true)
	else:
		_run()


func _finish(won: bool) -> void:
	phase = Phase.CAUGHT if won else Phase.GONE
	var at := WorldPos.of(self) + _at
	_clear()
	if won:
		caught.emit(at)
	else:
		if is_inside_tree():
			Sfx.play("burrow_rumble", at, -4.0, 0.8)
		escaped.emit()


func _clear() -> void:
	for m in mounds:
		m.node.live = false
		m.node.queue_free()
		if m.ring:
			m.ring.queue_free()
	mounds.clear()
