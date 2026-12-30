extends TestCase
## Step 598: bot runs that can be played again, and the hand that plays them.

const HumanHand := preload("res://tools/human_hand.gd")


func _rolls() -> Array:
	var a := Sim.dice()
	var b := RandomNumberGenerator.new()
	Sim.reseed(b)
	return [a.randi(), b.randi(), randi(), Sim.roll(), Sim.share(), Sim.between(0.0, 1.0)]


func test_a_seed_repeats_every_roll() -> void:
	Sim.repeat(7)
	var first := _rolls()
	Sim.repeat(7)
	check(_rolls() == first, "the same seed rolls the same")
	Sim.repeat(8)
	check(_rolls() != first, "another seed rolls something else")
	Sim.release()


## Step 603: a spark that shows in one run and not in the other rolls the global dice; the fights must not feel it.
func test_a_spark_does_not_move_the_fights() -> void:
	Sim.repeat(7)
	var first := [Sim.dice().randi(), Sim.roll(), Sim.between(0.0, 5.0)]
	Sim.repeat(7)
	for i in 5:
		randf()
	eq([Sim.dice().randi(), Sim.roll(), Sim.between(0.0, 5.0)], first, "the same fight with and without the spark")
	Sim.release()


func test_the_clock_is_the_wall_clock_until_a_run_takes_it() -> void:
	Sim.release()
	check(absi(Sim.ms() - Time.get_ticks_msec()) < 50, "in play: the wall clock")
	Sim.repeat(1)
	eq(Sim.ms(), 0, "a run starts its own at 0")
	Sim.advance(0.5)
	eq(Sim.ms(), 500, "and it moves with the frames")
	Sim.release()


## A new `rng.randomize()` in the fights would make seeded runs drift apart again.
func test_gameplay_dice_come_from_sim() -> void:
	for dir in ["enemies", "combat", "player", "world", "items"]:
		for f in DirAccess.get_files_at("res://scripts/" + dir):
			if f.ends_with(".gd"):
				var src := FileAccess.get_file_as_string("res://scripts/%s/%s" % [dir, f])
				check(not src.contains(".randomize()"), "%s/%s: use Sim.reseed(rng), not randomize()" % [dir, f])
				check(RegEx.create_from_string("seed = [a-z_.]*get_instance_id").search(src) == null,
					"%s/%s: an instance id is another number every launch; seed with randi() or a place" % [dir, f])


func test_shapes() -> void:
	var circle := {"shape": AttackTelegraph.Shape.CIRCLE, "o": Vector3.ZERO, "r": 2.0}
	check(AttackTelegraph.inside(circle, Vector3(2.2, 0, 0), 0.3) and not AttackTelegraph.inside(circle, Vector3(2.4, 0, 0), 0.3), "a circle and its margin")
	var line := {"shape": AttackTelegraph.Shape.LINE, "o": Vector3.ZERO, "dir": Vector3.FORWARD, "len": 10.0, "w": 2.0}
	check(AttackTelegraph.inside(line, Vector3(0.9, 0, -5), 0.0) and not AttackTelegraph.inside(line, Vector3(1.5, 0, -5), 0.3), "a line")
	var cone := {"shape": AttackTelegraph.Shape.CONE, "o": Vector3.ZERO, "dir": Vector3.FORWARD, "r": 6.0, "ang": 90.0}
	check(AttackTelegraph.inside(cone, Vector3(0, 0, -5), 0.0) and not AttackTelegraph.inside(cone, Vector3(0, 0, 5), 0.3), "a wedge, and behind it")
	check(AttackTelegraph.inside(cone, Vector3(3.2, 0, -3.0), 0.3) and not AttackTelegraph.inside(cone, Vector3(5.0, 0, -3.0), 0.3), "the wedge's side keeps its margin")


func test_the_way_out_is_the_nearest_clear_spot() -> void:
	Sim.repeat(3)
	var hand := HumanHand.new("skilled", Sim.dice())
	var marks := [[{"g": {"shape": AttackTelegraph.Shape.CIRCLE, "o": Vector3.ZERO, "r": 3.0}}, 1.0]]
	var near_edge := hand._out_after(marks, Vector3(2, 0, 0), Vector3.RIGHT, 0.3)
	var far_edge := hand._out_after(marks, Vector3(2, 0, 0), Vector3.LEFT, 0.3)
	check(near_edge < 1.8 and far_edge > 5.0, "1.3 m one way, 5.3 the other (%.1f, %.1f)" % [near_edge, far_edge])
	Sim.release()


## A parry pressed in the middle of the window, with no error, catches the blow; a guard goes up too early to be one.
func test_parry_and_guard_presses() -> void:
	Sim.repeat(3)
	var hand := HumanHand.new("skilled", Sim.dice())
	var parry: Array = hand._hold({"how": "parry", "err": 0.0}, 1.0, 1.0)
	check(1.0 - parry[0] < Tuning.PARRY_WINDOW and 1.0 - parry[0] > 0.0, "the blow lands inside the window")
	var guard: Array = hand._hold({"how": "guard", "err": 0.0}, 1.0, 1.0)
	check(1.0 - guard[0] > Tuning.PARRY_WINDOW and guard[1] > 1.0, "a guard is up before and still up after")
	Sim.release()


func test_better_hands_are_better_at_everything() -> void:
	var s: Dictionary = HumanHand.SKILLS
	for k in ["react", "jitter", "err", "miss", "slip", "greed", "gap"]:
		check(s["new"][k] > s["average"][k] and s["average"][k] > s["skilled"][k], k)
	check(s["new"].parry < s["average"].parry and s["average"].parry < s["skilled"].parry, "parry")
