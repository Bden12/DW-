extends SceneTree
## Step 722: the gate chest in the real game, headless: walk in from camp, win events, read the panel, open the chest at 3 and
## at 5 lamps, and lose the lamps by a knock-out, by the portal home (it asks) and by arriving at the waystone.
## Run: $GODOT --headless --fixed-fps 60 --path . --script res://tools/gate_chest_check.gd

const SAVE := "user://gate_chest_check.json"
var arena
var p: PlayerController
var fails := 0


func _ok(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _initialize() -> void:
	SaveService.erase(SAVE)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.save_path = SAVE
	root.add_child(arena)
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _items() -> Array:
	return get_nodes_in_group(&"pickups").filter(func(x): return x.kind == Pickup.Kind.ITEM and x.loot.get("type", "") == "gear")


## Out from camp, and `n` lamp-lighting events won.
func _cross(n: int, at: StringName = &"portal") -> GateChest:
	_ok(arena.travel_to_region(p, SaltmereFlats.ID, at), "out to Saltmere (%s)" % at)
	await _frames(3)
	var f: FieldArea = arena.field
	for e in get_nodes_in_group("enemies"):
		e.queue_free()
	var won := 0
	for ev in f.events:
		if won < n and not ev.kind in GateChest.NO_LAMP and not ev.done:
			ev.fired = true
			f.finish_event(ev)
			won += 1
	await _frames(2)
	return f.gate_chest


func _run() -> void:
	await _frames(5)
	p = arena.player
	var c: GateChest = await _cross(3)
	_ok(c.lit() == 3, "three events, three lamps")
	_ok(arena._timer_text().contains("gate lamps 3 of 5"), "the panel counts them: %s" % arena._timer_text().replace("\n", " / "))
	_ok(not c.needs_button(), "shut until the siege is won: %s" % c.prompt())
	arena.field.siege.gate_open = true
	var before := _items().size()
	c.interact(p)
	await _frames(2)
	var got := _items()
	_ok(c.opened and got.size() == before + 1, "it opens on one piece of gear")
	_ok(got.all(func(x): return x.loot.item.rarity >= Enums.Rarity.RARE), "and nothing on the ground is Common")
	_ok(arena.lamps_lost_line() == "", "nothing left to lose")
	arena.go_to_hub(p)
	await _frames(3)

	c = await _cross(7)
	_ok(c.lit() == 5, "five at the most")
	arena.field.siege.gate_open = true
	before = _items().size()
	c.interact(p)
	_ok(arena.menu.is_open() and not c.opened, "all five: it asks what you want")
	c._open_as("armor", p)
	arena.menu.close()
	await _frames(2)
	got = _items()
	var last: Pickup = got.back()
	_ok(got.size() == before + 1 and not last.loot.item.is_weapon() and last.loot.item.rarity >= Enums.Rarity.EPIC, "armor, Epic or better: %s" % last.loot.name)
	arena.go_to_hub(p)
	await _frames(3)

	c = await _cross(2)
	_ok(arena.lamps_lost_line().contains("2 gate lamps"), "two to lose")
	arena.field.portal_home.emit(p)
	_ok(arena.menu.is_open() and arena.region != &"", "the portal home asks first")
	arena.menu.close()
	p.hp = 1.0
	p.receive({"damage": 99999.0, "crit": false, "blocked": false, "dot": false, "telegraphed": true, "hazard": true})
	await _frames(2)
	_ok(p.is_dead() and arena.hud._center.text.contains("2 gate lamps go out"), "a knock-out says what it cost")
	for i in 900:
		await physics_frame
		if arena.region == &"":
			break
	_ok(arena.region == &"", "back in camp")
	await _frames(3)
	c = await _cross(0)
	_ok(c.lit() == 0, "and the next trip starts dark")
	arena.go_to_hub(p)
	await _frames(3)

	arena.progress.quests_done[SaltmereFlats.WAYSTONE_ID] = true
	c = await _cross(4, &"gate")
	_ok(c.skipped and c.lit() == 0, "no lamps for a trip that began at the gate")
	_ok(arena._timer_text().contains("events 4 of"), "the panel counts events there instead")
	print("gate_chest_check: %d failures" % fails)
	SaveService.erase(SAVE)
	arena.queue_free()
	await _frames(3)
	quit(1 if fails else 0)
