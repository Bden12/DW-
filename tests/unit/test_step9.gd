extends TestCase
## Step 9: save / load, mode unlocks and bands, Hard shops, the cracked wall and Hard layout.

const PATH := "user://unit_test_save.json"


func _rich_progress() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"magmaul"
	p.level = 17
	p.xp = 321
	p.mode = Enums.Mode.HARD
	p.tech.values[Enums.WeaponType.BLUNT] = 456.5
	p.tree_nodes[&"cindrel"] = {&"claw_a": 120, &"claw_spark_0": 130}   # step 158: the passive trees replaced bought stats
	p.shards_carried = 12
	p.shards_banked = 3400
	p.gold = 987
	p.add_kill(&"elite", 3)
	p.locked_forms[&"pyrefang"] = true
	p.record_clear(&"drowned_spire", 655.25, Enums.Mode.NORMAL)
	SliceContent.starter_kit(p)
	var inv := p.inventory
	var prime := SliceContent.prime_longblade()
	prime.prime_level = 4
	prime.prime_points = 12.5
	prime.socket(ChipDef.make(ChipDef.Family.POWER, 1), 0)
	prime.affixes.append({"kind": "pct", "key": Enums.Stat.STR, "value": 0.024})
	inv.add_gear(prime)
	var core := GearItem.of_armor(SliceContent.armor("Tide Mail", Enums.Grade.BETA), Enums.Rarity.EPIC, 2, 1.07)
	core.socket(ChipDef.make(ChipDef.Family.RESIST, 0, Enums.Element.WATER), 1)
	inv.add_gear(core)
	p.equipment.equip(prime, p)
	p.equipment.equip(core, p)
	inv.add_chip(ChipDef.make(ChipDef.Family.KEEN), 2)
	inv.add_chip(ChipDef.make(ChipDef.Family.ELEMENT, 0, Enums.Element.THUNDER))
	inv.add_material(Tuning.PRIME_MATERIAL, 2)
	inv.set_quick_slot(2, &"hp_disk_a")
	p.equipment.relic = SliceContent.relics()[1]
	return p


func test_save_round_trip() -> void:
	var p := _rich_progress()
	SaveService.erase(PATH)
	check(not SaveService.exists(PATH), "no save yet")
	eq(SaveService.load_progress(PATH), null, "missing save loads as null")
	check(SaveService.save(p, PATH), "writes")
	var q := SaveService.load_progress(PATH)
	check(q != null, "reads")
	eq(JSON.stringify(SaveService.to_dict(q)), JSON.stringify(SaveService.to_dict(p)), "everything survives")
	eq(q.form_id, &"magmaul")
	eq(q.mode, Enums.Mode.HARD)
	near(q.tech.get_tech(Enums.WeaponType.BLUNT), 456.5)
	near(q.dungeon_records[&"drowned_spire"].best_time, 655.25)
	check(q.locked_forms.has(&"pyrefang"), "closed branch stays closed")
	eq(q.kills[&"elite"], 3)
	var w := q.equipment.weapon
	check(w != null and w.prime and w.prime_level == 4, "equipped Prime +4")
	near(w.prime_points, 12.5)
	near(w.atk(), p.equipment.weapon.atk(), 0.001, "same ATK")
	eq(w.chips[0].id(), &"power_1", "socketed chip")
	eq(q.equipment.core.armor.family, "Tide Mail")
	near(q.equipment.stat_bonus().defense, p.equipment.stat_bonus().defense, 0.001, "same armor stats")
	eq(q.inventory.chip_count(&"keen_0"), 2)
	eq(q.inventory.materials[Tuning.PRIME_MATERIAL], 2, "materials keyed like the game uses them")
	eq(q.inventory.quick_slots[2], &"hp_disk_a")
	eq(q.equipment.relic.id, SliceContent.relics()[1].id)
	SaveService.erase(PATH)


func test_unseen_record_and_bad_file() -> void:
	var p := PlayerProgress.new()
	p.dungeon_records[&"drowned_spire"] = {"best_time": INF, "best_mode": 0}
	var q := SaveService.from_dict(SaveService.to_dict(p))
	check(is_inf(q.dungeon_records[&"drowned_spire"].best_time), "INF survives JSON")
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	eq(SaveService.load_progress(PATH), null, "a broken file starts a new game")
	SaveService.erase(PATH)


func test_mode_unlocks_and_bands() -> void:
	var p := PlayerProgress.new()
	check(p.mode_unlocked(Enums.Mode.NORMAL), "Normal is always open")
	check(not p.mode_unlocked(Enums.Mode.HARD), "Hard starts closed")
	p.record_clear(&"drowned_spire", 900.0, Enums.Mode.NORMAL)
	check(not p.mode_unlocked(Enums.Mode.HARD), "step 341: the Spire's clear no longer opens Hard")
	p.unlock_after_master(Enums.Mode.NORMAL)
	check(p.mode_unlocked(Enums.Mode.HARD), "Hard after the Sovereign falls on Normal")
	check(not p.mode_unlocked(Enums.Mode.VERY_HARD), "Very Hard needs it on Hard")
	p.unlock_after_master(Enums.Mode.HARD)
	check(p.mode_unlocked(Enums.Mode.VERY_HARD), "Very Hard after the Sovereign falls on Hard")
	eq(Difficulty.mode_shift(1, 15, Enums.Mode.HARD), 15)
	eq(Difficulty.mode_shift(1, 40, Enums.Mode.HARD), 40, "the GDD's +40 for a 1-40 band")


func test_hard_shops() -> void:
	var normal := Shop.chip_shop()
	var hard := Shop.chip_shop(true)
	check(not normal.entries.any(func(e): return e.name.ends_with("Beta")), "no Beta chips on Normal")
	eq(hard.entries.size(), normal.entries.size() * 2, "every chip also in Beta")
	eq(Shop.arms_dealer(true).entries.size(), SliceContent.FAMILIES.size() * 3, "Alpha to Gamma weapons")
	eq(Shop.armory().entries.size(), SliceContent.ARMOR_FAMILIES.size() * 2)


func test_cracked_wall() -> void:
	var holder := Node3D.new()
	var w := BreakableWall.new()
	holder.add_child(w)
	check(not w.needs_button(), "no button prompt")
	near(w.surface_distance(Vector3(0, 0, 2.0)), 1.5, 0.001, "distance to the face")
	near(w.surface_distance(Vector3(1.0, 0, 0)), 0.0, 0.001, "inside the wall")
	var broke := []
	w.broken.connect(func(x): broke.append(x))
	check(not w.strike() and not w.strike(), "two hits crack it")
	check(w.strike(), "the third breaks it")
	check(w.is_broken and broke.size() == 1, "broken signal")
	check(not w.strike(), "stays broken")
	eq(w.prompt(), "")
	holder.free()


func test_hard_layout() -> void:
	var normal := DrownedSpire.new()
	normal._build()
	eq(normal.hidden_wall, null, "no hidden room on Normal")
	eq(normal.rooms.size(), 6, "A, B, Sluiceguard, C, boss, side room")
	var hard := DrownedSpire.new()
	hard.mode = Enums.Mode.HARD
	hard._build()
	check(hard.hidden_wall != null and hard.hidden_room != null, "cracked wall and hidden room on Hard")
	eq(hard.rooms.size(), 7, "the hidden room is a real room (resets, seals)")
	# 2 in the hidden Elite room, plus the nook and the Trial of Sparks (step 14) on every mode.
	eq(hard.chests.filter(func(c): return c.loot_table == "hidden_chest").size(), 4)
	var n_wave: Array = normal.rooms[0].waves[0]
	var h_wave: Array = hard.rooms[0].waves[0]
	# Step 41: Hard grows each wave by the budgets' ratio (Encounter.fill, 8 -> 11 points).
	check(h_wave.size() > n_wave.size(), "Hard adds to each wave")
	check(Encounter.wave_cost(h_wave) <= Encounter.wave_cost(n_wave) * 11.0 / 8.0 + 0.01, "within the Hard budget")
	eq(hard.rooms[4].waves[0].size(), 1, "the boss wave is left alone")
	var shown := func(): return hard.map_rects.filter(func(r): return not r.get("hidden", false)).size()
	var before: int = shown.call()
	hard.hidden_wall.strike()
	hard.hidden_wall.strike()
	hard.hidden_wall.strike()
	eq(shown.call(), before + 2, "the map shows the passage and room once the wall falls")
	normal.free()
	hard.free()
