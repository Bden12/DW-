extends TestCase
## Step 624 (docs/PLAN-enemy-joints.md section 13): the hoppers' front feet. They come down as it lands, stand still while the body
## comes over them, and stay out of the floor; a blow made with them, and the jaw, land where they did.

const DT := 1.0 / 60.0
## id: [the prefix of its moves, its speeds (m/s), the size the game gives it, the least share of a hop its front feet are still]
const HOPPERS := {"gristlehop": ["gh_", [1.5, 4.0], 1.0, 0.10], "patient_nine": ["pn_", [1.5, 4.0], PatientNine.MODEL_SCALE, 0.12], "gloomtoad": ["gt_", [1.2, 2.4], 1.0, 0.20],
	"voltoad": ["vt_", [1.2, 2.4], 1.0, 0.20], "comet_toad": ["cx_", [1.2, 2.4], 1.0, 0.20], "gloam_matriarch": ["gm_", [1.5, 3.0], 3.0, 0.20]}


class Runner:
	extends Node3D
	var velocity := Vector3.ZERO


func _enemy(id: String, speed: float, size := 1.0) -> CreatureModel:
	var r := Runner.new()
	tree.root.add_child(r)
	r.scale = Vector3.ONE * size
	var m := ModelLibrary.build(StringName(id), Color.GRAY, Enums.Element.NEUTRAL)
	m.mover = r
	r.add_child(m)
	m.set_process(false)
	r.velocity = Vector3(0, 0, -speed)
	for i in 90:
		m._process(DT)
	return m


## The wrist of front foot `i` in the runner's space, and how high it is with the foot flat on the ground.
func _wrist(m: CreatureModel, i: int) -> Vector3:
	return m.transform * (m.hips.transform * m.fores[i].tip_now())


func _ground(m: CreatureModel, i: int) -> float:
	return m._hips_rest.y + m.fores[i].at.y - m.fore_low


func test_they_have_bones() -> void:
	for id: String in HOPPERS:
		var m := ModelLibrary.build(StringName(id), Color.GRAY, Enums.Element.NEUTRAL)
		eq(m.fores.size(), 2, "%s: two front legs" % id)
		var sk := m.skin.skeleton
		var names := ModelLibrary.joint_names(m)
		var found := 0
		for j: Node3D in names:
			var b := sk.find_bone(names[j])
			if b >= 0:
				found += 1 if names[j].begins_with("Fore") or names[j].begins_with("Paw") else 0
				check((sk.transform * sk.get_bone_global_rest(b)).origin.distance_to(ModelLibrary.rest_in_model(j, m).origin) < 0.002, "%s %s: the bone is at its joint" % [id, names[j]])
		eq(found, 4, "%s: elbows and wrists bend" % id)
		m.free()


func test_they_stand_while_it_lands() -> void:
	for id: String in HOPPERS:
		var d: Array = HOPPERS[id]
		for speed: float in d[1]:
			var m := _enemy(id, speed, d[2])
			var dt := 1.0 / 480.0
			for f in 2:
				var gone := 0.0
				var last := INF
				var still := 0
				var from := INF
				var slid := 0.0
				var low := 0.0
				for i in 960:
					m._process(dt)
					gone += speed / d[2] * dt
					var w := _wrist(m, f)
					var up := w.y - _ground(m, f)
					low = minf(low, up)
					if up > 0.01:
						from = INF
						last = INF
						continue
					var z := w.z - gone
					if from == INF:
						from = z
					slid = maxf(slid, absf(z - from))
					if last != INF and absf(z - last) / dt < 0.1 * speed / d[2]:
						still += 1
					last = z
				check(still >= 960 * d[3], "%s at %.1f: front foot %d stands still %d%% of the time" % [id, speed, f, still / 9.6])
				check(slid < 0.05, "%s at %.1f: front foot %d slides %.3f m" % [id, speed, f, slid])
				check(low > -0.02, "%s at %.1f: front foot %d goes %.3f m into the floor" % [id, speed, f, -low])
			m.get_parent().free()


func test_blows() -> void:
	for id: String in HOPPERS:
		var d: Array = HOPPERS[id]
		for act: String in EnemyMoves.KEYS.keys().filter(func(a: String) -> bool: return a.begins_with(d[0])) + ["hit"]:
			var a := _enemy(id, 0.0)
			var b := _enemy(id, 0.0)
			b.fores.clear()          # the old straight arms
			a.trigger(act, 0.8)
			b.trigger(act, 0.8)
			var jaw := 0.0
			var low := 0.0
			for i in 48:
				a._process(DT)
				b._process(DT)
				jaw = maxf(jaw, (a.transform * a.hips.transform * a.head.transform * Vector3(0, 0, -0.4)).distance_to(
					b.transform * b.hips.transform * b.head.transform * Vector3(0, 0, -0.4)))
				for f in 2:
					low = minf(low, _wrist(a, f).y - _ground(a, f))
			if act != "hit" and not CreatureModel.is_hold(act):
				check(jaw < 0.01, "%s %s: the jaw is %.3f m from where it was" % [id, act, jaw])
			check(low > -0.06, "%s %s: a front foot goes %.3f m into the floor" % [id, act, -low])
			a.get_parent().free()
			b.get_parent().free()
