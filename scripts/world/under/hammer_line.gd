class_name HammerLine
extends Node3D
## The Hammer Line (step 438, docs/PLAN-knellborn.md): seventy metres of drop hammers in two lanes, all struck off one beat. Under each hammer lies a
## bed plate that fills red before the head comes down; between them, iron you can stand on. Three stretches: columns by turns, slow; a wave that runs
## through both lanes, one lane behind the other; and both lanes together, quick. A blow takes a share of max HP and throws you back to the last safe
## plate. Ringing the chime at the far end stops it for good. The beat never changes, so it is learnt by watching.
## Local space: u runs along -x from the east door (0) to the west one (LENGTH); lane 0 lies north (z -2.5), lane 1 south.

signal struck(col: int, lane: int)
signal hurt(player: PlayerController, amount: float)

const LENGTH := 70.0
const PITCH := 6.0
const BED := Vector2(4.2, 4.6)            # along, across
const LANES := [-2.5, 2.5]
const BEAT := 0.8
const WARN := 0.7
const DOWN := 0.35
const FALL := 0.16
const HIGH := 6.5
## Each stretch: its columns' u, the beats between a hammer's blows, and how many beats later each next column and the other lane strike.
const STRETCHES := [
	{"cols": [8.0, 14.0, 20.0], "period": 4, "col": 2, "lane": 0},
	{"cols": [31.0, 37.0, 43.0], "period": 3, "col": 1, "lane": 1},
	{"cols": [54.0, 60.0, 66.0], "period": 2, "col": 1, "lane": 0},
]
const THROW_TIME := 0.55
const EARSHOT := 16.0

var mode: Enums.Mode = Enums.Mode.NORMAL
var stopped := false
var blows := 0
var clock := 0.0
var presses: Array = []                   # {u, lane, period, at (beats), head, bed}


func _init() -> void:
	for s in STRETCHES:
		for i in s.cols.size():
			for lane in 2:
				presses.append({"u": s.cols[i], "col": presses.size() / 2, "lane": lane, "period": s.period * BEAT, "at": fposmod(s.col * i + s.lane * lane, s.period) * BEAT})


static func at_u(u: float, lane: int) -> Vector3:
	return Vector3(LENGTH * 0.5 - u, 0, LANES[lane])


static func u_of(p: Vector3) -> float:
	return LENGTH * 0.5 - p.x


## Seconds until this hammer strikes next (0 at the blow).
func until(pr: Dictionary, t: float) -> float:
	return fposmod(pr.at - t, pr.period)


## Whether the hammer over (u, lane) leaves whoever is under it alone from `t` for `secs`.
func clear_for(u: float, lane: int, t: float, secs: float) -> bool:
	for pr in presses:
		if pr.lane == lane and absf(pr.u - u) < 0.1:
			return stopped or until(pr, t) > secs
	return true


## The last safe plate before a column.
static func back_of(u: float) -> float:
	return u - PITCH * 0.5 if u in [14.0, 20.0, 37.0, 43.0, 60.0, 66.0] else u - PITCH * 0.5 - 0.6


func _ready() -> void:
	for pr in presses:
		var at := at_u(pr.u, pr.lane)
		BellKit.box(self, Vector3(BED.x + 0.3, 0.08, BED.y + 0.2), StrikeKit.iron(0.75), at + Vector3(0, 0.0, 0))
		var plate := StandardMaterial3D.new()
		plate.albedo_color = Color(0.2, 0.2, 0.21)
		plate.roughness = 0.6
		plate.emission_enabled = true
		plate.emission = SignalPalette.map_signal(AttackTelegraph.DANGER)
		plate.emission_energy_multiplier = 0.0
		pr.bed = plate
		BellKit.box(self, Vector3(BED.x, 0.1, BED.y), plate, at + Vector3(0, 0.01, 0))
		for x in [-1.0, 1.0]:
			for z in [-1.0, 1.0]:
				StrikeKit.rivets(self, at + Vector3(x * (BED.x * 0.5 - 0.22), 0.07, z * (BED.y * 0.5 - 0.22)), Vector3.ZERO, 1, 0.09)
		var head := Node3D.new()
		head.position = at + Vector3(0, HIGH, 0)
		add_child(head)
		pr.parts = [BellKit.box(head, Vector3(BED.x - 0.3, 1.1, BED.y - 0.3), StrikeKit.iron(1.5), Vector3(0, 0.62, 0)),
			BellKit.box(head, Vector3(BED.x - 0.1, 0.22, BED.y - 0.1), StrikeKit.steel(), Vector3(0, 0.12, 0)),
			BellKit.part(head, StrikeKit.drum(0.85, 0.7, 0.9, 16), StrikeKit.iron(1.1), Vector3(0, 1.6, 0)),
			BellKit.part(head, StrikeKit.drum(0.34, 0.34, 3.4, 12), StrikeKit.steel(), Vector3(0, 3.6, 0))]
		pr.head = head
	for col in presses.size() / 2:   # a guide column on the wall behind each pair: where the heads hang
		var u: float = presses[col * 2].u
		for x in [-2.2, 2.2]:
			BellKit.box(self, Vector3(0.36, 5.2, 0.4), StrikeKit.iron(1.2), Vector3(LENGTH * 0.5 - u + x, 2.6, -5.0))
		BellKit.box(self, Vector3(4.8, 0.7, 0.5), StrikeKit.iron(1.4), Vector3(LENGTH * 0.5 - u, 5.0, -5.0))
		StrikeKit.gauge(self, Vector3(LENGTH * 0.5 - u, 5.0, -4.7), 0.34, 0.0, 0.3 + 0.07 * col)
	_pose(0.0)


## The chime is rung: the line stands still, heads up.
func stop() -> void:
	stopped = true
	for pr in presses:
		if pr.has("bed"):
			pr.bed.emission_energy_multiplier = 0.0
	_pose(0.0)


func _physics_process(delta: float) -> void:
	if not stopped:
		advance(delta, get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead()))


func _process(_delta: float) -> void:
	if not stopped:
		_pose(clock)


## How high a head hangs (0 on its bed) and how much of it shows, by the time to its next blow.
static func head_at(to_go: float, period: float) -> Vector2:
	var since := period - to_go
	if since < DOWN:
		return Vector2(0.0, 1.0)
	if since < DOWN + 0.5:
		var k := (since - DOWN) / 0.5
		return Vector2(HIGH * k * k, 1.0 - k)
	if to_go < FALL:
		var k := to_go / FALL
		return Vector2(HIGH * 0.6 * k, 1.0 - 0.6 * k)
	return Vector2(HIGH, 0.0)


func _pose(t: float) -> void:
	for pr in presses:
		if not pr.has("head"):
			continue
		var h := Vector2(HIGH, 0.0) if stopped else head_at(until(pr, t), pr.period)
		pr.head.position.y = h.x + 0.06
		pr.head.visible = h.y > 0.02
		for m in pr.parts:   # it comes down out of the dark and goes back into it, so it never hides you
			m.transparency = 1.0 - h.y
		var to_go := until(pr, t)
		pr.bed.emission_energy_multiplier = 0.0 if stopped or to_go > WARN else lerpf(1.1, 0.15, to_go / WARN)


func advance(delta: float, who: Array) -> void:
	if stopped:
		return
	var was := clock
	clock += delta
	for pr in presses:
		# Struck inside this step: its next blow was at most `delta` away.
		if until(pr, was) <= delta and until(pr, was) > 0.0 or (was == 0.0 and pr.at == 0.0):
			_strike(pr, who)


func _strike(pr: Dictionary, who: Array) -> void:
	blows += 1
	struck.emit(pr.col, pr.lane)
	var at := at_u(pr.u, pr.lane)
	var heard := is_inside_tree() and who.any(func(p): return _local(p).distance_to(at) < EARSHOT)
	if heard:
		Sfx.play("impact_heavy", to_global(at), -7.0, 0.62)
		if pr.lane == 0 or STRETCHES[pr.col / 3].lane != 0:
			Sfx.play("bulwark_clank", to_global(at), -9.0, 0.55)
		ImpactFx.burst(self, to_global(at) + Vector3(0, 0.2, 0), Vector3.UP, StrikeKit.HOT, 6)
	for p in who:
		var l := _local(p)
		if not under(l, pr.u, pr.lane):
			continue
		var dmg := StrikeKit.hurt(p, Tuning.KB_DROP_HAMMER, Enums.Element.NEUTRAL, mode)
		_throw(p, l, back_of(pr.u))
		hurt.emit(p, dmg)


static func under(at: Vector3, u: float, lane: int) -> bool:
	return absf(u_of(at) - u) < BED.x * 0.5 and absf(at.z - LANES[lane]) < BED.y * 0.5 and at.y < 2.0


## Knocked back along the lane to the safe plate at `to_u`.
func _throw(p: PlayerController, from: Vector3, to_u: float) -> void:
	var v := Vector3((u_of(from) - to_u) / THROW_TIME, 0, 0)
	p.launch_arc(MoveFeel.launch_speed_for(1.2), global_transform.basis * v if is_inside_tree() else v, THROW_TIME)


func _local(p: Node3D) -> Vector3:
	return to_local(p.global_position) if is_inside_tree() else p.position
