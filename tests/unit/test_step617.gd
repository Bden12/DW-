extends TestCase
## Steps 617, 619 and 620 (docs/PLAN-enemy-joints.md, J7-J13, J15): wings, spines, hems, walkers with knees and four-legged ones. Every bone is at
## its joint; a planted foot stands still while the body goes over it; legs stay on and out of the floor in every move.

const DT := 1.0 / 60.0
## id: [the prefix of its moves, its speed (m/s), the size the game gives it]
const WALKERS := {"bulwark": ["bw_", 2.6, 1.0], "custodian": ["cu_", 2.4, 2.0], "sluiceguard": ["sg_", 2.6, 1.0], "warcaller": ["wc_", 3.4, 1.0],
	"bogmarshal": ["bm_", 3.2, 1.0], "zenith_marshal": ["zm_", 3.6, 1.0], "thornwarden": ["tw_", 2.8, 1.0], "specimen_zero": ["sz_", 3.4, 2.2]}
const BEASTS := {"dawn_lion": ["dl_", 4.0, 1.0], "solarch": ["so_", 3.2, 2.4], "starstag": ["ss_", 4.0, 1.0], "astrarch": ["as_", 3.4, 2.6],
	"bellwether": ["be_", 3.2, 1.0], "lode_warden": ["lw_", 3.0, 2.4], "wickgulper": ["wg_", 2.0, 2.1]}
const OTHERS := ["stormwing", "sporewing", "aurorawing", "gullrake", "skyrake", "tidemoth", "lunarch", "siltmaw", "cloudmaw", "reedlash", "leechling",
	"splicerling", "starmote", "hexlantern", "warden", "mender"]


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


## Every foot of it: where it is now (in the model) and where it stands.
func _feet(m: CreatureModel) -> Array:
	var out := []
	for k in m.knees:
		var b := k.ball_now()
		out.append([Vector3(0, b.y + k.rest.y, -b.x - k.rest.z), Vector3(0, k.ball.y + k.rest.y, 0)])
	for k in m.splays:
		out.append([k.tip_now(), k.at])
	for k in m.fores:
		out.append([m.hips.transform * k.tip_now(), m._hips_rest + k.at])
	return out


func test_the_bones_are_where_the_joints_are() -> void:
	for id: String in WALKERS.keys() + BEASTS.keys() + OTHERS:
		var m := ModelLibrary.build(StringName(id), Color.GRAY, Enums.Element.NEUTRAL)
		check(m.skin != null, "%s: bends" % id)
		if m.skin == null:
			m.free()
			continue
		var sk := m.skin.skeleton
		var names := ModelLibrary.joint_names(m)
		var missing: Array = Array(names.values())
		for j: Node3D in names:
			var b := sk.find_bone(names[j])
			if b >= 0:
				missing.erase(names[j])
				check((sk.transform * sk.get_bone_global_rest(b)).origin.distance_to(ModelLibrary.rest_in_model(j, m).origin) < 0.002,
					"%s %s: the bone is at its joint" % [id, names[j]])
		for n: String in missing:      # a new joint with no bone would move nothing
			check(not ["Shin", "Foot", "Fore", "Paw", "Tip", "Base", "Rump", "Hem", "Staff", "Neck", "Lash"].any(func(p: String) -> bool: return n.begins_with(p)),
				"%s: %s moves part of the model" % [id, n])
		m.free()


func test_the_feet_stand_while_it_walks() -> void:
	for id: String in WALKERS.keys() + BEASTS.keys():
		var d: Array = WALKERS.get(id, BEASTS.get(id))
		for share: float in [0.45, 1.0]:
			var speed: float = maxf(d[1] * share, 1.2)     # slower than that the step itself is still easing in
			var m := _enemy(id, speed, d[2])
			var dt := 1.0 / 480.0
			var n := _feet(m).size()
			var from := []
			from.resize(n)
			from.fill(INF)
			var down := PackedFloat32Array()
			down.resize(n)
			var slid := PackedFloat32Array()
			slid.resize(n)
			var gone := 0.0
			for i in 720:
				m._process(dt)
				gone += speed / d[2] * dt
				var feet := _feet(m)
				for f in n:
					if feet[f][0].y > feet[f][1].y + 0.008:
						from[f] = INF
						continue
					down[f] += 1.0 / 720.0
					var z: float = feet[f][0].z - gone
					if from[f] == INF:
						from[f] = z
					slid[f] = maxf(slid[f], absf(z - from[f]))
			for f in n:
				check(down[f] >= 0.28, "%s at %.1f: foot %d is down %d%% of the time" % [id, speed, f, down[f] * 100])
				check(slid[f] < 0.06, "%s at %.1f: foot %d slides %.3f m while it is down" % [id, speed, f, slid[f]])
			m.get_parent().free()


func test_the_legs_stay_on_and_out_of_the_floor() -> void:
	for id: String in WALKERS.keys() + BEASTS.keys():
		var d: Array = WALKERS.get(id, BEASTS.get(id))
		for act: String in EnemyMoves.KEYS.keys().filter(func(a: String) -> bool: return a.begins_with(d[0])) + ["hit"]:
			var m := _enemy(id, 0.0)
			m.trigger(act, 0.8)
			var off := 0.0
			var low := 0.0
			for i in 60:
				m._process(DT)
				for k in m.knees:
					off = maxf(off, (m.hips.transform * (k.rest - m._hips_rest)).distance_to(k.leg.position))
				for k in m.splays:
					off = maxf(off, (m.hips.transform * (k.rest - m._hips_rest)).distance_to(k.leg.position))
				if m._ch("tumble") == 0.0:
					for f in _feet(m):
						low = minf(low, f[0].y - f[1].y + m._lift_applied)
			var lying := act.ends_with("_topple") or act.ends_with("_stuck")
			check(lying or off < 0.05 * m._leg_len, "%s %s: a leg comes %.3f m off the body" % [id, act, off])
			check(low > (-0.12 if lying else -0.06), "%s %s: a foot goes %.3f m into the floor" % [id, act, -low])
			m.get_parent().free()


func test_the_staff_leads_the_thrust() -> void:
	for id: String in ["warcaller", "bogmarshal", "zenith_marshal"]:
		var m := _enemy(id, 0.0)
		var act: String = WALKERS[id][0] + "thrust"
		m.trigger(act, 0.6)
		for i in int(round(CreatureModel.contact_time(act, 0.6) * 60.0)):
			m._process(DT)
		var head := m.staff.global_basis * Vector3.UP
		check(head.z < -0.8, "%s: the head of its staff points at you on the hit (%.2f)" % [id, head.z])
		m.get_parent().free()


func test_a_worm_bends_up_out_of_ground_that_stays() -> void:
	for id: String in ["siltmaw", "cloudmaw", "reedlash"]:
		var m := _enemy(id, 0.0)
		m.trigger({"siltmaw": "sm_snap", "cloudmaw": "cm_snap", "reedlash": "rl_lash"}[id], 0.8)
		var tipped := 0.0
		for i in 48:
			m._process(DT)
			tipped = maxf(tipped, m.hips.basis.orthonormalized().get_rotation_quaternion().get_angle())
			check(m.base.transform.is_equal_approx(Transform3D.IDENTITY), "%s: its ground doesn't move" % id)
		check(tipped > 0.1, "%s: while the body does" % id)
		m.get_parent().free()


func test_a_bird_warns_with_its_wings_and_shuts_them_on_the_ground() -> void:
	for id: String in ["gullrake", "skyrake"]:
		var p := "gr_" if id == "gullrake" else "sk_"
		var m := _enemy(id, 0.0)
		m.trigger(p + "rear", 0.8)
		for i in 44:
			m._process(DT)
		check(m.wings[0].rotation.z > 0.5 and m.wings[1].rotation.z < -0.5, "%s: wings held high in the warning" % id)
		m.trigger(p + "land", 1.0)
		for i in 34:
			m._process(DT)
		check(m.wing_tips[0].rotation.y < -0.8 and m.wing_tips[1].rotation.y > 0.8, "%s: laid back on the ground" % id)
		m.get_parent().free()
