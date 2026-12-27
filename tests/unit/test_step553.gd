extends TestCase
## Step 553: the player forms have knees, and run like something with weight: planted feet, a leg that folds, a body that
## bounces and turns, and a weapon carried clear of the ground.

const FORMS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]


class Runner:
	extends Node3D
	var velocity := Vector3.ZERO


func _runner(id: StringName, speed: float, family := "") -> CreatureModel:
	var r := Runner.new()
	tree.root.add_child(r)
	var f := SliceContent.form(id)
	var m := ModelLibrary.build(f.id, f.color, f.element)
	m.mover = r
	r.add_child(m)
	m.set_process(false)     # the test turns the crank
	if family != "":
		var w := SliceContent.weapon(family)
		m.hold(ModelLibrary.weapon_shape(w))
		if MoveSets.of(family).get("dual", false):
			m.hold_off(ModelLibrary.weapon_shape(w))
	r.velocity = Vector3(0, 0, -speed)
	for i in 90:
		m._process(1.0 / 60.0)
	return m


func test_bones_sit_on_every_joint() -> void:
	for id in FORMS:
		var f := SliceContent.form(id)
		var m := ModelLibrary.build(f.id, f.color, f.element)
		eq(m.knees.size(), 2, "%s has two knees" % id)
		var sk := m.skin.skeleton
		var names := ModelLibrary.joint_names(m)
		for j: Node3D in names:
			var b := sk.find_bone(names[j])
			check(b >= 0, "%s has a bone %s" % [id, names[j]])
			if b >= 0:
				var at := ModelLibrary.rest_in_model(j, m).origin
				var bone := (sk.transform * sk.get_bone_global_pose(b)).origin
				check(bone.distance_to(at) < 0.002, "%s %s: bone at %s, joint at %s" % [id, names[j], bone, at])
		m.free()


func test_a_standing_leg_is_the_modelled_one() -> void:
	for id in FORMS:
		var m := _runner(id, 0.0)
		for k in m.knees:
			for j: Node3D in [k.leg, k.shin, k.foot]:
				check(absf(j.rotation.x) < 0.02, "%s stands as it was modelled (%.3f)" % [id, j.rotation.x])
		m.get_parent().free()


func test_planted_feet_dont_slide() -> void:
	for id in FORMS:
		for speed in [1.2, 6.0]:
			var m := _runner(id, speed)
			var dt := 1.0 / 240.0
			var travelled := 0.0
			var start := 0.0
			var was_down := false
			var worst := 0.0
			var high := 0.0
			for i in 480:
				m._process(dt)
				travelled += speed * dt
				var duty: float = CreatureModel.gait_cycle(m._speed, m._leg_len, m.run_duty, m.run_swing, m.walk_swing).duty
				var down := m._phase > 0.02 and m._phase < duty * 0.95
				var ball := m.knees[0].ball_now()
				if down and was_down:
					worst = maxf(worst, absf(ball.x + travelled - start))
					high = maxf(high, absf(ball.y - m.knees[0].ball.y))
				elif down:
					start = ball.x + travelled
				was_down = down
			check(worst < 0.04, "%s at %.1f m/s: the foot slid %.3f m" % [id, speed, worst])
			check(high < 0.025, "%s at %.1f m/s: a planted foot is %.3f m off the ground" % [id, speed, high])
			m.get_parent().free()


func test_a_run_has_folding_legs_and_a_living_body() -> void:
	for id in FORMS:
		var m := _runner(id, 6.0)
		var knee := [INF, -INF]
		var hips := [INF, -INF]
		var lean := [INF, -INF]
		var steps := [0]
		m.stepped.connect(func(_at, _w): steps[0] += 1)
		for i in 240:
			m._process(1.0 / 60.0)
			for e in [[knee, m.knees[0].shin.rotation.x], [hips, m.hips.position.y], [lean, m.hips.rotation.x]]:
				e[0][0] = minf(e[0][0], e[1])
				e[0][1] = maxf(e[0][1], e[1])
		check(knee[1] - knee[0] > 0.9, "%s: the knee folds (%.2f rad)" % [id, knee[1] - knee[0]])
		check((hips[1] - hips[0]) / m._leg_len > 0.1, "%s: it bounces (%.2f of its legs)" % [id, (hips[1] - hips[0]) / m._leg_len])
		check(lean[1] - lean[0] > 0.05, "%s: the body rocks" % id)
		check(steps[0] / 4.0 < 6.2, "%s: strides, not a patter (%.1f a second)" % [id, steps[0] / 4.0])
		m.get_parent().free()


func test_weapons_are_carried_clear_of_the_ground() -> void:
	for id in FORMS:
		for family in MoveSets.FAMILIES:
			var m := _runner(id, 6.0, family)
			var low := INF
			for i in 80:
				if i == 30 and family != "Talons":      # and at a walk (the Talons hang low by design)
					(m.mover as Runner).velocity = Vector3(0, 0, -1.4)
				m._process(1.0 / 60.0)
				for w in [m._weapon_r, m._weapon_l]:
					if is_instance_valid(w) and w.has_meta("tip"):
						low = minf(low, (w.global_transform * (w.get_meta("tip") as Vector3)).y)
			check(low > 0.0, "%s with %s: the tip dips to %.2f m" % [id, family, low])
			m.get_parent().free()


func test_a_blow_from_a_run_is_the_same_blow() -> void:
	# The run lets go of the arms by the contact frame: the keyed swing is what lands.
	var still := _runner(&"cindrel", 0.0, "Longblade")
	var going := _runner(&"cindrel", 6.0, "Longblade")
	for m: CreatureModel in [still, going]:
		m.trigger("lb_cut", 0.4)
		for i in int(ceilf(CreatureModel.contact_time("lb_cut", 0.4) * 60.0)):
			m._process(1.0 / 60.0)
	near(going.arms[0].rotation.y, still.arms[0].rotation.y, 0.15, "the sweep")
	near(going.arms[0].rotation.x, still.arms[0].rotation.x, 0.3, "the height")
	still.get_parent().free()
	going.get_parent().free()
