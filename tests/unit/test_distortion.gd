extends TestCase
## Step 161 (Builds B13, GDD 22 "Distorted dungeons"): the roll, its rules, the dungeon hooks and the
## player's curses.


func _root() -> Node:
	return (Engine.get_main_loop() as SceneTree).root


func _roll(seed_value: int, id: StringName = &"blightroot_hollow", m := Enums.Mode.HARD) -> Distortion:
	return Distortion.roll(rng(seed_value), id, m)


func _with(id: StringName, mods: Array, curses: Array = [], m := Enums.Mode.HARD) -> Distortion:
	var d := Distortion.new()
	d.dungeon_id = id
	d.mode = m
	for x in mods:
		d.mods.append(x)
	for x in curses:
		d.curses.append(x)
	return d


func test_per_mode_tables_cover_every_mode() -> void:
	var n := Enums.Mode.size()
	eq(Tuning.DISTORT_MODS.size(), n)
	eq(Tuning.DISTORT_CURSES.size(), n)
	eq(Tuning.DISTORT_MODE_VALUE.size(), n)
	check(not Distortion.mode_ok(Enums.Mode.NORMAL), "Normal is never distorted")
	check(Distortion.mode_ok(Enums.Mode.HARD), "Hard can be")


func test_roll_takes_at_most_one_modifier_per_family() -> void:
	for s in 40:
		for m in [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
			var d := _roll(s, &"blightroot_hollow", m)
			eq(d.mods.size(), Distortion.mod_count(m), "mod count on %s" % Enums.MODE_NAMES[m])
			eq(d.curses.size(), Distortion.curse_count(m), "curse count")
			var fams := {}
			for id in d.mods:
				var f: StringName = Distortion.MODS[id].family
				check(not fams.has(f), "two %s modifiers in one roll" % f)
				fams[f] = true
			var cs := {}
			for c in d.curses:
				check(not cs.has(c), "a curse rolled twice")
				cs[c] = true


func test_every_dungeon_with_event_spots_can_roll_restless_halls() -> void:
	for id in [&"drowned_spire", &"blightroot_hollow", &"crucible"]:
		check(range(200).any(func(s): return _roll(s, id).has(&"event_every_spot")), "%s has event spots" % id)


func test_value_and_rewards_grow_with_the_roll() -> void:
	var light := _with(&"drowned_spire", [&"quick_hazards"])
	var heavy := _with(&"drowned_spire", [&"hastened", &"boss_super"], [&"thin_guard"], Enums.Mode.NIGHTMARE)
	eq(light.value(), Tuning.DISTORT_MODE_VALUE[Enums.Mode.HARD] + 1)
	check(heavy.value() > light.value(), "a harder roll is worth more")
	check(heavy.reward_mult() > light.reward_mult(), "and pays more")
	check(heavy.core_chance() > light.core_chance(), "and drops cores more often")
	check(heavy.core_chance() <= Tuning.DISTORT_CORE_CAP, "core chance is capped")


func test_one_reroll_only() -> void:
	var d := _roll(3)
	check(d.reroll(rng(9)), "the first reroll works")
	check(not d.reroll(rng(10)), "a second is refused")


func test_no_curse_switches_off_a_build() -> void:
	# GDD 22 rule: no reflect, no "can't leech", no "spells cost double", nothing that zeroes a resource.
	for id in Distortion.CURSES:
		var s := String(id)
		for banned in ["reflect", "leech", "spell", "no_regen", "silence"]:
			check(not s.contains(banned), "curse %s looks like a build-killer" % s)
	check(Distortion.HEAL_MULT > 0.5, "healing still works")
	check(Distortion.MP_REGEN_MULT > 0.0, "MP still comes back")
	check(Distortion.GUARD_THROUGH < 1.0, "guard still blocks")
	check(Distortion.DISK_HP_COST < 0.1, "disks stay usable")


func test_variant_boost_respects_caps() -> void:
	var base := VariantRoller.odds(Enums.Mode.HARD)
	var boosted := VariantRoller.odds(Enums.Mode.HARD, 0, 2.0)
	check(boosted[1] > base[1] and boosted[2] > base[2], "a boost raises Elite and Super odds")
	eq(boosted[0], base[0], "Rares unchanged")
	var huge := VariantRoller.odds(Enums.Mode.NIGHTMARE, 0, 100.0)
	check(huge[1] <= Tuning.VARIANT_CAP_ELITE and huge[2] <= Tuning.VARIANT_CAP_SUPER, "caps hold")
	eq(_with(&"drowned_spire", [&"elite_surge"]).variant_boost(), Tuning.DISTORT_ELITE_BOOST * 2.0)


func test_empower_gives_the_pack_trait_but_not_to_bosses() -> void:
	var d := _with(&"drowned_spire", [&"shielded"])
	var e := Enemy.new()
	e.setup("Gristlehop", 5, Enums.Variant.NORMAL, 11)
	_root().add_child(e)
	var before := e.reward_mult
	d.empower(e)
	check(e.has_trait(EliteTraits.Trait.SHIELDED), "the pack trait is on")
	check(e.plate_text().contains("Shielded"), "and on its nameplate")
	near(e.reward_mult, before * d.reward_mult(), 0.001)
	e.free()   # the runner is one frame: a queued free would leave it in the gun tests' rays
	var b := SliceContent.make_enemy("Spire Leviathan")
	b.setup("Spire Leviathan", 10, Enums.Variant.NORMAL, 3)
	d.empower(b)
	check(not b.has_trait(EliteTraits.Trait.SHIELDED), "the boss keeps its own kit")
	b.free()


func test_hazard_rests_shorter_warnings_unchanged() -> void:
	var h := FloorHazard.new()
	h.kind = FloorHazard.Kind.GEYSER
	h.mode = Enums.Mode.HARD
	var period := h.geyser_period()
	h.rest_mult = _with(&"drowned_spire", [&"quick_hazards"]).hazard_rest_mult()
	check(h.geyser_period() < period, "rests shorter")
	check(h.geyser_period() > FloorHazard.GEYSER_WARN, "the warning is all still there")
	h.free()


func test_dungeon_takes_the_distortion_and_guards_the_boss() -> void:
	var d := BlightrootHollow.new()
	d.rng.seed = 161
	d.mode = Enums.Mode.HARD
	d.distortion = _with(&"blightroot_hollow", [&"boss_super", &"event_every_spot", &"quick_hazards"])
	_root().add_child(d)
	check(d.run.distortion == d.distortion, "the run carries it")
	var boss_rooms := 0
	for r in d.rooms:
		check(r.distortion == d.distortion, "room %s rolls with it" % r.room_id)
		if r.room_id == &"boss":
			boss_rooms += 1
			var supers := 0
			for entry in r.waves[0]:
				if entry.get("variant", -1) == Enums.Variant.SUPER_ELITE:
					supers += 1
					eq(SliceContent.enemy_data(entry.kind).get("boss", ""), "", "the guard is a regular kind")
			eq(supers, 1, "a Super Elite waits in the boss room")
	eq(boss_rooms, 1)
	check(d.events.events.size() > Tuning.DEVENT_PER_RUN, "an event at every spot")
	for h in d.hazards:
		near(h.rest_mult, Tuning.DISTORT_HAZARD_REST)
	d.free()


func test_curses_hold_only_while_set() -> void:
	var pc := PlayerController.new()
	pc.setup(PlayerProgress.new(), SliceContent.form(&"cindrel"))
	pc.hp = 10.0
	pc.heal(8.0)
	var plain := pc.hp - 10.0
	pc.distortion = _with(&"drowned_spire", [], [&"frail_mending", &"thin_guard"])
	pc.hp = 10.0
	pc.heal(8.0)
	near(pc.hp - 10.0, plain * Distortion.HEAL_MULT, 0.01, "healing is 25% weaker")
	near(pc.curse(&"thin_guard", Tuning.GUARD_DAMAGE_MULT), Distortion.GUARD_THROUGH)
	near(pc.curse(&"dim_mind", 1.0), 1.0, 0.0001, "a curse the run lacks does nothing")
	pc.distortion = null   # every way out of the dungeon clears it
	near(pc.curse(&"frail_mending", 1.0), 1.0)
	pc.free()
