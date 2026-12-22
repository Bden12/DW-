class_name LabAlarm
extends Node
## The Grounds' alarm (step 227, plan row R3-09; PLAN-region3 "The alarm", owner decision D4). Three pips:
## a tripwire crossing or a Sentry that sees you first adds one; one falls every FALL seconds of quiet. At three, a
## LOCKDOWN (LOCKDOWN seconds): `lockdown_started` (the field drops a pod with a reinforcement squad, warned by a red
## circle). Killing the Sentries or breaking an alarm box ends it early (`end_lockdown`). Pips always fall back (a
## lockdown ends at zero), and the alarm never blocks the route. HUD: a bell with pips, shape and number, not colour alone.
signal changed(pips: int, lockdown_left: float)
signal lockdown_started
signal lockdown_ended(early: bool)

const MAX_PIPS := 3
const FALL := 20.0
const LOCKDOWN := 20.0

var pips := 0
var quiet := 0.0
var lockdown_left := 0.0
var raised_total := 0
var lockdowns := 0
var _locked := false
var silenced := false           # an alarm box was broken: no more pips this trip
## Step 411: asked for each tripwire or Sentry before it adds a pip (source: Node) -> bool; unset, everything counts.
## Every loaded LabAlarm hears every Sentry, so each place answers only for its own.
var accepts := Callable()
var hold := false               # step 411: the pips keep still (a sealed fight isn't quiet); a lockdown's clock runs on


func _ready() -> void:
	add_to_group("alarm_listeners")


func in_lockdown() -> bool:
	return _locked


## A Sentry saw a player first (Enemy._raise_alarm calls this through the "alarm_listeners" group).
func sentry_spotted(by: Node) -> void:
	if not accepts.is_valid() or accepts.call(by):
		raise()


## A tripwire's `tripped` signal raises one pip.
func watch_tripwire(h: LaserHazard) -> void:
	h.tripped.connect(func(_p):
		if not accepts.is_valid() or accepts.call(h):
			raise())


func raise() -> void:
	if in_lockdown() or silenced:
		return
	raised_total += 1
	pips = mini(pips + 1, MAX_PIPS)
	quiet = 0.0
	if pips >= MAX_PIPS:
		lockdown_left = LOCKDOWN
		_locked = true
		lockdowns += 1
		lockdown_started.emit()
	changed.emit(pips, lockdown_left)


func end_lockdown(early: bool = true) -> void:
	if not in_lockdown():
		return
	lockdown_left = 0.0
	_locked = false
	pips = 0
	quiet = 0.0
	lockdown_ended.emit(early)
	changed.emit(pips, lockdown_left)


## Back to nothing raised (step 411: leaving a wing, a knock-out). Ends a lockdown too.
func clear() -> void:
	if in_lockdown():
		end_lockdown(true)
	elif pips > 0:
		pips = 0
		quiet = 0.0
		changed.emit(pips, lockdown_left)


func advance(delta: float) -> void:
	if in_lockdown():
		lockdown_left -= delta
		if lockdown_left <= 0.0:
			end_lockdown(false)
		else:
			changed.emit(pips, lockdown_left)
	elif pips > 0 and not hold:
		quiet += delta
		if quiet >= FALL:
			quiet = 0.0
			pips -= 1
			changed.emit(pips, lockdown_left)


## The red circle a drop pod lands in.
static func pod_ring(radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.1
	tm.outer_radius = radius + 0.1
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.2, 0.15)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.2, 0.15)
	ring.material_override = m
	return ring


func _process(delta: float) -> void:
	advance(delta)


## The HUD's text: a bell and three pips (filled = raised), plus the lockdown clock.
func hud_text() -> String:
	if pips == 0 and not in_lockdown():
		return ""
	var s := "ALARM "
	for i in MAX_PIPS:
		s += "●" if i < pips else "○"
	if in_lockdown():
		s += "  LOCKDOWN %d" % ceili(lockdown_left)
	return s
