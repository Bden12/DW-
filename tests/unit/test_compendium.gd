extends TestCase
## The Compendium (step 107, playtest M8): every stat, status, enemy kind, weapon family, mode,
## element, hazard and disk has an entry, so a future addition cannot be forgotten; the worked
## numbers match the real code; the pages parse; "met" tracking and bosses' spoilers work.


func _progress() -> PlayerProgress:
	return Compendium.sample_progress()


func _titles(entries: Array) -> Array:
	return entries.map(func(e): return String(e.text))


func test_every_statblock_stat_has_a_topic() -> void:
	var ids: Array = CompendiumText.STAT_IDS
	check("ATK" in ids, "ATK")
	for st in Enums.Stat.values():
		check(GearItem.STAT_SHORT[st] in ids, "stat topic for " + GearItem.STAT_SHORT[st])
	for k in StatHelp.WHAT:
		check(k in ids, "StatHelp key %s has a topic" % k)
	for id in ids:
		check(CompendiumText.STAT_TITLES.has(id) and CompendiumText.STAT_ICONS.has(id), id + " has a title and icon")
		check(CompendiumText.stat_body(id).length() > 40, id + " has a body")


func test_every_status_has_text_and_an_entry() -> void:
	var titles := _titles(Compendium.status_entries(Compendium.context(_progress())))
	for st in Tuning.STATUSES:
		check(CompendiumText.STATUS_TEXT.has(st), "text for " + Enums.STATUS_NAMES[st])
		var t: Dictionary = CompendiumText.STATUS_TEXT.get(st, {})
		check(t.has("what") and t.has("from") and t.has("cure"), "what / from / cure for " + Enums.STATUS_NAMES[st])
		check(Enums.STATUS_NAMES[st] in titles, "entry for " + Enums.STATUS_NAMES[st])


func test_every_enemy_kind_has_text() -> void:
	var kinds: Array = CompendiumPages.all_kinds()
	for k in EnemyProfiles.DATA:
		check(k in kinds, "%s is in the roster" % k)
	for k in kinds:
		var t: Dictionary = CompendiumText.ENEMY_TEXT.get(k, {})
		for key in ["what", "special", "tell", "answer"]:
			check(t.has(key) and String(t[key]) != "", "%s has %s" % [k, key])
	for b in SliceContent.BOSSES:
		check(CompendiumText.BOSS_TEXT.has(b), "boss text for " + b)


func test_every_weapon_family_type_element_hazard_disk_has_text() -> void:
	for f in SliceContent.FAMILIES:
		check(CompendiumText.FAMILY_TEXT.has(f), "family text for " + f)
	var titles := _titles(CompendiumPages.weapon_entries(Compendium.context(_progress())))
	for f in SliceContent.FAMILIES:
		check(f in titles, "weapon entry " + f)
	for t in Enums.WeaponType.values():
		check(CompendiumText.TYPE_TEXT.has(t), "type text " + Enums.WEAPON_TYPE_NAMES[t])
	for e in Enums.Element.values():
		check(CompendiumText.ELEMENT_TEXT.has(e), "element text %d" % e)
	for k in FloorHazard.Kind.values():
		check(CompendiumText.HAZARD_TEXT.has(k), "hazard text %d" % k)
	for id in SliceContent.DISK_IDS:
		check(CompendiumText.DISK_TEXT.has(id), "disk text " + id)
	for t in EliteTraits.Trait.values():
		check(CompendiumText.ELITE_TRAIT_TEXT.has(t), "elite trait text")
	for id in CompendiumText.MORE_IDS:
		check(CompendiumText.MORE_TITLES.has(id), "more title " + id)


func test_every_mode_has_an_entry() -> void:
	var titles := _titles(CompendiumPages.modifier_entries(Compendium.context(_progress())))
	for m in Enums.Mode.values():
		check(Enums.MODE_NAMES[m] in titles, "mode entry " + Enums.MODE_NAMES[m])
	for needle in ["Rare, Elite and Super Elite", "Affinity chance", "Elite traits"]:
		check(needle in titles, "modifier topic " + needle)


func test_every_section_builds_and_every_page_parses() -> void:
	var p := _progress()
	var c := Compendium.context(p)
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	for s in CompendiumText.SECTIONS:
		var entries := Compendium.section_entries(s.id, c)
		check(not entries.is_empty(), "section %s has entries" % s.id)
		check(UiIcon.KINDS.has(s.icon) or s.icon.begins_with("st_"), "section icon %s exists" % s.icon)
		for e in entries:
			check(String(e.get("desc", "")) != "", "%s / %s has text" % [s.id, e.text])
			check(e.get("icon", "") == "" or UiIcon.KINDS.has(e.icon), "%s icon %s exists" % [e.text, e.get("icon", "")])
			label.text = e.desc
			var parsed := label.get_parsed_text()
			check(parsed.length() > 10, "%s parses" % e.text)
			for bad in ["[cell", "[color", "[table", "[b]", "[bgcolor"]:
				check(not parsed.contains(bad), "%s has a stray %s" % [e.text, bad])
	label.free()


## Step 353 (C1, playtest 4): the list-shaped sections open on one headed table, the worked example
## below it; and every table in the book has a header row.
func test_list_sections_open_on_a_headed_table() -> void:
	var p := _progress()
	Records.mark_met(p, "Gristlehop")
	var c := Compendium.context(p)
	for id in ["stats", "status", "weapons", "enemies", "modifiers"]:
		var first: Dictionary = Compendium.section_entries(id, c)[0]
		eq(first.text, "At a glance", id + " opens on its table")
		var desc: String = first.desc
		check(desc.contains("[table="), id + " has a table")
		check(desc.find("► YOUR NUMBERS") > desc.find("[/table]"), id + " keeps a worked example under the table")
	var stats: String = Compendium.stat_overview(c).desc
	for id in CompendiumText.STAT_IDS:
		check(CompendiumText.stat_line(id) != "", id + " has a line in the table")
		check(stats.contains(CompendiumText.stat_line(id)), id + " is in the table")
	check(CompendiumPages.weapon_overview(c).desc.contains("◄ yours"), "your weapon is marked in words, not colour alone")


## Step 353: RichTextLabel leaves horizontal cell padding out of the column widths, so any left / right
## padding runs the last column off the card (the playtest's "cut off from left to right").
func test_table_cells_have_no_side_padding() -> void:
	var pad := CompendiumBB.PAD.trim_prefix("padding=").split(",")
	eq(pad.size(), 4, "padding is left, top, right, bottom")
	eq(int(pad[0]), 0, "no left padding")
	eq(int(pad[2]), 0, "no right padding")
	var t := CompendiumBB.fit(CompendiumBB.table(["A", "B"], [["x", "y"]]))
	check(t.contains("x" + CompendiumBB.GAP + "[/cell]") or t.contains("x[/b]" + CompendiumBB.GAP + "[/cell]"), "columns are spaced by the measured gap")
	check(not t.contains("y" + CompendiumBB.GAP), "no gap after the last column")


func test_every_table_has_a_header_row() -> void:
	var p := _progress()
	for k in CompendiumPages.all_kinds():
		Records.mark_met(p, k)
	for k in FloorHazard.Kind.values():
		Records.mark_hazard(p, int(k))
	var c := Compendium.context(p)
	var head := "[cell %s expand=1][color=#%s]" % [CompendiumBB.HEAD_CELL, UiStyle.hex(UiStyle.FAINT)]
	for s in CompendiumText.SECTIONS:
		for e in Compendium.section_entries(s.id, c):
			if e.text == "Controls":
				continue   # GameMenus.controls_text(), owned by the pause menu, not the Compendium
			var parts := String(e.desc).split("[table=")
			for i in range(1, parts.size()):
				check(parts[i].substr(parts[i].find("]") + 1).begins_with(head), "%s / %s: table %d has a header" % [s.id, e.text, i])


func test_section_list_matches_the_sections() -> void:
	var ids: Array = CompendiumText.SECTIONS.map(func(s): return s.id)
	eq(ids.size(), 18, "eighteen sections")
	eq(ids[0], "start", "New players comes first")
	var groups: Array = []
	for s in CompendiumText.SECTIONS:
		var g: String = s.get("group", "")
		if groups.is_empty() or groups[-1] != g:
			check(not g in groups, "the sections under '%s' stand together" % g)
			groups.append(g)


## Step 554: a page stands in one place, and a group's pages stand together under their heading.
func test_every_page_has_one_place() -> void:
	var p := _progress()
	for k in CompendiumPages.all_kinds():
		Records.mark_met(p, k)
	var c := Compendium.context(p)
	var seen := {}
	for s in CompendiumText.SECTIONS:
		var groups: Array = []
		for e in Compendium.section_entries(s.id, c):
			var t := String(e.text)
			if t != "At a glance" and t != "? ? ?" and t != "Overload":   # Overload is a reaction and a ladder
				check(not seen.has(t), "%s is in %s and %s" % [t, seen.get(t, ""), s.id])
			seen[t] = s.id
			var g: String = e.get("group", "")
			if groups.is_empty() or groups[-1] != g:
				check(g == "" or not g in groups, "%s: the pages under '%s' stand together" % [s.id, g])
				groups.append(g)
	for id in CompendiumText.MORE_IDS:
		check(seen.has(CompendiumText.MORE_TITLES[id][0]), id + " has a place")


## Step 554: long tables say their headers again, every second row is shaded, and the columns are sized to their text.
func test_tables_are_easy_to_follow() -> void:
	var rows: Array = range(30).map(func(i): return ["Name %d" % i, "A long line of text that says what the thing on this row does, at some length, to fill the card.", "0.5 s"])
	var t := CompendiumBB.table(["Name", "What it does", "Cast"], rows)
	eq(t.count("WHAT IT DOES"), 3, "the header three times in thirty rows")
	eq(CompendiumBB.table(["Name", "What it does", "Cast"], rows.slice(0, 13)).count("WHAT IT DOES"), 1, "not for one last row")
	eq(t.count("bg=#%s" % CompendiumBB.BAND.to_html()), 15 * 3, "every second row is shaded")
	var fitted := CompendiumBB.fit(t)
	var shares: Array = []
	for i in 3:
		shares.append(int(fitted.split("expand=")[i + 1].get_slice("]", 0).get_slice(" ", 0)))
	check(shares[1] > shares[0] * 3 and shares[1] > shares[2] * 3, "the description gets the room (%s)" % str(shares))
	check(absi(shares[0] + shares[1] + shares[2] - int(CompendiumBB.PAGE_PX)) <= 3, "and the shares fill the card")
	eq(CompendiumBB.fit("no table"), "no table", "plain text is left alone")


func test_enemy_numbers_match_the_real_enemy() -> void:
	for kind in ["Gristlehop", "Rustcarapace", "Gullrake", "Mirebulb", "Warcaller"]:
		for mode in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.NIGHTMARE]:
			for variant in [Enums.Variant.NORMAL, Enums.Variant.ELITE]:
				var e := Enemy.new()
				e.setup(kind, 9, variant, 5, mode)
				var n := Compendium.enemy_numbers(kind, 9, mode, variant)
				near(n.hp, e.max_hp, 0.01, "%s hp (%d, %d)" % [kind, mode, variant])
				near(n.def, e.stats.defense, 0.01, "%s def" % kind)
				near(n.blow, e.stats.strength * e.dmg_mult * e.blow_mult(false), 0.01, "%s blow" % kind)
				e.free()


func test_affinity_resistances_in_enemy_numbers() -> void:
	var n := Compendium.enemy_numbers("Gristlehop", 5, Enums.Mode.NORMAL, Enums.Variant.NORMAL, Affinity.Kind.EMBER)
	near(n.res[Enums.Element.FIRE], Affinity.RES_OWN, 0.001, "its own element")
	near(n.res[Enums.Element.WATER], Affinity.RES_WEAK, 0.001, "its weakness")


func test_worked_example_uses_the_players_numbers() -> void:
	var p := _progress()
	var c := Compendium.context(p)
	var s: StatBlock = c.stats
	check(Compendium.stat_example("STR", c).contains(str(roundi(s.strength))), "STR example shows your STR")
	check(Compendium.stat_example("DEF", c).contains(str(roundi(s.defense))), "DEF example shows your DEF")
	check(Compendium.stat_example("ATK", c).contains("%.1f" % c.atk), "ATK example shows your ATK")
	for id in CompendiumText.STAT_IDS:
		check(Compendium.stat_example(id, c).contains("►"), id + " has the highlighted example")
	# The expected hit in the damage page equals DamageCalc with the same inputs.
	var hit := Compendium.your_hit(c, c.ref)
	near(hit, DamageCalc.physical(c.atk, s.strength, c.tech, c.w.damage_scale, c.ref.def, 0.0), 0.001, "your hit")


func test_dodge_and_light_weapons_are_in_the_text() -> void:
	var body := CompendiumText.stat_body("DODGE")
	check(body.contains("%d%%" % roundi(Tuning.LIGHT_DODGE * 100)), "light weapons' dodge")
	check(body.contains("%d%%" % roundi(Tuning.RAPIER_DODGE_BASE * 100)), "the Rapier's dodge")
	check(body.contains("%d%%" % roundi(Tuning.RAPIER_DODGE_PER_GRADE * 100)), "the Rapier's per-grade step")


func test_mode_numbers_are_from_tuning() -> void:
	var c := Compendium.context(_progress())
	var hard := _titles(CompendiumPages.modifier_entries(c))
	check("Nightmare" in hard, "Nightmare is listed")
	var entry: Dictionary = CompendiumPages.modifier_entries(c).filter(func(e): return e.text == "Nightmare")[0]
	check(entry.desc.contains("×%.1f" % Tuning.MODE_ENEMY_HP[Enums.Mode.NIGHTMARE]), "Nightmare HP multiplier")
	check(entry.desc.contains("Beat the Zenith Sovereign on Very Hard"), "Nightmare unlock condition")


func test_met_enemies_and_unmet_count() -> void:
	var p := _progress()
	check(not Records.met(p, "Gristlehop"), "nothing met on a new game")
	var c := Compendium.context(p)
	var rows := CompendiumPages.enemy_entries(c)
	eq(rows.size(), 1, "only the unknown row")
	eq(rows[0].text, "? ? ?", "unknown row")
	eq(rows[0].tag, "× %d" % CompendiumPages.kind_count(), "with a count")
	check(Records.mark_met(p, "Gristlehop"), "new")
	check(not Records.mark_met(p, "Gristlehop"), "marked once")
	rows = CompendiumPages.enemy_entries(c)
	eq(rows.size(), 3, "the table, one met kind and the unknown row")
	eq(rows[0].text, "At a glance", "the table of met kinds first (step 353)")
	check(rows[0].desc.contains("Gristlehop"), "the table lists the met kind")
	eq(rows[1].text, "Gristlehop", "the met kind")
	eq(rows[2].tag, "× %d" % (CompendiumPages.kind_count() - 1), "the count drops")
	# A kill also counts as met (older saves).
	var q := _progress()
	q.add_kill(Goals.kill_key("Mirebulb"))
	check(Records.met(q, "Mirebulb"), "killed counts as met")


func test_boss_phases_stay_hidden_until_beaten() -> void:
	var p := _progress()
	Records.mark_met(p, "Spire Leviathan")
	var c := Compendium.context(p)
	var e: Dictionary = CompendiumPages.enemy_entries(c)[1]   # [0] is the table of met kinds
	check(not e.desc.contains("Drowning"), "phases hidden before the kill")
	check(not e.desc.contains("breach"), "no specials before the kill")
	p.add_kill(Goals.kill_key("Spire Leviathan"))
	c = Compendium.context(p)
	e = CompendiumPages.enemy_entries(c)[1]
	check(e.desc.contains("Drowning"), "phases shown after the kill")


func test_hazards_only_once_met() -> void:
	var p := _progress()
	var c := Compendium.context(p)
	var rows := CompendiumPages.hazard_entries(c)
	eq(rows.size(), 1, "just the unknown row")
	Records.mark_hazard(p, int(FloorHazard.Kind.GEYSER))
	rows = CompendiumPages.hazard_entries(c)
	eq(rows[0].text, "Geyser vent", "the met hazard")
	eq(rows[1].tag, "× %d" % FloorHazard.Kind.size(), "the rest counted (every kind but one, plus the lasers)")


func test_met_lists_are_saved() -> void:
	var p := _progress()
	Records.mark_met(p, "Tidepot")
	Records.mark_hazard(p, int(FloorHazard.Kind.POISON))
	var path := "user://test_compendium_save.json"
	SaveService.save(p, path)
	var q := SaveService.load_progress(path)
	check(q.met_kinds.has("Tidepot"), "kind kept")
	check(q.met_hazards.has(int(FloorHazard.Kind.POISON)), "hazard kept")
	SaveService.erase(path)


func test_relics_are_listed_from_the_data() -> void:
	var c := Compendium.context(_progress())
	var book := {}
	for e in Compendium.section_entries("gear", c):
		book[e.text] = String(e.desc)
	for r in SliceContent.relics():
		var page: String = "Boss uniques" if r.boss != &"" else ("Relics for any weapon" if r.slot == 2 else "Relics for one weapon type")
		if r.boss == &"":
			check(book[page].contains(r.display_name), "relic " + r.display_name)
		else:
			check(book[page].contains(r.description) and not str(book).contains(r.display_name + "[/b]"), "%s stays unnamed until it drops" % r.display_name)


## Step 176: the item systems (affixes, glass, spells from gear, Forge reroll, Blightwell corruption, targeted
## chests, the Curio Trader) each have a page built from their data.
func _entry(section: String, title: String) -> Dictionary:
	var found: Array = Compendium.section_entries(section, Compendium.context(_progress())).filter(func(e): return e.text == title)
	check(not found.is_empty(), "%s has %s" % [section, title])
	return found[0] if not found.is_empty() else {"desc": ""}


func test_item_systems_have_pages() -> void:
	var glass := _entry("gear", "Glass gear")
	for id in Tuning.GLASS_PERKS:
		check(String(glass.desc).contains(GlassPerks.display_name(id)), "glass perk " + String(id))
	var spells := _entry("spells", "Spells from gear")
	for id in SliceContent.UTILITY_SPELLS:
		check(String(spells.desc).contains(SliceContent.spell(id).display_name), "granted spell " + String(id))
	for fam in SpellGrants.POOLS:
		check(String(spells.desc).contains(fam), "spell pool " + fam)
	var forge := _entry("craft", "Forge: reroll and masterwork")
	check(String(forge.desc).contains(str(Tuning.REROLL_GOLD[0])), "forge prices from Tuning")
	check(String(_entry("craft", "Blightwell: corruption").desc).contains(str(Tuning.CORRUPT_GOLD[0])), "corruption prices from Tuning")
	check(String(_entry("craft", "Chests and the Curio Trader").desc).contains(str(Tuning.CURIO_STOCK)), "curio stock")
	check(String(_entry("gear", "Affixes").desc).contains("Stat share"), "affix kinds")
	var chips := String(_entry("gear", "Sockets, fusion and upgrades").desc)
	for r in Tuning.CHIP_RECIPES:
		if not String(r[2]).ends_with("*"):
			check(chips.contains(Tuning.TRIGGER_CHIPS[r[2]].name), "fusion " + String(r[2]))


func test_build_systems_have_pages() -> void:
	var dist := String(_entry("endgame", "Distortion modifiers").desc)
	for id in Distortion.MODS:
		check(dist.contains(Distortion.MODS[id].name), "modifier " + String(id))
	for id in Distortion.CURSES:
		check(dist.contains(Distortion.CURSES[id].name), "curse " + String(id))
	for e in ElementTrees.ORDER:
		var t := ElementTrees.tree(e)
		check(String(_entry("builds", t.display_name).desc).contains(t.nodes[&"key"].name), "keystone of " + t.display_name)
	for f in SliceContent.FORM_IDS:
		var t := PassiveTrees.for_form(f)
		check(String(_entry("builds", "%s's tree" % SliceContent.form(f).display_name).desc).to_lower().contains(t.display_name.to_lower()), "passive tree " + String(f))
	var asc := String(_entry("builds", "Ascendancy and feats").desc)
	for ft in Ascendancy.FEATS:
		check(asc.contains(ft.title), "feat " + String(ft.id))
	var tr := String(_entry("builds", "Form traits").desc)
	for f in SliceContent.FORM_IDS:
		check(tr.contains(FormTraits.signature(f).name), "signature of " + String(f))


## Step 184: the play guide: forms and every evolution requirement, the build guide, each weapon's
## perks and relics, the regions, and every visible goal.
func test_play_guide_pages() -> void:
	var forms := String(_entry("builds", "Forms and evolution").desc)
	for id in SliceContent.FORM_IDS:
		check(forms.contains(SliceContent.form(id).display_name), "form " + String(id))
	for evo in SliceContent.evolutions():
		for r in evo.requirements:
			check(forms.contains(r.describe()), "requirement " + r.describe())
	check(String(_entry("builds", "How to build your character").desc).contains("Prime effects"), "build guide layers")
	var c := Compendium.context(_progress())
	var perks := ""
	for e in CompendiumPages.weapon_perk_entries(c):
		perks += String(e.desc)
	for f in WeaponPerks.families():
		for id in WeaponPerks.mastery(f) + WeaponPerks.pool(f):
			check(perks.contains(WeaponPerks.display_name(id)), "%s perk %s is on its type's page" % [f, id])
	for e in Compendium.section_entries("weapons", c):
		var f := String(e.text)
		for id in WeaponPerks.mastery(f) + WeaponPerks.pool(f):
			check(String(e.desc).contains(WeaponPerks.display_name(id)), "%s perk %s" % [f, id])
	var world := String(_entry("world", "Regions and dungeons").desc)
	for d in RegionDef.all():
		if d.listed:
			check(world.contains(d.name), "region " + d.name)
	var inside := String(_entry("world", "What a dungeon holds").desc)
	for word in ["Valves", "Bloom plates", "Rot bulbs", "Jump courses", "Dungeon events"]:
		check(inside.contains(word), "dungeon thing " + word)
	check(String(_entry("world", "The gate siege").desc).contains("Blight Siege"), "region 2 siege")
	for id in SiegeOffers.ORDER:   # step 471
		check(String(_entry("world", "The gate siege").desc).contains(SiegeOffers.deal_name(id)), "%s is listed" % id)
	var ledger := String(_entry("world", "The Ledger of goals").desc)
	for g in Goals.all():
		if Goals.is_visible(_progress(), g):
			check(ledger.contains(g.title), "goal " + g.title)
	check(String(_entry("world", "The Frontier Camp").desc).contains("Curio Trader"), "camp stations")


func test_no_dev_step_numbers_in_player_text() -> void:
	var c := Compendium.context(_progress())
	var rx := RegEx.create_from_string("\\b[Ss]tep \\d{2,}")
	for s in CompendiumText.SECTIONS:
		for e in Compendium.section_entries(s.id, c):
			check(rx.search(String(e.desc)) == null, "%s / %s names a dev step" % [s.id, e.text])


func test_title_and_menu_wiring() -> void:
	check("compendium" in TitleUI.main_ids(false), "title entry")
	var sc := (Engine.get_main_loop() as SceneTree)
	var m := MenuScreen.new()
	sc.root.add_child(m)
	m.pauses_tree = false
	Compendium.open_alone(m, _progress())
	check(m.is_open(), "opens on its own")
	check(not m._hero_col.visible, "no hero column on the wide pages")
	eq(m._entries.filter(func(e): return not e.get("header", false)).size(), CompendiumText.SECTIONS.size() + 1, "the search, then every section")
	m.close()
	check(not m.is_open(), "closes")
	m.free()


## Step 450 (PLAN-first-ten T4): New players. Seven pages, each short enough to read standing up, on every device
## and in every colour mode.
func _press(event: InputEvent, joy: String = "") -> void:
	PlayerInput.note_event(event, joy)


func _pad_press() -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = JOY_BUTTON_A
	ev.pressed = true
	return ev


func _start_text() -> Array:
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	var out: Array = []
	for e in CompendiumPages.start_entries({}):
		label.text = e.desc
		out.append(label.get_parsed_text())
	label.free()
	return out


func test_new_player_pages_are_short() -> void:
	var words := RegEx.create_from_string("\\S*\\w\\S*")
	for joy in ["", "Xbox Controller", "PS5 Controller"]:
		PlayerInput.reset_device()
		if joy != "":
			_press(_pad_press(), joy)
		var pages := _start_text()
		eq(pages.size(), 7, "seven pages")
		for i in pages.size():
			var n := words.search_all(pages[i]).size()
			check(n >= 20 and n <= CompendiumPages.START_WORDS, "page %d is 20 to %d words on '%s' (%d)" % [i + 1, CompendiumPages.START_WORDS, joy, n])
			check(not pages[i].contains("%"  + "s"), "page %d is filled in" % (i + 1))
	PlayerInput.reset_device()


func test_new_player_pages_name_the_bound_buttons() -> void:
	PlayerInput.reset_device()
	var used := {0: ["jump", "attack", "spell", "spell_swap", "weapon_swap"], 1: ["block", "disk"], 2: ["menu"], 5: ["interact"], 6: ["map"]}
	for kind in ["key", "pad"]:
		if kind == "pad":
			_press(_pad_press(), "PS5 Controller")
		var descs: Array = CompendiumPages.start_entries({}).map(func(e): return e.desc)
		for i in used:
			for act in used[i]:
				var nm := PlayerInput.short_name(act, kind)
				check(nm != "-" and descs[i].contains("[b]%s[/b]" % nm), "page %d names %s's %s (%s)" % [i + 1, act, kind, nm])
	PlayerInput.reset_device()
	# A rebound key shows at once (bindings restored without touching the saved file).
	var old: Array = PlayerInput.bindings["jump"]["key"]
	PlayerInput.bindings["jump"]["key"] = [PlayerInput.key_spec(KEY_F9)]
	check(CompendiumText.start_body("fight").contains("[b]F9[/b]"), "a rebound jump key shows")
	PlayerInput.bindings["jump"]["key"] = old


func test_new_player_colour_words_follow_the_palette() -> void:
	var was = GameSettings.values["colorblind"]
	for m in SignalPalette.MODE_NAMES.size():
		GameSettings.values["colorblind"] = m
		for id in ["telegraph", "gain", "loss"]:
			check(CompendiumText.colour_word(id) != "", "%s has a word in %s" % [id, SignalPalette.MODE_NAMES[m]])
		var orange := SignalPalette.get_color("telegraph").g > 0.3
		eq(CompendiumText.colour_word("telegraph"), "orange" if orange else "red", "danger's name matches its colour")
	GameSettings.values["colorblind"] = was


func test_only_new_players_says_start_here() -> void:
	var c := Compendium.context(_progress())
	for s in CompendiumText.SECTIONS:
		if s.id == "start":
			check(String(s.blurb).begins_with("Start here"), "the blurb says so")
			continue
		check(not String(s.blurb).to_lower().contains("start here"), s.id + " does not")
		for e in Compendium.section_entries(s.id, c):
			check(String(e.get("subtitle", "")) != "START HERE", "%s / %s does not" % [s.id, e.text])


func test_new_player_page_follows_a_device_change() -> void:
	PlayerInput.reset_device()
	var sc := (Engine.get_main_loop() as SceneTree)
	var m := MenuScreen.new()
	sc.root.add_child(m)
	m.pauses_tree = false
	Compendium.open_alone(m, _progress())
	m.push("New players", func(): return CompendiumPages.start_entries({}), "", true)
	check(String(m._entries[0].desc).contains("[b]%s[/b]" % PlayerInput.short_name("attack", "key")), "keyboard names first")
	_press(_pad_press(), "PS5 Controller")
	check(m.names_buttons(), "the page asks for a rebuild on a device change")
	m.refresh()   # the menu defers this one; the runner has no frame to wait for
	check(String(m._entries[0].desc).contains("[b]Square[/b]"), "the pad's names after a pad press")
	m.close()
	m.free()
	PlayerInput.reset_device()


## Godot leaves the column gap out when it fits a table, so any gap pushes a table past the page (step 533).
func test_tables_have_no_hidden_column_gap() -> void:
	var m := MenuScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(m)
	eq(m._detail.get_theme_constant("table_h_separation"), 0, "the columns bring their own gap")
	m.free()
