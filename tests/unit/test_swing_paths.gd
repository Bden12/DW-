extends TestCase
## Step 394: where each melee weapon really goes (SwingPath, art README §7, Swing paths), measured on
## the model in every form's hands: the blow lands in front, moving, edge first, above the floor.

const FORMS := [&"cindrel", &"pyrefang", &"magmaul"]
## Thrusts and straight punches land at full stretch, so the point has all but stopped.
const STRAIGHT := ["lb_thrust", "ta_lunge", "sp_thrust", "sp_high", "sp_drive", "rp_jab", "rp_lunge", "rp_stab",
	"rp_fleche", "ln_thrust", "ln_drive", "ln_charge", "gt_jab", "gt_cross", "gt_burst", "br_drive",
	"wd_flick", "wd_back", "wd_star", "wd_volley"]   # a wand ends each flick pointed at the target: its bolt does the rest


## Driven into the ground foot first, upright: the head reaches nobody, the burst round you does (the staff, step 528).
const PLANTED := {"st_plant": 0.74}   # how far the foot is behind the hand (m, on a 1.6 m body)


func _check_planted(form: StringName, fam: String, action: String, tag: String) -> void:
	var tr := SwingPath.trace(form, fam, action)
	var c := clampi(roundi(tr.contact * SwingPath.STEPS), 1, SwingPath.STEPS - 1)
	var g := Vector3(tr.hands[0].grip[c][0], tr.hands[0].grip[c][1], tr.hands[0].grip[c][2])
	var up := (Vector3(tr.hands[0].tip[c][0], tr.hands[0].tip[c][1], tr.hands[0].tip[c][2]) - g).normalized()
	check(up.y > 0.85, "%s: stands upright as it lands (%.2f)" % [tag, up.y])
	var foot: Vector3 = g - up * PLANTED[action] * ModelLibrary.weapon_scale(form)
	check(absf(foot.y) < 0.25, "%s: its foot is on the ground (%.2f m)" % [tag, foot.y])


func _families() -> Array:
	return MoveSets.FAMILIES.keys().filter(func(f): return not MoveSets.FAMILIES[f].has("shot"))


func test_swings_go_through_the_target() -> void:
	for form in FORMS:
		for fam in _families():
			var s := MoveSets.of(fam)
			var done := {}
			for a in s.combo + [s.finisher, s.charge]:
				if done.has(a):
					continue
				done[a] = true
				var m := SwingPath.measure(SwingPath.trace(form, fam, a, s.windup if a == s.charge and a != s.finisher else ""))
				var tag := "%s %s %s" % [form, fam, a]
				check(absf(m.side) < 30.0, "%s: lands in front (%.0f deg off)" % [tag, m.side])
				if a in PLANTED:
					_check_planted(form, fam, a, tag)
				else:
					check(m.reach > 0.9, "%s: reaches out (%.2f m)" % [tag, m.reach])
				check(m.low > -0.2, "%s: stays out of the floor (%.2f m)" % [tag, m.low])
				if not a in STRAIGHT:
					check(m.speed > 0.4, "%s: still moving as it lands (%.2f of its fastest)" % [tag, m.speed])
					check(m.edge > 0.65, "%s: the edge leads, not the flat (%.2f)" % [tag, m.edge])


## Every family has its own moves; no two weapons' combos trace the same paths.
func test_every_weapon_swings_its_own_way() -> void:
	var owner := {}
	var traces := {}
	for fam in _families():
		var s := MoveSets.of(fam)
		traces[fam] = []
		var seen := {}
		for a in s.combo + [s.finisher]:
			check(owner.get(a, fam) == fam, "%s is %s's own, not shared with %s" % [a, fam, owner.get(a, "")])
			owner[a] = fam
			if not seen.has(a):
				seen[a] = true
				traces[fam].append(SwingPath.trace(&"pyrefang", fam, a))
	var fams := traces.keys()
	for i in fams.size():
		for j in range(i + 1, fams.size()):
			var d := (_apart(traces[fams[i]], traces[fams[j]]) + _apart(traces[fams[j]], traces[fams[i]])) * 0.5
			check(d > 0.35, "%s and %s swing differently (%.2f apart)" % [fams[i], fams[j], d])


## The mean, over one combo's swings, of how far each is from the other combo's nearest.
func _apart(a: Array, b: Array) -> float:
	var sum := 0.0
	for x in a:
		var best := INF
		for y in b:
			best = minf(best, SwingPath.difference(x, y))
		sum += best
	return sum / a.size()
