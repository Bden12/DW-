extends TestCase
## Step 556: the five player forms have elbows (ElbowIk, CreatureModel.elbows).

const FORMS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]


func _build(id: StringName, family := "", speed := 0.0) -> CreatureModel:
	var mover := CharacterBody3D.new()
	mover.velocity = Vector3(0, 0, -speed)
	TestCase.tree.root.add_child(mover)
	var m := ModelLibrary.build(id, Color.WHITE, Enums.Element.FIRE)
	m.mover = mover
	mover.add_child(m)
	m.set_process(false)
	if family != "":
		var w := SliceContent.weapon(family)
		m.hold(ModelLibrary.weapon_shape(w))
		if MoveSets.of(family).get("dual", false):
			m.hold_off(ModelLibrary.weapon_shape(w))
	return m


func test_bones_follow_the_elbows() -> void:
	for id in FORMS:
		var m := _build(id)
		eq(m.elbows.size(), 2, "%s: two elbows" % id)
		for i in 2:
			var b := m.skin.skeleton.find_bone("Fore%d" % i)
			check(b >= 0, "%s: the model has a forearm bone" % id)
			var at: Vector3 = m.skin.skeleton.get_bone_global_rest(b).origin
			var joint := ModelLibrary.rest_in_model(m.elbows[i].fore, m).origin
			check(at.distance_to(joint) < 0.002, "%s: bone and joint are in the same place (%.3f m apart)" % [id, at.distance_to(joint)])
		m.mover.free()


## Bending keeps the hand on the line the pose points along, and only draws it in.
func test_a_bent_arm_points_the_same_way() -> void:
	for id in FORMS:
		var m := _build(id)
		var e := m.elbows[0]
		e.arm.basis = Basis.from_euler(Vector3(1.1, 0.4, 0.1))
		e.pose(0.0)
		var line := (e.arm.basis * (e.fore.position + e.fore.basis * e.hand.position))
		for bend in [0.3, 0.8, 1.4, 2.0]:
			e.rebend(bend)
			var now := (e.arm.basis * (e.fore.position + e.fore.basis * e.hand.position))
			check(now.normalized().dot(line.normalized()) > 0.9999, "%s: still on its line at %.1f" % [id, bend])
			check(now.length() < line.length(), "%s: and nearer" % id)
			near(now.length(), e.reach(bend), 0.001, "the reach is known")
			near(e.bend_for(now.length()), bend, 0.01, "and the bend for a reach")
		m.mover.free()


func test_arms_are_bent_at_a_run() -> void:
	for id in FORMS:
		for family in ["", "Longblade"]:
			var m := _build(id, family, 6.0)
			var least := INF
			for i in 90:
				m._process(1.0 / 60.0)
				if i > 45:
					least = minf(least, minf(m.elbows[0].bend, m.elbows[1].bend))
			check(least > 0.55, "%s %s: the elbows stay bent (%.2f)" % [id, family, least])
			m.mover.free()


## Drawn in before the blow, out at full reach as it lands: swings reach as far as they did with stiff arms.
func test_blows_land_at_full_reach() -> void:
	for id in [&"cindrel", &"magmaul", &"ashveil"]:
		for family: String in MoveSets.FAMILIES:
			var s: Dictionary = MoveSets.FAMILIES[family]
			if s.has("shot") or ModelLibrary.TWO_HAND_GRIP.has(family):
				continue
			for action: String in s.combo + [s.finisher]:
				var m := _build(id, family)
				for i in 20:
					m._process(1.0 / 60.0)
				m.trigger(action, 1.0)
				var c := CreatureModel.contact_time(action, 1.0)
				var drawn := 0.0
				var t := 0.0
				while t < c - 0.0001:
					m._process(minf(0.01, c - t))
					t += 0.01
					drawn = maxf(drawn, maxf(m.elbows[0].bend, m.elbows[1].bend))
				var best := minf(m.elbows[0].bend, m.elbows[1].bend)
				check(drawn > 0.5, "%s %s: an elbow is drawn back first (%.2f)" % [id, action, drawn])
				check(best < 0.06, "%s %s: and out straight as it lands (%.2f)" % [id, action, best])
				m.mover.free()


## With an elbow the off hand is on the grip of every two-handed weapon, whatever the form, standing and at a run.
func test_both_hands_hold_a_two_handed_weapon() -> void:
	for id in FORMS:
		for family: String in ModelLibrary.TWO_HAND_GRIP:
			for speed in [0.0, 6.0]:
				var m := _build(id, family, speed)
				var worst := 0.0
				for i in 90:
					m._process(1.0 / 60.0)
					if i > 45:
						var seg: Array = m._weapon_r.get_meta("off_grip")
						var xf := m._weapon_r.global_transform
						var hand := m.elbows[1].hand.global_position
						worst = maxf(worst, hand.distance_to(Geometry3D.get_closest_point_to_segment(hand, xf * (seg[0] as Vector3), xf * (seg[1] as Vector3))))
				check(worst < 0.05, "%s %s at %.0f m/s: the off hand is %.2f m from the grip" % [id, family, speed, worst])
				m.mover.free()
