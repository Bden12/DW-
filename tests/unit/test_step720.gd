extends TestCase
## Step 720 (owner: "rare items are a better reward than shards"): a finished event throws up a piece that is Rare or
## better, and its shards grow with the level of the enemies round it.

var fields: Array = [SaltmereFlats, GloamfenField, AetherworksField, SkyreachField]
## The kinds that ask nothing of you but a choice: a bargain and a boon are their own reward.
const GIFTS := [&"trader", &"well"]


func _share(table: String, mode: Enums.Mode, n := 6000) -> Array:
	var roller := LootRoller.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var got := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in n:
		for d in roller.roll_drops(rng, table, 30, mode):
			got[d.rarity] += 1.0 / n
	return got


func test_an_events_prize_is_one_piece_and_never_common() -> void:
	for mode in Enums.Mode.values():
		var plain := _share("event", mode)
		var rich := _share("event_rich", mode)
		for got in [plain, rich]:
			eq(got[0], 0.0, "no Common")
			near(got.reduce(func(a, b): return a + b, 0.0), 1.0, 0.001, "one piece")
		var epics := func(g): return g[2] + g[3] + g[4]
		check(epics.call(plain) > 0.12 and epics.call(plain) < 0.26, "about one in six Epic or better (%.2f)" % epics.call(plain))
		check(epics.call(rich) > epics.call(plain) * 1.4, "the harder ones are well ahead (%.2f)" % epics.call(rich))
		check(epics.call(_share("field_chest", mode)) < epics.call(plain) * 0.6, "a chest you only walk up to is well behind")


func test_shards_grow_with_the_enemies_as_a_kill_does() -> void:
	eq(EventPay.shards(70, 3), 70, "the first field pays what it did")
	for level in [6, 22, 38, 54, 66, 113]:
		var kills: float = EventPay.shards(BloomSurge.SHARDS, level) / float(Tuning.ENEMY_SHARDS_PER_LEVEL * level)
		check(kills >= 2.8, "a surge at level %d is worth %.1f plain kills" % [level, kills])


func test_every_event_you_beat_gives_a_piece() -> void:
	for script in fields:
		var probe: FieldArea = script.new()
		var kinds: Array = probe.event_kinds()
		probe.free()
		for from in range(0, kinds.size(), 7):
			var f: FieldArea = script.new()
			f.forced_waysides = [""]
			f.forced_hunt = 0
			f.forced_bounty = 0
			f.forced_chain = 0
			f.rng.seed = 11
			f.forced_events = kinds.slice(from, from + 7)
			TestCase.tree.root.add_child(f)
			for ev in f.events:
				if ev.kind in GIFTS or ev.kind == &"traveler" or ev.done:
					continue
				f.fire_event(ev)
				f.finish_event(ev)
				if ev.has("ore"):   # the slide's comes out of the seam
					ev.ore.broken.emit()
				var c = ev.get("reward_chest", ev.get("chest"))
				check(c is Chest and String(c.loot_table).begins_with("event"), "%s: %s gives a piece" % [script.ID, ev.kind])
				if c is Chest:
					check(f.open_at(c.position), "%s: %s's chest lands where you can walk (%s)" % [script.ID, ev.kind, c.position])
			TestCase.tree.root.remove_child(f)
			f.free()


func test_a_field_prices_its_own_crystals() -> void:
	var f := SaltmereFlats.new()
	f.zone_min = 54
	f.zone_max = 58
	eq(f.worth(18), 162, "nine times the first field's")
	eq(f._bloom(Vector3.ZERO, 18).shards, 162, "and the crystal says so")
	f.free()


func test_a_dungeon_event_never_pays_under_the_modes_share() -> void:
	var h := DungeonEvents.new()
	h.mode = Enums.Mode.NIGHTMARE
	check(h.shards(40) >= h.scaled(40), "never less than it did")
	h.zone_min = 90
	h.zone_max = 95
	h.entry_level = 97
	check(h.shards(40) > h.scaled(40) * 3, "and far more deep in")
	h.free()
