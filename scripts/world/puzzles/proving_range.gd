class_name ProvingRange
extends Interactable
## The Proving Range (step 227, plan row R3-09; PLAN-region3 "Test Range"): an optional timed combat trial on the Range.
## Step on the pad and use it: a robot pack comes out (`spawner` returns its enemies); beat them all against the clock for a
## Bronze, Silver or Gold grade that pays shards and gold by grade, and your best time is recorded (`PlayerProgress.proving_best`).
## It is a build check you choose to take, never a gate. Once per trip.
signal started
signal finished(grade: int, seconds: float)

enum Grade { NONE, BRONZE, SILVER, GOLD }
const GRADE_NAMES := ["No grade", "Bronze", "Silver", "Gold"]
## Seconds to beat (the grade's slowest time).
const GOLD_TIME := 45.0
const SILVER_TIME := 70.0
const BRONZE_TIME := 100.0
const SHARDS := [0, 30, 60, 100]
const GOLD_PAY := [0, 20, 40, 80]

var spawner: Callable
var enemies: Array = []
var running := false
var done := false
var elapsed := 0.0
var best := 0.0                   # the record from earlier trips (0 = none)
var last_grade := Grade.NONE
var _label: Label3D


func _ready() -> void:
	talk_range = 3.0
	LevelGeometry.box(self, Vector3(0, 0.1, 0), Vector3(3.0, 0.2, 3.0), Color(0.3, 0.38, 0.35))
	_label = Interactable.label(self, "", Color(0.7, 0.95, 0.9), 2.4, 40)
	_update_label()


static func grade_for(seconds: float) -> int:
	if seconds <= GOLD_TIME:
		return Grade.GOLD
	if seconds <= SILVER_TIME:
		return Grade.SILVER
	if seconds <= BRONZE_TIME:
		return Grade.BRONZE
	return Grade.NONE


func prompt() -> String:
	if done:
		return ""
	return "the trial is running..." if running else "start the Proving Range (Bronze %d s / Silver %d s / Gold %d s)" % [int(BRONZE_TIME), int(SILVER_TIME), int(GOLD_TIME)]


func interact(p: PlayerController) -> void:
	if running or done:
		return
	start()
	used.emit(p)


func start() -> void:
	running = true
	elapsed = 0.0
	enemies = spawner.call() if spawner.is_valid() else []
	_update_label()
	started.emit()


func all_down() -> bool:
	for e in enemies:
		if is_instance_valid(e) and not e.is_dead():
			return false
	return true


func _physics_process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	if all_down():
		finish()
	else:
		_update_label()


func finish() -> void:
	running = false
	done = true
	last_grade = grade_for(elapsed) as Grade
	_update_label()
	finished.emit(last_grade, elapsed)


func is_record() -> bool:
	return last_grade != Grade.NONE and (best <= 0.0 or elapsed < best)


func _update_label() -> void:
	if _label == null:
		return
	if running:
		_label.text = "Proving Range  %d s" % int(elapsed)
	elif done:
		_label.text = "Proving Range: %s (%.1f s)" % [GRADE_NAMES[last_grade], elapsed]
	else:
		_label.text = "Proving Range" + ("  best %.1f s" % best if best > 0.0 else "")
