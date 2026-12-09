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

## `scene` (optional) is the map, for the save entries; it needs autosave() and new_game().
static func open_bag(menu: MenuScreen, player: PlayerController, scene: Node = null) -> void:
	menu.footer = footer_for(player)
	menu.open("Bag & equipment", func(): return _bag_root(menu, player, scene))


static func _bag_root(menu: MenuScreen, player: PlayerController, scene: Node = null) -> Array:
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
	if scene:
		out.append({"text": "Save game",
			"desc": "Saves your creature, gear, shards and records. (The game also saves by itself in camp and at shrines.) A run in progress isn't saved: loading starts you in camp.",
			"action": func(): menu.flash("Saved." if scene.autosave() else "Couldn't save.")})
		out.append({"text": "New game...", "desc": "Erase the save and start over as a fresh Cindrel.",
			"action": func(): menu.push("Start over?", func(): return [
				{"text": "No, keep my save", "desc": "", "action": func(): menu.back()},
				{"text": "Yes, erase everything", "desc": "This can't be undone.", "action": func():
					menu.close()
					scene.new_game()},
			], "Your save will be erased.")})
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
	lines.append("Crit %d%% ×%.1f · Leech %d%%" % [roundi((player.weapon.crit_chance + player.progress.equipment.crit_bonus()) * 100),
		player.weapon.crit_mult + PrimeUpgrade.crit_dmg_bonus(player.weapon_item), roundi(player.progress.equipment.leech() * 100)])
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


static func _buy_page(menu: MenuScreen, player: PlayerController, shop: Shop, group: String = "") -> Array:
	var out: Array = []
	# A big stock (the Arms Dealer: every family of every weapon type) is split by group first.
	if group == "" and shop.entries.size() > 24:
		var groups: Array = []
		for e in shop.entries:
			var gname: String = e.get("group", "")
			if gname != "" and not groups.has(gname):
				groups.append(gname)
		if groups.size() > 1:
			for gname in groups:
				var n := shop.entries.filter(func(x): return x.get("group", "") == gname).size()
				out.append({"text": "%s weapons  (%d)" % [gname, n],
					"desc": "Your %s tech: %d." % [gname, player.progress.tech.display(Enums.WEAPON_TYPE_NAMES.find(gname))],
					"action": func(): menu.push("%s: %s" % [shop.display_name, gname],
						func(): return _buy_page(menu, player, shop, gname), shop.greeting)})
			return out
	for e in shop.entries:
		if group != "" and e.get("group", "") != group:
			continue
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


# --- Evolution Shrine (GDD 02) ------------------------------------------------------------

static func open_evolution(menu: MenuScreen, player: PlayerController, all: Array) -> void:
	menu.footer = footer_for(player)
	menu.open("Evolution Shrine", func(): return _evolution_page(menu, player, all),
		"You are %s (%s). Evolution is permanent." % [player.form.display_name, Enums.Stage.keys()[player.form.stage].capitalize()])


static func _evolution_page(menu: MenuScreen, player: PlayerController, all: Array) -> Array:
	var p := player.progress
	var out: Array = []
	var opts := EvolutionService.options(all, p)
	for evo in opts:
		var f := SliceContent.form(evo.to_form)
		var locked: bool = p.locked_forms.has(evo.to_form)
		var pr := EvolutionService.progress(evo, p, player.stats)
		var ready := EvolutionService.can_evolve(evo, p, player.stats)
		var tag := "closed for good" if locked else ("READY" if ready else "%d / %d" % [pr[0], pr[1]])
		out.append({"text": "%s  ·  %s" % [f.display_name, tag],
			"desc": _evolution_desc(player, evo, f, locked),
			"disabled": not ready,
			"action": func():
				if not ready:
					menu.flash("Not every requirement is met yet.")
					return
				menu.push("Become %s?" % f.display_name, func(): return _evolve_confirm(menu, player, all, evo, f),
					"This can't be undone.")})
	if opts.is_empty():
		out.append({"text": "No further evolutions in the slice",
			"desc": "%s's Apex forms come after the slice (GDD 02)." % player.form.display_name, "disabled": true})
	out.append({"text": "Leave", "desc": "", "action": func(): menu.close()})
	return out


static func _evolution_desc(player: PlayerController, evo: EvolutionDef, f: CreatureFormDef, locked: bool) -> String:
	var p := player.progress
	var lines: Array[String] = [f.blurb, ""]
	if locked:
		lines.append("You chose another path. This form is closed for this creature.")
		lines.append("")
	for r in evo.requirements:
		lines.append("%s  %s" % ["[x]" if EvolutionService.is_met(r, p, player.stats) else "[  ]",
			"???" if r.hidden else r.describe()])
	lines.append("")
	lines.append("Specialty: %s  ·  Spells: %s" % [Enums.WEAPON_TYPE_NAMES[f.specialty],
		", ".join(f.spells.map(func(id): return SliceContent.spell(id).display_name))])
	var now := player.form.stats_at(p.level)
	var then := f.stats_at(p.level)
	var parts: Array[String] = []
	for st in Enums.Stat.values():
		parts.append("%s %d→%d" % [GearItem.STAT_SHORT[st], roundi(now.get_stat(st)), roundi(then.get_stat(st))])
	lines.append("Base stats at Lv %d: %s" % [p.level, ", ".join(parts)])
	return "\n".join(lines)


static func _evolve_confirm(menu: MenuScreen, player: PlayerController, all: Array, evo: EvolutionDef,
		f: CreatureFormDef) -> Array:
	var others: Array = []
	for e in EvolutionService.options(all, player.progress):
		if e.to_form != evo.to_form:
			others.append(SliceContent.form(e.to_form).display_name)
	var warn := "" if others.is_empty() else " %s will be closed for good." % " and ".join(others)
	return [
		{"text": "Not yet", "desc": "Go back.", "action": func(): menu.back()},
		{"text": "Evolve into %s" % f.display_name,
			"desc": "Your level, tech, gear and shards carry over.%s" % warn,
			"action": func():
				if player.evolve(evo, all):
					menu.close()
				else:
					menu.flash("The shrine stays quiet. Something is missing.")},
	]


# --- Forge: Prime upgrades (GDD 04) -------------------------------------------------------

static func open_forge(menu: MenuScreen, player: PlayerController) -> void:
	menu.footer = func():
		return "Spire Cores %d   ·   Bag %d / %d" % [player.progress.inventory.materials.get(Tuning.PRIME_MATERIAL, 0),
			player.progress.inventory.gear.size(), Tuning.BAG_SIZE]
	menu.open("Forge", func(): return _forge_root(menu, player),
		"\"Feed it steel and it remembers every edge.\"  Upgrades never fail.")


static func _forge_root(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	for g in player.progress.inventory.weapons():
		if not g.prime:
			continue
		out.append({"text": "%s  ·  %d / %d pts" % [g.full_name(), roundi(g.prime_points),
				PrimeUpgrade.fodder_needed(g.prime_level + 1)] if g.prime_level < Tuning.PRIME_MAX_LEVEL else g.full_name() + "  ·  max",
			"desc": g.describe(),
			"action": func():
				var picked: Array = PrimeUpgrade.auto_pick(g, player.progress)
				menu.push("Upgrade %s" % g.display_name(), func(): return _forge_item(menu, player, g, picked))})
	if out.is_empty():
		out.append({"text": "(no Prime weapons in the bag)",
			"desc": "Prime weapons are rare drops (0.5% of weapons on Normal). The Spire Leviathan gives a Prime Longblade on your first clear.",
			"disabled": true})
	out.append({"text": "Leave", "desc": "", "action": func(): menu.close()})
	return out


## `picked` is shared by the page's actions, so toggles persist while the page is open.
static func _forge_item(menu: MenuScreen, player: PlayerController, g: GearItem, picked: Array) -> Array:
	var p := player.progress
	var out: Array = []
	var next := g.prime_level + 1
	var total := g.prime_points
	for f in picked:
		total += PrimeUpgrade.item_value(f)
	var why := PrimeUpgrade.blocker(g, picked, p)
	var head := "Upgrade to +%d" % next
	var info: Array[String] = []
	if next <= Tuning.PRIME_MAX_LEVEL:
		info.append("Fodder %d / %d points (%d carried over, %d selected)." % [roundi(total),
			PrimeUpgrade.fodder_needed(next), roundi(g.prime_points), picked.size()])
		info.append("ATK %d → %d." % [roundi(g.atk()), roundi(g.atk() * PrimeUpgrade.atk_mult(next) / PrimeUpgrade.atk_mult(g.prime_level))])
		if PrimeUpgrade.needs_material(next):
			info.append("Needs 1 Spire Core (you have %d)." % p.inventory.materials.get(Tuning.PRIME_MATERIAL, 0))
		var idx: int = Tuning.PRIME_EFFECT_LEVELS.find(next)
		if idx >= 0:
			info.append("Unlocks: %s." % PrimeUpgrade.effect_texts(g.weapon.type)[idx])
		info.append("Extra points carry over to the next level.")
	out.append({"text": head + ("" if why == "" else "  (%s)" % why), "desc": "\n".join(info),
		"disabled": why != "",
		"action": func():
			if PrimeUpgrade.upgrade(g, picked, p):
				picked.clear()
				picked.append_array(PrimeUpgrade.auto_pick(g, p))
				player.recompute_stats()
				menu.flash("%s is now +%d!" % [g.display_name().split(" +")[0], g.prime_level])
			else:
				menu.flash("Not yet: %s." % why)})
	out.append({"text": "Auto-select fodder (cheapest first)", "desc": "Picks your least valuable spare weapons until the next level is covered.",
		"action": func():
			picked.clear()
			picked.append_array(PrimeUpgrade.auto_pick(g, p))})
	out.append({"text": "Clear selection", "desc": "", "action": func(): picked.clear()})
	for f in PrimeUpgrade.fodder_candidates(g, p):
		var on := picked.has(f)
		out.append({"text": "%s %s  ·  %d pts" % ["[x]" if on else "[  ]", f.full_name(), roundi(PrimeUpgrade.item_value(f))],
			"desc": "Fodder is destroyed.\n" + f.describe(),
			"action": func():
				if picked.has(f):
					picked.erase(f)
				else:
					picked.append(f)})
	return out



# --- Mode Stone (GDD 10) ------------------------------------------------------------------

static func open_modes(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	menu.footer = footer_for(player)
	menu.open("Mode Stone", func(): return _modes_page(menu, player, scene),
		"Your level, tech, gear and records carry across modes.")


static func _modes_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var p := player.progress
	var out: Array = []
	var notes := [
		"Enemies Lv %d–%d. The Spire as you know it.",
		"Enemies Lv %d–%d, more Rares and Elites, an extra enemy in every wave, better drops (Prime 1.5%%, Mythic possible) and a hidden room behind a cracked wall.",
		"Enemies Lv %d–%d. Not in the slice yet.",
	]
	for m in [Enums.Mode.NORMAL, Enums.Mode.HARD, Enums.Mode.VERY_HARD]:
		var shift: int = Difficulty.mode_shift(DrownedSpire.ZONE_MIN, DrownedSpire.ZONE_MAX, m)
		var open: bool = p.mode_unlocked(m) and m != Enums.Mode.VERY_HARD
		var current: bool = scene.mode == m
		var why := ""
		if m == Enums.Mode.HARD and not p.mode_unlocked(m):
			why = "  (beat the Spire Leviathan on Normal)"
		elif m == Enums.Mode.VERY_HARD:
			why = "  (after the slice)"
		out.append({"text": "%s%s%s" % ["> " if current else "   ", Enums.MODE_NAMES[m], why],
			"desc": notes[m] % [DrownedSpire.ZONE_MIN + shift, DrownedSpire.ZONE_MAX + shift],
			"disabled": not open,
			"action": func():
				if current:
					menu.flash("Already on %s." % Enums.MODE_NAMES[m])
				elif scene.set_mode(m):
					menu.close()
				else:
					menu.flash("Not unlocked yet.")})
	out.append({"text": "Leave", "desc": "", "action": func(): menu.close()})
	return out


# --- Realm Portal (camp) ----------------------------------------------------------------

## The camp's portal: pick a region's field to travel to. `scene` needs REGIONS,
## gate_attuned(id) and travel_to_region(player, id, at). Dungeons aren't listed: you reach
## them on foot through their field.
static func open_realm_portal(menu: MenuScreen, player: PlayerController, scene: Node) -> void:
	menu.footer = footer_for(player)
	menu.open("Realm Portal", func(): return _realm_page(menu, player, scene),
		"Choose a region. Its dungeons lie out in its field: walk to their gates.")


static func _realm_page(menu: MenuScreen, player: PlayerController, scene: Node) -> Array:
	var out: Array = []
	for r in scene.REGIONS:
		var id: StringName = r.id
		out.append({"text": r.name, "desc": r.desc + " You arrive by the portal home at the valley's south end.",
			"action": func():
				menu.close()
				scene.travel_to_region(player, id, &"portal")})
		var attuned: bool = scene.gate_attuned(id)
		out.append({"text": "%s: by %s%s" % [r.name, r.gate_name, "" if attuned else "  (attune its waystone first)"],
			"desc": "Arrive at the waystone outside %s; walk in from there." % r.gate_name if attuned
				else "Touch the waystone by %s once, and the portal can set you down there." % r.gate_name,
			"disabled": not attuned,
			"action": func():
				menu.close()
				scene.travel_to_region(player, id, &"gate")})
	out.append({"text": "Leave", "desc": "", "action": func(): menu.close()})
	return out

