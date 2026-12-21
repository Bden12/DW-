extends TestCase
## Step 131: the bot's direct start in a later region (`--region <key> [--at <point>]`): each region
## after the first has a committed entry fixture that loads as the player who arrives after the
## previous region's boss, and a def the arena can build without its dungeon.


func test_gloamfen_fixture_loads_as_a_spire_clear() -> void:
	var d := RegionDef.by_key("gloamfen")
	check(d != null, "gloamfen has a def")
	var p := SaveService.load_progress(d.entry_fixture())
	check(p != null, "the fixture loads: %s" % d.entry_fixture())
	check(p.level >= 11, "arrives at about Lv 11")
	check(p.dungeon_records.has(DrownedSpire.ID), "the Spire is cleared")
	check(not p.mode_unlocked(Enums.Mode.HARD), "Hard is still shut: only the Zenith Sovereign opens it (step 341; the old-save rule has its own test)")
	check(p.quests_done.has(SaltmereFlats.WAYSTONE_ID) and p.quests_done.has(GateSiege.FLAG), "region 1's stone and siege are done")


func test_regions_in_the_portal() -> void:
	var d := RegionDef.by_key("gloamfen")
	check(d.listed, "Gloamfen is on the Realm Portal (shut until the Spire's clear)")
	check(RegionDef.saltmere().listed, "Saltmere is listed")
	var listed := RegionDef.all().filter(func(r): return r.listed).map(func(r): return r.id)
	check(SaltmereFlats.ID in listed and GloamfenField.ID in listed, "both regions reach the portal")


func test_region_two_field_and_dungeon() -> void:
	var d := RegionDef.by_key("gloamfen")
	check(d.dungeon_script == BlightrootHollow, "Blightroot Hollow since step 144")
	var f := GloamfenField.new()
	check(f.map_rows().size() > 0 and GloamfenField.make_layout().find("C").size() == 1, "the field has a map with its portal home")
	f.free()
	eq(d.field_band, Vector2i(16, 21), "the plan's field band")


func test_region2_kind_list_stays_inside_roles() -> void:
	for k in Encounter.REGION2_KINDS:
		check(Encounter.ROLES.has(k), "%s is a known kind" % k)
	for k in ["Gristlehop", "Warcaller", "Siltmaw", "Brinecrab Sentinel"]:
		check(not k in Encounter.REGION2_KINDS, "%s is a region 1 kind the full bot must meet" % k)


## The other direction: a kind in ROLES that no region 1 recipe or siege wave can place must be on
## the region 2 list, or the `--full` bot would wait for it forever.
func test_every_role_is_region1_placed_or_listed_for_region2() -> void:
	var placed := {}
	for id in Encounter.RECIPES:
		if not String(id).begins_with("fen_"):
			for k in Encounter.kinds_of(id):
				placed[k] = true
	for w in GateSiege.WAVES:
		for en in w:
			placed[en.kind] = true
	for k in Encounter.ROLES:
		check(placed.has(k) or k in Encounter.REGION2_KINDS or k in Encounter.REGION3_KINDS or k in Encounter.REGION4_KINDS,
			"%s is placed by region 1 or listed in Encounter.REGION2_KINDS or REGION3_KINDS" % k)


## Step 143 (plan row 131): the portal opens region 2 only after the Spire's clear; old saves keep it shut.
func test_gloamfen_opens_after_the_spire() -> void:
	var d := RegionDef.by_key("gloamfen")
	check(not d.is_open(PlayerProgress.new()), "a new or old save (no Spire record) keeps Gloamfen shut")
	check(not d.is_open(null), "no progress: shut")
	check(d.is_open(SaveService.load_progress(d.entry_fixture())), "the Spire cleared: open")
	check(RegionDef.saltmere().is_open(PlayerProgress.new()), "Saltmere is open from the start")
	check(d.unlock_text != "" and d.portal_entry().has("unlock_text"), "the portal can say how to open it")


class FakePortalScene extends Node:
	var open := false
	func regions() -> Array:
		return [RegionDef.saltmere().portal_entry(), RegionDef.gloamfen().portal_entry()]
	func region_open(id: StringName) -> bool:
		return id == SaltmereFlats.ID or open
	func gate_attuned(_id: StringName) -> bool:
		return false


func test_portal_page_shows_a_shut_region_with_its_reason() -> void:
	var scene := FakePortalScene.new()
	var rows: Array = GameMenus._realm_page(null, null, scene)
	var g: Array = rows.filter(func(r): return String(r.text).begins_with(GloamfenField.NAME))
	eq(g.size(), 1, "a shut region is one line")
	check(g[0].disabled and g[0].tag == "LOCKED" and "To unlock" in g[0].desc, "disabled, tagged and says why")
	scene.open = true
	rows = GameMenus._realm_page(null, null, scene)
	eq(rows.filter(func(r): return String(r.text).begins_with(GloamfenField.NAME)).size(), 2,
		"open: portal home and gate lines")
	scene.free()


func test_gloamfen_goals_stay_hidden_until_met() -> void:
	var p := PlayerProgress.new()
	for id in [&"gloamfen_stone", &"gloamfen_siege"]:
		var g := Goals.find(id)
		check(not g.is_empty() and not Goals.is_visible(p, g), "%s hidden on a fresh save" % id)
	p.quests_done[GloamfenField.WAYSTONE_ID] = true
	check(Goals.is_done(p, Goals.find(&"gloamfen_stone")), "attuning the Hollow's stone meets it")
	p.quests_done[RegionDef.gloamfen().siege_flag] = true
	check(Goals.is_done(p, Goals.find(&"gloamfen_siege")), "the siege flag meets it")
