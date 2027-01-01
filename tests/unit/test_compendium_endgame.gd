extends TestCase
## Step 531: the Compendium's Endgame section: a page for every activity, each saying why its pay is worth having,
## the road to a top weapon in step with the weapon in hand, and every late material.

const E := preload("res://scripts/ui/compendium_endgame.gd")


func _progress(late := false) -> PlayerProgress:
	var p := Compendium.sample_progress()
	if late:
		p.level = 80
		p.mode = Enums.Mode.NIGHTMARE
		p.overload_open = true
		p.deep_open = true
		p.add_kill(&"zenith_sovereign")
	return p


func _page(p: PlayerProgress, title: String) -> String:
	for e in E.entries(Compendium.context(p)):
		if e.text == title:
			return e.desc
	check(false, "no page called " + title)
	return ""


func test_every_activity_has_a_page_that_says_why() -> void:
	for p in [_progress(), _progress(true)]:
		var glance := _page(p, "The endgame at a glance")
		for a in E.activities(p):
			check(glance.contains(a.name), a.name + " is in the overview")
			check(_page(p, a.name).contains(E.WHY.to_upper()), a.name + " says why it is worth it")


func test_activities_open_with_your_progress() -> void:
	var open := func(p: PlayerProgress) -> Array: return E.activities(p).filter(func(a): return a.open).map(func(a): return a.name)
	eq(open.call(_progress()).size(), 0, "nothing is open on a new save")
	var late: Array = open.call(_progress(true))
	for n in ["The Lantern Deep", "The Long Wager", "Overload", "Aether Faults", "The weekly Fault"]:
		check(n in late, n + " is open late on")


## The road reads the weapon in hand: the first thing it lacks is the next step, and the last step comes last.
func test_the_road_follows_your_weapon() -> void:
	var p := _progress(true)
	var g: GearItem = p.equipment.weapon
	check(E.next_step(p).contains("Find a Mythic"), "a Common one starts at the start")
	g.weapon = SliceContent.weapon(g.weapon.family, Enums.Grade.OMEGA)
	g.rarity = Enums.Rarity.MYTHIC
	check(E.next_step(p).contains("Make it Prime"), "then Prime")
	g.prime = true
	g.prime_level = Tuning.PRIME_MAX_LEVEL
	check(E.next_step(p).contains("Masterwork"), "then masterwork")
	g.masterwork = Tuning.MASTERWORK_MAX
	check(E.next_step(p).contains("Aetherforge"), "then the Aetherforge")
	g.aetherforged = true
	check(E.next_step(p).contains("Pure Cut"), "then a Pure Cut")
	g.pure = true
	check(E.next_step(p).contains("sockets"), "then its sockets")
	g.set_chip_slots(1)
	g.chips[0] = ChipDef.make(ChipDef.Family.POWER, Enums.Grade.DELTA)
	check(E.next_step(p).contains("Ascend"), "ascending is last")
	g.implicit = Tuning.IMPLICITS.keys()[0]
	check(g.is_ascended() and E.next_step(p).contains("finished"), "and then it is done")
	g.aetherforged = false
	check(not E.next_step(p).contains("Aetherforge"), "an ascended piece is closed to the Forge, so the road never sends you back")
	p.equipment.weapon = null
	check(_page(p, "The road to a top weapon").contains("Pick up a weapon"), "no weapon in hand still has a page")


func test_the_roads_numbers_are_the_items_own() -> void:
	var w := SliceContent.weapon("Longblade", Enums.Grade.ZETA)
	var rows: Array = E.road_atk(w)
	for i in range(1, rows.size()):
		check(rows[i][1] > rows[i - 1][1], "%s raises the ATK" % rows[i][0])
	var best := GearItem.of_weapon(w, Enums.Rarity.MYTHIC, 0, Tuning.STAT_ROLL[Enums.Rarity.MYTHIC][1])
	best.prime = true
	best.prime_level = Tuning.PRIME_MAX_LEVEL
	best.masterwork = Tuning.MASTERWORK_MAX
	best.aetherforged = true
	near(rows[-1][1], best.shown_atk(), 0.01, "the last row is a finished weapon")
	near(E.ascend_odds({"ascend": 0.2, "shatter": 0.05}), 0.8, 0.001, "ascends before it shatters")
	eq(E.commas(1234567), "1,234,567", "commas")
	eq(E.commas(90), "90", "no commas")


func test_every_late_material_is_listed() -> void:
	var p := _progress(true)
	p.inventory.add_material(Aetherforge.GLASS, 3)
	BlightSeeds.add(p, &"slash", 2)
	var rows: Array = E.materials(p)
	var names: Array = rows.map(func(r): return r[0])
	for n in ["Prime Heart", "Weapon Parts", "Sapstone", "Faultglass", "Pure Cut", "Chip attempt", "Blightseeds", "Themed Fault cache", "Aether Cores", "Bell Shard",
			"Deepglass", "Glowmoss", "Lab Scrap", "Wagermarks"]:
		check(n in names, n + " is listed")
	eq(rows[names.find("Faultglass")][3], "3", "what you hold")
	eq(rows[names.find("Blightseeds")][3], "2", "seeds of every type together")
	var body := String(E.materials_entry(Compendium.context(p)).desc)
	for r in rows:
		check(body.contains(r[2]), r[0] + " says what it is for")


func test_the_pages_hold_every_floor_burden_and_socket() -> void:
	var p := _progress(true)
	var floors := _page(p, "Second floors")
	for d in RegionDef.all():
		if d.listed and d.lower != null:
			check(floors.contains(d.lower.name), d.lower.name)
	var wager := _page(p, "The Long Wager")
	for id in WagerMods.ids():
		check(wager.contains(WagerMods.title(id)), "burden " + String(id))
	var chips := _page(p, "Delta chips and chip levels")
	for id in Tuning.SOCKET_MODS:
		check(chips.contains(SocketMods.display_name(id)), "socket " + String(id))
	var world := String(CompendiumPages.more_body("world", Compendium.context(p)))
	for d in RegionDef.all():
		for dd in d.dungeons:
			check(not d.listed or world.contains(dd.name), "%s is in the regions table" % dd.name)


## No number that is a fraction may be printed as a whole one: the Blocked step once said x0.
func test_small_multipliers_keep_their_decimals() -> void:
	var c := Compendium.context(_progress())
	var all := ""
	for s in CompendiumText.SECTIONS:
		for e in Compendium.section_entries(s.id, c):
			all += e.desc
	for bad in ["blocked ×0,", "by 0 per hit", "= 0 ×", "pays ×2.", "clear..", "(GDD"]:
		check(not all.contains(bad), "stale line: " + bad)
