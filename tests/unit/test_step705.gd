extends TestCase
## Step 705 (docs/reviews/2027-01-01-materials.md, stage A): what a material is for and where it comes from is said where it is
## picked up and where it is spent; the Forge always says what a Prime is and shows gold; targeted chests pay a grade you can use.


func _player() -> PlayerController:
	var pc: PlayerController = own(PlayerController.new())
	pc.progress = PlayerProgress.new()
	pc.form = SliceContent.form(&"cindrel")
	return pc


## Every id a `drop_item({"type": "material"..})` or a Fault's settle can hand out has a row, or is a key kept on purpose.
func test_every_material_says_what_it_is_for() -> void:
	var ids: Array = [Tuning.PRIME_MATERIAL, Tuning.LAB_SCRAP, Aetherforge.GLASS, PureCut.CUT]
	ids.append_array([Materials.PARTS, Sapstones.ID])
	for t in BlightSeeds.TYPES:
		ids.append(BlightSeeds.material_id(t))
	for el in ElementTrees.ORDER:
		ids.append(Distortion.core_id(el))
	for id in ids:
		var r := Materials.row(id)
		eq(r.size(), 3, "%s has a row" % id)
		if r.size() == 3:
			check(r[1] != "" and r[2] != "", "%s says what for and where from" % id)
	check(Materials.row(Tuning.SUN_SEAL).is_empty(), "a door seal is not a material to spend")


func test_pickup_says_what_it_does() -> void:
	var p := PlayerProgress.new()
	p.inventory.add_material(Tuning.PRIME_MATERIAL, 3)
	var t := Materials.pickup_text(p, Tuning.PRIME_MATERIAL, "Prime Heart")
	check(t.contains("you have 3") and t.contains("Forge"), t)
	eq(Materials.pickup_text(p, Tuning.SUN_SEAL, "Sun Seal"), "Got Sun Seal.")


func test_cost_lines_name_the_source() -> void:
	var p := PlayerProgress.new()
	check(Materials.cost_line(p, Materials.PARTS, 2).contains("short 2") and Materials.cost_line(p, Materials.PARTS, 2).contains("dismantling"), Materials.cost_line(p, Materials.PARTS, 2))
	p.inventory.add_material(Materials.PARTS, 2)
	check(Materials.cost_line(p, Materials.PARTS, 2).ends_with("ready"), "enough")


func test_forge_says_what_a_prime_is_without_one() -> void:
	var pc := _player()
	var menu: MenuScreen = own(MenuScreen.new())
	var rows := GameMenus._forge_root(menu, pc)
	var how := rows.filter(func(r): return r.text == "Raise a Prime weapon")
	check(how.size() == 1 and how[0].disabled and String(how[0].desc).contains("Spire Leviathan"), "a row explains it")
	pc.progress.inventory.add_gear(SliceContent.prime_longblade())
	rows = GameMenus._forge_root(menu, pc)
	check(not rows.any(func(r): return r.text == "Raise a Prime weapon") and rows.any(func(r): return String(r.text).contains("Prime Longblade")), "then the weapon itself stands there")


func test_every_shortage_shows_at_once() -> void:
	var p := PlayerProgress.new()
	var g := SliceContent.prime_longblade()
	g.prime_level = 2
	p.inventory.add_gear(g)
	eq(PrimeUpgrade.shortages(g, p), ["58 Weapon Parts", "1 Prime Heart"] as Array[String])


func test_chest_pays_the_best_grade_you_can_use() -> void:
	var p := PlayerProgress.new()
	eq(BuildTargets.chest_grade(p, "Longblade", false), Enums.Grade.ALPHA, "no tech: Alpha")
	p.tech.values[Enums.WeaponType.SLASH] = 400.0
	eq(BuildTargets.chest_grade(p, "Longblade", false), Enums.Grade.GAMMA, "Gamma tech on Normal")
	eq(BuildTargets.chest_grade(p, "Staff", false), Enums.Grade.ALPHA, "another type still waits for its tech")
	p.tech.values[Enums.WeaponType.SLASH] = 2000.0
	eq(BuildTargets.chest_grade(p, "Longblade", false), Enums.Grade.GAMMA, "never past what an open mode drops")
	p.level = 18
	var core: String = ArmorPool.ORIGINAL[0]
	eq(BuildTargets.chest_grade(p, core, true), Enums.Grade.GAMMA, "armor goes by level")
	p.items_held[BuildTargets.CHEST_ITEM] = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	eq(BuildTargets.open_chest(p, BuildTargets.weapon_family_theme("Longblade"), rng).grade(), Enums.Grade.GAMMA, "and the chest does so")
	for m in [Enums.Mode.HARD, Enums.Mode.VERY_HARD]:
		p.unlock_mode(m)
	check(BuildTargets.chest_grade(p, "Staff", false) >= BuildTargets.grade_for(p), "never worse than it paid before")
	eq(BuildTargets.chest_grade(p, "Longblade", false), Enums.Grade.EPSILON, "2,000 tech reaches Very Hard's top grade")


func test_stir_is_the_only_word_for_the_light_gamble() -> void:
	var p := PlayerProgress.new()
	var g := GearItem.of_weapon(SliceContent.weapon("Longblade"), Enums.Rarity.RARE)
	g.warped = true
	eq(Corruption.blocker(p, g), "already stirred")
