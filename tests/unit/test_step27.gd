extends TestCase
## Step 27: the remaining weapon types (Pierce, Crush, Blast, Force), three families each, and
## every grade up to Omega (GDD 04).


func _root() -> Window:
	return TestCase.tree.root


func _player(family: String) -> PlayerController:
	var pc := PlayerController.new()
	var p := PlayerProgress.new()
	SliceContent.starter_kit(p)
	pc.setup(p, SliceContent.form(&"cindrel"))
	pc.weapon = SliceContent.weapon(family)
	return pc


func _dummy(at: Vector3) -> Combatant:
	var c := Combatant.new()
	c.hit_size = 0.4
	c.position = at
	return c


func test_every_type_has_three_families() -> void:
	eq(SliceContent.FAMILIES.size(), 23, "7 weapon types × 3 families, and the staff and wand")
	var by_type := {}
	var mythic := {}
	for fam in SliceContent.FAMILIES:
		var w := SliceContent.weapon(fam)
		by_type[w.type] = by_type.get(w.type, 0) + 1
		check(not mythic.has(w.mythic_name), "%s has its own mythic name" % fam)
		mythic[w.mythic_name] = true
		check(MoveSets.FAMILIES.has(fam), "%s moves its own way" % fam)
		check(PlayerController.hit_sound(w) in SfxSynth.SOUNDS, "%s has a hit sound" % fam)
	for t in Enums.WeaponType.CAST:
		# Thin Axe moved Blunt -> Slash (W3): Slash has 4 families, Blunt 2.
		eq(by_type.get(t, 0), {Enums.WeaponType.SLASH: 4, Enums.WeaponType.BLUNT: 2}.get(t, 3), "%s families" % Enums.WEAPON_TYPE_NAMES[t])
	# Each type's trait is in its data.
	for fam in ["Spear", "Rapier", "Lance"]:
		check(SliceContent.weapon(fam).line_width > 0.0, "%s thrusts in a line" % fam)
	for fam in ["Warhammer", "Mace", "Flail"]:
		check(SliceContent.weapon(fam).impact_radius > 0.0, "%s lands with an area impact" % fam)
	for fam in ["Launcher", "Lobber", "Burner"]:
		var w := SliceContent.weapon(fam)
		check(w.ranged and w.blast_radius > 0.0, "%s fires rounds that burst" % fam)
	check(SliceContent.weapon("Lobber").lob, "the lobber arcs its shells")
	for fam in ["Gauntlets", "Talons", "Breakers"]:
		check(MoveSets.of(fam).get("dual", false), "%s: a fist in each hand" % fam)
	check(SliceContent.weapon("Lance").reach > SliceContent.weapon("Greatblade").reach, "the lance outreaches every blade")
	check(SliceContent.weapon("Talons").combo.size() > SliceContent.weapon("Twinblades").combo.size(), "talons: the longest combo")
	eq(SliceContent.weapon("Burner").status, Enums.Status.BURN)


func test_pierce_hits_a_line_crush_an_area() -> void:
	var pc := _player("Spear")
	_root().add_child(pc)
	var ahead := _dummy(Vector3(0, 0, -3.2))     # straight down the line, past a sword's reach
	var aside := _dummy(Vector3(1.6, 0, -1.2))   # off to the side, well within a sword's arc
	for d in [ahead, aside]:
		_root().add_child(d)
	var imp := pc.impact_point(pc.weapon.reach)
	check(pc._in_blow(ahead, pc.weapon.reach, pc.weapon.arc_degrees, imp), "the spear reaches down the line")
	check(not pc._in_blow(aside, pc.weapon.reach, pc.weapon.arc_degrees, imp), "but not off to the side")
	pc.weapon = SliceContent.weapon("Longblade")
	check(not pc._in_blow(ahead, pc.weapon.reach, pc.weapon.arc_degrees, imp), "a sword doesn't reach that far")
	check(pc._in_blow(aside, pc.weapon.reach, pc.weapon.arc_degrees, imp), "but sweeps the side")
	# A hammer's head lands ahead and hits all round where it lands, outside its narrow arc.
	pc.weapon = SliceContent.weapon("Warhammer")
	imp = pc.impact_point(pc.weapon.reach)
	var by_head := _dummy(imp + Vector3(2.4, 0, 0))
	_root().add_child(by_head)
	check(not pc._in_arc(by_head, pc.weapon.reach, pc.weapon.arc_degrees), "outside the swing's arc")
	check(pc._in_blow(by_head, pc.weapon.reach, pc.weapon.arc_degrees, imp), "but in the impact")
	for n in [pc, ahead, aside, by_head]:
		n.free()


func test_blast_rounds_burst() -> void:
	var bursts: Array = []
	# Far from the origin, where other tests put their enemies: a projectile hits anything in the
	# "enemies" group, so a stray one in the line of fire bursts the round early (step 263).
	var o := Vector3(7000, 0, 7000)
	var holder := Node3D.new()
	_root().add_child(holder)
	holder.position = o
	var near_one := _dummy(Vector3(0, 0, -3.0))
	near_one.add_to_group("enemies")
	holder.add_child(near_one)
	# A launcher round bursts on the first thing it touches.
	var p := Projectile.fire_blast(holder, o + Vector3(0, 0.9, 0), Vector3.FORWARD, 20.0, 16.0,
		func(at: Vector3): bursts.append(at), Color.WHITE)
	for i in 30:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p._physics_process(1.0 / 60.0)
	eq(bursts.size(), 1, "one burst")
	if bursts.size() == 1:
		var z: float = bursts[0].z - o.z
		check(z > -3.0 and z < -1.5, "at the target (%.2f)" % z)
		near(bursts[0].y, 0.0, 0.01, "on the ground")
	# A lobbed shell sails over it and lands at its range.
	bursts.clear()
	var lob := Projectile.fire_blast(holder, o + Vector3(0, 0.9, 0), Vector3.FORWARD, 14.0, 8.0,
		func(at: Vector3): bursts.append(at), Color.WHITE, true)
	var top := 0.0
	for i in 60:
		if is_instance_valid(lob) and not lob.is_queued_for_deletion():
			lob._physics_process(1.0 / 60.0)
			top = maxf(top, lob.position.y)
	eq(bursts.size(), 1, "the lobbed shell bursts once")
	if bursts.size() == 1:
		near(bursts[0].z - o.z, -8.0, 0.3, "where it was aimed, past the enemy in the way")
	check(top > 2.5, "it arcs up (%.2f m)" % top)
	holder.free()


func test_prime_effects_and_relics_for_every_type() -> void:
	var relic_types := {}
	for r in SliceContent.relics():
		relic_types[r.weapon_type] = true
	for t in Enums.WeaponType.CAST:
		var texts := PrimeUpgrade.effect_texts(t)
		check(texts[0] != "" and texts[2] != "", "%s has Prime effects" % Enums.WEAPON_TYPE_NAMES[t])
		check(relic_types.has(t), "%s has a relic" % Enums.WEAPON_TYPE_NAMES[t])


func test_new_moves_have_their_shapes() -> void:
	# The spear's finisher twirls once round before driving the point home.
	var drive := CreatureModel.eval_keys(CreatureModel.keys_of("sp_drive"), MoveSets.CONTACT["sp_drive"], {})
	check(drive.spin > 6.0 and drive.lunge > 0.7, "spear twirls and drives")
	near(drive.arm - drive.blade + drive.lean, 0.0, 0.01, "the point is level as it lands (the lean made up in the hand)")
	# Thrusts go straight out level; a sweep crosses the body.
	for a in ["sp_thrust", "rp_jab", "rp_lunge", "ln_thrust", "ln_charge"]:
		var p := CreatureModel.eval_keys(CreatureModel.keys_of(a), MoveSets.CONTACT[a], {})
		near(p.arm - p.blade + p.lean, 0.0, 0.05, "%s thrusts level" % a)
		check(p.lunge > 0.3, "%s steps into it" % a)
	# The rapier's jab is the quickest blow; the warhammer's the slowest.
	var jab := CreatureModel.contact_time("rp_jab", MoveSets.length("rp_jab", 0.2))
	var hammer := CreatureModel.contact_time("wh_over", MoveSets.length("wh_over", 0.6))
	check(hammer > 3.5 * jab, "warhammer %.2f s vs rapier %.2f s to contact" % [hammer, jab])
	# The warhammer's quake leaves the ground and lands on the blow.
	var q := CreatureModel.keys_of("wh_quake")
	check(CreatureModel.eval_keys(q, 0.42, {}).air > 0.4, "the quake leaps")
	near(CreatureModel.eval_keys(q, MoveSets.CONTACT["wh_quake"], {}).air, 0.0, 0.001, "and lands on the blow")
	# Fists alternate: the jab leads with the left, the cross with the right.
	var j := CreatureModel.eval_keys(CreatureModel.keys_of("gt_jab"), MoveSets.CONTACT["gt_jab"], {})
	var c := CreatureModel.eval_keys(CreatureModel.keys_of("gt_cross"), MoveSets.CONTACT["gt_cross"], {})
	check(j.off < -1.4 and c.arm < -1.4, "left jab, right cross")
	# Launchers fire level and shove the body back; the lobber points up.
	var la := CreatureModel.eval_keys(CreatureModel.keys_of("la_shot"), MoveSets.CONTACT["la_shot"], {})
	near(la.arm - la.blade, 0.0, 0.05, "the launcher fires level")
	var kick := CreatureModel.eval_keys(CreatureModel.keys_of("la_shot"), 0.34, {})
	check(kick.lunge < -0.3, "and kicks the body back")
	var lo := CreatureModel.eval_keys(CreatureModel.keys_of("lo_shot"), MoveSets.CONTACT["lo_shot"], {})
	check(lo.blade < -1.8, "the lobber aims high")


func _bounds(w: Node3D) -> AABB:
	var box := AABB()
	for i in w.get_child_count():
		var mi := w.get_child(i) as MeshInstance3D
		var b: AABB = mi.transform * mi.mesh.get_aabb()
		box = b if i == 0 else box.merge(b)
	return box


func test_new_weapon_models() -> void:
	var b := {}
	for fam in ["Spear", "Rapier", "Lance", "Warhammer", "Mace", "Flail", "Launcher", "Lobber", "Burner",
			"Gauntlets", "Talons", "Breakers", "Longblade", "Greatblade"]:
		var w := ModelLibrary.weapon_shape(SliceContent.weapon(fam))
		b[fam] = _bounds(w)
		ModelLibrary.discard(w)
	check(b["Lance"].size.z > b["Spear"].size.z and b["Spear"].size.z > b["Greatblade"].size.z, "lance > spear > greatblade")
	check(b["Rapier"].size.y < b["Longblade"].size.y * 1.5 + 0.2 and b["Rapier"].size.z > 1.0, "the rapier is a long needle")
	check(b["Warhammer"].size.y > 0.5 and b["Warhammer"].position.y < -0.25, "the hammer's face stands below the haft")
	check(b["Mace"].size.x > 0.25, "the mace head is ringed with flanges")
	check(b["Flail"].position.y < -0.25, "the flail's ball hangs from its chain")
	check(b["Launcher"].size.x > 0.2 and b["Launcher"].size.z > 1.0, "the launcher is a fat tube")
	check(b["Lobber"].size.x > b["Burner"].size.x, "the lobber's drum is the widest")
	# Fists are worn: short along the weapon's length, long along the arm (Y).
	for fam in ["Gauntlets", "Talons", "Breakers"]:
		check(b[fam].size.z < 0.6 * b[fam].size.y and b[fam].size.y > 0.4, "%s is worn on the fist" % fam)
	check(b["Breakers"].size.x > b["Gauntlets"].size.x, "breakers are the biggest fists")
	check(b["Talons"].position.y < b["Gauntlets"].position.y - 0.1, "talons' claws reach past the knuckles")


func test_every_grade_up_to_omega() -> void:
	eq(Enums.GRADE_NAMES.size(), 7)
	for fam in SliceContent.FAMILIES:
		var last := 0.0
		for g in Enums.GRADE_NAMES.size():
			var w := SliceContent.weapon(fam, g)
			check(w.atk() > last, "%s %s hits harder than the grade below" % [fam, Enums.GRADE_NAMES[g]])
			last = w.atk()
			eq(w.tech_required(), Tuning.GRADE_TECH_REQ[g])
		near(SliceContent.weapon(fam, Enums.Grade.OMEGA).atk(), 420.0 * SliceContent.weapon(fam).atk_mod * (1.0 if SliceContent.weapon(fam).ranged else Tuning.MELEE_ATK_BONUS), 0.01)
	# A tech gate per grade: Omega needs 2600.
	var t := TechProgress.new()
	t.values[Enums.WeaponType.CRUSH] = 2599.0
	check(not t.can_equip(Enums.WeaponType.CRUSH, Enums.Grade.OMEGA), "2599 isn't enough for Omega")
	t.values[Enums.WeaponType.CRUSH] = 2600.0
	check(t.can_equip(Enums.WeaponType.CRUSH, Enums.Grade.OMEGA), "2600 is")
	# High-level Nightmare drops reach Omega (step 276: rarely, and only there); Normal-mode slice levels don't.
	var r := rng()
	var top := 0
	for i in 1000:
		top = maxi(top, LootRoller.grade_for(r, 75, Enums.Mode.NIGHTMARE))
	eq(top, Enums.Grade.OMEGA, "level 75 on Nightmare drops Omega")
	for i in 200:
		check(LootRoller.grade_for(r, 15, Enums.Mode.NORMAL) <= Enums.Grade.BETA, "the slice's Normal band tops out at Beta")
	# An Omega item of a new type saves and loads.
	var p := PlayerProgress.new()
	var g := GearItem.of_weapon(SliceContent.weapon("Lance", Enums.Grade.OMEGA), Enums.Rarity.LEGENDARY, 3)
	p.inventory.add_gear(g)
	var q := SaveService.from_dict(SaveService.to_dict(p))
	var back: GearItem = q.inventory.gear[0]
	eq(back.weapon.family, "Lance")
	eq(back.grade(), Enums.Grade.OMEGA)
	near(back.atk(), g.atk(), 0.01, "same attack after a round trip")
	# The grade shows on the weapon: each grade its own trim, and Omega's is aether.
	var trims := {}
	for gi in Enums.GRADE_NAMES.size():
		var w := ModelLibrary.weapon_shape(SliceContent.weapon("Warhammer", gi))
		var trim := ModelLibrary.weapon_slot_material(w, "dark") as StandardMaterial3D
		check(not trims.has(trim.albedo_color), "%s trim is its own" % Enums.GRADE_NAMES[gi])
		trims[trim.albedo_color] = true
		eq(trim.emission_enabled, gi == Enums.Grade.OMEGA, "%s trim glow" % Enums.GRADE_NAMES[gi])
		ModelLibrary.discard(w)


func test_shop_and_hud_cover_every_type() -> void:
	var shop := Shop.arms_dealer(true)
	var groups := {}
	for e in shop.entries:
		groups[e.group] = true
	eq(groups.size(), 8, "the arms dealer stocks every weapon type")
	var pc := _player("Mace")
	var page := GameMenus._buy_page(own(MenuScreen.new()), pc, shop)
	eq(page.size(), 8, "its buy page starts with a page per type")
	var t := pc.progress.tech
	t.values[Enums.WeaponType.PIERCE] = 120.0
	var line := Hud.tech_line(t, Enums.WeaponType.CRUSH)
	check(line.contains("Pierce 120") and line.contains("Crush 0") and line.contains("Cast"), line)
	check(not line.contains("Force"), "untrained types stay off the HUD: " + line)
	pc.free()


## The weapon really points level as the blow lands, in the model, not just in the channels: a
## forward lean tips the whole arm down, so the hand tips the weapon up to make up for it.
func test_thrusts_and_shots_land_level() -> void:
	var rows := [["Spear", ["sp_thrust", "sp_drive"]], ["Rapier", ["rp_jab", "rp_lunge", "rp_fleche"]],
		["Lance", ["ln_thrust", "ln_charge"]], ["Longblade", ["lb_thrust"]], ["Thin Axe", ["ta_lunge"]],
		["Handcannon", ["hc_shot"]], ["Launcher", ["la_shot"]], ["Burner", ["bn_shot"]]]
	for r in rows:
		for a in r[1]:
			var m := ModelLibrary.build(&"cindrel", Color.WHITE, Enums.Element.FIRE)
			_root().add_child(m)
			m._ready()
			m.hold(ModelLibrary.weapon_shape(SliceContent.weapon(r[0])))
			m.trigger(a, 1.0)
			var t := CreatureModel.contact_time(a, 1.0)
			for i in 20:
				m._process(t / 20.0)
			var f := -(m.find_child("Weapon", true, false) as Node3D).global_transform.basis.z.normalized()
			var pitch := rad_to_deg(asin(f.y))
			check(absf(pitch) < 10.0, "%s %s points level at contact (%.0f°)" % [r[0], a, pitch])
			m.free()
