class_name GameMenus
## The pages of the bag, the shops and the Shardkeeper, built on MenuScreen.
## Every page reads live state, so it is always up to date after an action.

const SLOT_NAMES := ["Weapon", "Armor Core", "Armor Board"]


static func footer_for(player: PlayerController) -> Callable:
	return func():
		var p := player.progress
		return "Gold %d   ·   Shards %d carried, %d banked   ·   Bag %d / %d" % [p.gold, p.shards_carried,
			p.shards_banked, p.inventory.gear.size(), Tuning.BAG_SIZE]


# --- Bag & equipment ------------------------------------------------------------------

static func open_bag(menu: MenuScreen, player: PlayerController) -> void:
	menu.footer = footer_for(player)
	menu.open("Bag & equipment", func(): return _bag_root(menu, player))


static func _bag_root(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var eq := p.equipment
	var out: Array = []
	out.append({"text": "Weapon:  %s" % eq.weapon.full_name(), "desc": eq.weapon.describe(),
		"action": func(): menu.push("Choose a weapon", func(): return _weapon_page(player))})
	for slot in [ArmorDef.Slot.CORE, ArmorDef.Slot.BOARD]:
		var worn: GearItem = eq.core if slot == ArmorDef.Slot.CORE else eq.board
		var label: String = SLOT_NAMES[1 + slot]
		out.append({"text": "%s:  %s" % [label, worn.full_name() if worn else "(none)"],
			"desc": worn.describe() if worn else "Nothing worn. Pick one from your bag.",
			"action": func(): menu.push("Choose an %s" % label, func(): return _armor_page(player, slot))})
	out.append({"text": "Relic:  %s" % (player.relic.display_name if player.relic else "(none)"),
		"desc": _relic_desc(player, player.relic),
		"action": func(): menu.push("Choose a relic", func(): return _relic_page(player))})
	out.append({"text": "Socket chips", "desc": "Put chips into the slots of your gear. Taking a chip out is free.",
		"action": func(): menu.push("Socket chips: choose a piece", func(): return _chip_piece_page(menu, player))})
	out.append({"text": "Quick slots", "desc": "Choose which disks sit on keys 1-4 (D-pad down + B on a pad).",
		"action": func(): menu.push("Quick slots", func(): return _quick_page(menu, player))})
	out.append({"text": "Stats", "desc": _stats_text(player)})
	out.append({"text": "Everything in the bag (%d)" % p.inventory.gear.size(),
		"desc": "Look through all your weapons and armor.",
		"action": func(): menu.push("Bag", func(): return _bag_list(player))})
	return out


static func _weapon_page(player: PlayerController) -> Array:
	var out: Array = []
	for g in player.progress.inventory.weapons():
		var why := Equipment.blocker(g, player.progress)
		var mark := "> " if g == player.weapon_item else "   "
		out.append({"text": mark + g.full_name() + ("" if why == "" else "  (%s)" % why),
			"desc": g.describe(), "disabled": why != "",
			"action": func(): if g != player.weapon_item: player.equip_weapon(g)})
	return out


static func _armor_page(player: PlayerController, slot: ArmorDef.Slot) -> Array:
	var out: Array = []
	var eq := player.progress.equipment
	for g in player.progress.inventory.armor(slot):
		var why := Equipment.blocker(g, player.progress)
		var mark := "> " if eq.is_equipped(g) else "   "
		out.append({"text": mark + g.full_name() + ("" if why == "" else "  (%s)" % why),
			"desc": g.describe() + ("\n\nSelect again to take it off." if eq.is_equipped(g) else ""),
			"disabled": why != "", "action": func(): player.toggle_armor(g)})
	if out.is_empty():
		out.append({"text": "(nothing for this slot yet)", "desc": "Armor drops from enemies, or buy some at the Armory."})
	return out


static func _relic_desc(player: PlayerController, r: RelicDef) -> String:
	if r == null:
		return ""
	var state := "active" if r.active_for(player.weapon) else "inactive with your %s weapon" % Enums.WEAPON_TYPE_NAMES[player.weapon.type]
	return "%s weapons: %s\n(%s)" % [Enums.WEAPON_TYPE_NAMES[r.weapon_type], r.description, state]


static func _relic_page(player: PlayerController) -> Array:
	var out: Array = []
	for r in player.relics:
		var mark := "> " if r == player.relic else "   "
		out.append({"text": mark + r.display_name, "desc": _relic_desc(player, r),
			"action": func(): player.set_relic(r)})
	return out


static func _stats_text(player: PlayerController) -> String:
	var s := player.stats
	var gear := player.progress.equipment.stat_bonus()
	var lines: Array[String] = []
	for st in Enums.Stat.values():
		var g := gear.get_stat(st)
		lines.append("%s  %d%s" % [GearItem.STAT_SHORT[st], roundi(s.get_stat(st)), "" if absf(g) < 0.5 else "   (gear %+d)" % roundi(g)])
	var res: Array[String] = []
	for e in range(1, s.resistances.size()):
		res.append("%s %+d" % [ChipDef.ELEMENT_NAMES[e], roundi(s.resistances[e])])
	lines.append("Resistances: " + ", ".join(res))
	lines.append("Crit %d%% · Leech %d%%" % [roundi((Tuning.CRIT_CHANCE_BASE + player.progress.equipment.crit_bonus()) * 100),
		roundi(player.progress.equipment.leech() * 100)])
	return "\n".join(lines)


static func _bag_list(player: PlayerController) -> Array:
	var out: Array = []
	for g in player.progress.inventory.gear:
		var mark := "> " if player.progress.equipment.is_equipped(g) else "   "
		out.append({"text": mark + g.full_name(), "desc": g.describe()})
	return out


# --- Chips ------------------------------------------------------------------------------

static func _chip_piece_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var eq := player.progress.equipment
	var pieces: Array = eq.pieces()
	for g in player.progress.inventory.gear:
		if not pieces.has(g) and g.chip_slots > 0:
			pieces.append(g)
	for g in pieces:
		var mark := "> " if eq.is_equipped(g) else "   "
		var used: int = g.chips.filter(func(c): return c != null).size()
		out.append({"text": "%s%s  [%d / %d]" % [mark, g.full_name(), used, g.chip_slots], "desc": g.describe(),
			"disabled": g.chip_slots == 0,
			"action": func(): if g.chip_slots > 0: menu.push(g.full_name(), func(): return _chip_slot_page(menu, player, g))})
	return out


static func _chip_slot_page(menu: MenuScreen, player: PlayerController, g: GearItem) -> Array:
	var out: Array = []
	for i in g.chip_slots:
		var c: ChipDef = g.chips[i]
		out.append({"text": "Slot %d:  %s" % [i + 1, c.display_name() if c else "(empty)"],
			"desc": c.describe() if c else "Empty slot.",
			"action": func(): menu.push("Slot %d of %s" % [i + 1, g.display_name()],
				func(): return _chip_pick_page(menu, player, g, i))})
	return out


static func _chip_pick_page(menu: MenuScreen, player: PlayerController, g: GearItem, slot: int) -> Array:
	var inv := player.progress.inventory
	var out: Array = []
	if g.chips[slot]:
		out.append({"text": "Take out %s" % g.chips[slot].display_name(), "desc": "Back into the bag, free.",
			"action": func():
				inv.add_chip(g.unsocket(slot))
				player.recompute_stats()
				menu.back()})
	for id in inv.chip_ids():
		var c: ChipDef = inv.chip_defs[id]
		var ok := g.can_socket(c, slot)
		out.append({"text": "%s  x%d%s" % [c.display_name(), inv.chip_count(id), "" if ok else "  (weapons only)"],
			"desc": c.describe(), "disabled": not ok,
			"action": func():
				if not g.can_socket(c, slot):
					menu.flash("That chip can't go here.")
					return
				var old := g.socket(inv.take_chip(id), slot)
				if old:
					inv.add_chip(old)
				player.recompute_stats()
				menu.back()})
	if out.is_empty():
		out.append({"text": "(no chips in the bag)", "desc": "Buy chips at the Chip Shop or find them on enemies."})
	return out


# --- Quick slots ------------------------------------------------------------------------

static func _quick_page(menu: MenuScreen, player: PlayerController) -> Array:
	var inv := player.progress.inventory
	var out: Array = []
	for i in inv.quick_slots.size():
		var id: StringName = inv.quick_slots[i]
		var name := "(empty)" if id == &"" else "%s  x%d" % [inv.disk_defs[id].display_name, inv.disk_count(id)]
		out.append({"text": "Slot %d:  %s" % [i + 1, name], "desc": "Choose the disk for this slot.",
			"action": func(): menu.push("Quick slot %d" % (i + 1), func(): return _quick_pick(menu, player, i))})
	return out


static func _quick_pick(menu: MenuScreen, player: PlayerController, slot: int) -> Array:
	var inv := player.progress.inventory
	var out: Array = [{"text": "(empty)", "desc": "", "action": func():
		inv.set_quick_slot(slot, &"")
		menu.back()}]
	for id in inv.disk_ids():
		var d: DiskDef = inv.disk_defs[id]
		out.append({"text": "%s  x%d" % [d.display_name, inv.disk_count(id)], "desc": d.description,
			"action": func():
				inv.set_quick_slot(slot, id)
				menu.back()})
	return out


# --- Shops ------------------------------------------------------------------------------

static func open_shop(menu: MenuScreen, player: PlayerController, shop: Shop) -> void:
	menu.footer = footer_for(player)
	menu.open(shop.display_name, func(): return [
		{"text": "Buy", "desc": "See what's for sale.",
			"action": func(): menu.push(shop.display_name + ": buy", func(): return _buy_page(menu, player, shop), shop.greeting)},
		{"text": "Sell gear", "desc": "Sell weapons and armor you aren't wearing for %d%% of their price. Chips in them come back to you." % roundi(Tuning.SELL_RATIO * 100),
			"action": func(): menu.push(shop.display_name + ": sell", func(): return _sell_page(menu, player))},
		{"text": "Leave", "desc": "", "action": func(): menu.close()},
	], shop.greeting)


static func _buy_page(menu: MenuScreen, player: PlayerController, shop: Shop) -> Array:
	var out: Array = []
	for e in shop.entries:
		var owned := ""
		if e.type == "disk":
			owned = "  (have %d)" % player.progress.inventory.disk_count(e.make.call().id)
		out.append({"text": "%s  ·  %d gold%s" % [e.name, e.price, owned], "desc": e.desc,
			"disabled": player.progress.gold < e.price,
			"action": func():
				var err := Shop.buy(player.progress, e)
				menu.flash("Bought %s." % e.name if err == "" else err)})
	return out


static func _sell_page(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	var p := player.progress
	for g in p.inventory.gear:
		if p.equipment.is_equipped(g):
			continue
		out.append({"text": "%s  ·  %d gold" % [g.full_name(), g.sell_price()], "desc": g.describe(),
			"action": func():
				var gold := Shop.sell(p, g)
				menu.flash("Sold %s for %d gold." % [g.full_name(), gold] if gold > 0 else "Can't sell that.")})
	if out.is_empty():
		out.append({"text": "(nothing to sell)", "desc": "Equipped gear can't be sold."})
	return out


# --- Shardkeeper ------------------------------------------------------------------------

static func open_shardkeeper(menu: MenuScreen, player: PlayerController) -> void:
	menu.footer = footer_for(player)
	var p := player.progress
	menu.open("Shardkeeper", func(): return [
		{"text": "Raise stats", "desc": "Trade aether shards for permanent stat points. Each stat gets pricier the more you buy it.",
			"action": func(): menu.push("Raise stats", func(): return _stat_page(menu, player))},
		{"text": "Upgrade chips", "desc": "Fuse %d copies of a chip and some shards into one chip a grade higher." % Tuning.CHIP_UPGRADE_DUPES,
			"action": func(): menu.push("Upgrade chips", func(): return _chip_upgrade_page(menu, player))},
		{"text": "Bank carried shards (%d)" % p.shards_carried,
			"desc": "Banked shards are safe: a knock-out costs %d%% of the shards you carry, never banked ones." % roundi(Tuning.KO_SHARD_LOSS * 100),
			"action": func():
				var n := Shardkeeper.bank(p)
				menu.flash("Banked %d shards." % n)},
		{"text": "Leave", "desc": "", "action": func(): menu.close()},
	], "\"Shards remember what they were. Let them remember you.\"")


static func _stat_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	for st in Enums.Stat.values():
		var cost := Shardkeeper.next_stat_cost(p, st)
		var step: float = Tuning.STAT_BUY_AMOUNT[st]
		out.append({"text": "%s +%d  ·  %d shards" % [GearItem.STAT_SHORT[st], step, cost],
			"desc": "Now %d. Bought %d times." % [roundi(player.stats.get_stat(st)), p.stat_buys.get(st, 0)],
			"disabled": Shardkeeper.total(p) < cost,
			"action": func():
				if Shardkeeper.buy_stat(p, st):
					player.recompute_stats()
					menu.flash("%s raised." % GearItem.STAT_SHORT[st])
				else:
					menu.flash("Not enough shards.")})
	return out


static func _chip_upgrade_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var inv := p.inventory
	var out: Array = []
	for id in inv.chip_ids():
		var c: ChipDef = inv.chip_defs[id]
		var cost := Shardkeeper.chip_upgrade_cost(c)
		if cost.is_empty():
			out.append({"text": "%s x%d  (top grade)" % [c.display_name(), inv.chip_count(id)], "desc": c.describe(), "disabled": true})
			continue
		var ok: bool = inv.chip_count(id) >= cost[1] and Shardkeeper.total(p) >= cost[0]
		out.append({"text": "%s x%d  →  %s Chip  ·  %d shards + %d chips" % [c.display_name(), inv.chip_count(id),
			Enums.GRADE_NAMES[c.grade + 1], cost[0], cost[1]],
			"desc": "%s now: %s\nNext grade: %s" % [c.display_name(), c.describe(), ChipDef.make(c.family, c.grade + 1, c.element).describe()],
			"disabled": not ok,
			"action": func():
				var up := Shardkeeper.upgrade_chip(p, id)
				menu.flash("Made a %s!" % up.display_name() if up else "Needs %d copies and %d shards." % [cost[1], cost[0]])})
	if out.is_empty():
		out.append({"text": "(no chips in the bag)", "desc": ""})
	return out
