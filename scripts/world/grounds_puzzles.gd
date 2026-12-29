class_name GroundsPuzzles
extends Node
## The Aetherworks Grounds' relays, alarm and terminals (step 227, plan row R3-09; PLAN-region3 "The Aetherworks Grounds",
## "The alarm", "Knowledge pays", Puzzles). A child of `AetherworksField` built at the end of its `_populate` (`build`), so the
## field script itself stays small (R3-10 and R3-11 edit it after this):
##   three power relays (Gardens, Test Range, Reactor Yard), each with its guard pack; the Gardens' relay sits in a walled
##   pocket behind a PRISM RELAY, the Yard's behind BREAKER PANELS; starting one wakes that district's security (Sentries
##   deploy, its dormant lasers start);
##   the blast-door console (K), powered by the three lit relays (the Lockdown Siege, R3-10, opens the doors after it);
##   the alarm: tripwires across the Range road, an alarm box, pips and lockdown (LabAlarm) with a drop pod;
##   twelve lab terminals (`l`): studies, schematics and hints; and the optional Proving Range.
## Lit relays, the console and puzzle progress are kept per trip (never saved).

const RELAY_CELLS := [Vector2i(5, 24), Vector2i(38, 10), Vector2i(45, 37)]
const GUARD_CELLS := [Vector2i(8, 28), Vector2i(37, 14), Vector2i(42, 40)]
const DISTRICTS := ["the Specimen Gardens", "the Test Range", "the Reactor Yard"]
## The Sentry posts each relay wakes (cells), and the lasers it starts: [cell, heading (radians, 0 = +x, PI/2 = +z), length m].
const SECURITY := [
	{"posts": [Vector2i(7, 29), Vector2i(12, 21)], "lasers": [[Vector2i(13, 33), 0.0, 15.0]]},
	{"posts": [Vector2i(33, 13), Vector2i(35, 9)], "lasers": [[Vector2i(33, 16), 0.0, 10.0]]},
	{"posts": [Vector2i(44, 29), Vector2i(38, 24)], "lasers": [[Vector2i(44, 19), 0.0, 10.0]]},
]
## Tripwires across the Range's road (each a cell, a line along z through it) and the alarm box by relay 2.
const TRIPWIRES := [Vector2i(20, 12), Vector2i(26, 12), Vector2i(30, 12)]
const ALARM_BOX_AT := Vector2i(35, 11)
const PROVING_AT := Vector2i(28, 10)
const PROVING_RECIPE := "aw_crossfire"
const POD_WARN := 2.5
## The Gardens' relay: emitter, prism, receiver (cells); the prism starts facing north and needs two blows.
const PRISM := {"emitter": Vector2i(4, 20), "prism": Vector2i(11, 20), "receiver": Vector2i(11, 23), "facing": 0}
## The Yard's breakers: the combination that opens the pocket (A up, B up, C down; C starts up) and the fences' rules.
const BREAKER_AT := Vector2i(46, 34)
const BREAKER_RULES := {&"r3_door": {"on": [0, 1], "off": [2]}, &"r3_decoy": {"on": [2], "off": [0]}}
const WALL_H := 3.0

## Lab terminals by cell. kind "study" / "schematic" / "hint" (LabTerminal.apply).
const TERMINALS := {
	Vector2i(20, 45): {"kind": "study", "target": "Sentry", "text": "Lab log 12: the sentries never sleep; we left them the last order and no one to give another. Their backs are soft."},
	Vector2i(31, 47): {"kind": "schematic", "target": "insulated_coat", "text": "Cargo manifest: striker's coats, laser-lined. The pattern is still on file."},
	Vector2i(8, 32): {"kind": "study", "target": "Voltoad", "text": "Specimen sheet 4: toads charged to stun, then released 'for observation'. Fire runs them off their feet."},
	Vector2i(8, 21): {"kind": "schematic", "target": "insulated_plate", "text": "Greenhouse notes: a bark plate lined with the lab's own insulation. Pattern attached."},
	Vector2i(7, 38): {"kind": "study", "target": "Cablestalker", "text": "Tech note: it rides the conduit and surfaces where the cable splices. Strike it there, and do not stand in its line."},
	Vector2i(22, 10): {"kind": "study", "target": "Bulwark", "text": "Range report: the bulwarks guard the front, and only the front. After a charge their shield is down."},
	Vector2i(16, 15): {"kind": "schematic", "target": "lab_leyline", "text": "Test sheet 9: a spell board tuned to the lab's own current. Pattern attached."},
	Vector2i(34, 10): {"kind": "hint", "text": "Security memo: Sentries sweep a visible amber cone. Tripwires ride the road; a jump clears them. Three alarms and the station locks down: a drop pod comes. Break the alarm box by the east relay to silence it."},
	Vector2i(28, 16): {"kind": "study", "target": "Overseer", "text": "Overseer's manual: the relay coil on its back keeps the wrecks rebooting. Hit the coil and the pulse stalls."},
	Vector2i(43, 35): {"kind": "hint", "text": "Yard maintenance: the east pocket's door runs on the breaker panel. Keep A and B up, C down, and the door fence goes dead."},
	Vector2i(45, 31): {"kind": "schematic", "target": "insulated_mail", "text": "Yard stores: ward-weave mail with a laser-proof lining. Pattern attached."},
	Vector2i(38, 40): {"kind": "study", "target": "Guard Drone", "text": "Drone bay log: guard drones are cheap and quick. A wreck is only a reboot away while an Overseer lives."},
}

signal relay_lit(index: int)
signal console_powered
signal lab_log(entry: Dictionary)
signal proving_done(grade: int, seconds: float)

var field: AetherworksField
var relays: Array[PowerRelay] = []
var console: BlastConsole
var terminals: Array[LabTerminal] = []
var alarm: LabAlarm
var alarm_box: AlarmBox
var tripwires: Array[LaserHazard] = []
var prism: PrismRelay
var breakers: BreakerPanel
var gates: Array[PuzzleGate] = []
var door_cells: Array[Vector2i] = []   # the D cell of each gate
var proving: ProvingRange
var woken := [false, false, false]
var wall_boxes := 0
var pod_squads := 0
var _sentries_at_lockdown := 0
var _mat: Material


## Builds all of it under `f` (called at the end of `AetherworksField._populate`).
static func build(f: AetherworksField) -> GroundsPuzzles:
	var g := GroundsPuzzles.new()
	g.name = "GroundsPuzzles"
	g.field = f
	f.add_child(g)
	g._build()
	return g


func _c(cell: Vector2i) -> Vector3:
	return field.layout.center_v(cell)


func _build() -> void:
	_mat = LabKit.material("concrete")
	_build_alarm()
	_build_pockets()
	_build_relays()
	_build_console()
	_build_terminals()
	_build_proving()


# --- Relays ----------------------------------------------------------------------------------
func _build_relays() -> void:
	for i in 3:
		var r := PowerRelay.new()
		r.relay_name = DISTRICTS[i].trim_prefix("the ")
		r.district = DISTRICTS[i]
		r.guards = field.guard_packs.get(GUARD_CELLS[i], [])
		r.position = _c(RELAY_CELLS[i])
		field.add_child(r)
		r.lit.connect(_on_relay_lit.bind(i))
		relays.append(r)
		field._keep.append(r.position)
		_build_security(i)
	_build_gardens_pocket()
	_build_yard_pocket()


func relays_lit() -> int:
	var n := 0
	for r in relays:
		if r.is_lit:
			n += 1
	return n


func _on_relay_lit(_r: PowerRelay, i: int) -> void:
	wake_security(i)
	console.set_relays(relays_lit())
	relay_lit.emit(i)
	field.field_event.emit(&"relay", relay_line(i), relays[i].position)


## Step 546: which relays are left, and once none is, the way to the doors (the last one only counted to three).
func relay_line(i: int) -> String:
	if relays_lit() == relays.size():
		return "All three relays are lit. Take the service lane up the east edge, from the Reactor Yard to the blast doors."
	var left: Array = []
	for k in relays.size():
		if not relays[k].is_lit:
			left.append(DISTRICTS[k])
	return "The relay in %s hums on. Its security wakes. %d of 3 lit. Still dark: %s. They go dark if you leave the Grounds." % [
		DISTRICTS[i], relays_lit(), " and ".join(left)]


## Sentries deploy at the district's posts and its dormant lasers start (once).
func wake_security(i: int) -> void:
	if woken[i]:
		return
	woken[i] = true
	for cell in SECURITY[i].posts:
		field._pack(_c(cell), ["Sentry"], "never")   # a Sentry's own sweep and sight line do the watching
	LaserHazard.set_group_active(get_tree(), StringName("sec_%d" % i), true)


func _build_security(i: int) -> void:
	for l in SECURITY[i].lasers:
		var h := LaserHazard.gate(_c(l[0]) - Vector3(2.5, 0, 0), l[1], l[2], 0.0, field.mode)
		h.tag = StringName("sec_%d" % i)
		h.active = false
		field.add_child(h)


## The pockets are map cells (W walls, D doors; the bot's nav and the tests see them like the shutters): each W is a
## solid 5 m block, each D a barred PuzzleGate that stays shut until its puzzle is solved.
func _build_pockets() -> void:
	for cell in field.layout.find("W"):
		var at := _c(cell)
		var size := Vector3(5.0, WALL_H, 5.0)
		field._mesh_box("pocket_wall", _mat, at + Vector3(0, WALL_H * 0.5, 0), size)
		field._wall(at + Vector3(0, WALL_H * 0.5, 0), size, true)
		wall_boxes += 1
	for cell in field.layout.find("D"):
		var gt := PuzzleGate.new()
		gt.width = 5.0
		gt.key_name = "relay gate"
		gt.hint = "Barred. Something nearby opens it."
		gt.position = _c(cell)
		# The Gardens' door is in an east wall (its width spans z); the Yard's in a north wall (spans x).
		gt.rotation.y = PI * 0.5 if field.layout.at(cell.x, cell.y - 1) == "W" else 0.0
		field.add_child(gt)
		gates.append(gt)
		door_cells.append(cell)


func door_open(cell: Vector2i) -> bool:
	var i := door_cells.find(cell)
	return i >= 0 and gates[i].is_open


## The Gardens' relay stands in its pocket (west of the track), its east door barred until the prism relay's beam reaches
## its receiver.
func _build_gardens_pocket() -> void:
	prism = PrismRelay.new()
	prism.emitter = _c(PRISM.emitter)
	prism.emit_dir = 1
	prism.receiver = _c(PRISM.receiver)
	prism.prism_at = [_c(PRISM.prism)]
	prism.facings = [PRISM.facing]
	prism.opens = [gates[0]]
	gates[0].hint = "Barred. Strike the prism until its beam reaches the receiver."
	prism.tag = &"beam1"
	prism.mode = field.mode
	prism.position = _c(PRISM.emitter)
	field.add_child(prism)
	for v in [prism.emitter, prism.receiver, prism.prism_at[0]]:
		field._keep.append(v)


## The Yard's relay stands in its pocket, its north door barred until the breakers are set (A up, B up, C down; C starts
## up). A laser fence guards the door, and a decoy fence the breakers' other answer.
func _build_yard_pocket() -> void:
	var gt: PuzzleGate = gates[1]
	gt.hint = "Barred. The three breakers open it; the lab log beside them has the setting."
	breakers = BreakerPanel.new()
	breakers.states = [false, false, true]
	breakers.rules = BREAKER_RULES
	breakers.gate_tag = &"r3_door"
	breakers.position = _c(BREAKER_AT)
	field.add_child(breakers)
	breakers.solved.connect(func(_b): gt.open())
	# Fences across the pocket's lane: the door's (just north of the door) and the decoy's (further north).
	var x0 := _c(Vector2i(44, 35)).x - 2.5
	var fence := func(row: int, tag: StringName) -> void:
		var h := LaserHazard.gate(Vector3(x0, 0, _c(Vector2i(44, row)).z), 0.0, 20.0, 0.0, field.mode)
		h.tag = tag
		field.add_child(h)
	fence.call(35, &"r3_door")
	fence.call(33, &"r3_decoy")
	breakers.refresh()
	field._keep.append(breakers.position)


# --- The console -----------------------------------------------------------------------------
func _build_console() -> void:
	console = BlastConsole.new()
	console.position = _c(field.layout.find("K")[0])
	field.add_child(console)
	console.powered.connect(func(_c2):
		field.gate_door.set_lock(AetherworksField.GATE_POWERED)
		field.field_event.emit(&"console", "The blast doors have power. The Lockdown still holds them: touch the waystone by the doors, up the east service lane.", console.position)
		console_powered.emit())
	field._keep.append(console.position)


# --- Terminals -------------------------------------------------------------------------------
func _build_terminals() -> void:
	for cell in field.layout.find("l"):
		var t := LabTerminal.new()
		t.entry = TERMINALS.get(cell, {"kind": "hint", "text": "The screen is dark."})
		t.position = _c(cell)
		field.add_child(t)
		t.read_log.connect(func(term, _p): lab_log.emit(term.entry))
		terminals.append(t)
		field._keep.append(t.position)


# --- The alarm -------------------------------------------------------------------------------
func _build_alarm() -> void:
	alarm = LabAlarm.new()
	alarm.accepts = func(by: Node) -> bool: return by == null or field.is_ancestor_of(by)   # not the Crucible's Sentries (step 411)
	add_child(alarm)
	for cell in TRIPWIRES:
		var h := LaserHazard.tripwire(_c(cell) - Vector3(0, 0, 2.5), PI * 0.5, 5.0)
		h.tag = &"tripwire"
		field.add_child(h)
		tripwires.append(h)
		alarm.watch_tripwire(h)
	alarm_box = AlarmBox.new()
	alarm_box.position = _c(ALARM_BOX_AT)
	field.add_child(alarm_box)
	alarm_box.broken_box.connect(func(_b):
		alarm.silenced = true
		alarm.end_lockdown(true)
		field.field_event.emit(&"alarm", "The alarm box is smashed. The station goes quiet.", alarm_box.position))
	field._keep.append(alarm_box.position)
	alarm.lockdown_started.connect(_on_lockdown)


func sentries_alive() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Enemy and e.kind == "Sentry" and not e.is_dead() and field.is_ancestor_of(e):
			n += 1
	return n


func _on_lockdown() -> void:
	_sentries_at_lockdown = sentries_alive()
	var p := field.nearest_player(field.arrival_point())
	var from: Vector3 = p.global_position if p != null else field.arrival_point()
	var at := field.settle(from + Vector3(8.0, 0.1, 0.0), from)
	drop_pod(at)
	field.field_event.emit(&"alarm", "LOCKDOWN. A drop pod is coming down: step away from the red circle.", at)


## The pod: a red circle for POD_WARN seconds, then the squad stands where it landed.
func drop_pod(at: Vector3) -> MeshInstance3D:
	var ring := LabAlarm.pod_ring(3.2)
	ring.position = at + Vector3(0, 0.08, 0)
	field.add_child(ring)
	var t := get_tree().create_timer(POD_WARN)
	t.timeout.connect(land_pod.bind(ring, at))
	return ring


## The pod lands: the circle goes and the squad stands there.
func land_pod(ring: Node, at: Vector3) -> void:
	if is_instance_valid(ring):
		ring.queue_free()
	field._pack_recipe(at, "aw_skirmish", &"field_event")
	pod_squads += 1
	Sfx.play("shock_zap", at, 0.0)


func _process(_delta: float) -> void:
	if alarm != null and alarm.in_lockdown() and _sentries_at_lockdown > 0 and sentries_alive() == 0:
		alarm.end_lockdown(true)
		field.field_event.emit(&"alarm", "The last Sentry is down. The lockdown lifts.", field.arrival_point())
	_watch_events()


# --- The Proving Range -----------------------------------------------------------------------
func _build_proving() -> void:
	proving = ProvingRange.new()
	proving.position = _c(PROVING_AT)
	proving.spawner = func() -> Array: return field._pack_recipe(_c(PROVING_AT) + Vector3(0, 0, -6.0), PROVING_RECIPE, &"")   # graded on time against fixed marks: as it was
	field.add_child(proving)
	proving.finished.connect(func(grade, secs):
		var pay: int = ProvingRange.SHARDS[grade]
		if pay > 0:
			field.event_reward.emit(pay, ProvingRange.GOLD_PAY[grade], proving.global_position + Vector3(0, 0.5, 0))
		field.field_event.emit(&"proving", "Proving Range: %s in %.1f s%s." % [ProvingRange.GRADE_NAMES[grade], secs,
			" (a new best)" if proving.is_record() else ""], proving.global_position)
		proving_done.emit(grade, secs))
	field._keep.append(proving.position)


# --- Field events ----------------------------------------------------------------------------
## Guarded events finish when their guards are down.
func _watch_events() -> void:
	for ev in field.events:
		if ev.done or not ev.has("guards"):
			continue
		if GroundsEvents.guards_down(ev):
			field.finish_event(ev, field.nearest_player(ev.at))


# --- The bot (tests/smoke_arena.gd) ----------------------------------------------------------
## Does what a player does to solve relay `i`'s puzzle: two blows on the Gardens' prism, the Yard's breakers A, B up.
func bot_solve(i: int) -> void:
	match i:
		0:
			while not prism.is_solved and prism.turns < 8:
				prism.turn_prism(0)
		2:
			for b in [0, 1]:
				if not breakers.states[b]:
					breakers.flip(b)
			if breakers.states[2]:
				breakers.flip(2)
