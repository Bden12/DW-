extends TestCase
## Step 547: the Compendium's Check-up and field guide: the check-up reads the save and names only what can be used, the regions'
## tables come from the real packs, every map icon is explained, nothing unmet is named, and the words are in order.

const G := preload("res://scripts/ui/compendium_guide.gd")


func _ctx(p: PlayerProgress) -> Dictionary:
	return Compendium.context(p)


func _page(p: PlayerProgress, title: String) -> String:
	for e in G.entries(_ctx(p)):
		if e.text == title:
			return e.desc
	check(false, "no page called " + title)
	return ""


func _waits(p: PlayerProgress, needle: String) -> bool:
	return G.waiting(_ctx(p)).any(func(r): return String(r[0]).contains(needle))


func test_the_checkup_names_what_is_unused() -> void:
	var p := Compendium.sample_progress()
	for needle in ["socket", "Claim", "targeted chest", "passive node", "Bank your", "more ATK"]:
		check(not _waits(p, needle), "a fresh save has no " + needle)
	p.shards_carried = 2000
	check(_waits(p, "Bank your 2000"), "carried shards at risk")
	check(_waits(p, "passive node"), "a node it can pay for")
	p.shards_carried = 0
	check(not _waits(p, "passive node"), "and not once the shards are gone")
	p.items_held[BuildTargets.CHEST_ITEM] = 2
	check(_waits(p, "Open 2 targeted chests"), "chests to open")
	p.level = 10
	check(_waits(p, "finished goal"), "a goal to claim (level 10)")
	for g in Goals.claimable(p):
		Goals.claim(p, g.id)
	check(not _waits(p, "finished goal"), "claimed")


func test_sockets_count_each_chip_once() -> void:
	var p := Compendium.sample_progress()
	for g in p.equipment.pieces():
		g.set_chip_slots(0)
	p.inventory.chip_counts.clear()
	p.equipment.weapon.set_chip_slots(2)
	eq(G.empty_sockets(p), 0, "no chips, nothing to fill")
	p.inventory.add_chip(ChipDef.make(ChipDef.Family.POWER, 0))
	eq(G.empty_sockets(p), 1, "one chip fills one socket")
	eq(p.inventory.chip_count(ChipDef.make(ChipDef.Family.POWER, 0).id()), 1, "and the bag still holds it")
	p.inventory.add_chip(ChipDef.make(ChipDef.Family.POWER, 0), 4)
	eq(G.empty_sockets(p), 2, "no more than there are sockets")


func test_a_better_weapon_must_be_one_you_can_wield() -> void:
	var p := Compendium.sample_progress()
	var fam: String = p.equipment.weapon.weapon.family
	check(G.better_weapon(p) == null, "nothing better at the start")
	p.inventory.add_gear(GearItem.of_weapon(SliceContent.weapon(fam, Enums.Grade.OMEGA), Enums.Rarity.MYTHIC))
	check(G.better_weapon(p) == null, "an Omega asks for tech you don't have")
	var fine := GearItem.of_weapon(SliceContent.weapon(fam), Enums.Rarity.EPIC, 0, 1.4)
	p.inventory.add_gear(fine)
	check(G.better_weapon(p) == fine, "one you can wield")


func test_regions_show_real_elements_and_only_open_ones() -> void:
	var p := Compendium.sample_progress()
	var body := _page(p, "What to bring where")
	for d in RegionDef.all():
		var els := G.region_elements(d)
		check(not els.is_empty(), d.name + " has an element to dress for")
		for i in range(1, els.size()):
			check(els[i - 1][1] >= els[i][1], d.name + ": the most common first")
		for k in G.region_kinds(d):
			check(not SliceContent.enemy_data(k).is_empty(), "%s: %s is a kind" % [d.name, k])
		check(body.contains(CompendiumBB.h(d.name)) == d.is_open(p), d.name + " is named only once it is open")
	check(G.region_weakness(RegionDef.by_key("aetherworks")).any(func(r): return r[0] == "Robots"), "robots are in the lab")
	check(G.region_weakness(RegionDef.by_key("gloamfen")).any(func(r): return String(r[0]).begins_with("Venom")), "Venom leads in the fen")


func test_bosses_are_named_once_met() -> void:
	var p := Compendium.sample_progress()
	var body := _page(p, "How boss fights work")
	for kind in SliceContent.BOSSES:
		check(not body.contains(kind), kind + " is not given away")
		check(G.boss_place(kind) != "?", kind + " has a place")
		check(HardMove.DATA.has(kind), kind + " has an extra attack to answer")
	for shape in HardStrike.Shape.values():
		check(G.HARD_ANSWER.has(shape), "an answer for shape %d" % shape)
	Records.mark_met(p, "Sluiceguard")
	body = _page(p, "How boss fights work")
	check(body.contains("Sluiceguard"), "met")
	check(not body.contains("Undertow"), "its Hard attack waits for Hard")
	p.modes_unlocked.append(int(Enums.Mode.HARD))
	check(_page(p, "How boss fights work").contains("Undertow"), "and is told once Hard is open")


func test_every_map_icon_is_explained() -> void:
	for k in Minimap.ICON_COLORS:
		check(G.MAP_ICONS.has(k), "map icon " + k)
	eq(G.MAP_ICONS.size(), Minimap.ICON_COLORS.size(), "and none that is gone")


func test_words_are_in_order_and_point_to_real_pages() -> void:
	var c := _ctx(Compendium.sample_progress())
	var pages := {}
	for s in CompendiumText.SECTIONS:
		pages[s.id] = Compendium.section_entries(s.id, c).map(func(e): return e.text)
	for i in G.WORDS.size():
		check(pages.has(G.WORDS[i][2]) and G.WORDS[i][3] in pages.get(G.WORDS[i][2], []), "%s points to %s / %s" % [G.WORDS[i][0], G.WORDS[i][2], G.WORDS[i][3]])
		if i > 0:
			check(String(G.WORDS[i - 1][0]).naturalnocasecmp_to(G.WORDS[i][0]) < 0, G.WORDS[i][0] + " is in its place")


func test_spells_challenges_and_coats_are_all_listed() -> void:
	var c := _ctx(Compendium.sample_progress())
	var pages := G.spell_entries(c)
	var spells: String = pages[1].desc
	var does := "".join(pages.slice(2).map(func(e): return e.desc))
	for f in SliceContent.FORM_IDS:
		for id in SliceContent.form(f).spells:
			check(spells.contains(SliceContent.spell(id).display_name) and does.contains(SliceContent.spell(id).display_name), "spell " + String(id))
	for id in SliceContent.UTILITY_SPELLS + SliceContent.LEARNED_SPELLS:
		check(spells.contains(SliceContent.spell(id).display_name) and does.contains(SliceContent.spell(id).display_name), "spell " + String(id))
	var runs := CompendiumPages.more_body("challenge", c)
	for r in ChallengeRules.PRESETS:
		check(runs.contains(r.name), "challenge " + r.name)
	for id in ChallengeRules.ALL:
		check(runs.contains(ChallengeRules.ALL[id].desc), "rule " + String(id))
	var coats := CompendiumPages.more_body("coats", c)
	for id in Coats.ALL:
		check(coats.contains(Coats.ALL[id][0]), "coat " + String(id))
