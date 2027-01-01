extends TestCase
## Step 713: the Compendium's lists against the game's own: what a field, a dungeon or a siege can roll, each boss's phases, and the
## pages it sends you to. Something added to the game fails here until the book has it.

const T := preload("res://scripts/ui/compendium_text.gd")


## A save that has opened every region and won the Dawn seal.
func _far() -> PlayerProgress:
	var p := Compendium.sample_progress()
	for d in RegionDef.all():
		if d.unlock_after != &"":
			p.dungeon_records[d.unlock_after] = {"clears": 1, "best_time": 900.0, "best_mode": 0}
	p.quests_done[SkyreachField.SEAL_DAWN] = true
	return p


func _body(id: String, p: PlayerProgress) -> String:
	return CompendiumPages.more_body(id, Compendium.context(p))


func test_every_field_event_and_wayside_is_told() -> void:
	eq(T.FIELD_EVENT_TEXT.keys().size(), FieldEventKit.TITLES.size(), "a row for each event, none left over")
	for d in RegionDef.all():
		check(d.is_open(_far()), d.key + " is open for the test")
	var page := _body("field", _far())
	for k in FieldEventKit.TITLES:
		check(T.FIELD_EVENT_TEXT.has(k), "text for field event " + String(k))
		check(page.contains(T.cap(FieldEventKit.title_of(k))), "field page names " + String(k))
	eq(T.WAYSIDE_TEXT.keys().size(), Wayside.KINDS.size(), "a row for each wayside")
	for k in Wayside.KINDS:
		check(T.WAYSIDE_TEXT.has(k) and page.contains(T.WAYSIDE_TEXT[k][0]), "wayside " + String(k))


func test_every_dungeon_event_and_sealed_room_is_told() -> void:
	var page := _body("dungeon", _far())
	var all := {}
	for key in ["saltmere", "gloamfen", "aetherworks", "skyreach"]:
		for k in DungeonEventKit.kinds_for(key):
			all[k] = true
			check(T.DUNGEON_EVENT_TEXT.has(k), "text for dungeon event " + String(k))
			check(page.contains(T.cap(DungeonEventKit.title_of(k))), "dungeon page names " + String(k))
	eq(T.DUNGEON_EVENT_TEXT.size(), all.size(), "no row for an event that is gone")
	eq(T.SEALED_TEXT.size(), DungeonEventKit.SEALED_KINDS.size(), "a row for each walled-off room")
	for k in DungeonEventKit.SEALED_KINDS:
		check(T.SEALED_TEXT.has(k) and page.contains(T.SEALED_TEXT[k][0]), "walled-off room " + String(k))


func test_later_regions_stay_untold_until_open() -> void:
	var p := Compendium.sample_progress()
	for needle in ["Trial of the Swarm", "Flare run", "Stump circle"]:
		check(not _body("dungeon", p).contains(needle), "a fresh save isn't told of: " + needle)
		check(_body("dungeon", _far()).contains(needle), "a far one is: " + needle)
	for needle in ["lily leaf", "Starhook", "Proving Range"]:
		check(not _body("field", p).contains(needle), "a fresh save isn't told of: " + needle)
		check(_body("field", _far()).contains(needle), "a far one is: " + needle)


func test_every_ward_and_deal_is_on_the_siege_page() -> void:
	var page := _body("siege", _far())
	for id in WardDef.ORDER:
		check(page.contains(WardDef.DATA[id].name), "ward " + String(id))
		for f in WardDef.forks(id).values():
			check(page.contains(f.name), "%s, its %s" % [id, f.name])
	for id in SiegeOffers.ORDER:
		check(page.contains(SiegeOffers.deal_name(id)), "deal " + String(id))
	check(page.contains(Compendium.B.pct(RotHeart.CLOSED_MULT)), "what a blow on a shut side does")


## Every phase a boss's script names is in its page.
func test_boss_phases_are_all_told() -> void:
	var named := {"Zenith Sovereign": ZenithSovereign.PHASE_NAMES, "Solarch": Solarch.PHASE_NAMES, "Lunarch": Lunarch.PHASE_NAMES,
		"Specimen Zero": SpecimenZero.PHASE_NAMES, "Spire Leviathan": SpireLeviathan.PHASE_NAMES, "Bellwether": Bellwether.PHASES,
		"Klaxon": Klaxon.PHASES, "Vesper": Vesper.PHASES, "Tolmarrow": Tolmarrow.PHASES, "Wickgulper": Wickgulper.PHASES, "Lode Warden": LodeWarden.PHASES}
	for kind in named:
		for n in named[kind]:
			check(n == "" or String(T.BOSS_TEXT[kind].phases).contains(n), "%s: its phase %s" % [kind, n])
	for kind in SliceContent.BOSSES:
		check(T.BOSS_TEXT.has(kind), kind + " has its phases told")


## The families a status page names are the ones whose blows apply it.
func test_status_pages_name_the_weapons_that_leave_it() -> void:
	var c := Compendium.context(_far())
	for e in Compendium.status_entries(c):
		for f in SliceContent.FAMILIES:
			var w := SliceContent.weapon(f)
			if w.status != Enums.Status.NONE and Enums.STATUS_NAMES[w.status] == e.text:
				check(String(e.desc).contains(f + " ("), "%s names the %s" % [e.text, f])


## "see X" names a page or a section there is.
func test_see_links_lead_somewhere() -> void:
	var p := _far()
	p.overload_open = true
	var c := Compendium.context(p)
	var places: Array = Affinity.NAMES.duplicate()
	var texts := {}
	for s in T.SECTIONS:
		places.append(s.title)
		for e in Compendium.section_entries(s.id, c):
			places.append(String(e.text))
			texts["%s / %s" % [s.id, e.text]] = String(e.desc)
	places.append_array(T.STAT_IDS)   # "see CRIT DMG": a stat's row
	places.append("Weapons")
	var re := RegEx.create_from_string("\\b[Ss]ee ([A-Z][^.;)\\n]*)")
	var n := 0
	for where in texts:
		for m in re.search_all(texts[where]):
			n += 1
			check(places.any(func(t): return m.get_string(1).begins_with(t)), "%s: see \"%s\"" % [where, m.get_string(1)])
	check(n > 10, "links found: %d" % n)


## The bosses that bring helpers say how many come on each mode.
func test_boss_helpers_are_counted_from_the_data() -> void:
	for m in Enums.Mode.values():
		check(CompendiumPages.boss_calls("Specimen Zero", m).contains("%d Elites" % Tuning.SZ_GATE2[m]), "Specimen Zero's second call, mode %d" % m)
		check(CompendiumPages.boss_calls("Custodian", m).contains("%d Elites" % Tuning.CUSTODIAN_GATE[m]), "the Custodian's call, mode %d" % m)
		check(CompendiumPages.boss_calls("Sluiceguard", m).contains("Elites") == (DrownedSpire.SLUICE_ELITE_COUNT[m] > 0), "the Sluiceguard's Elites, mode %d" % m)
	for kind in Tuning.BOSS_ADD_DMG:
		check(CompendiumPages.boss_calls(kind, 0) != "", kind + " calls Elites, so its page says so")
	var page := ""
	var p := _far()
	Records.mark_met(p, "Specimen Zero")
	p.add_kill(Goals.kill_key("Specimen Zero"), 1)
	for e in CompendiumPages.enemy_entries(Compendium.context(p)):
		if e.text == "Specimen Zero":
			page = e.desc
	check(page.contains(CompendiumPages.boss_calls("Specimen Zero", p.mode)), "and the page shows it once beaten")


## The search finds what these pages hold.
func test_search_finds_the_lists() -> void:
	var c := Compendium.context(_far())
	for q in [["stampede", "What a field holds"], ["hungry skull", "What a dungeon holds"], ["flare run", "What a dungeon holds"], ["spark coil", "The gate siege"],
			["fence of light", "Packs, commanders and plays"], ["item card", "Loadouts, locks and loot"]]:
		check(q[1] in CompendiumSearch.results(c, q[0]).map(func(e): return e.text), "\"%s\" finds %s" % q)
