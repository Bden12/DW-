extends TestCase
## Step 372 (playtest 4, M4): the loot filter's rule, read plainly. "Rare or below" with the grade
## unset takes every Common and Rare drop of any grade; a grade alone takes any rarity; both set must both hold.


func _w(grade: Enums.Grade, rarity: Enums.Rarity) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon("Spear", grade), rarity)


func _filter(r: int, t: int) -> void:
	GameSettings.set_value("loot_rarity", r)
	GameSettings.set_value("loot_tier", t)


func test_rarity_set_grade_unset_takes_any_grade() -> void:
	var p := PlayerProgress.new()
	_filter(2, 0)   # Rare or below, grade unset
	for g in range(Enums.Grade.OMEGA + 1):
		check(LootFilter.matches(p, _w(g, Enums.Rarity.COMMON)), "a Common %s is dismantled" % Enums.GRADE_NAMES[g])
		check(LootFilter.matches(p, _w(g, Enums.Rarity.RARE)), "a Rare %s is dismantled" % Enums.GRADE_NAMES[g])
		check(not LootFilter.matches(p, _w(g, Enums.Rarity.EPIC)), "an Epic %s stays" % Enums.GRADE_NAMES[g])
	_filter(0, 0)


func test_grade_set_rarity_unset_takes_any_rarity() -> void:
	var p := PlayerProgress.new()
	_filter(0, 2)   # Beta or below, rarity unset
	for r in range(Enums.Rarity.MYTHIC + 1):
		check(LootFilter.matches(p, _w(Enums.Grade.BETA, r)), "a Beta %s is dismantled" % Enums.RARITY_NAMES[r])
		check(not LootFilter.matches(p, _w(Enums.Grade.GAMMA, r)), "a Gamma %s stays" % Enums.RARITY_NAMES[r])
	_filter(0, 0)


func test_both_set_must_both_hold() -> void:
	var p := PlayerProgress.new()
	_filter(2, 2)   # Rare or below AND Beta or below
	check(LootFilter.matches(p, _w(Enums.Grade.ALPHA, Enums.Rarity.COMMON)), "a Common Alpha goes")
	check(LootFilter.matches(p, _w(Enums.Grade.BETA, Enums.Rarity.RARE)), "a Rare Beta goes")
	check(not LootFilter.matches(p, _w(Enums.Grade.DELTA, Enums.Rarity.COMMON)), "a Common Delta stays (grade too high)")
	check(not LootFilter.matches(p, _w(Enums.Grade.ALPHA, Enums.Rarity.EPIC)), "an Epic Alpha stays (rarity too high)")
	_filter(0, 0)
	check(not LootFilter.is_on(), "both unset is Off")
	check(not LootFilter.matches(p, _w(Enums.Grade.ALPHA, Enums.Rarity.COMMON)), "Off keeps everything")


func test_rule_reads_as_one_sentence() -> void:
	_filter(0, 0)
	eq(LootFilter.rule_text(), "Off: every drop goes to your bag.")
	_filter(2, 0)
	eq(LootFilter.rule_text(), "Auto-dismantle: Common and Rare gear, any grade.")
	_filter(1, 0)
	eq(LootFilter.rule_text(), "Auto-dismantle: Common gear, any grade.")
	_filter(3, 0)
	eq(LootFilter.rule_text(), "Auto-dismantle: Common, Rare and Epic gear, any grade.")
	_filter(0, 3)
	eq(LootFilter.rule_text(), "Auto-dismantle: any rarity, grade Gamma or below.")
	_filter(2, 1)
	eq(LootFilter.rule_text(), "Auto-dismantle: Common and Rare gear, grade Alpha only.")
	# The unset half reads "Any" while the other is set, and "Off" when both are.
	_filter(2, 0)
	eq(LootFilter.choice_name("loot_tier"), "Any")
	_filter(0, 0)
	eq(LootFilter.choice_name("loot_tier"), "Off")
	eq(LootFilter.choice_name("loot_rarity"), "Off")
	eq(LootFilter.summary(), "OFF")
	_filter(2, 0)
	eq(LootFilter.summary(), "RARE-")


func test_bag_preview_counts_only_what_would_go() -> void:
	var p := PlayerProgress.new()
	p.inventory.gear.clear()
	var keep := _w(Enums.Grade.ALPHA, Enums.Rarity.EPIC)
	var common := _w(Enums.Grade.DELTA, Enums.Rarity.COMMON)
	var locked := _w(Enums.Grade.ALPHA, Enums.Rarity.COMMON)
	locked.locked = true
	var bought := _w(Enums.Grade.ALPHA, Enums.Rarity.COMMON)
	bought.bought = true
	for g in [keep, common, locked, bought, SliceContent.prime_longblade()]:
		p.inventory.add_gear(g)
	_filter(2, 0)
	eq(LootFilter.bag_matches(p), 1, "only the plain Common counts (not locked, bought, Prime or Epic)")
	eq(LootFilter.preview_text(p), "1 item in your bag would match.")
	_filter(0, 0)
	eq(LootFilter.bag_matches(p), 0)


func test_filter_page_leads_with_the_rule() -> void:
	_filter(2, 0)
	var rows: Array = LootFilterPage.root(null, null).slice(-3)   # step 588: your own rules sit above these three
	eq(LootFilterPage.root(null, null).size(), 7, "three Add rows, a heading and the three rows of the pair")
	eq(rows[0].text, "Common–Rare, any grade", "the top row is the rule, short")
	check(rows[0].desc.begins_with(LootFilter.rule_text()), "its card says the whole sentence")
	check(rows[1].desc.begins_with(LootFilter.rule_text()), "so does each option's, right after you change it")
	_filter(0, 4)
	eq(LootFilter.short_rule(), "Any rarity, Delta or below")
	_filter(1, 1)
	eq(LootFilter.short_rule(), "Common only, Alpha only")
	_filter(2, 0)
	check(rows[0].disabled, "the rule row isn't selectable")
	eq(rows[2].tag, "ANY", "the unset grade reads ANY while rarity is set")
	_filter(0, 0)
