class_name TaughtHop
extends Enemy
## A Gristlehop that teaches (step 469, PLAN-first-ten section 6): level 1, one slow bite at a time (step 498: it
## rears up and draws back before it lunges), pounces only when its lesson asks for it, and can't be beaten while `held` (Lessons lets go of it once its lessons are done).

signal circle_over(dodged: bool)

const FLOOR := 0.3   # share of its health it keeps while held

var held := true
var may_pounce := false:
	set(on):
		may_pounce = on
		_special_cd = 0.4 if on else 99.0


static func make(level: int = 1) -> TaughtHop:
	var e := TaughtHop.new()
	e.setup("Gristlehop", level, Enums.Variant.NORMAL)
	e.profile = e.profile.duplicate(true)   # DATA is shared: Saltmere's keep their own
	e.profile.merge({"windup": 0.7, "recover": 0.8, "string": ["gh_bite_slow"], "string_time": [0.8], "string_mult": [1.0],
		"string_reach": [0.0], "string_arc": [70.0], "relay_max": 0, "relay_range": 0.0, "special_cd": [3.0, 4.0], "tell": 1.25,
		"leash": 60.0}, true)
	e.may_pounce = false
	return e


func hp_floor() -> float:
	return max_hp * FLOOR if held else 0.0


func _physics_process(delta: float) -> void:
	if not may_pounce:
		_special_cd = 99.0
	super(delta)


## The teeth click as it rears: the cue.
func _next_blow() -> void:
	Sfx.play("jaw_snap", global_position + Vector3(0, 0.8, 0), -12.0, 1.7)
	super()


## The pack's plays don't get a pounce out of it either (one may ready its special in the middle of a step).
func _special_ready(to: Vector3) -> bool:
	return may_pounce and super(to)


func relay_pounce(delay: float) -> void:
	if may_pounce:
		super(delay)


func combo_pounce(at: Vector3, land_in: float) -> void:
	if may_pounce:
		super(at, land_in)


func _on_slam_landed(center: Vector3, radius: float) -> void:
	var out := is_instance_valid(target) and not AttackTelegraph.point_in_circle(target.global_position, center, radius,
		(target as PlayerController).telegraph_margin() if target is PlayerController else 0.0)
	super(center, radius)
	if not is_dead():
		circle_over.emit(out)
