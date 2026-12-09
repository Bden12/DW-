extends TestCase
## Step 18: animation (docs/art/README.md §7): planted feet, gaits, keyed actions, hit and death
## reactions, and the combat-feel helpers.


## While a foot is down its ground position must not move: no foot sliding, at any speed.
func test_planted_feet_dont_slide() -> void:
	for leg in [0.42, 0.5, 0.86]:
		for v in [0.6, 1.5, 3.0, 6.0]:
			var c := CreatureModel.gait_cycle(v, leg)
			var sweep: float = c.stride * c.duty * 2.0
			var rate: float = c.cadence / 2.0          # cycles per second
			var worst := 0.0
			var start := 0.0
			for i in 20:
				var t: float = (0.02 + 0.96 * i / 19.0) * c.duty / rate
				var a := CreatureModel.leg_pose(t * rate, c.duty, sweep, leg)
				var foot: float = v * t + leg * sin(a.x)   # the body moves on; the foot is ahead of the hip
				if i == 0:
					start = foot
				worst = maxf(worst, absf(foot - start))
				check(a.y == 0.0, "a planted foot isn't lifted")
			check(worst < 0.002, "leg %.2f at %.1f m/s: the foot slid %.3f m" % [leg, v, worst])


func test_gait_walks_then_runs() -> void:
	var slow := CreatureModel.gait_cycle(1.0, 0.5)
	var fast := CreatureModel.gait_cycle(6.0, 0.5)
	check(slow.run < 0.1 and fast.run > 0.9, "walks slowly, runs fast (Froude number)")
	check(fast.duty < slow.duty, "running spends less time on the ground (a moment in the air)")
	check(fast.cadence > slow.cadence and fast.stride > slow.stride, "faster: quicker and longer steps")
	check(fast.cadence < 9.0, "but not a blur (%.1f steps/s)" % fast.cadence)
	check(CreatureModel.gait_cycle(0.3, 0.5).cadence >= 0.9, "creeping still steps, in short steps")
	var long_legs := CreatureModel.gait_cycle(3.0, 0.9)
	check(long_legs.cadence < CreatureModel.gait_cycle(3.0, 0.4).cadence, "long legs step less often")
	for ph in 40:
		var a := CreatureModel.leg_pose(ph / 40.0, fast.duty, fast.stride * fast.duty * 2.0, 0.5)
		check(absf(a.x) <= 1.2, "the leg stays within reach")


func test_keyed_actions() -> void:
	var keys: Array = CreatureModel.KEYS["attack"]
	var start := {"arm": -2.0}
	var p0 := CreatureModel.eval_keys(keys, 0.0, start)
	near(p0.arm, -2.0, 0.001, "starts from wherever it was (no pop)")
	var contact := CreatureModel.eval_keys(keys, CreatureModel.CONTACT["attack"], start)
	near(contact.arm_yaw, keys[1][1].arm_yaw, 0.001, "reaches the contact pose on its contact frame")
	check(contact.lunge > 0.2 and contact.sq > 0.0, "contact: lunged and stretched")
	var antic := CreatureModel.eval_keys(keys, keys[0][0], {})
	check(antic.sq < 0.0 and antic.arm_yaw * contact.arm_yaw < 0.0, "anticipation: squashed, drawn the other way")
	var follow := CreatureModel.eval_keys(keys, 0.66, {})
	check(absf(follow.arm_yaw) > absf(contact.arm_yaw), "follows through past the contact")
	var end := CreatureModel.eval_keys(keys, 1.0, {})
	for ch in end:
		near(end[ch], 0.0, 0.0001, "ends at rest (%s)" % ch)
	check(CreatureModel.eval_keys(CreatureModel.KEYS["attack2"], 0.32, {}).arm_yaw < 0.0,
		"the backhand sweeps the other way")
	near(CreatureModel.contact_time("attack", 0.3), 0.096, 0.0001)
	near(CreatureModel.contact_time("hit"), 0.0, 0.0001, "a flinch has no contact")
	# Easing: strikes start fast, wind-ups start slow.
	check(CreatureModel.ease_by(0.2, "out") > 0.4 and CreatureModel.ease_by(0.2, "in") < 0.02, "easing")


func test_model_poses() -> void:
	var m := ModelLibrary.build(&"cindrel", Color(0.9, 0.4, 0.2), Enums.Element.FIRE)
	m._ready()
	var rest := m.hips.position
	# Wind-up: reaches its pose quickly, then holds as long as it's asked to.
	m.trigger("windup", 5.0)
	m._process(0.3)
	var held: float = m._ch("sq")
	m._process(2.0)
	eq(m.current_action(), "windup", "still winding up")
	near(m._ch("sq"), held, 0.001, "the wind-up holds its pose")
	check(held < -0.1 and m.hips.scale.y < 0.95, "crouched (squash) in the wind-up")
	# A strike from the wind-up blends from that pose.
	m.trigger("strike", 0.4)
	m._process(0.0)
	near(m._ch("sq"), held, 0.001, "the strike starts from the wind-up pose")
	m._process(0.6)
	eq(m.current_action(), "", "and ends")
	m._process(0.5)
	near(m.hips.position.z, rest.z, 0.02, "back at rest")
	m.free()


func test_hit_leans_away_from_the_attacker() -> void:
	var leans := []
	for from in [Vector3(0, 0, -3), Vector3(0, 0, 3), Vector3(3, 0, 0)]:
		var m := ModelLibrary.build(&"cindrel", Color.WHITE, Enums.Element.FIRE)
		m._ready()
		m.trigger("hit", -1.0, from)
		m._process(0.05)
		leans.append(m.hips.rotation)
		m.free()
	check(leans[0].x > 0.05, "hit from the front: rocks back (%.2f)" % leans[0].x)
	check(leans[1].x < -0.05, "hit from behind: pitches forward (%.2f)" % leans[1].x)
	check(leans[2].z > 0.05, "hit from the right: leans to the left (%.2f)" % leans[2].z)


func test_death_and_hop() -> void:
	var m := ModelLibrary.build(&"cindrel", Color.WHITE, Enums.Element.FIRE)
	m._ready()
	m.trigger("die")
	m._process(2.0)
	check(m.rotation.x > 1.3, "a biped falls flat on its back (%.2f)" % m.rotation.x)
	m.reset()
	m._process(0.1)
	near(m.rotation.x, 0.0, 0.001, "and gets back up")
	m.free()
	var b := ModelLibrary.build(&"rustcarapace", Color.WHITE, Enums.Element.GROUND)
	b._ready()
	b.trigger("die")
	b._process(2.0)
	check(absf(b.rotation.z) > 1.3 and absf(b.rotation.x) < 0.01, "a beetle keels over on its side")
	b.free()
	# A hopper leaves the ground: the whole model rises, feet and all.
	var mover := CharacterBody3D.new()
	var h := ModelLibrary.build(&"gristlehop", Color.WHITE, Enums.Element.NEUTRAL)
	eq(h.gait, "hop")
	h.mover = mover
	h._ready()
	mover.velocity = Vector3(0, 0, -4.0)
	var top := 0.0
	for i in 120:
		h._process(1.0 / 60.0)
		top = maxf(top, h.position.y)
	check(top > 0.1, "hops clear of the ground (%.2f m)" % top)
	mover.velocity = Vector3.ZERO
	for i in 120:
		h._process(1.0 / 60.0)
	near(h.position.y, 0.0, 0.01, "and lands when it stops")
	h.free()
	mover.free()


func test_camera_trauma() -> void:
	var rig := CameraRig.new()
	rig.camera = Camera3D.new()
	rig.add_child(rig.camera)
	rig.add_trauma(0.4)
	rig.add_trauma(0.9)
	near(rig.trauma, 1.0, 0.0001, "trauma tops out at 1")
	rig._apply_shake(0.3)
	check(rig.trauma < 0.6 and rig.trauma > 0.4, "it drains (%.2f)" % rig.trauma)
	rig._apply_shake(1.0)
	eq(rig.trauma, 0.0, "and stops")
	rig.free()
