extends SceneTree
## Step 387 (menu-fit): opens the in-game menu pages at 1600x900 with a chosen Text size, focuses every row and
## reports a panel past PANEL_RECT, a card wider than its box, and row names trimmed (compare with size 0).
## Run: TEXT_SIZE=2 godot --headless --path . --script res://tools/text_size_fit.gd

var arena: Node
var pages: Array = []   # [name, Callable that opens it]
var frames := 0
var page := -1
var row := 0
var flagged := 0
var trimmed: Array = []
var m: MenuScreen
var player: PlayerController
var _dumped := false


func _initialize() -> void:
	root.size = Vector2i(1600, 900)
	arena = load("res://scenes/test_arena.tscn").instantiate()
	arena.use_save = false
	root.add_child(arena)


func _setup() -> void:
	player = arena.player
	m = arena.menu
	root.disable_3d = true   # only the menus are measured: drawing the camp behind them made a run take many minutes
	m._viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var p := player.progress
	GameSettings.ensure_loaded()
	GameSettings.set_value("text_size", int(OS.get_environment("TEXT_SIZE")))
	p.level = 30
	p.gold = 1234567
	p.shards_banked = 100000
	var inv := p.inventory
	var i := 0
	while inv.gear.size() < 30:
		var g := GearItem.of_weapon(SliceContent.weapon(SliceContent.FAMILIES[i % 21], i % 4), i % 5, 2)
		g.is_new = i % 2 == 0
		g.locked = i % 3 == 0
		inv.add_gear(g)
		i += 1
	inv.add_gear(GearItem.of_armor(SliceContent.armor("Bark Plate", Enums.Grade.BETA), Enums.Rarity.EPIC, 1))
	for f in [ChipDef.Family.WARD, ChipDef.Family.POWER, ChipDef.Family.KEEN]:
		for gr in Tuning.CHIP_GRADES:
			inv.add_chip(ChipDef.make(f, gr))
	Sapstones.add(p, 3)
	LootFilterPage._at = 0
	GameSettings.set_value("loot_rules", [LootRules.fresh(LootRules.Action.RECOLOR).merged({"families": ["Double-Head Axe", "Bark Plate"], "bonuses": ["Thunder resistance", "HP"], "slots": 2}, true),
		LootRules.fresh(LootRules.Action.DISMANTLE)])   # not saved
	var w: GearItem = inv.gear[0]
	var scene := arena
	var bag := func(t: String, b: Callable, extra: Dictionary = {}):
		GameMenus.open_bag(m, player, scene)
		m.push(t, b, "", false, Callable(), extra)
	pages = [
		["root", func(): GameMenus.open_bag(m, player, scene)],
		["options", func():
			GameMenus.open_bag(m, player, scene)
			GameMenus.open_options(m)],
		["options1", func():
			GameMenus.open_bag(m, player, scene)
			GameMenus.open_options(m)
			m._view.strip.pick(1)],
		["options2", func():
			GameMenus.open_bag(m, player, scene)
			GameMenus.open_options(m)
			m._view.strip.pick(2)],
		["controls", func():
			GameMenus.open_bag(m, player, scene)
			GameMenus.open_options(m)
			m._view.strip.pick(OptionsView.TAB_CONTROLS)],
		["binds", func():
			GameMenus.open_bag(m, player, scene)
			GameMenus.open_options(m)
			m._view.strip.pick(OptionsView.TAB_CONTROLS)
			m._entries[0].action.call()],
		["equipment", func(): bag.call("Equipment", func(): return GameMenus.equipment_page(m, player, scene), GameMenus.PAPER_LIST)],
		["weapons", func(): bag.call("Choose a weapon", func(): return GameMenus._weapon_page(player, m), GameMenus.PAPER)],
		["armor", func(): bag.call("Armor", func(): return GameMenus._armor_page(player, ArmorDef.Slot.CORE), GameMenus.PAPER)],
		["spells", func(): bag.call("Spells", func(): return GameMenus._spell_page(m, player))],
		["relics", func(): bag.call("Relics", func(): return GameMenus._relic_page(player))],
		["stats", func(): bag.call("Stats", func(): return GameMenus._stats_page(player))],
		["bag", func(): bag.call("Bag", func(): return GameMenus._bag_list(m, player, scene), GameMenus.PAPER)],
		["bagitem", func(): bag.call(w.full_name(), func(): return GameMenus._bag_item_page(m, player, w, scene))],
		["lootfilter", func(): bag.call("Loot filter", func(): return LootFilterPage.root(m, player))],
		["lootrule", func(): bag.call("Rule 1", func(): return LootFilterPage.rule_page(m, player))],
		["loottypes", func(): bag.call("Weapons and armor", func(): return LootFilterPage.family_page(m))],
		["mark", func(): bag.call("Mark to sell or dismantle", func(): return GameMenus._mark_page(m, player))],
		["loadouts", func():
			Loadouts.store(player, 0)
			bag.call("Loadouts", func(): return GameMenus._loadouts_page(m, player))],
		["loadout", func(): bag.call("Loadout 1", func(): return GameMenus._loadout_page(m, player, 0))],
		["chipslots", func(): bag.call(w.full_name(), func(): return GameMenus._chip_slot_page(m, player, w))],
		["chippick", func(): bag.call("Slot 1", func(): return GameMenus._chip_pick_page(m, player, w, 0))],
		["quick", func(): bag.call("Quick slots", func(): return GameMenus._quick_page(m, player))],
		["materials", func(): bag.call("Materials", func(): return GameMenus._materials_page(m, player), GameMenus.PAPER)],
		["shop", func(): GameMenus.open_shop(m, player, arena.shops[&"armory"])],
		["buy", func():
			GameMenus.open_shop(m, player, arena.shops[&"armory"])
			m.push("Armory: buy", func(): return GameMenus._buy_page(m, player, arena.shops[&"armory"]), arena.shops[&"armory"].greeting)],
		["sell", func():
			GameMenus.open_shop(m, player, arena.shops[&"armory"])
			m.push("Armory: sell", func(): return GameMenus._sell_page(m, player))],
		["keeper", func(): GameMenus.open_shardkeeper(m, player)],
		["goals", func():
			GameMenus.open_shardkeeper(m, player)
			m.push("Ledger of goals", func(): return GameMenus.goals_page(m, player))],
		["trees", func():
			GameMenus.open_shardkeeper(m, player)
			m.push("Passive trees", func(): return GameMenus._trees_page(m, player))],
		["ascendancy", func():   # step 674: a full page: only its card and hints are the panel's
			player.progress.form_id = &"ashveil"
			GameMenus.open_shardkeeper(m, player)
			AscendancyPage.push_map(m, player, &"ashveil")],
		["elements", func():
			GameMenus.open_shardkeeper(m, player)
			m.push("Element trees", func(): return ElementTreesPage.list_page(m, player))],
		["chipup", func():
			GameMenus.open_shardkeeper(m, player)
			m.push("Upgrade chips", func(): return GameMenus._chip_upgrade_page(m, player))],
		["chiplevels", func():
			player.progress.chip_attempts = {8: 3}
			GameMenus.open_shardkeeper(m, player)
			m.push("Raise Delta chips", func(): return GameMenus._chip_level_page(m, player, null))],
		["evolution", func(): GameMenus.open_evolution(m, player, arena.evolutions)],
		["forge", func(): GameMenus.open_forge(m, player)],
		["forgepiece", func():   # step 707: every work, short of something in all of them
			var fp := SliceContent.prime_longblade()
			fp.prime_level = 2
			GameMenus.open_forge(m, player)
			m.push("Forge: %s" % fp.base_name(), func(): return GameMenus._forge_piece(m, player, fp), "", false, Callable(), GameMenus._on_anvil(fp))],
		["records", func():
			player.progress.fault_weeks[2972] = {"rules": 1, "tier": 12, "time": 512.0, "level": 87, "form": "pyrefang", "family": "Double-Head Axe"}
			GameMenus.open_records(m, player)],
		["blightwell", func(): GameMenus.open_corruption(m, player)],
		["modes", func(): GameMenus.open_modes(m, player, arena)],
		["realms", func(): GameMenus.open_realm_portal(m, player, arena)],
		["wager", func():
			player.progress.add_kill(&"zenith_sovereign")
			player.progress.wagermarks = 1234567
			player.progress.wager_best = [48, 31, 22, 17]
			GameMenus.open_wager(m, player, arena)],
		["wagerrelics", func():
			GameMenus.open_wager(m, player, arena)
			m.push("Name a relic", func(): return GameMenus._wager_relic_list(m, player))],
		["wagerbreak", func(): GameMenus.open_wager_break(m, player, _wager_host())],
	]
	var only := OS.get_environment("FIT_PAGES")   # "lootfilter,options": just these pages, for a change to a few
	if only != "":
		pages = pages.filter(func(e): return only.split(",").has(e[0]))


## Step 397: stands in for the scene at a break: a deep pot, and all six modifiers carried.
class WagerHost extends Node:
	var wager := {"run": WagerRun.new(Enums.Mode.NIGHTMARE, 5)}


func _wager_host() -> Node:
	var h := WagerHost.new()
	root.add_child(h)
	var run: WagerRun = h.wager.run
	WagerSpoils.pledge_relic(player.progress, "stolen_crown")
	WagerSpoils.stake(run, player.progress)
	run.start()
	for _i in 19:
		run.clear_wave()
		run.push(run.offers[0] if run.rank(run.offers[0]) == 0 else run.offers[2])
	run.clear_wave()
	return h


func _check() -> void:
	var name: String = pages[page][0]
	if OS.get_environment("FIT_TREE") == name and m._panel.get_combined_minimum_size().x > 1381.0 and not _dumped:
		_dumped = true
		_tree(m._panel, 0)
	var size := m._panel.get_combined_minimum_size()   # what the panel needs, not a height a page left behind
	var room := m._panel_rect().size
	if size.x > room.x + 1.0 or size.y > room.y + 1.0:
		flagged += 1
		print("FLAG %s row %d: panel %s" % [name, row, size])
	var bar: VScrollBar = m._detail_scroll.get_v_scroll_bar()
	var box: float = m._detail_scroll.size.x - (bar.size.x if bar.visible else 0.0)
	var wide: float = m._gear_card.get_combined_minimum_size().x if m._gear_card.visible else (m._detail.get_content_width() if m._detail.visible else 0.0)
	if m._card.visible and wide > box + 1.0:   # step 694: whichever card is showing
		flagged += 1
		print("FLAG %s %s: card content %d, seen %d" % [name, m._card_title.text, wide, box])
	var shown: Node = m._view._rows[row] if m._view is OptionsView and row < m._view.count() else (m._list.get_child(row) if row < m._list.get_child_count() else null)
	if shown != null:
		for l in shown.find_children("*", "Label", true, false):
			if l.clip_text:
				var need: float = l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
				if need > l.size.x + 1.0:
					trimmed.append("%s: %s (%d/%d)" % [name, l.text, l.size.x, need])


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 5:
		return false
	if frames == 5:
		_setup()
		return false
	if frames % 4 != 0:
		return false
	if page >= 0 and m.is_open():
		_check()
		row += 1
		if row < mini(m._entries.size(), 40):
			if m._view != null:   # a page view moves its own cursor
				m._view.move_to(row)
			elif row < m._list.get_child_count() and m._list.get_child(row) is Button:
				m._list.get_child(row).grab_focus()
			return false
	page += 1
	row = 0
	if page >= pages.size():
		for t in trimmed:
			print("TRIM " + t)
		print("text_size_fit: size %s, %d pages, %d flagged, %d rows trimmed" % [OS.get_environment("TEXT_SIZE"), pages.size(), flagged, trimmed.size()])
		return true
	m.close()
	pages[page][1].call()
	return false


## FIT_TREE=<page>: the first too-wide row of that page prints its controls' sizes.
func _tree(c: Control, depth: int) -> void:
	if depth > 6 or not c.visible:
		return
	var t: String = c.text.left(60) if c is Label else ""
	print("TREE %s%s %d/%d %s" % ["  ".repeat(depth), c.get_class(), c.get_combined_minimum_size().x, c.size.x, t])
	for k in c.get_children():
		if k is Control:
			_tree(k, depth + 1)
