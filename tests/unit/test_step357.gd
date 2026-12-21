extends TestCase
## Step 357 (playtest 4 B1): no running footsteps mid-jump. The gait keeps cycling in the air
## (for the pose), but a foot can't touch down there; a step off a ledge still sounds
## (CreatureModel.STEP_COYOTE) and the landing plays its own sound (PlayerController._land).


func _model() -> Array:
	var mover := CharacterBody3D.new()   # the player's body type; never on a floor here
	var m := ModelLibrary.build(&"cindrel", Color.WHITE, Enums.Element.FIRE)
	m.mover = mover
	m._ready()
	var steps: Array = []
	m.stepped.connect(func(_at, w): steps.append(w))
	return [m, mover, steps]


func test_airborne_runner_makes_no_footstep() -> void:
	var r := _model()
	var m: CreatureModel = r[0]
	var mover: CharacterBody3D = r[1]
	var steps: Array = r[2]
	mover.velocity = Vector3(0, 0, -7.0)   # running on the ground (no vertical speed)
	for i in 120:
		m._process(1.0 / 60.0)
	check(steps.size() > 0, "running on the ground steps (%d)" % steps.size())
	steps.clear()
	mover.velocity = Vector3(0, 6.0, -7.0)   # jumped, run input still held
	for i in 6:
		m._process(1.0 / 60.0)
	for i in 114:
		mover.velocity.y -= 0.3   # up over the apex and falling
		m._process(1.0 / 60.0)
	eq(steps.size(), 0, "two seconds in the air with run input: no footsteps")
	m.free()
	mover.free()


func test_a_step_off_a_ledge_still_sounds() -> void:
	var r := _model()
	var m: CreatureModel = r[0]
	var mover: CharacterBody3D = r[1]
	var steps: Array = r[2]
	mover.velocity = Vector3(0, -1.0, -7.0)   # walked off a ledge: falling
	m._process(1.0 / 60.0)
	steps.clear()
	m._step(1.0)
	eq(steps.size(), 1, "a foot coming down just after leaving the floor still sounds")
	for i in 12:
		m._process(1.0 / 60.0)
	steps.clear()
	m._step(1.0)
	eq(steps.size(), 0, "past the coyote margin it doesn't")
	m.free()
	mover.free()
