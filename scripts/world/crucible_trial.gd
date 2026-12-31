class_name CrucibleTrial
extends Node3D
## What the Crucible's two trials share (playtest 6 row T, step 678; docs/PLAN-crucible-trials.md): a start plate you choose to
## stand on, a try that runs until it is finished, lost or walked out of, a chest sealed until a finish, a grade and its pay.
## `GridTrial` and `SwarmTrial` fill in `_begin`, `_step` and `_quiet`. Local space: the hall's middle at the origin, the door in the
## north wall (x = 0). A trial steps everything it owns in `advance(delta, players)`, so a test plays it by hand (as `FlareRun` does).
##   Any finish unseals the chest: Bronze a plain one, Silver and Gold the rich one, until it is opened; a better try improves it.
##   Losing puts you back beside the plate, which is awake again at once. The door never locks.

signal started
signal finished(grade: int, seconds: float)
signal lost
signal said(text: String)
signal chest_taken

enum State { READY, RUNNING, DONE }

const PLATE_R := 1.4
const PLATE_HOLD := 0.5
const PAY := [0, 10, 20, 40]      # shards and gold by grade, once a trip (a better try pays the difference)
const SIGN_Y := 1.9               # under the secret room's roof: nothing here is drawn above 2.5 m
const RICH_FROM := 2              # the grade that makes the chest the rich one


## The chest: sealed until a try is finished.
class TrialChest extends Chest:
	var trial: CrucibleTrial
	var sealed := true

	func needs_button() -> bool:
		return not sealed

	func prompt() -> String:
		if sealed:
			return "Sealed. %s" % trial.chest_hint()
		return "open the chest" if loot_table == "hidden_chest" else "open the chest (a better grade first makes it a rich one)"

	func interact(p: PlayerController) -> void:
		if not sealed and not opened:
			super.interact(p)
			trial.chest_taken.emit()


var mode: Enums.Mode = Enums.Mode.NORMAL
var overload := 0
var title := "Trial"
var hint := ""                    # the sign's second line
var hall := Vector2(20, 20)
var plate_at := Vector3.ZERO
var back_at := Vector3(0, 0, -3)
var chest_at := Vector3(0, 0, 8)
var frame_at := Vector3.ZERO      # what the camera holds in view during a try, and how far back (share of the hall)
var frame_share := 0.7
var tint := Color(0.5, 0.85, 1.0) # the plate's and the chest cage's light
var state: State = State.READY
var runner: PlayerController
var elapsed := 0.0
var best := 0.0                   # the record from earlier trips (0 = none, or not kept)
var tries := 0
var losses := 0
var finishes := 0
var last_grade := 0
var top_grade := 0                # the best this trip: it makes the chest
var chest: TrialChest

var _on_plate := 0.0
var _armed := true
var _paid := 0
var _clock := 0.0
var _plate_ring: MeshInstance3D
var _cage: Node3D
var _sign: Label3D


func _ready() -> void:
	add_to_group("crucible_trials")
	prepare()
	_quiet()   # again: the pieces have joined their groups by now
	_dress(0.0)


## Builds it. The dungeon is built before it enters the tree and needs the chest and the pieces then; else `_ready` does it.
func prepare() -> void:
	if chest != null:
		return
	chest = TrialChest.new()
	chest.trial = self
	chest.loot_table = "chest"
	chest.position = chest_at
	chest.rotation.y = -PI / 2
	add_child(chest)
	_build_plate()
	_build()


# --- Per trial -----------------------------------------------------------------------------------------

func _build() -> void:
	pass


## A try begins (`runner` stands on the plate).
func _begin() -> void:
	pass


## One frame of a try.
func _step(_delta: float, _pool: Array) -> void:
	pass


## Everything that hurts or hunts goes to sleep.
func _quiet() -> void:
	pass


func _dress(_delta: float) -> void:
	pass


func chest_hint() -> String:
	return "Finish the trial to open it"


## The HUD line while it runs.
func status() -> String:
	return ""


func timer_text() -> String:
	return "%s\n%s" % [title, status()] if state == State.RUNNING else ""


# --- Playing it -------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	advance(delta)


func local_of(p: Node3D) -> Vector3:
	return to_local(p.global_position) if is_inside_tree() and p.is_inside_tree() else p.position - position


func world(at: Vector3) -> Vector3:
	return to_global(at) if is_inside_tree() else position + at


static func flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


## Whether `local` is in the hall or its doorway: out of it, a try stops.
func inside(local: Vector3) -> bool:
	return absf(local.x) < hall.x * 0.5 + 1.0 and absf(local.z) < hall.y * 0.5 + 1.0


func advance(delta: float, players = null) -> void:
	_clock += delta
	var pool: Array = players if players != null else \
		(get_tree().get_nodes_in_group("players") if is_inside_tree() else [])
	if state != State.RUNNING:
		_watch_plate(delta, pool)
		return
	if not is_instance_valid(runner) or runner.is_dead() or not inside(local_of(runner)):
		cancel()
		return
	elapsed += delta
	_step(delta, pool)


## Standing on the plate starts it. After a try it wakes again once nobody stands on it.
func _watch_plate(delta: float, pool: Array) -> void:
	var who: PlayerController = null
	for p in pool:
		if p is PlayerController and not p.is_dead() and flat(local_of(p) - plate_at) <= PLATE_R and absf(local_of(p).y) < 2.0:
			who = p
	if who == null:
		_armed = true
		_on_plate = 0.0
	elif _armed:
		_on_plate += delta
		if _on_plate >= PLATE_HOLD:
			start(who)


func start(p: PlayerController) -> void:
	if state == State.RUNNING:
		return
	runner = p
	state = State.RUNNING
	elapsed = 0.0
	tries += 1
	_on_plate = 0.0
	_armed = false
	if is_inside_tree():
		get_tree().call_group("camera_rig", "frame_room", to_global(frame_at), hall, frame_share)
	_begin()
	started.emit()


## Walked out, or knocked out: the hall goes quiet and waits.
func cancel() -> void:
	if state != State.RUNNING:
		return
	state = State.DONE if finishes > 0 else State.READY
	_calm()


func _calm() -> void:
	_quiet()
	if is_inside_tree():
		get_tree().call_group("camera_rig", "clear_frame")


func lose(why: String) -> void:
	if state != State.RUNNING:
		return
	losses += 1
	var p := runner
	cancel()
	if is_inside_tree() and p.is_inside_tree():
		FallReturn.put(p, world(back_at))
	else:
		p.position = world(back_at)
	_armed = true
	sound("power_down", plate_at, 0.0, 0.8)
	said.emit("%s Stand on the plate to go again." % why)
	lost.emit()


func finish(grade: int) -> void:
	if state != State.RUNNING:
		return
	state = State.DONE
	finishes += 1
	last_grade = grade
	top_grade = maxi(top_grade, grade)
	_calm()
	var taken := chest.opened
	_unseal()
	sound("plate_solved", chest_at, 0.0)
	var line := "%s: %s." % [title, LaserRun.GRADE_NAMES[grade]]
	if not taken:
		line += " A rich chest opens to you." if top_grade >= RICH_FROM else " The chest opens. A better grade first makes it a rich one."
	said.emit(line)
	finished.emit(grade, elapsed)


func _unseal() -> void:
	if chest.opened:
		return
	chest.sealed = false
	chest.loot_table = "hidden_chest" if top_grade >= RICH_FROM else "chest"


## A saved run laid back: it was finished (`grade`; 0 = a save from before grades, which paid the rich chest), and perhaps the
## chest taken. Silent.
func restore(grade: int, taken: bool) -> void:
	finishes = maxi(finishes, 1)
	top_grade = grade if grade > 0 else 3
	_paid = int(PAY[top_grade])   # that trip paid it already
	state = State.DONE
	_unseal()
	if taken:
		chest.opened = true
		chest.enabled = false
		chest.show_open()


## What this trip still owes for its best grade so far (shards, and as much gold).
func take_pay() -> int:
	var owed := maxi(int(PAY[last_grade]) - _paid, 0)
	_paid += owed
	return owed


func banner_text() -> String:
	return "%s: %s" % [title.to_upper(), LaserRun.GRADE_NAMES[last_grade].to_upper()]


## Per-mode number: `row` has one entry a mode.
func by_mode(row: Array) -> float:
	return float(row[clampi(int(mode), 0, row.size() - 1)])


func sound(p_name: String, at: Vector3, db: float = 0.0, pitch: float = 1.0) -> void:
	if is_inside_tree():
		Sfx.play(p_name, to_global(at) + Vector3(0, 0.4, 0), db, pitch)


# --- Look ---------------------------------------------------------------------------------------------------

func _build_plate() -> void:
	var plate := GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.STAIN, Vector2(PLATE_R, 0), tint, Color(tint, 0.4), 0.16, 0.06)
	plate.position += plate_at
	plate.name = "Plate"
	add_child(plate)
	_plate_ring = GroundFx.decal(GroundFx.Shape.CIRCLE, GroundFx.Mode.CLOSING, Vector2(PLATE_R, 0), Color.WHITE, Color(tint, 0.0), 0.12, 0.08)
	_plate_ring.position += plate_at
	add_child(_plate_ring)
	_cage = Node3D.new()
	_cage.position = chest_at
	add_child(_cage)
	var bar := glow_mat(Color(tint, 0.75))
	for i in 10:
		var a := TAU * i / 10.0
		mesh_in(_cage, box(Vector3(0.07, 1.7, 0.07)), bar, Vector3(cos(a) * 1.15, 0.85, sin(a) * 1.15))
	_sign = Interactable.label(self, "%s\n%s" % [title, hint], Color(1.0, 0.85, 0.3), SIGN_Y, 44)
	_sign.position += plate_at


func _process(delta: float) -> void:
	var running := state == State.RUNNING
	_plate_ring.visible = _on_plate > 0.0 and not running
	GroundFx.set_param(_plate_ring, &"progress", clampf(_on_plate / PLATE_HOLD, 0.0, 1.0))
	(get_node("Plate") as Node3D).visible = not running
	_cage.visible = chest.sealed
	_sign.visible = not running
	_dress(delta)


static func glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = c
	return m


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cylinder(r0: float, r1: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r1
	c.bottom_radius = r0
	c.height = h
	return c


static func mesh_in(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi
