extends TestCase
## Step 208 (playtest 2, M2): the loot filter auto-dismantles low gear drops on pickup.


func _w(grade: Enums.Grade, rarity: Enums.Rarity) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon("Spear", grade), rarity)


func _filter(r: int, t: int) -> void:
	GameSettings.set_value("loot_rarity", r)
	GameSettings.set_value("loot_tier", t)


func test_off_by_default_and_clamped() -> void:
	eq(GameSettings.DEFAULTS.loot_rarity, 0, "rarity filter starts Off")
	eq(GameSettings.DEFAULTS.loot_tier, 0, "grade filter starts Off")
	_filter(99, -4)
	eq(GameSettings.get_value("loot_rarity"), LootFilter.RARITY_NAMES.size() - 1, "rarity clamped to the top choice")
	eq(GameSettings.get_value("loot_tier"), 0, "grade clamped to Off")
	_filter(0, 6)
	eq(GameSettings.get_value("loot_tier"), 6, "Zeta or below survives the clamp (not snapped to 2)")
	_filter(0, 0)


func test_matches_rarity_or_grade() -> void:
	var p := PlayerProgress.new()
	_filter(0, 0)
	check(not LootFilter.matches(p, _w(0, Enums.Rarity.COMMON)), "Off keeps everything")
	_filter(1, 0)
	check(LootFilter.matches(p, _w(3, Enums.Rarity.COMMON)), "Common is filtered at any grade")
	check(not LootFilter.matches(p, _w(0, Enums.Rarity.RARE)), "Rare stays")
	_filter(0, 2)
	check(LootFilter.matches(p, _w(1, Enums.Rarity.EPIC)), "Beta or below takes a Beta Epic")
	check(not LootFilter.matches(p, _w(2, Enums.Rarity.COMMON)), "a Gamma stays")
	_filter(2, 1)
	check(not LootFilter.matches(p, _w(4, Enums.Rarity.RARE)), "both set must both hold (step 372)")
	var prime := SliceContent.prime_longblade()
	check(not LootFilter.matches(p, prime), "never a Prime")
	var bought := _w(0, Enums.Rarity.COMMON)
	bought.bought = true
	check(not LootFilter.matches(p, bought), "never shop gear")
	_filter(0, 0)


func test_salvage_pays_like_a_dismantle_and_skips_the_bag() -> void:
	var p := PlayerProgress.new()
	_filter(1, 0)
	var g := _w(2, Enums.Rarity.COMMON)
	g.set_chip_slots(1)
	var chip := ChipDef.make(ChipDef.Family.POWER)
	g.chips[0] = chip
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var out := LootFilter.salvage(p, g, rng)
	eq(out.gold, Dismantle.gold(g))
	eq(p.gold, Dismantle.gold(g), "gold paid")
	eq(p.shards_carried, Dismantle.shards(g), "shards paid")
	eq(int(p.inventory.materials.get(Dismantle.component_id(g), 0)), Dismantle.components(g), "components paid")
	check(p.inventory.gear.is_empty(), "never enters the bag")
	eq(p.inventory.chip_count(chip.id()), 1, "its chip goes to the bag")
	check(LootFilter.hud_line(g, out).begins_with("Auto-dismantled"), "HUD line")
	var a := GearItem.of_armor(SliceContent.armor("Bark Plate"), Enums.Rarity.COMMON)
	var before := p.gold
	var ao := LootFilter.salvage(p, a)
	eq(p.gold - before, maxi(1, roundi(Dismantle.gold(a) * Tuning.LOOT_FILTER_ARMOR_SHARE)), "armor pays a small share of gold")
	check(p.gold - before < a.sell_price(), "far less than selling it")
	eq(ao.components, 0, "armor has no family component")
	check(LootFilter.salvage(p, _w(0, Enums.Rarity.RARE)).is_empty(), "a non-match is left alone")
	_filter(0, 0)


func test_saved_and_read_back() -> void:
	var file := "user://test_loot_filter.cfg"
	_filter(3, 4)
	check(GameSettings.save_to(file), "saved")
	_filter(0, 0)
	GameSettings.load_from(file)
	eq(GameSettings.get_value("loot_rarity"), 3)
	eq(GameSettings.get_value("loot_tier"), 4)
	_filter(0, 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
