extends TestCase
## Step 256: two-handed weapons are held in both hands (art README §7, Weapon move sets). Step 641: all through a swing, too.

const FORMS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]
const OFF := 0.05                 # share of the arm's reach: further from the grip than this, the hand is off it


## How far the off hand is from the weapon's second grip, as a share of the arm's reach.
func _gap(m: CreatureModel, weapon: Node3D) -> float:
	var hand := m.find_child("hand_l", true, false) as Node3D
	var reach := hand.global_position.distance_to(m.arms[1].global_position)
	var seg: Array = weapon.get_meta("off_grip")
	var a: Vector3 = weapon.global_transform * (seg[0] as Vector3)
	var b: Vector3 = weapon.global_transform * (seg[1] as Vector3)
	var best := INF
	for k in 17:
		best = minf(best, hand.global_position.distance_to(a.lerp(b, k / 16.0)))
	return best / reach


## Steps the model n frames and returns the worst and mean gap.
func _run(m: CreatureModel, w: Node3D, n: int) -> Vector2:
	var worst := 0.0
	var sum := 0.0
	for i in n:
		m._process(1.0 / 60.0)
		var g := _gap(m, w)
		worst = maxf(worst, g)
		sum += g
	return Vector2(worst, sum / n)


func test_off_hand_on_the_grip() -> void:
	for form in FORMS:
		for fam in ModelLibrary.TWO_HAND_GRIP:
			var mover := CharacterBody3D.new()
			var m := ModelLibrary.build(form, Color.WHITE, Enums.Element.FIRE)
			m.mover = mover
			TestCase.tree.root.add_child(m)
			var w := ModelLibrary.weapon_shape(SliceContent.weapon(fam))
			m.hold(w)
			var tag := "%s %s" % [form, fam]
			_run(m, w, 20)
			check(_run(m, w, 20).x < OFF, "%s: off hand on the grip standing" % tag)
			mover.velocity = Vector3(0, 0, -2.0)
			check(_run(m, w, 40).x < OFF, "%s: and walking" % tag)
			mover.velocity = Vector3.ZERO
			var moves := MoveSets.of(fam)
			m.trigger(moves.windup, 2.0)
			_run(m, w, 25)
			var wu := _run(m, w, 30).x
			check(wu < OFF, "%s: and in the held wind-up (%.2f)" % [tag, wu])
			for act: String in ["guard", "parry"] + ([moves.shot] if MoveSets.FAMILIES[fam].has("shot") else moves.combo + [moves.finisher]):
				m.trigger(act)
				var gap := _run(m, w, 30 if act == "guard" else int(m._action_len * 60.0)).x
				check(gap < OFF, "%s: both hands on all through %s (off by %.2f of reach)" % [tag, act, gap])
				_run(m, w, 10)
			m.trigger("cast")                              # 0.45 s: look mid-cast
			_run(m, w, 18)
			check(m._grip_w < 0.2, "%s: the off hand lets go to cast" % tag)
			m.queue_free()
			mover.free()


func test_one_handed_weapons_leave_the_off_hand_free() -> void:
	for fam in ["Longblade", "Mace", "Handcannon", "Rapier", "Twinblades", "Lance"]:
		var w := ModelLibrary.weapon_shape(SliceContent.weapon(fam))
		check(not w.has_meta("off_grip"), "%s is not two-handed" % fam)
		ModelLibrary.discard(w)


## The sword arm comes in round the front of the body, so it never flips from one way in to another (it did, 170 degrees in a
## frame, with the arm flung out opposite the off shoulder).
func test_the_arms_come_in_without_flipping() -> void:
	for form in FORMS:
		for act: String in ["gb_sweep", "gb_back", "gb_slam"]:
			var mover := CharacterBody3D.new()
			TestCase.tree.root.add_child(mover)
			var m := ModelLibrary.build(form, Color.WHITE, Enums.Element.FIRE)
			m.mover = mover
			mover.add_child(m)
			m.set_process(false)
			m.hold(ModelLibrary.weapon_shape(SliceContent.weapon("Greatblade")))
			for i in 60:
				m._process(1.0 / 60.0)
			m.trigger(act)
			var was := m.arms[0].quaternion
			var most := 0.0
			for i in int(m._action_len * 120.0):
				m._process(1.0 / 120.0)
				most = maxf(most, rad_to_deg(was.angle_to(m.arms[0].quaternion)))
				was = m.arms[0].quaternion
			check(most < 110.0, "%s %s: the sword arm flips %.0f degrees in one frame" % [form, act, most])
			mover.free()
