extends TestCase
## Step 615 (docs/PLAN-enemy-joints.md, J2): a straight leg's top stays in the body whatever a blow does with it, its foot stays where
## it stood, and a body walking in a held pose takes full strides.

const DT := 1.0 / 60.0
## A body lying on its folded legs sinks onto them: these poses may show the top of a leg above its place.
const FALLEN := ["klaxon", "lode_warden", "gloam_matriarch", "patient_nine", "tolmarrow", "solarch", "mirebulb"]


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
	for i in 40:
		m._process(DT)
	return m


func _straight() -> Array:
	var out := []
	for f in DirAccess.get_files_at("res://art/creatures"):
		var id := f.get_basename()
		if f.ends_with(".glb") and (SliceContent.ENEMIES.has(id.capitalize()) or SliceContent.BOSSES.has(id.capitalize())):
			var m := ModelLibrary.build(StringName(id), Color.GRAY, Enums.Element.NEUTRAL)
			if not m.legs.is_empty() and m.knees.is_empty() and m.legs[0].get_parent() == m:
				out.append(id)
			m.free()
	return out


func test_the_legs_stay_on_in_every_blow() -> void:
	var ids := _straight()
	check(ids.size() >= 20, "it looks at them all (%d)" % ids.size())
	for id: String in ids:
		var m := _enemy(id, 0.0)
		for act: String in EnemyMoves.BASIC.get(id.capitalize(), {}).values() + ["hit"]:
			m.trigger(act, 0.6)
			var off := 0.0
			for i in 45:
				m._process(DT)
				for n in m.legs.size():
					off = maxf(off, (m.hips.transform * (m._leg_rest[n] - m._hips_rest)).distance_to(m.legs[n].position))
			check(id in FALLEN or off < 0.05 * m._leg_len, "%s %s: a leg comes %.2f m off the body" % [id, act, off])
		m.get_parent().free()


func test_a_standing_foot_stays_where_it_is() -> void:
	var m := _enemy("bulwark", 0.0)
	var foot := Vector3(0.0, -m._leg_rest[0].y, 0.0)
	var from := m.legs[0].transform * foot
	m.trigger("bw_bash", 0.6)
	var slid := 0.0
	for i in 40:
		m._process(DT)
		if m._ch("stance") == 0.0:
			slid = maxf(slid, (m.legs[0].transform * foot).distance_to(from))
	check(slid < 0.06, "the foot moved %.3f m" % slid)
	m.get_parent().free()


func test_a_held_pose_walks_with_full_strides() -> void:
	for id: String in ["tolmarrow", "custodian"]:
		var top: float = SliceContent.enemy_data(id.capitalize()).speed
		var reach := []
		for held in [false, true]:
			var m := _enemy(id, top)
			if held:
				m.trigger(EnemyMoves.BASIC.get(id.capitalize(), {}).get("windup", "tm_ready"), 9.0)
			var far := 0.0
			for i in 90:
				m._process(DT)
				if i > 30:
					far = maxf(far, absf(m.legs[0].basis.get_euler().x - (m._ch("stance"))))
			reach.append(far)
			m.get_parent().free()
		check(reach[1] > reach[0] * 0.7, "%s: %.2f rad in the held pose, %.2f without" % [id, reach[1], reach[0]])
