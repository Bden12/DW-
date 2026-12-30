extends TestCase
## Step 616 (docs/PLAN-enemy-joints.md, J5, J6, J14): legs that go out and down with a knee on top. The feet stand still while the body
## walks over them, also in a held pose; the legs stay on the body in every move and fold into the shell for a roll.

const DT := 1.0 / 60.0
const KINDS := {"rustcarapace": "rc_", "brinecrab_sentinel": "bc_", "starshell_sentinel": "sh_", "tidepot": "tp_", "hollowstump": "hs_",
	"klaxon": "kx_", "tolmarrow": "tm_", "glimmerwick": "gw_"}


class Runner:
	extends Node3D
	var velocity := Vector3.ZERO


func _enemy(id: String, speed: float) -> CreatureModel:
	var r := Runner.new()
	tree.root.add_child(r)
	var m := ModelLibrary.build(StringName(id), Color.GRAY, Enums.Element.NEUTRAL)
	m.mover = r
	r.add_child(m)
	m.set_process(false)
	r.velocity = Vector3(0, 0, -speed)
	for i in 60:
		m._process(DT)
	return m


func test_the_bones_are_where_the_joints_are_and_it_stands_as_modelled() -> void:
	for id: String in KINDS:
		var m := ModelLibrary.build(StringName(id), Color.GRAY, Enums.Element.NEUTRAL)
		eq(m.splays.size(), m.legs.size(), "%s: a knee in every leg" % id)
		var sk := m.skin.skeleton
		var names := ModelLibrary.joint_names(m)
		var found := 0
		for j: Node3D in names:
			var b := sk.find_bone(names[j])
			if b >= 0:
				found += 1
				var bone := (sk.transform * sk.get_bone_global_rest(b)).origin
				check(bone.distance_to(ModelLibrary.rest_in_model(j, m).origin) < 0.002, "%s %s: the bone is at its joint" % [id, names[j]])
		check(found >= m.legs.size() * 2, "%s: bones (%d)" % [id, found])
		m.free()
		m = _enemy(id, 0.0)
		for k in m.splays:
			check(k.tip_now().distance_to(k.at) < 0.01, "%s: a standing foot is where it was modelled" % id)
			check(k.shin.basis.get_euler().length() < 0.15, "%s: and the knee as bent as it was (%.2f)" % [id, k.shin.basis.get_euler().length()])
		m.get_parent().free()


func test_the_feet_stand_while_it_walks() -> void:
	for id: String in KINDS:
		var top := 1.7 if id == "glimmerwick" else maxf(float(SliceContent.enemy_data(id.capitalize()).get("speed", 3.0)), 2.0)
		for held: bool in [false, true]:
			var m := _enemy(id, top)
			if held:
				m.trigger(EnemyMoves.BASIC.get(id.capitalize(), {}).get("windup", KINDS[id] + "ready"), 9.0)
				for i in 40:
					m._process(DT)
			var dt := 1.0 / 480.0
			for n in m.splays.size():
				var gone := 0.0
				var down := 0
				var slid := 0.0
				var from := Vector3.INF
				for i in 480:
					m._process(dt)
					gone += top * dt
					var b := m.transform * m.splays[n].tip_now()
					if b.y > m.splays[n].at.y + 0.006:
						from = Vector3.INF
						continue
					down += 1
					b.z -= gone
					if from == Vector3.INF:
						from = b
					slid = maxf(slid, Vector2(b.x - from.x, b.z - from.z).length())
				check(down >= 480 * 0.3, "%s%s: foot %d is down %d%% of the time" % [id, " held" if held else "", n, down / 4.8])
				check(slid < 0.05, "%s%s: foot %d slides %.3f m while it is down" % [id, " held" if held else "", n, slid])
			m.get_parent().free()


func test_the_legs_stay_on_in_every_move() -> void:
	for id: String in KINDS:
		for act: String in EnemyMoves.KEYS.keys().filter(func(a: String) -> bool: return a.begins_with(KINDS[id])) + ["hit"]:
			var m := _enemy(id, 0.0)
			m.trigger(act, 0.7)
			var off := 0.0
			var low := 0.0
			for i in 60:
				m._process(DT)
				for k in m.splays:
					off = maxf(off, (m.hips.transform * (k.rest - m._hips_rest)).distance_to(k.leg.position))
					if m._ch("tuck") == 0.0 and m._ch("tumble") == 0.0:
						low = minf(low, k.tip_now().y - k.at.y + m._lift_applied)
			check(off < 0.05 * m._leg_len, "%s %s: a leg comes %.3f m off the body" % [id, act, off])
			check(low > -0.05, "%s %s: a foot goes %.3f m into the ground" % [id, act, -low])
			m.get_parent().free()


func test_the_beetle_rolls_with_its_legs_in() -> void:
	var m := _enemy("rustcarapace", 0.0)
	m.trigger("rc_roll", 1.0)
	for i in 30:
		m._process(DT)
	for k in m.splays:
		check(k.tip_now().distance_to(k.leg.position) < 0.4 * k.far, "the foot is under the shell (%.2f)" % k.tip_now().distance_to(k.leg.position))
	m.get_parent().free()
