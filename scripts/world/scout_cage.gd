class_name ScoutCage
extends Interactable
## The caged scout's cage (step 68): stays shut while its guards stand; once they are down,
## HITS_TO_BREAK melee blows smash it.

signal broken(cage: ScoutCage)

const HITS_TO_BREAK := 3
var hits := 0
var is_broken := false
## Asks the event whether the guards are down (the cage opens to blows only then).
var guard_down: Callable = Callable()
var _bars: Node3D


func _ready() -> void:
	add_to_group("breakables")
	talk_range = 2.8
	_bars = Node3D.new()
	add_child(_bars)
	for x in [-0.7, 0.0, 0.7]:
		LevelGeometry.box(_bars, Vector3(x, 0.8, 0.7), Vector3(0.1, 1.6, 0.1), Color(0.35, 0.33, 0.3))
		LevelGeometry.box(_bars, Vector3(x, 0.8, -0.7), Vector3(0.1, 1.6, 0.1), Color(0.35, 0.33, 0.3))
	LevelGeometry.box(_bars, Vector3(0, 1.6, 0), Vector3(1.6, 0.1, 1.6), Color(0.35, 0.33, 0.3))
	LevelGeometry.box(_bars, Vector3(0, 0.15, 0), Vector3(1.6, 0.3, 1.6), Color(0.4, 0.3, 0.2))


func is_unlocked() -> bool:
	return not guard_down.is_valid() or guard_down.call()


func prompt() -> String:
	if is_broken:
		return ""
	return "smash the cage" if is_unlocked() else "the cage is guarded: clear the pack first"


func needs_button() -> bool:
	return false


func surface_distance(p: Vector3) -> float:
	var local := to_local(p)
	return Vector2(maxf(absf(local.x) - 0.8, 0.0), maxf(absf(local.z) - 0.8, 0.0)).length()


## One melee hit. Returns true if this hit broke it.
func strike() -> bool:
	if is_broken or not is_unlocked():
		return false
	hits += 1
	if hits < HITS_TO_BREAK:
		return false
	is_broken = true
	enabled = false
	remove_from_group("breakables")
	_bars.visible = false
	broken.emit(self)
	return true
