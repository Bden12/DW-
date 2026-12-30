extends TestCase
## Step 614: a player form's body stays in one piece whatever a move does with it. The torso is thrown forward by a lunge; the hip
## joints go with it, one foot steps out under the body and the other is left behind on its toes, as far as the leg reaches.

const FORMS := [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]
const DT := 1.0 / 60.0


class Runner:
	extends Node3D
	var velocity := Vector3.ZERO


func _stand(id: StringName, speed := 0.0) -> CreatureModel:
	var r := Runner.new()
	tree.root.add_child(r)
	var f := SliceContent.form(id)
	var m := ModelLibrary.build(f.id, f.color, f.element)
	m.mover = r
	r.add_child(m)
	m.set_process(false)     # the test turns the crank
	r.velocity = Vector3(0, 0, -speed)
	for i in 60:
		m._process(DT)
	return m


## How far the hip joint of leg n is from where the body has it.
func _gap(m: CreatureModel, n: int) -> float:
	var k := m.knees[n]
	return (m.hips.transform * (k.rest - m._hips_rest)).distance_to(k.leg.position)


func _moves() -> Array:
	var out := MoveSets.KEYS.keys()
	out.append_array(EvolutionMoves.KEYS.keys())
	out.append_array(["attack", "attack2", "charge", "shoot", "hit"])
	return out


## The ball of a foot in the model's space.
func _ball(m: CreatureModel, n: int) -> Vector3:
	var k := m.knees[n]
	return k.leg.transform * k.shin.transform * k.foot.transform * Vector3(0, -k._sole.y, k._sole.x)


func test_the_legs_stay_on_the_body() -> void:
	for id in FORMS:
		for speed in [0.0, 5.0]:
			var m := _stand(id, speed)
			var gait := 0.0
			for i in 60:
				m._process(DT)
				gait = maxf(gait, maxf(_gap(m, 0), _gap(m, 1)))
			var worst := {}
			for act: String in _moves():
				m.trigger(act, 0.5)
				var off := 0.0
				var low := 0.0
				for i in 30:
					m._process(DT)
					for n in 2:
						off = maxf(off, _gap(m, n))
						low = minf(low, _ball(m, n).y)
				for i in 12:
					m._process(DT)
				worst[act] = off / m._leg_len
				check(off < gait + 0.06 * m._leg_len, "%s %s at %d m/s: a leg comes %.2f leg lengths off the body (%.3f m)" % [id, act, speed, off / m._leg_len, off])
				check(low > -0.05, "%s %s at %d m/s: a foot goes %.3f m into the ground" % [id, act, speed, -low])
			var names := worst.keys()
			names.sort_custom(func(a: String, b: String) -> bool: return worst[a] > worst[b])
			print("  %s at %d m/s: leg %.2f m, gait %.2f; worst %s" % [id, speed, m._leg_len, gait / m._leg_len,
				", ".join(names.slice(0, 5).map(func(a: String) -> String: return "%s %.2f" % [a, worst[a]]))])
			m.get_parent().free()


func test_a_lunge_stands_on_the_ground() -> void:
	for id in FORMS:
		for act: String in ["ln_charge", "ln_drive", "rp_fleche", "sp_drive", "ta_lunge", "lb_thrust"]:
			var m := _stand(id)
			m.trigger(act, 0.6)
			var wide := 0.0
			var high := 0.0
			for i in 36:
				m._process(DT)
				var a := _ball(m, 0)
				var b := _ball(m, 1)
				if m._ch("air") < 0.02 and m._ch("lunge") > 0.4 * m._leg_len:
					wide = maxf(wide, absf(a.z - b.z) / m._leg_len)
					high = maxf(high, minf(a.y, b.y))
			print("  %s %s: feet %.2f leg lengths apart, the lower one %.3f m up" % [id, act, wide, high])
			check(high < 0.04, "%s %s: both feet are off the ground (%.3f m)" % [id, act, high])
			check(wide > 0.5, "%s %s: it stands in the lunge with its feet only %.2f leg lengths apart" % [id, act, wide])
			m.get_parent().free()
