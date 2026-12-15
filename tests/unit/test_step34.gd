extends TestCase
## Step 34: elemental affinities (GDD 17 B). A second roll next to rank: the odds, what an
## affinity changes (element, resistances, rewards, name), the status its blows carry, the field
## its specials leave, its look and its resistance-leaning drops.


func _player() -> PlayerController:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	return pc


func _enemy(kind: String, aff: int, variant: Enums.Variant = Enums.Variant.NORMAL) -> Enemy:
	var e := Enemy.new()
	e.setup(kind, 5, variant, 7, Enums.Mode.NORMAL, aff)
	return e


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func test_the_four_affinities() -> void:
	eq(Affinity.DATA.size(), 4, "Venom, Ember, Frost and Shade")
	eq(Affinity.name_of(Affinity.Kind.SHADE), "Shade", "Shade is the fourth (Storm is not built)")
	for k in Affinity.DATA:
		var d: Dictionary = Affinity.DATA[k]
		check(Tuning.STATUSES.has(d.status), "%s carries a real status" % Affinity.name_of(k))
		check(d.element != d.weak, "%s: its weakness is another element" % Affinity.name_of(k))
		check(UiIcon.KINDS.has(UiIcon.status_kind(d.status)), "%s has a glyph" % Affinity.name_of(k))
	eq(Affinity.data(Affinity.Kind.VENOM).status, Enums.Status.POISON)
	eq(Affinity.data(Affinity.Kind.EMBER).status, Enums.Status.BURN)
	eq(Affinity.data(Affinity.Kind.FROST).status, Enums.Status.CHILL)
	eq(Affinity.data(Affinity.Kind.SHADE).status, Enums.Status.WEAKEN)


func test_frost_is_ice_white_not_friendly_blue() -> void:
	var d := Affinity.data(Affinity.Kind.FROST)
	for c: Color in [d.tint, d.rim, d.glow]:
		check(c.r > 0.65 and c.g > 0.85, "Frost reads white-cyan (%s)" % c)
		check(c.b - c.r < 0.35, "never the Rare rank's / friendly blue (%s)" % c)
	var ember := Affinity.data(Affinity.Kind.EMBER)
	check(ember.rim.r > ember.rim.b + 0.5, "Ember is red-orange: red is danger")


func test_odds_by_mode_and_rank() -> void:
	near(Affinity.chance(Enums.Variant.NORMAL, Enums.Mode.NORMAL), 0.12)
	near(Affinity.chance(Enums.Variant.NORMAL, Enums.Mode.HARD), 0.16)
	near(Affinity.chance(Enums.Variant.NORMAL, Enums.Mode.VERY_HARD), 0.22)
	near(Affinity.chance(Enums.Variant.ELITE, Enums.Mode.NORMAL), 0.25, 0.0001, "Elites roll at 25%")
	near(Affinity.chance(Enums.Variant.SUPER_ELITE, Enums.Mode.NORMAL), 1.0, 0.0001, "Super Elites always have one")
	var r := rng(34)
	var hits := 0
	for i in 4000:
		if Affinity.roll(r, Enums.Variant.NORMAL, Enums.Mode.NORMAL) != Affinity.Kind.NONE:
			hits += 1
	near(hits / 4000.0, 0.12, 0.02, "about 12% on Normal")
	for i in 20:
		check(Affinity.roll(r, Enums.Variant.SUPER_ELITE, Enums.Mode.NORMAL) != Affinity.Kind.NONE, "never plain")


func test_region_weights_lean_the_colour() -> void:
	var r := rng(7)
	var venom := 0
	for i in 2000:
		if Affinity.pick(r, Tuning.AFFINITY_WEIGHTS.swamp) == Affinity.Kind.VENOM:
			venom += 1
	near(venom / 2000.0, 0.6, 0.04, "the swamp rolls Venom 60% of the time")
	var seen := {}
	for i in 400:
		seen[Affinity.pick(r)] = true
	eq(seen.size(), 4, "the default weights give all four")


func test_an_affinity_changes_the_enemy() -> void:
	var plain := _enemy("Gristlehop", Affinity.Kind.NONE)
	var ember := _enemy("Gristlehop", Affinity.Kind.EMBER)
	eq(ember.element, Enums.Element.FIRE, "its blows deal its element")
	near(ember.stats.get_res(Enums.Element.FIRE) - plain.stats.get_res(Enums.Element.FIRE), Affinity.RES_OWN, 0.01,
		"resists its own element")
	near(ember.stats.get_res(Enums.Element.WATER) - plain.stats.get_res(Enums.Element.WATER), Affinity.RES_WEAK, 0.01,
		"weak to water")
	near(ember.reward_mult, plain.reward_mult * 1.5, 0.001, "x1.5 XP, shards and gold")
	eq(ember.display_name(), "Ember Gristlehop")
	check(ember._plate != null and ember._plate.text == "Ember Gristlehop", "a nameplate even when Normal rank")
	check(ember._plate.get_node_or_null("AffinityIcon") != null, "with the affinity's icon")
	check(plain._plate != null and plain._plate.get_node_or_null("AffinityIcon") == null, "a plain Normal has a plate (H1) but no affinity icon")
	check(ember.find_child("AffinityAura", true, false) != null, "an aura round it")
	check(ember.find_child("AffinityJoint", true, false) != null, "its striking joint alight")
	var elite := _enemy("Rustcarapace", Affinity.Kind.FROST, Enums.Variant.ELITE)
	check(elite._plate.text.begins_with("Frost Elite Rustcarapace"), "rank and colour stack: %s" % elite._plate.text)
	plain.free()
	ember.free()
	elite.free()


func test_bosses_never_roll_one() -> void:
	var b := SliceContent.make_enemy("Sluiceguard")
	b.setup("Sluiceguard", 8, Enums.Variant.NORMAL, 3, Enums.Mode.NORMAL, Affinity.Kind.EMBER)
	eq(b.affinity, Affinity.Kind.NONE, "bosses keep their own look and element")
	b.free()


func test_the_look() -> void:
	var e := _enemy("Mirebulb", Affinity.Kind.VENOM)
	var d := Affinity.data(Affinity.Kind.VENOM)
	var rims := 0
	var glows := 0
	for m in e.model._mats:
		var mat := m as StandardMaterial3D
		if mat.next_pass is ShaderMaterial:
			rims += 1
		if mat.resource_name == "glow":
			check(mat.emission.is_equal_approx(d.glow), "its core glows the affinity's colour")
			glows += 1
	check(rims >= 3, "a rim light on the body's materials")
	check(glows >= 1, "it has a core")
	var plain := _enemy("Mirebulb", Affinity.Kind.NONE)
	var main_of := func(en: Enemy) -> Color:
		for m in en.model._mats:
			if m.resource_name == "main":
				return m.albedo_color
		return Color.BLACK
	check(not (main_of.call(e) as Color).is_equal_approx(main_of.call(plain)), "the body is tinted")
	e.free()
	plain.free()


func test_blows_carry_the_status_unless_blocked() -> void:
	var pc := _player()
	var e := _enemy("Gristlehop", Affinity.Kind.VENOM)
	e._deal(pc, 30.0, false, true)
	eq(pc.statuses.stacks(Enums.Status.POISON), 1, "a blow that lands: one Poison stack")
	e._deal(pc, 30.0, false, true)
	eq(pc.statuses.stacks(Enums.Status.POISON), 2, "another blow, another stack")
	var pc2 := _player()
	pc2.guarding = true
	e._deal(pc2, 30.0, false, true)
	check(not pc2.statuses.has(Enums.Status.POISON), "a raised shield keeps it off")
	var frost := _enemy("Gristlehop", Affinity.Kind.FROST)
	var pc3 := _player()
	frost._deal(pc3, 30.0, false, true)
	check(pc3.statuses.has(Enums.Status.CHILL), "Frost chills")
	var plain := _enemy("Gristlehop", Affinity.Kind.NONE)
	var pc4 := _player()
	plain._deal(pc4, 30.0, false, true)
	check(pc4.statuses.active.is_empty(), "a plain enemy carries nothing")
	for n in [pc, pc2, pc3, pc4, e, frost, plain]:
		n.free()


func test_specials_leave_a_field() -> void:
	var anchor := Node3D.new()
	_root().add_child(anchor)
	var e := _enemy("Gristlehop", Affinity.Kind.SHADE)
	anchor.add_child(e)
	var pc := _player()
	pc.add_to_group("players")
	anchor.add_child(pc)
	e._on_slam_landed(Vector3(3, 0, 0), 2.0)
	var fields := FieldEffect.live_fields(anchor.get_tree()).filter(func(f): return f.caster == e)
	eq(fields.size(), 1, "the pounce leaves its field where it lands")
	eq(fields[0].kind, Enums.Status.WEAKEN, "Shade: a gloom field that weakens")
	eq(fields[0].phase, FieldEffect.Phase.WARN, "warned like every field")
	var plain := _enemy("Gristlehop", Affinity.Kind.NONE)
	anchor.add_child(plain)
	plain._on_slam_landed(Vector3(-6, 0, 0), 2.0)
	eq(FieldEffect.live_fields(anchor.get_tree()).filter(func(f): return f.caster == plain).size(), 0,
		"a plain one leaves nothing")
	anchor.free()


func test_drops_lean_to_the_matching_resistance() -> void:
	var r := rng(99)
	for i in 30:
		var g := GearItem.of_armor(SliceContent.armor(SliceContent.ARMOR_FAMILIES[i % SliceContent.ARMOR_FAMILIES.size()], 0))
		var drop := {"rarity": Enums.Rarity.COMMON, "stat_roll": 1.0, "prime": false, "chip_slots": 1,
			"affixes": i % 3}
		var out := LootFactory._gear(r, g, drop, Enums.Element.FIRE)
		var res: Array = (out.item as GearItem).affixes.filter(func(a): return a.kind == "res" and a.key == Enums.Element.FIRE)
		check(res.size() >= 1, "every gear drop from an Ember foe resists fire")
	var lean := 0
	var elem_chips := 0
	for i in 600:
		var c := LootFactory.random_chip(r, Enums.Mode.NORMAL, Enums.Element.WATER)
		if c.family == ChipDef.Family.RESIST or c.family == ChipDef.Family.ELEMENT:
			elem_chips += 1
			if c.element == Enums.Element.WATER:
				lean += 1
	check(lean > elem_chips * 0.55, "resistance and element chips lean to the foe's element")
	eq(Affinity.lean_element(Affinity.Kind.NONE), Enums.Element.NEUTRAL, "plain foes lean nowhere")
