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
	check(p.mode_unlocked(Enums.Mode.HARD), "Hard is unlocked by that clear")
	check(p.quests_done.has(SaltmereFlats.WAYSTONE_ID) and p.quests_done.has(GateSiege.FLAG), "region 1's stone and siege are done")


func test_unfinished_region_is_not_in_the_portal() -> void:
	var d := RegionDef.by_key("gloamfen")
	check(not d.listed, "Gloamfen stays off the Realm Portal until its last step")
	check(RegionDef.saltmere().listed, "Saltmere is listed")
	var listed := RegionDef.all().filter(func(r): return r.listed).map(func(r): return r.id)
	check(SaltmereFlats.ID in listed and not GloamfenField.ID in listed, "only listed regions reach the portal")


func test_field_only_region_has_no_dungeon_and_a_shut_gate() -> void:
	var d := RegionDef.by_key("gloamfen")
	check(d.dungeon_script == null, "no dungeon until step 134")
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
		check(placed.has(k) or k in Encounter.REGION2_KINDS,
			"%s is placed by region 1 or listed in Encounter.REGION2_KINDS" % k)
