extends TestCase
## Step 20: each weapon family has its own moves (MoveSets, docs/art/README.md §7).


const MELEE := ["Longblade", "Twinblades", "Greatblade", "Double-Head Axe", "Honed Axe", "Thin Axe",
	"Spear", "Rapier", "Lance", "Warhammer", "Mace", "Flail", "Gauntlets", "Talons", "Breakers", "Staff", "Wand"]
const GUNS := ["Handcannon", "Rifle", "Scattergun", "Launcher", "Lobber", "Burner"]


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
		eq(SliceContent.weapon(fam).ranged, fam in GUNS or fam == "Wand",   # a wand throws bolts out of a melee-style combo (step 535)
			 "%s: moves match melee/ranged" % fam)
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
				if ch in ["spin", "arm"]:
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
	check(r.arm < -1.0 and r.off > -0.8 and l.off < -1.0 and l.arm > -0.8, "right cuts with the right, left with the left")
	# Sweeps really sweep: the Greatblade crosses from one side to the other.
	var gb := CreatureModel.keys_of("gb_sweep")
	check(gb[0][1].arm_yaw < -1.0 and CreatureModel.eval_keys(gb, 0.76, {}).arm_yaw > 1.0, "the greatblade sweeps across")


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


## The weapon model's bounds (in its own space: -Z along the blade, +Y up when held at rest).
func _bounds(w: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in w.get_children():
		if mi is MeshInstance3D:
			var b: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).mesh.get_aabb()
			box = b if first else box.merge(b)
			first = false
	return box


func test_every_family_has_its_own_model() -> void:
	var shapes := {}
	var b := {}
	for fam in MELEE + GUNS:
		var w := ModelLibrary.weapon_shape(SliceContent.weapon(fam))
		b[fam] = _bounds(w)
		var sig := "%d %s" % [w.get_child_count(), str(b[fam].size.snapped(Vector3.ONE * 0.01))]
		check(not shapes.has(sig), "%s looks different from %s" % [fam, shapes.get(sig, "")])
		shapes[sig] = fam
		ModelLibrary.discard(w)
	# Swords: flat (their edges lead a sweep), and sized to their weight.
	for fam in ["Longblade", "Twinblades", "Greatblade"]:
		check(b[fam].size.x > 2.0 * b[fam].size.y * 0.5, "%s is a flat blade" % fam)
	check(b["Greatblade"].size.z > b["Longblade"].size.z and b["Longblade"].size.z > b["Twinblades"].size.z,
			"greatblade > longblade > twinblades")
	# Axes: blades stand off the haft so the edge leads a chop; two heads on the Double-Head Axe.
	for fam in ["Double-Head Axe", "Honed Axe", "Thin Axe"]:
		check(b[fam].position.y < -0.15, "%s has a blade below the haft" % fam)
	check(b["Double-Head Axe"].end.y > 0.25, "and the double-head one above as well")
	check(b["Honed Axe"].size.y > b["Thin Axe"].size.y, "the honed head is heavier than the thin one")
	check(b["Thin Axe"].size.z > b["Double-Head Axe"].size.z and b["Thin Axe"].size.z > b["Honed Axe"].size.z,
			"the thin axe reaches furthest")
	# Guns: the rifle is long, the handcannon short and fat, the scattergun double-barrelled.
	check(b["Rifle"].size.z > b["Scattergun"].size.z and b["Scattergun"].size.z > b["Handcannon"].size.z, "gun lengths")
	check(b["Handcannon"].size.x > b["Rifle"].size.x, "the handcannon is fatter than the rifle")
	# Families are tinted apart; something unknown still gets a shape by its type.
	var la := ModelLibrary.weapon_shape(SliceContent.weapon("Double-Head Axe"))
	var lb := ModelLibrary.weapon_shape(SliceContent.weapon("Thin Axe"))
	var ca := _metal_colour(la)
	var cb := _metal_colour(lb)
	check(not ca.is_equal_approx(cb), "axe metals differ")
	ModelLibrary.discard(la)
	ModelLibrary.discard(lb)
	var odd := WeaponDef.new()
	odd.family = "Mystery Maul"
	odd.type = Enums.WeaponType.BLUNT
	var o := ModelLibrary.weapon_shape(odd)
	check(o.get_child_count() > 0, "an unknown family still gets a stand-in")
	o.free()


## The colour of a weapon's steel (its "metal" slot).
func _metal_colour(w: Node3D) -> Color:
	var m := ModelLibrary.weapon_slot_material(w, "metal") as StandardMaterial3D
	check(m != null, "the weapon has a metal slot")
	return m.albedo_color if m else Color.BLACK


func test_every_family_has_a_modelled_weapon() -> void:
	# Step 64: each family is a Blender model (tools/blender/build_weapons.py), not the primitive stand-in.
	for fam in SliceContent.FAMILIES:
		var mesh := ModelLibrary._weapon_mesh(fam)
		check(mesh != null, "%s has art/weapons/<family>.glb" % fam)
		if mesh == null:
			continue
		for g in Enums.GRADE_NAMES.size():   # what one grade shows: a file may hold three shapes (step 625)
			var shown := ModelLibrary._weapon_mesh_at(fam, g)
			var tris := 0
			for i in shown.get_surface_count():
				tris += (shown.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			check(tris >= 300 and tris <= 3000, "%s grade %d: %d triangles is a held weapon's size" % [fam, g, tris])
		check(mesh.get_surface_count() >= 3, "%s wears at least three materials" % fam)


func test_big_forms_hold_bigger_weapons() -> void:
	var w := SliceContent.weapon("Double-Head Axe")
	var small := ModelLibrary.build(&"cindrel", Color.WHITE, Enums.Element.FIRE)
	var big := ModelLibrary.build(&"magmaul", Color.WHITE, Enums.Element.FIRE)
	small.hold(ModelLibrary.weapon_shape(w))
	big.hold(ModelLibrary.weapon_shape(w))
	var a := (small.find_child("Weapon", true, false) as Node3D).scale.x
	var b := (big.find_child("Weapon", true, false) as Node3D).scale.x
	check(b > 1.25 * a, "Magmaul's axe is sized to Magmaul (%.2f vs %.2f)" % [b, a])
	small.free()
	big.free()


func test_swing_arc_fades_at_its_edges() -> void:
	# Step 45 (B): the swing arc is a soft sector, not a hard disc: no alpha at the rim or the ends,
	# and nothing wider than the weapon's reach.
	for deg in [90.0, 160.0, 360.0]:
		var m := PlayerController.arc_mesh(2.0, deg)
		var arr := m.surface_get_arrays(0)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var peak := 0.0
		for i in verts.size():
			var p := Vector2(verts[i].x, verts[i].z)
			check(p.length() <= 2.001, "arc %d stays inside the reach" % deg)
			if p.length() > 1.999:
				check(cols[i].a < 0.001, "arc %d fades to nothing at the rim" % deg)
			if deg < 360.0 and absf(rad_to_deg(Vector2(0, -1).angle_to(p))) > deg * 0.5 - 0.5:
				check(cols[i].a < 0.001, "arc %d fades to nothing at its ends" % deg)
			peak = maxf(peak, cols[i].a)
		check(peak > 0.9, "arc %d has a bright band" % deg)
	check(PlayerController.ARC_PEAK <= 0.6, "the arc never goes near opaque")


func test_thin_axe_is_slash_and_pairs_with_slash_relics() -> void:
	var axe := SliceContent.weapon("Thin Axe")
	eq(axe.type, Enums.WeaponType.SLASH, "the thin axe is a slash weapon")
	var echo := false
	for r in SliceContent.relics():
		if r.weapon_type == Enums.WeaponType.SLASH:
			check(r.active_for(axe), "%s works on the thin axe" % r.display_name)
			echo = true
		else:
			check(not r.active_for(axe), "%s is inactive on the thin axe (loads, does nothing)" % r.display_name)
	check(echo, "slash relics exist")


func test_grades_dress_each_family_differently() -> void:
	# Step 138: each family has its own trim ladder; Omega's aether is shared; no two grades alike.
	for fam in SliceContent.FAMILIES:
		check(ModelLibrary.FAMILY_GRADE_TRIM.has(fam), "%s has a trim ladder" % fam)
		var seen := []
		for g in Enums.GRADE_NAMES.size():
			var c := ModelLibrary.grade_trim(fam, g)
			check(not seen.has(c), "%s: grade %d has its own trim" % [fam, g])
			seen.append(c)
		check(ModelLibrary.grade_trim(fam, Enums.Grade.OMEGA) == ModelLibrary.GRADE_TRIM[Enums.Grade.OMEGA],
			"%s: Omega is the shared aether" % fam)
	check(ModelLibrary.grade_trim("Rapier", 2) != ModelLibrary.grade_trim("Warhammer", 2), "families' ladders differ")


func test_grades_add_parts_without_reach() -> void:
	# Step 138: every grade adds a small part (build_weapons.py tier()), none past the family's reach.
	for fam in SliceContent.FAMILIES:
		var last := -1
		var alpha := ModelLibrary._weapon_mesh_at(fam, 0)
		if alpha == null:
			continue
		for g in Enums.GRADE_NAMES.size():
			var m := ModelLibrary._weapon_mesh_at(fam, g)
			var tris := 0
			for i in m.get_surface_count():
				tris += (m.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			check(tris > last or fam in SHAPED, "%s: grade %d adds a part (%d triangles)" % [fam, g, tris])
			last = tris
		var a := alpha.get_aabb()
		var o := ModelLibrary._weapon_mesh_at(fam, Enums.Grade.OMEGA).get_aabb()
		var worn: bool = fam in ["Gauntlets", "Talons", "Breakers"]   # fist weapons reach along -y
		check(o.position.z >= a.position.z - 0.005 and (not worn or o.position.y >= a.position.y - 0.005),
			"%s: Omega reaches no further than Alpha" % fam)
	var w := ModelLibrary.weapon_shape(SliceContent.weapon("Longblade", Enums.Grade.DELTA))
	check(ModelLibrary.weapon_slot_material(w, "dark") != null, "tier slots still dress by their base slot")
	ModelLibrary.discard(w)


## Families with a model of their own at every grade (build_weapons.py `w.shape(g)`, steps 625 and 630; the owner wants
## all of them). The others are still one shape for every grade.
const SHAPED := ["Twinblades", "Longblade", "Greatblade", "Double-Head Axe", "Honed Axe", "Thin Axe",
	"Spear", "Rapier", "Lance", "Warhammer", "Mace", "Flail",
	"Rifle", "Handcannon", "Scattergun", "Launcher", "Lobber", "Burner",
	"Gauntlets", "Talons", "Breakers", "Staff", "Wand"]


## The blade's outline at one grade: the corners of its steel, sorted, without the parts a grade stacks on.
func _steel(fam: String, grade: int) -> PackedVector3Array:
	var m := ModelLibrary._weapon_mesh_at(fam, grade)
	var out := PackedVector3Array()
	for i in m.get_surface_count():
		if ModelLibrary._slot_base(ModelLibrary._surface_slot(m, i)) == "metal":
			out.append_array(m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
	out.sort()
	return out


func test_slots_say_which_grades_show_them() -> void:
	eq(ModelLibrary._slot_grades("metal"), Vector2i(0, 6), "an untagged slot shows at every grade")
	eq(ModelLibrary._slot_grades("dark_g3"), Vector2i(3, 6), "a tier part shows from its grade up")
	eq(ModelLibrary._slot_grades("metal_g0to2"), Vector2i(0, 2), "a shape's slot stops at its last grade")
	eq(ModelLibrary._slot_base("metal_g3to4"), "metal", "and dresses by its base slot")
	eq(ModelLibrary._slot_base("edge"), "edge", "an untagged slot is its own base")


func test_each_grade_gets_its_shape() -> void:
	# Step 630: a shaped family has seven silhouettes; the rest keep one.
	for fam in SliceContent.FAMILIES:
		var full := ModelLibrary._weapon_mesh(fam)
		var ranged := false
		for i in full.get_surface_count():
			ranged = ranged or ModelLibrary._slot_grades(ModelLibrary._surface_slot(full, i)).y < Enums.Grade.OMEGA
		eq(ranged, fam in SHAPED, "%s: %s" % [fam, "a shape a grade" if fam in SHAPED else "one shape for every grade"])
	for fam in SHAPED:
		var seen := []
		for g in Enums.GRADE_NAMES.size():
			var steel := _steel(fam, g)
			check(steel.size() > 0, "%s: grade %d has a blade" % [fam, g])
			check(not seen.has(steel), "%s: grade %d has a silhouette of its own" % [fam, g])
			seen.append(steel)
			check(not ModelLibrary._weapon_mesh_at(fam, g).has_meta(ShadowShape.KEY),
				"%s: grade %d doesn't cast the baked shadow of every shape at once (step 622)" % [fam, g])


func _untagged_slot(m: Mesh, slot: String) -> bool:
	for i in m.get_surface_count():
		if ModelLibrary._surface_slot(m, i) == slot:
			return true
	return false


func test_shapes_keep_the_familys_reach_and_grip() -> void:
	for fam in SHAPED:
		var a := ModelLibrary._weapon_mesh_at(fam, 0).get_aabb()
		var worn: bool = fam in ["Gauntlets", "Talons", "Breakers"]
		for g in Enums.GRADE_NAMES.size():
			var m := ModelLibrary._weapon_mesh_at(fam, g)
			var b := m.get_aabb()
			if worn:   # a fist reaches down the arm
				check(absf(b.position.y - a.position.y) <= 0.005, "%s grade %d: Alpha's reach (%.3f vs %.3f)" % [fam, g, b.position.y, a.position.y])
				check(absf(b.end.y - a.end.y) <= 0.005, "%s grade %d: Alpha's cuff (%.3f vs %.3f)" % [fam, g, b.end.y, a.end.y])
				check(_untagged_slot(m, "cloth"), "%s grade %d: the shared cuff is on the arm" % [fam, g])
				continue
			check(absf(b.position.z - a.position.z) <= 0.005, "%s grade %d: Alpha's reach (%.3f vs %.3f)" % [fam, g, b.position.z, a.position.z])
			check(absf(b.end.z - a.end.z) <= 0.005, "%s grade %d: Alpha's length behind the hand" % [fam, g])
			var grip := AABB()
			for i in m.get_surface_count():
				if ModelLibrary._surface_slot(m, i) == "grip":
					var arr: PackedVector3Array = m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
					grip = AABB(arr[0], Vector3.ZERO)
					for v in arr:
						grip = grip.expand(v)
			check(grip.has_point(Vector3.ZERO), "%s grade %d: the shared grip is at the hand" % [fam, g])


func test_both_hands_hold_the_grades_shape() -> void:
	for g in [Enums.Grade.ALPHA, Enums.Grade.DELTA, Enums.Grade.OMEGA]:
		var m := ModelLibrary.build(&"pyrefang", Color.WHITE, Enums.Element.FIRE)
		var w := SliceContent.weapon("Twinblades", g)
		m.hold(ModelLibrary.weapon_shape(w))
		m.hold_off(ModelLibrary.weapon_shape(w))
		var want := ModelLibrary._weapon_mesh_at("Twinblades", g)
		for hand in ["Weapon", "WeaponOff"]:
			var held := m.find_child(hand, true, false).get_node("Mesh") as MeshInstance3D
			check(held.mesh == want, "grade %d: %s has the grade's shape" % [g, hand])
		ModelLibrary.discard(m)


func test_omega_weapons_have_an_aura() -> void:
	# Step 138: Omega weapons carry an aether aura (haze + rising motes); lower grades don't.
	for fam in ["Longblade", "Rifle", "Gauntlets"]:
		var o := ModelLibrary.weapon_shape(SliceContent.weapon(fam, Enums.Grade.OMEGA))
		var z := ModelLibrary.weapon_shape(SliceContent.weapon(fam, Enums.Grade.ZETA))
		check(o.find_child("OmegaAura", true, false) != null, "%s Omega has an aura" % fam)
		check(z.find_child("OmegaAura", true, false) == null, "%s Zeta has none" % fam)
		o.free()
		z.free()
