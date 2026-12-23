extends TestCase
## Step 457 (GDD 21 G2, PLAN-bestiary row B1): kills per kind, the lore they open, and the pages that show it.


func _page(p: PlayerProgress, kind: String) -> String:
	return CompendiumPages.enemy_entries(Compendium.context(p)).filter(func(e): return e.text == kind)[0].desc


func test_lore_is_whole_for_every_kind_that_has_it() -> void:
	var seen := {}
	for kind in BestiaryText.LORE:
		check(kind in CompendiumPages.all_kinds(), "%s is in the roster" % kind)
		eq(BestiaryText.LORE[kind].size(), Bestiary.steps(kind).size(), "%s has a line for every step" % kind)
		for line in BestiaryText.LORE[kind]:
			check(String(line).length() > 20 and String(line).length() <= 140, "%s: a line of one or two sentences" % kind)
			check(not seen.has(line), "%s: no line twice" % kind)
			seen[line] = true
	for kind in Goals.ENEMY_KINDS + ["Sluiceguard", "Spire Leviathan"]:
		check(Bestiary.has_lore(kind), "region 1's %s has lore" % kind)
	for kind in ["Sporewing", "Hollowstump", "Gloomtoad", "Brood Frog", "Leechling", "Rootstalker", "Bogmarshal",
			"Thornwarden", "Gloam Matriarch"]:
		check(Bestiary.has_lore(kind), "region 2's %s has lore" % kind)
	for kind in ["Sentry", "Overseer", "Guard Drone", "Repair Drone", "Bulwark", "Voltoad", "Splicerling", "Cablestalker",
			"Patient Nine", "Custodian", "Specimen Zero"]:
		check(Bestiary.has_lore(kind), "region 3's %s has lore" % kind)
	for kind in ["Cloudmaw", "Starshell Sentinel", "Skyrake", "Aurorawing", "Zenith Marshal", "Starmote", "Comet Toad",
			"Voidstalker", "Prism Sentry", "Dawn Lion", "Tidemoth", "Starstag", "Solarch", "Lunarch", "Astrarch", "Zenith Sovereign"]:
		check(Bestiary.has_lore(kind), "region 4's %s has lore" % kind)
	for kind in ["Tolmarrow", "Bellwether", "Klaxon", "Vesper", "Lode Warden"]:
		check(Bestiary.has_lore(kind), "%s has lore" % kind)


func test_kills_open_lines_once_at_their_steps() -> void:
	for kind in ["Gristlehop", "Sluiceguard"]:
		var p := Compendium.sample_progress()
		var opened := {}
		for i in 40:
			var line := Bestiary.count_kill(p, kind, Enums.Variant.NORMAL)
			if line > 0:
				opened[Bestiary.defeated(p, kind)] = line
		eq(opened, {1: 1, 10: 2, 30: 3} if kind == "Gristlehop" else {1: 1, 3: 2, 10: 3}, kind)


func test_elites_keep_their_totals_and_super_elites_count_per_kind() -> void:
	var p := Compendium.sample_progress()
	Bestiary.count_kill(p, "Mirebulb", Enums.Variant.RARE)
	Bestiary.count_kill(p, "Mirebulb", Enums.Variant.ELITE)
	Bestiary.count_kill(p, "Mirebulb", Enums.Variant.SUPER_ELITE)
	eq(Bestiary.defeated(p, "Mirebulb"), 3, "all three are Mirebulbs")
	eq(int(p.kills.get(&"elite", 0)), 1, "one Elite")
	eq(int(p.kills.get(&"super_elite", 0)), 1, "one Super Elite")
	eq(Bestiary.supers(p, "Mirebulb"), 1, "and it was a Mirebulb")
	eq(Bestiary.supers(p, "Gristlehop"), 0, "not a Gristlehop")
	check(_page(p, "Mirebulb").contains("Super Elites: [b]1[/b]"), "the page says so")


func test_pages_show_the_count_and_only_the_open_lore() -> void:
	var p := Compendium.sample_progress()
	Records.mark_met(p, "Gristlehop")
	var lore: Array = BestiaryText.LORE["Gristlehop"]
	check(not _page(p, "Gristlehop").contains(lore[0]), "met, not beaten: no lore yet")
	check(_page(p, "Gristlehop").contains("defeat 1 more"), "and it says what opens it")
	p.add_kill(Goals.kill_key("Gristlehop"), 14)   # an old save: only the counter
	var page := _page(p, "Gristlehop")
	check(page.contains("Defeated: [b]14[/b]"), "the count")
	check(page.contains(lore[0]) and page.contains(lore[1]) and not page.contains(lore[2]), "two lines of three")
	check(page.contains("defeat 16 more"), "how far the third is")
	var total := Bestiary.lore_total(p)
	eq(total[0], 2, "two lines found")
	eq(total[1], BestiaryText.LORE.size() * 3, "of all that are written")


func test_a_kind_without_lore_shows_only_its_count() -> void:
	var p := Compendium.sample_progress()
	for kind in CompendiumPages.all_kinds():
		if not Bestiary.has_lore(kind):
			eq(Bestiary.count_kill(p, kind, Enums.Variant.NORMAL), 0, "%s opens nothing" % kind)
			var page := _page(p, kind)
			check(page.contains("Defeated: [b]1[/b]") and not page.contains("Locked:"), "%s: a count, no locks" % kind)
			return


func test_the_counts_survive_a_save() -> void:
	var p := Compendium.sample_progress()
	Bestiary.count_kill(p, "Tidepot", Enums.Variant.SUPER_ELITE)
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(Bestiary.defeated(q, "Tidepot"), 1, "kills")
	eq(Bestiary.supers(q, "Tidepot"), 1, "Super Elites")
