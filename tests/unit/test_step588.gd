extends TestCase
## Step 588 (GDD 06, 16): the loot filter's own rules. Read from the top, the first that fits decides: dismantle by
## weapon type, core or board; recolour a drop on the ground; keep it.

const CFG := "user://test_step588.cfg"
const D := LootRules.Action.DISMANTLE
const C := LootRules.Action.RECOLOR
const K := LootRules.Action.KEEP


## Runs `body` with these rules on a scratch settings file, then puts the player's settings back.
func _with(rules: Array, body: Callable) -> void:
	var before := GameSettings.values.duplicate(true)
	var path := GameSettings.path
	GameSettings.path = CFG
	GameSettings.set_value("loot_rarity", 0)
	GameSettings.set_value("loot_tier", 0)
	GameSettings.set_value("loot_rules", rules)
	body.call()
	GameSettings.path = path
	GameSettings.values = before
	DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))


func _r(action: int, over: Dictionary = {}) -> Dictionary:
	return LootRules.fresh(action).merged({"rarity_min": 0, "rarity_max": 4}, true).merged(over, true)


func _w(family: String, rarity: int = 0, grade: int = 0, slots: int = 0) -> GearItem:
	return GearItem.of_weapon(SliceContent.weapon(family, grade), rarity, slots)


func _a(family: String, rarity: int = 0) -> GearItem:
	return GearItem.of_armor(SliceContent.armor(family), rarity)


func _group(name: String) -> Array:
	return LootRules.groups().filter(func(g): return g.name == name)[0].families


func test_groups_hold_every_family_once() -> void:
	var seen: Array = []
	for g in LootRules.groups():
		seen.append_array(g.families)
	eq(seen.size(), SliceContent.FAMILIES.size() + SliceContent.ARMOR_FAMILIES.size())
	for f in SliceContent.FAMILIES + SliceContent.ARMOR_FAMILIES:
		check(seen.has(f), "%s can be chosen" % f)


func test_dismantles_by_weapon_type_core_and_board() -> void:
	var p := PlayerProgress.new()
	_with([_r(D, {"families": _group("Slash weapons")})], func():
		check(LootFilter.matches(p, _w("Longblade", 2)), "a Slash weapon goes")
		check(not LootFilter.matches(p, _w("Spear")), "a Pierce weapon stays")
		check(not LootFilter.matches(p, _a("Bark Plate")), "armor stays"))
	_with([_r(D, {"families": _group("Armor Boards")})], func():
		check(LootFilter.matches(p, _a("Scout Board")), "a board goes")
		check(not LootFilter.matches(p, _a("Bark Plate")), "a core stays"))
	_with([_r(D, {"families": ["Tide Mail"]})], func():
		check(LootFilter.matches(p, _a("Tide Mail")), "one core family alone")
		check(not LootFilter.matches(p, _a("Bark Plate")), "not its neighbours"))


func test_every_condition_must_fit() -> void:
	_with([_r(C, {"rarity_min": 1, "rarity_max": 2, "grade_min": 1, "grade_max": 3, "slots": 2, "bonuses": ["Crit", "Fire resistance"]})], func():
		var good := _w("Spear", 1, 2, 2)
		check(LootFilter.look(good).is_empty(), "no such bonus")
		good.affixes = [{"kind": "res", "key": Enums.Element.FIRE, "value": 5.0}]
		check(not LootFilter.look(good).is_empty(), "one of the bonuses is enough")
		for bad in [_w("Spear", 0, 2, 2), _w("Spear", 3, 2, 2), _w("Spear", 1, 0, 2), _w("Spear", 1, 4, 2), _w("Spear", 1, 2, 1)]:
			bad.affixes = good.affixes
			check(LootFilter.look(bad).is_empty(), "outside a range or short of slots"))


func test_the_first_rule_that_fits_decides() -> void:
	var p := PlayerProgress.new()
	var spears := {"families": ["Spear"]}
	_with([_r(C, spears), _r(D)], func():
		GameSettings.set_value("loot_rarity", 3)
		check(not LootFilter.matches(p, _w("Spear")), "a colour above keeps it from a dismantle below, and from the pair")
		check(LootFilter.matches(p, _w("Mace")), "the rest still goes"))
	_with([_r(D), _r(C, spears)], func():
		check(LootFilter.matches(p, _w("Spear")), "the other way round it goes")
		check(LootFilter.look(_w("Spear")).is_empty(), "and lies there in its own colour"))
	_with([_r(K, spears)], func():
		GameSettings.set_value("loot_rarity", 1)
		check(not LootFilter.matches(p, _w("Spear")), "a keep rule holds against the pair")
		check(LootFilter.matches(p, _w("Mace")), "which takes what no rule fits"))
	_with([_r(D, {"on": false})], func():
		check(not LootFilter.matches(p, _w("Mace")), "a rule that is off does nothing")
		check(not LootFilter.is_on(), "nor does it count as a filter"))


func test_never_takes_the_good_ones() -> void:
	var p := PlayerProgress.new()
	_with([_r(D), _r(C, {"color": 3})], func():
		check(LootFilter.matches(p, _w("Mace", Enums.Rarity.EPIC)), "Epic can go")
		for r in [Enums.Rarity.LEGENDARY, Enums.Rarity.MYTHIC]:
			check(not LootFilter.matches(p, _w("Mace", r)), "%s never" % Enums.RARITY_NAMES[r])
		var prime := SliceContent.prime_longblade()
		check(not LootFilter.matches(p, prime), "nor a Prime")
		eq(LootFilter.look(prime).get("color"), SignalPalette.filter_color(3), "the colour rule below still finds the Prime")
		var locked := _w("Mace")
		locked.locked = true
		check(not LootFilter.matches(p, locked), "nor a locked piece"))


func test_salvage_follows_the_rules() -> void:
	var p := PlayerProgress.new()
	_with([_r(D, {"families": ["Mace"]})], func():
		check(not LootFilter.salvage(p, _w("Mace")).is_empty(), "paid out")
		check(Materials.count(p, Materials.PARTS) > 0, "in Weapon Parts")
		check(LootFilter.salvage(p, _w("Spear")).is_empty(), "the rest is left alone"))


func test_new_rules_are_narrow_and_in_a_safe_place() -> void:
	_with([], func():
		eq(LootRules.add(D), 0)
		eq(LootRules.add(C), 0, "a colour rule goes above the dismantle rule")
		eq(LootRules.add(D), 2, "a dismantle rule goes to the end")
		eq(LootRules.all()[1].rarity_max, int(Enums.Rarity.COMMON), "and starts with Commons only")
		while LootRules.add(K) >= 0:
			pass
		eq(LootRules.all().size(), LootRules.MAX, "the list stops growing"))


func test_editing() -> void:
	_with([_r(D), _r(C), _r(K)], func():
		LootRules.edit(0, "rarity_max", 1)
		LootRules.edit(0, "rarity_min", 2)
		eq(LootRules.all()[0].rarity_max, 2, "the lower end pushes the upper along")
		LootRules.edit(0, "rarity_max", 0)
		eq(LootRules.all()[0].rarity_min, 0, "and back")
		LootRules.toggle(1, "families", ["Spear", "Lance"])
		LootRules.toggle(1, "families", ["Spear"])
		eq(LootRules.all()[1].families, ["Lance"])
		LootRules.toggle(1, "families", ["Spear", "Lance"])
		eq(LootRules.all()[1].families, ["Lance", "Spear"], "a part-chosen group fills up first")
		eq(LootRules.move(1, -1), 0)
		eq(LootRules.all()[0].action, int(C), "moved up")
		eq(LootRules.move(0, -1), 0, "not past the top")
		LootRules.remove(0)
		eq(LootRules.all().size(), 2))


func test_saved_and_read_back() -> void:
	_with([], func():
		LootRules.add(C)
		LootRules.edit(0, "families", ["Spear", "Scout Board"])
		LootRules.edit(0, "color", 7)
		var kept: Array = LootRules.all().duplicate(true)
		GameSettings.set_value("loot_rules", [])
		GameSettings.load_from(CFG)
		eq(LootRules.all(), kept)
		eq(GameSettings.DEFAULTS.loot_rules, [], "the defaults were never touched"))


func test_a_broken_file_never_widens_a_rule() -> void:
	eq(LootRules.clean("nonsense"), [])
	eq(LootRules.clean([3, {}, {"action": 0}, _r(D, {"families": "Spear"}), _r(D, {"rarity_max": "x"})]), [], "unreadable rules are dropped")
	var far: Dictionary = LootRules.clean([_r(C, {"color": 99, "slots": -4, "rarity_min": 9, "grade_max": 50})])[0]
	eq([far.color, far.slots, far.rarity_min, far.grade_max], [SignalPalette.FILTER_NAMES.size() - 1, 0, 4, 6], "numbers are clamped")
	eq(LootRules.clean([_r(D, {"families": ["Sickle"]})])[0].families, ["Sickle"], "an unknown family stays, or the rule would take everything")
	check(not LootRules.fits(_r(D, {"families": ["Sickle"]}), _w("Spear")), "and fits nothing here")


func test_words() -> void:
	eq(LootRules.short(_r(D)), "Any gear, Common–Epic")
	eq(LootRules.short(_r(C, {"families": _group("Slash weapons") + ["Spear"], "rarity_min": 2})), "Slash +1, Epic or better")
	eq(LootRules.sentence(_r(C, {"families": ["Spear"], "color": 5, "slots": 2, "bonuses": ["HP", "Crit"]})),
		"Recolour Aqua: Spear; any rarity; any grade; 2 or more chip slots; a bonus to HP or Crit.")
	check(LootRules.sentence(_r(D, {"rarity_min": 3})).begins_with("Takes nothing"), "a dismantle rule above Epic says so")
	_with([_r(D), _r(C), _r(K, {"on": false})], func(): eq(LootFilter.summary(), "2 RULES"))
	eq(SignalPalette.FILTER_NAMES.size(), SignalPalette.FILTER_COLORS.size())


func _labels(p: Pickup) -> Array:
	return p.get_children().filter(func(n): return n is Label3D)


func test_a_drop_wears_the_rules_colour() -> void:
	var rng := RandomNumberGenerator.new()
	var g := _w("Spear")
	var loot := {"type": "gear", "item": g, "name": g.full_name(), "color": LootFactory.RARITY_COLORS[0]}
	_with([], func():
		var p: Pickup = own(Pickup.spawn(tree.root, Vector3.ZERO, Pickup.Kind.ITEM, 1, loot, Callable(), rng))
		eq(p.color, LootFactory.RARITY_COLORS[0], "its rarity's colour without a rule")
		eq(_labels(p).size(), 0, "a Common has no name over it")
		var plain: float = p._beam.mesh.height
		var parts := p.get_child_count()
		GameSettings.set_value("loot_rules", [_r(C, {"families": ["Spear"], "color": 4, "loud": true})])
		eq(p.color, SignalPalette.filter_color(4), "a drop already on the ground follows a new rule")
		eq(p._mesh.material_override.albedo_color, p.color, "the gem itself")
		eq(_labels(p).size(), 1, "a picked Common shows its name")
		check(_labels(p)[0].text.begins_with("◆"), "with a mark, not colour alone")
		check(p._beam.mesh.height > plain, "Stand out: a taller beam")
		GameSettings.set_value("loot_rules", [])
		eq(p.color, LootFactory.RARITY_COLORS[0], "and back when the rule goes")
		eq(p.get_child_count(), parts, "nothing left over from the other look"))


func test_pages() -> void:
	_with([_r(C, {"color": 1}), _r(D)], func():
		var rows := LootFilterPage.root(null, null)
		eq(rows[1].tag, "ORANGE")
		eq(rows[2].tag, "DISMANTLE")
		LootFilterPage._at = 0
		var with_color := LootFilterPage.rule_page(null, null)
		check(with_color.any(func(e): return e.text == "Colour"), "a recolour rule has a colour")
		LootFilterPage._at = 1
		check(not LootFilterPage.rule_page(null, null).any(func(e): return e.text == "Colour"), "a dismantle rule has none")
		var low: Dictionary = with_color.filter(func(e): return e.text == "Lowest rarity")[0]
		LootFilterPage._at = 0
		low.on_step.call(1)
		eq(LootRules.all()[0].rarity_min, 1, "left and right step a row")
		LootFilterPage._at = 9
		eq(LootFilterPage.rule_page(null, null).size(), 1, "a deleted rule's page doesn't break")
		LootFilterPage._at = 0
		var fams := LootFilterPage.family_page(null)
		eq(fams.filter(func(e): return e.text.begins_with("[")).size(),
			LootRules.groups().size() + SliceContent.FAMILIES.size() + SliceContent.ARMOR_FAMILIES.size(), "every family and every whole group"))


func _press(m: MenuScreen, text: String) -> void:
	for e in m._entries:
		if e.text == text:
			check(not e.get("disabled", false), "%s can be chosen" % text)
			e.action.call()
			return
	check(false, "a row called %s" % text)


func test_adding_moving_and_deleting_in_the_menu() -> void:
	_with([_r(K)], func():
		var m: MenuScreen = own(MenuScreen.new())
		tree.root.add_child(m)
		m.open("Loot filter", func(): return LootFilterPage.root(m, null))
		_press(m, "Add a dismantle rule")
		eq(m._stack.size(), 2, "straight to the new rule's page")
		_press(m, "Weapons and armor")
		_press(m, "[  ] All Armor Boards")
		eq(LootRules.all()[1].families, _group("Armor Boards"), "a whole group in one press")
		check(m._entries.any(func(e): return e.text == "[X] Scout Board"), "each of its rows is ticked")
		m.back()
		_press(m, "Move up")
		eq(LootRules.all()[0].action, int(D), "moved over the keep rule")
		eq(LootFilterPage._at, 0, "and the page follows it")
		_press(m, "Delete this rule")
		check(m.is_asking(), "asks first")
		_press(m, "No, keep it")
		eq(LootRules.all().size(), 2, "no keeps it")
		_press(m, "Delete this rule")
		_press(m, "Yes, delete it")
		eq(LootRules.all().map(func(r): return r.action), [int(K)], "only that rule is gone")
		eq(m._stack.size(), 1, "back on the list")
		check(m.visible and not m.is_asking(), "with the menu still open")
		m.close())
