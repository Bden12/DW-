extends TestCase
## Step 610 (docs/PLAN-enemy-joints.md, J1): the Gristlehop's hind legs have a knee and a hock. The leg stays on the body whatever a
## blow does with it, the feet stand still while the body hops over them, and the rest of the body moves exactly as it did.

const LEAP := {"gh_bite": 0.5, "gh_bite2": 0.6, "gh_bite_slow": 0.9, "gh_leap": 0.8, "gh_hop_back": 0.4, "jb_dare": 1.6, "gh_coil": 0.6, "hit": 0.35}
const DT := 1.0 / 60.0


class Runner:
	extends Node3D
	var velocity := Vector3.ZERO


func _hopper(speed: float, id := &"gristlehop") -> CreatureModel:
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


func test_only_its_hind_legs_bend() -> void:
	var m := ModelLibrary.build(&"gristlehop", Color.GRAY, Enums.Element.NEUTRAL)
	eq(m.knees.size(), 2, "two knees")
	check(not m.strides, "it still hops: it doesn't run like a player form")
	var sk := m.skin.skeleton
	eq(sk.get_bone_count(), 6, "thigh, shin and foot of each hind leg")
	var names := ModelLibrary.joint_names(m)
	for j: Node3D in names:
		var b := sk.find_bone(names[j])
		if b >= 0:
			var bone := (sk.transform * sk.get_bone_global_rest(b)).origin
			var at := ModelLibrary.rest_in_model(j, m).origin
			check(bone.distance_to(at) < 0.002, "%s: bone at %s, joint at %s" % [names[j], bone, at])
	m.free()
	m = _hopper(0.0)
	for k in m.knees:
		for j: Node3D in [k.leg, k.shin, k.foot]:
			check(absf(j.rotation.x) < 0.04, "it stands as it was modelled (%.3f)" % j.rotation.x)
	check(m.head.get_child_count() > 0 and m.head.find_children("*", "MeshInstance3D", true, false).size() > 0, "the head is still a rigid part")
	m.get_parent().free()
	var nine := ModelLibrary.build(&"patient_nine", Color.GRAY, Enums.Element.NEUTRAL)
	check(nine.knees.is_empty() and nine.skin == null, "Patient Nine, built on its body, waits for its own row")
	nine.free()


func test_the_feet_stand_while_it_hops() -> void:
	for speed in [1.2, 4.0]:
		var m := _hopper(speed)
		var dt := 1.0 / 240.0
		var gone := 0.0
		var last := 0.0
		var still := 0
		for i in 480:
			m._process(dt)
			gone += speed * dt
			var z := _ball(m, 0).z - gone
			if i > 0 and absf(z - last) / dt < 0.1 * speed:
				still += 1
			last = z
		check(still >= 480 * 0.33, "at %.1f m/s the foot stands still %d%% of the hop" % [speed, still / 4.8])
		m.get_parent().free()


func test_the_legs_stay_on_and_the_feet_stay_down() -> void:
	for act: String in LEAP:
		var m := _hopper(0.0)
		var from := _ball(m, 0)
		m.trigger(act, LEAP[act])
		var off := 0.0
		var slid := 0.0
		var low := 0.0
		for i in int(LEAP[act] / DT):
			m._process(DT)
			for n in 2:
				var k := m.knees[n]
				off = maxf(off, (m.hips.transform * (k.rest - m._hips_rest)).distance_to(k.leg.position))
				low = minf(low, _ball(m, n).y)
			if m._ch("air") < 0.02 and m._ch("stance") == 0.0:
				slid = maxf(slid, absf(_ball(m, 0).z - from.z))
		check(off < 0.05 * m._leg_len, "%s: the leg comes %.3f m off the body" % [act, off])
		check(slid < 0.05, "%s: the standing foot slides %.3f m" % [act, slid])
		check(low > -0.05, "%s: the foot goes %.3f m into the ground" % [act, -low])
		m.get_parent().free()


func test_the_blows_are_unchanged() -> void:
	for act: String in LEAP:
		var a := _hopper(0.0)
		var b := _hopper(0.0)
		b.knees.clear()          # the old straight legs
		a.trigger(act, LEAP[act])
		b.trigger(act, LEAP[act])
		var worst := 0.0
		for i in int(LEAP[act] / DT):
			a._process(DT)
			b._process(DT)
			worst = maxf(worst, (a.transform * a.hips.transform * a.head.transform * Vector3(0, 0, -0.4)).distance_to(
				b.transform * b.hips.transform * b.head.transform * Vector3(0, 0, -0.4)))
		if act != "hit" and not CreatureModel.is_hold(act):      # those two shake at random
			check(worst < 0.01, "%s: the jaw is %.3f m from where it was" % [act, worst])
		a.get_parent().free()
		b.get_parent().free()


func test_a_broken_body_takes_the_bent_leg_apart_at_its_joints() -> void:
	var m := _hopper(0.0)
	m.trigger("gh_bite2", 0.6)
	for i in 9:
		m._process(DT)
	var plan := ComboFx._plan(m)
	var legs := 0
	for part in plan:
		for mi: MeshInstance3D in plan[part].meshes:
			if mi.skin == null:
				continue
			legs += 1
			eq((plan[part].meshes as Array).size(), 1, "each leg is a part of its own")
			var pieces := ComboFx._bones_of(mi)
			eq(pieces.size(), 3, "thigh, shin and foot")
			var i := int(String(mi.name).substr(3, 1))
			for piece: Dictionary in pieces:
				check(piece.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_BONES == 0, "a flying piece is no longer skinned")
				var stem: String = String(mi.skin.get_bind_name(piece.bone)) if mi.skin.get_bind_bone(piece.bone) < 0 else m.skin.skeleton.get_bone_name(mi.skin.get_bind_bone(piece.bone))
				var joint: Node3D = {"Leg": m.knees[i].leg, "Shin": m.knees[i].shin, "Foot": m.knees[i].foot}[stem.left(-1)]
				var at := ComboFx._place_of(mi, piece) * (mi.skin.get_bind_pose(piece.bone).affine_inverse() * Vector3.ZERO)
				check(at.distance_to(joint.global_position) < 0.01, "%s breaks off where it is drawn (%s, %s)" % [stem, at, joint.global_position])
	eq(legs, 2, "both hind legs")
	m.get_parent().free()
