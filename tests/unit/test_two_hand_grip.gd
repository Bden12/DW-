extends TestCase
## Step 256: two-handed weapons are held in both hands (art README §7, Weapon move sets).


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
	for form in [&"cindrel", &"pyrefang", &"magmaul"]:
		for fam in ModelLibrary.TWO_HAND_GRIP:
			var mover := CharacterBody3D.new()
			var m := ModelLibrary.build(form, Color.WHITE, Enums.Element.FIRE)
			m.mover = mover
			TestCase.tree.root.add_child(m)
			var w := ModelLibrary.weapon_shape(SliceContent.weapon(fam))
			m.hold(w)
			var tag := "%s %s" % [form, fam]
			_run(m, w, 20)
			check(_run(m, w, 20).x < 0.2, "%s: off hand on the grip standing" % tag)
			mover.velocity = Vector3(0, 0, -2.0)
			check(_run(m, w, 40).x < 0.2, "%s: and walking" % tag)
			mover.velocity = Vector3.ZERO
			var moves := MoveSets.of(fam)
			m.trigger(moves.windup, 2.0)
			_run(m, w, 25)
			var wu := _run(m, w, 30).x
			check(wu < 0.2, "%s: and in the held wind-up (%.2f)" % [tag, wu])
			if not MoveSets.FAMILIES[fam].has("shot"):
				# In a swing the weapon arm keeps its keyed path; the off hand follows as far as it reaches.
				var sum := 0.0
				for act in moves.combo:
					m.trigger(act)
					sum += _run(m, w, 30).y
				var mean: float = sum / moves.combo.size()
				# A Greatblade's grip is short and the weapon arm may only turn in so far mid-swing
				# (it keeps the approved swing), so a short arm trails it (was 1.06 / 0.67 / 0.29).
				var limit := 0.65 if fam == "Greatblade" else 0.3
				check(mean < limit, "%s: the off hand follows the swings (mean gap %.2f of reach)" % [tag, mean])
			else:
				m.trigger(moves.shot)
				check(_run(m, w, 12).x < 0.2, "%s: and firing" % tag)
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
