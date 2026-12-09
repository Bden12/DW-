extends TestCase
## Step 20: each weapon family has its own moves (MoveSets, docs/art/README.md §7).


const MELEE := ["Longblade", "Twinblades", "Greatblade", "Double-Head Axe", "Honed Axe", "Thin Axe"]
const GUNS := ["Handcannon", "Rifle", "Scattergun"]


func _actions(family: String) -> Array:
	var s := MoveSets.of(family)
	var out: Array = [s.windup]
	if family in GUNS:
		out.append(s.shot)
	else:
		out.append_array(s.combo)
		out.append(s.finisher)
		out.append(s.charge)
	return out


func test_every_family_has_its_own_moves() -> void:
	var seen := {}
	for fam in MELEE + GUNS:
		check(MoveSets.FAMILIES.has(fam), "%s has a move set" % fam)
		eq(SliceContent.weapon(fam).ranged, fam in GUNS, "%s: moves match melee/ranged" % fam)
		for a in _actions(fam):
			check(not CreatureModel.keys_of(a).is_empty(), "%s: %s is keyed" % [fam, a])
			if a in MoveSets.HOLDS:
				continue
			var c := CreatureModel.contact_time(a, 1.0)
			check(c > 0.05 and c < 0.6, "%s: %s has a contact frame (%.2f)" % [fam, a, c])
			var r: Array = MoveSets.TIME.get(a, [0.0, 0.0])
			check(r[0] > 0.0 and r[0] < r[1], "%s: %s has a time range" % [fam, a])
		# The whole combo (or shot) as a sequence: no two families look the same.
		var w := SliceContent.weapon(fam)
		var seq := []
		for i in w.combo.size():
			seq.append(MoveSets.combo_action(fam, i, w.combo.size()) if not w.ranged else MoveSets.of(fam).shot)
		var sig: String = str(seq) + MoveSets.of(fam).windup
		check(not seen.has(sig), "%s moves differently from %s" % [fam, seen.get(sig, "")])
		seen[sig] = fam
	check(MoveSets.of("Unknown Thing").finisher == "charge", "anything else uses the shared swings")


func test_combo_order() -> void:
	eq(MoveSets.combo_action("Twinblades", 0, 6), "tw_r")
	eq(MoveSets.combo_action("Twinblades", 1, 6), "tw_l", "the hands alternate")
	eq(MoveSets.combo_action("Twinblades", 5, 6), "tw_cross", "the last hit is the finisher")
	eq(MoveSets.combo_action("Greatblade", 2, 3), "gb_slam")
	eq(MoveSets.combo_action("Longblade", 2, 4), "lb_thrust")
	eq(MoveSets.combo_action("Longblade", 3, 4), "lb_rise")


## Every move sweeps through something: between its anticipation and its contact frame some
## channel travels a long way (a sweep, a chop, a turn, a recoil), and it ends back at rest.
func test_moves_travel_and_settle() -> void:
	for fam in MELEE + GUNS:
		for a in _actions(fam):
			if a in MoveSets.HOLDS:
				continue
			var keys := CreatureModel.keys_of(a)
			var first: Dictionary = keys[0][1]
			var contact := CreatureModel.eval_keys(keys, CreatureModel.contact_time(a, 1.0), {})
			var travel := 0.0
			for ch in contact:
				travel = maxf(travel, absf(contact[ch] - first.get(ch, 0.0)))
			if fam in GUNS:
				travel = maxf(travel, absf(first.get("arm", 0.0)))   # the gun comes up from the hip
			check(travel > 0.5, "%s: %s moves (%.2f)" % [fam, a, travel])
			var end := CreatureModel.eval_keys(keys, 1.0, {})
			for ch in end:
				var v: float = end[ch]
				if ch == "spin":
					v = wrapf(v, -PI, PI)   # a full turn ends facing the same way
				near(v, 0.0, 0.001, "%s: %s settles (%s)" % [fam, a, ch])


func test_weight_is_in_the_timing() -> void:
	# A heavy weapon loads up for longer before it lands than a light one.
	var light := CreatureModel.contact_time("tw_r", MoveSets.length("tw_r", 0.18))
	var heavy := CreatureModel.contact_time("gb_sweep", MoveSets.length("gb_sweep", 0.55))
	check(heavy > 2.5 * light, "greatblade %.2f s to contact vs twinblades %.2f s" % [heavy, light])
	check(MoveSets.length("gb_slam", 10.0) <= 0.85 and MoveSets.length("tw_r", 0.0) >= 0.22, "times stay in range")
	# Every hit lands before the next can start.
	for fam in MELEE:
		var w := SliceContent.weapon(fam)
		for i in w.combo.size():
			var a := MoveSets.combo_action(fam, i, w.combo.size())
			var cd := w.swing_time * (1.6 if i == w.combo.size() - 1 else 1.0)
			check(CreatureModel.contact_time(a, MoveSets.length(a, cd)) < cd + 0.001,
					"%s hit %d lands before the next press" % [fam, i + 1])


func test_shapes() -> void:
	# Guns are level as they fire: the arm points forward and the gun tilts back to match.
	for a in ["hc_shot", "rf_shot", "sg_shot"]:
		var p := CreatureModel.eval_keys(CreatureModel.keys_of(a), MoveSets.CONTACT[a], {})
		near(p.arm - p.blade, 0.0, 0.05, "%s fires level" % a)
		var kick := CreatureModel.eval_keys(CreatureModel.keys_of(a), MoveSets.CONTACT[a] + 0.15, {})
		check(kick.arm < p.arm - 0.1, "%s kicks the muzzle up" % a)
	# The Double-Head Axe hits all round: its finisher turns the body a full circle.
	var spin := CreatureModel.eval_keys(CreatureModel.keys_of("da_spin"), 0.7, {})
	check(spin.spin > TAU, "the axe spins all the way round")
	# The Honed Axe leaps: off the ground at the top, down by the contact frame.
	var keys := CreatureModel.keys_of("ha_leap")
	check(CreatureModel.eval_keys(keys, 0.42, {}).air > 0.3, "the leap leaves the ground")
	near(CreatureModel.eval_keys(keys, MoveSets.CONTACT["ha_leap"], {}).air, 0.0, 0.001, "and lands on the blow")
	# Twinblades cut with each hand in turn.
	var r := CreatureModel.eval_keys(CreatureModel.keys_of("tw_r"), 0.3, {})
	var l := CreatureModel.eval_keys(CreatureModel.keys_of("tw_l"), 0.3, {})
	check(r.arm_yaw > 0.5 and l.off_yaw > 0.5, "right cuts with the right, left with the left")
	# Sweeps really sweep: the Greatblade crosses from one side to the other.
	var gb := CreatureModel.keys_of("gb_sweep")
	check(gb[0][1].arm_yaw < -1.0 and CreatureModel.eval_keys(gb, 0.44, {}).arm_yaw > 1.0, "the greatblade sweeps across")


func test_the_model_plays_them() -> void:
	var m := ModelLibrary.build(&"pyrefang", Color.WHITE, Enums.Element.FIRE)
	m._ready()
	var w := SliceContent.weapon("Twinblades")
	m.hold(ModelLibrary.weapon_shape(w))
	m.hold_off(ModelLibrary.weapon_shape(w))
	check(m.find_child("hand_l", true, false) != null, "a hand for the second blade")
	check(m.find_child("WeaponOff", true, false) != null, "twinblades: a blade in each hand")
	m.trigger("da_spin", 0.6)
	m._process(0.6 * 0.6)
	check(absf(m.rotation.y) > 2.0, "the body turns in a spin (%.2f)" % m.rotation.y)
	m._process(0.6)
	near(wrapf(m.rotation.y, -PI, PI), 0.0, 0.01, "and faces front again after")
	m.trigger("hc_shot", 0.3)
	m._process(0.03)
	var gun := m.find_child("Weapon", true, false) as Node3D
	check(gun.rotation.x < -0.3, "the gun tilts in the hand to stay level")
	# A held wind-up holds; a flinch doesn't break it or a family move.
	m.trigger("gb_windup", 60.0)
	m._process(0.4)
	var held: float = m._pose.get("arm", 0.0)
	m._process(1.5)
	near(m._pose.get("arm", 0.0), held, 0.15, "the wind-up holds")
	m.trigger("hit")
	eq(m.current_action(), "gb_windup", "a flinch doesn't break a wind-up")
	m.trigger("ta_lunge", 0.5)
	m.trigger("hit")
	eq(m.current_action(), "ta_lunge", "or a swing")
	m.hold_off(null)
	check(m.find_child("WeaponOff", true, false) == null, "a single weapon empties the other hand")
	m.free()


func test_player_uses_its_family() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon("Honed Axe")
	eq(pc.moves().finisher, "ha_leap")
	eq(pc.moves().windup, "ha_windup")
	pc.weapon = SliceContent.weapon("Rifle")
	eq(pc.moves().shot, "rf_shot")
	pc.free()
