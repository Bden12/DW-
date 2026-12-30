extends TestCase
## Steps 611 and 612 (docs/PLAN-enemy-joints.md, J3 and J4): knees and elbows on the three stalkers, knees on the toads, the Patient Nine and the Gloam Matriarch (616).
## The legs stay on the body in every move, the feet stand still while the body passes over, and the blows land where they did.

const MOVES := {&"rootstalker": "rs_", &"cablestalker": "cs_", &"voidstalker": "vd_", &"gloomtoad": "gt_", &"voltoad": "vt_", &"comet_toad": "cx_", &"patient_nine": "pn_", &"gloam_matriarch": "gm_"}
const DT := 1.0 / 60.0


class Runner:
	extends Node3D
	var velocity := Vector3.ZERO


func _hopper(speed: float, id: StringName) -> CreatureModel:
	var r := Runner.new()
	tree.root.add_child(r)
	var m := ModelLibrary.build(id, Color.GRAY, Enums.Element.NEUTRAL)
	m.mover = r
	r.add_child(m)
	m.set_process(false)     # the test turns the crank
	r.velocity = Vector3(0, 0, -speed)
	for i in 90:
		m._process(DT)
	return m


## The ball of a foot in the runner's space.
func _ball(m: CreatureModel, i: int) -> Vector3:
	var k := m.knees[i]
	return m.transform * k.leg.transform * k.shin.transform * k.foot.transform * Vector3(0, -k._sole.y, k._sole.x)


func _moves(id: StringName) -> Array:
	# The Nine's "stuck" is wedged into the floor on purpose.
	return EnemyMoves.KEYS.keys().filter(func(a: String) -> bool: return a.begins_with(MOVES[id]) and a != "pn_stuck") + ["hit"]


func test_the_bones_are_where_the_joints_are() -> void:
	for id: StringName in MOVES:
		var m := ModelLibrary.build(id, Color.GRAY, Enums.Element.NEUTRAL)
		var stalker := m.gait == "walk"
		eq(m.knees.size(), 2, "%s: two knees" % id)
		eq(m.elbows.size(), 2 if stalker else 0, "%s: elbows only on the long arms" % id)
		check(not m.strides, "%s goes its own way, not like a player form" % id)
		var sk := m.skin.skeleton
		var names := ModelLibrary.joint_names(m)
		var found := 0
		for j: Node3D in names:
			var b := sk.find_bone(names[j])
			if b >= 0:
				found += 1
				var bone := (sk.transform * sk.get_bone_global_rest(b)).origin
				var at := ModelLibrary.rest_in_model(j, m).origin
				check(bone.distance_to(at) < 0.002, "%s %s: bone at %s, joint at %s" % [id, names[j], bone, at])
		eq(found, 11 if stalker else 13, "%s: bones (%d)" % [id, found])
		m.free()
		m = _hopper(0.0, id)
		for k in m.knees:
			for j: Node3D in [k.leg, k.shin, k.foot]:
				check(absf(j.rotation.x) < 0.08, "%s stands as it was modelled (%.3f)" % [id, j.rotation.x])
		m.get_parent().free()
	for id: StringName in [&"brood_frog"]:
		var m := ModelLibrary.build(id, Color.GRAY, Enums.Element.NEUTRAL)
		check(m.knees.is_empty() and m.skin == null, "%s, built on the toad's body, keeps its short straight legs" % id)
		m.free()


func test_the_feet_stand_while_it_goes() -> void:
	for id: StringName in MOVES:
		var top: float = SliceContent.enemy_data(String(id).capitalize()).speed
		for speed: float in [1.2, top]:
			var m := _hopper(speed, id)
			var dt := 1.0 / 480.0
			for n in 2:
				var gone := 0.0
				var down := 0
				var slid := 0.0
				var from := INF
				for i in 960:
					m._process(dt)
					gone += speed * dt
					var b := _ball(m, n)
					down += int(b.y < 0.012)
					if b.y > 0.006:        # landing or leaving
						from = INF
						continue
					if from == INF:
						from = b.z - gone
					slid = maxf(slid, absf(b.z - gone - from))
				check(down >= 960 * 0.3, "%s at %.1f m/s: foot %d is down %d%% of the time" % [id, speed, n, down / 9.6])
				check(slid < (0.065 if id == &"patient_nine" else 0.025), "%s at %.1f m/s: foot %d slides %.3f m while it is down" % [id, speed, n, slid])
			m.get_parent().free()


func test_the_legs_stay_on_and_the_feet_stay_down() -> void:
	for id: StringName in MOVES:
		for act: String in _moves(id):
			var m := _hopper(0.0, id)
			m.trigger(act, 0.7)
			var off := 0.0
			var low := 0.0
			for i in 60:
				m._process(DT)
				for n in 2:
					var k := m.knees[n]
					off = maxf(off, (m.hips.transform * (k.rest - m._hips_rest)).distance_to(k.leg.position))
					low = minf(low, _ball(m, n).y)
			var lying := act.ends_with("_topple")      # on the ground, on its folded legs
			check(lying or off < 0.05 * m._leg_len, "%s %s: the leg comes %.3f m off the body" % [id, act, off])
			check(low > (-0.1 if lying else -0.05), "%s %s: the foot goes %.3f m into the ground" % [id, act, -low])
			m.get_parent().free()


func test_the_blows_land_where_they_did() -> void:
	for id: StringName in MOVES:
		for act: String in _moves(id):
			if not EnemyMoves.CONTACT.has(act) or not EnemyMoves.BASIC.has(String(id).capitalize()):
				continue
			var a := _hopper(0.0, id)
			var b := _hopper(0.0, id)
			b.knees.clear()          # the old straight legs and arms
			for e in b.elbows:
				e.fore.basis = Basis.IDENTITY
			b.elbows.clear()
			var hands: Array = []
			for m: CreatureModel in [a, b]:
				m.trigger(EnemyMoves.BASIC[String(id).capitalize()].windup, 5.0)
				for i in 40:
					m._process(DT)
				m.trigger(act, 0.6)
				for i in roundi(CreatureModel.contact_time(act, 0.6) / DT):
					m._process(DT)
				for n in ["hand_r", "hand_l"]:
					hands.append((m.find_child(n, true, false) as Node3D).global_position)
			for n in 2:
				check(hands[n].distance_to(hands[n + 2]) < 0.05, "%s %s: claw %d lands %.3f m from where it did" % [id, act, n, hands[n].distance_to(hands[n + 2])])
			a.get_parent().free()
			b.get_parent().free()
