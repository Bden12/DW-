class_name CrucibleAlarm
extends Node
## One wing's alarm in the Crucible (step 411; PLAN-region3 "The alarm", decision D4: wings 1 and 3). It holds a LabAlarm
## (pips, fall, lockdown clock, HUD text) and settles what a dungeon adds to it:
##   raising   a tripwire of the wing, or a Sentry on watch in it that sees you first. Each counts once until the pips are
##             back at zero, and a Sentry that came with an ambush room's wave never counts.
##   lockdown  the wing's sleeping laser gates cycle (each opens with its full quiet gap) and a drop pod's red circle
##             warns for POD_WARN seconds on a corridor cell, never in a room or within POD_NEAR m of you. No door shuts.
##             At most PODS squads a wing each run, and none while the last one still stands.
##   ending    20 s, a smashed alarm box, the wing's Sentries down, or leaving the wing. A pod still falling is called off.
##   sealed    while an ambush room holds you the pips keep still, nothing raises them and a falling pod is called off.
##   boxes     a smashed box silences the wing (its wires go dark) until the wing's generator re-arms it; that happens
##             only while another box still stands, so there is always one left to smash.
## A knock-out clears all of it and takes the squad away; smashed boxes stay smashed, in a saved run too.

signal said(text: String)
signal text_changed(text: String)

const PODS := 2
const POD_RECIPE := "aw_skirmish"
const POD_NEAR := 7.0
const POD_PATH := 6             # cells: the furthest walk from you to the pod
const POD_RING := 2.2           # the circle fits a 5 m corridor

var wing := &""
var wing_name := ""
var gen := 0                    # the generator (0-2) that re-arms this wing
var zone: Array = []            # Rect2i cells of the wing
var dungeon: Crucible
var alarm: LabAlarm
var wires: Array[LaserHazard] = []       # awake from the start
var rearm_wires: Array[LaserHazard] = [] # asleep until the generator starts
var gates: Array[LaserHazard] = []       # the wing's rearm_<n> laser gates
var boxes: Array[AlarmBox] = []
var squad: Array[Enemy] = []
var pods := 0
var pod_left := 0.0
var pod_at := Vector3.ZERO
var ring: MeshInstance3D
var _counted := {}
var _watchers := 0
var _pips_seen := 0
var _quiet_for_good := false    # a box was smashed after the generator re-armed the wing
var _text := ""


func setup(d: Crucible, id: StringName, spec: Dictionary) -> void:
	dungeon = d
	wing = id
	wing_name = spec.name
	gen = spec.gen
	zone = spec.zone
	alarm = LabAlarm.new()
	alarm.accepts = _accepts
	add_child(alarm)
	alarm.lockdown_started.connect(_on_lockdown)
	alarm.lockdown_ended.connect(_on_ended)
	alarm.changed.connect(_on_changed)


func add_wire(h: LaserHazard, rearm: bool) -> void:
	(rearm_wires if rearm else wires).append(h)
	alarm.watch_tripwire(h)


func add_box(b: AlarmBox) -> void:
	boxes.append(b)
	b.broken_box.connect(_on_box)


# --- Where everyone is ---------------------------------------------------------------------------

func has_point(p: Vector3) -> bool:
	var cell := dungeon.layout.cell_of(p)
	return zone.any(func(r: Rect2i): return r.has_point(cell))


func _standing_players() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p): return not p.is_dead())


func player_inside() -> PlayerController:
	for p in _standing_players():
		if has_point(p.global_position):
			return p
	return null


## An ambush room has its doors shut on a fight.
func room_sealed() -> bool:
	return dungeon.rooms.any(func(r): return r.logic != null and r.is_sealed())


## The wing's Sentries on watch (an ambush room's own never count).
func watchers() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return e is Enemy and _is_watcher(e))


func _is_watcher(e: Enemy) -> bool:
	return e.kind == "Sentry" and not e.is_dead() and not e.is_queued_for_deletion() and e.room_group() == &"" \
		and has_point(e.global_position)


# --- Raising ---------------------------------------------------------------------------------------

func _accepts(source: Node) -> bool:
	if alarm.silenced or alarm.in_lockdown() or player_inside() == null or room_sealed():
		return false
	if source is Enemy and not _is_watcher(source):
		return false
	if _counted.has(source.get_instance_id()):
		return false
	_counted[source.get_instance_id()] = true
	return true


func _on_changed(pips: int, _left: float) -> void:
	if pips == 0:
		_counted.clear()
	elif pips > _pips_seen and pips < LabAlarm.MAX_PIPS:
		said.emit("Alarm %d of %d. At %d the wing locks down; it calms if you stay unseen. An amber alarm box shuts it off."
			% [pips, LabAlarm.MAX_PIPS, LabAlarm.MAX_PIPS])
	_pips_seen = pips
	_show(alarm.hud_text())


func _show(text: String) -> void:
	if text != _text:
		_text = text
		text_changed.emit(text)


# --- The lockdown ------------------------------------------------------------------------------------

func _on_lockdown() -> void:
	_watchers = watchers().size()
	for g in gates:
		if not g.active:
			g.set_active(true)
			g.start_quiet()
	var p := player_inside()
	if p != null:
		Sfx.play("run_klaxon", p.global_position, -4.0)
	var at := pod_spot(p.global_position) if p != null and may_drop() else Vector3.INF
	if at == Vector3.INF:
		said.emit("LOCKDOWN in the %s. Its laser gates are live." % wing_name)
		return
	pods += 1
	pod_at = at
	pod_left = GroundsPuzzles.POD_WARN
	ring = LabAlarm.pod_ring(POD_RING)
	ring.position = at + Vector3(0, 0.08, 0)
	dungeon.add_child(ring)
	said.emit("LOCKDOWN in the %s. Its laser gates are live and a drop pod is coming down: stay out of the red circle." % wing_name)


func may_drop() -> bool:
	return pods < PODS and squad_alive() == 0


func squad_alive() -> int:
	return squad.filter(func(e): return is_instance_valid(e) and not e.is_dead()).size()


## The nearest plain corridor cell of the wing you can walk to that isn't on top of you, or INF.
func pod_spot(from: Vector3) -> Vector3:
	var l := dungeon.layout
	var start := l.nearest_floor(from)
	var best := Vector3.INF
	var steps := POD_PATH + 2
	for r in l.height:
		for c in l.rows[r].length():
			if l.at(c, r) != "." or not zone.any(func(z: Rect2i): return z.has_point(Vector2i(c, r))):
				continue
			var at := l.center_v(Vector2i(c, r))
			if Vector2(at.x - from.x, at.z - from.z).length() < POD_NEAR:
				continue
			var n := l.path(start, Vector2i(c, r), dungeon.is_blocked).size()
			if n > 0 and n < steps:
				steps = n
				best = at
	return best


func _land() -> void:
	_drop_ring()
	squad.clear()
	var kinds := []
	for entry in Encounter.waves(POD_RECIPE, dungeon.rng, Enums.Mode.NORMAL, Tuning.AFFINITY_WEIGHTS.saltmere, dungeon.extra_place)[0]:
		for i in int(entry.get("count", 1)):
			kinds.append(entry.kind)
	for i in kinds.size():
		var a := TAU * i / kinds.size()
		squad.append(dungeon._kind_maker(kinds[i]).call(pod_at + Vector3(cos(a), 0.1, sin(a)) * (POD_RING - 0.6)))
	Sfx.play("shock_zap", pod_at, 0.0)


func _drop_ring() -> void:
	pod_left = 0.0
	if is_instance_valid(ring):
		ring.queue_free()
	ring = null


## However it ends: the pod still in the air is called off and the gates go back to what the generator says.
func _on_ended(early: bool) -> void:
	_drop_ring()
	for g in gates:
		g.set_active(dungeon.started[gen])
	if not early:
		said.emit("The lockdown lifts.")


# --- Boxes and the generator ----------------------------------------------------------------------------

func _on_box(b: AlarmBox) -> void:
	dungeon.run.add_key(_key(str(boxes.find(b))))
	if dungeon.started[gen]:
		_quiet_for_good = true
		dungeon.run.add_key(_key("quiet"))
	refresh()
	said.emit("The alarm box is smashed. No more alarms in the %s." % wing_name)


func _key(what: String) -> StringName:
	return StringName("%s/alarm_%s_%s" % [Crucible.ID, wing, what])


## Works out whether the wing is silent and which wires are live (after a box, the generator, a saved run).
func refresh() -> void:
	var smashed := boxes.filter(func(b): return b.broken).size()
	alarm.silenced = _quiet_for_good or (smashed > 0 and (smashed == boxes.size() or not dungeon.started[gen]))
	if alarm.silenced:
		alarm.clear()
	for w in wires:
		w.set_active(not alarm.silenced)
	for w in rearm_wires:
		w.set_active(not alarm.silenced and dungeon.started[gen])


## The wing's generator started: a silenced alarm wakes again if a box still stands.
func rearm(silent: bool) -> void:
	var was := alarm.silenced
	refresh()
	if was and not alarm.silenced and not silent:
		said.emit("The generator's power wakes the alarm in the %s again." % wing_name)


## A saved run laid back: its smashed boxes.
func restore() -> void:
	for i in boxes.size():
		if dungeon.run.has_key(_key(str(i))):
			boxes[i].restore_broken()
	_quiet_for_good = dungeon.run.has_key(_key("quiet"))
	refresh()


# --- Each tick --------------------------------------------------------------------------------------------

## Pips, lockdown and a falling pod go; a squad on the ground stays.
func calm() -> void:
	_drop_ring()
	alarm.clear()


## After a knock-out: calm, and the squad is gone too.
func reset() -> void:
	calm()
	alarm.hold = false
	for e in squad:
		if is_instance_valid(e):
			e.remove_from_group("enemies")
			e.queue_free()
	squad.clear()


func _physics_process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if alarm.pips == 0 and not alarm.in_lockdown():
		return
	if not _standing_players().is_empty() and player_inside() == null:
		var was := alarm.in_lockdown()
		calm()
		if was:
			said.emit("You are out of the %s. The lockdown lifts." % wing_name)
		return
	alarm.hold = room_sealed()
	if alarm.hold:
		_drop_ring()
	if pod_left > 0.0:
		pod_left -= delta
		if pod_left <= 0.0:
			_land()
	if alarm.in_lockdown() and _watchers > 0 and watchers().is_empty():
		alarm.end_lockdown(true)
		said.emit("The last Sentry is down. The lockdown lifts.")


func _exit_tree() -> void:
	calm()   # parked by a Gate Disk or left: the HUD's bell goes with it
