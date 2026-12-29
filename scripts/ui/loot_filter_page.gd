class_name LootFilterPage
## The loot filter's pages (step 588, GDD 16): Equipment > Loot filter. The player's rules in the order they are read,
## a page to edit one, its lists of families and bonuses, and the rarity and grade pair for everything else.
## The rules themselves are LootRules; every change is saved at once.

## The rule being edited, by its place in the list (it follows the rule when it moves).
static var _at := 0

const ICONS := ["material", "flag", "lock"]   ## by LootRules.Action
const ADD := [
	["Add a dismantle rule", "Gear that fits is broken down the moment you pick it up. Choose weapon types, cores and boards, then how good a piece may be and still go. Starts at Common gear and joins the end of the list."],
	["Add a recolour rule", "Gear that fits lies on the ground in a colour you choose, with its name over it. It always goes to your bag, even if a rule further down would dismantle it. Joins the top of the list."],
	["Add a keep rule", "Gear that fits always goes to your bag in its usual colour, even if a rule further down would dismantle it. Joins the top of the list."],
]


static func root(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress if player else null
	var out: Array = []
	var rules := LootRules.all()
	if not rules.is_empty():
		out.append(GameMenus.header_row("Your rules, read from the top", rules.size(), "bag"))
	for i in rules.size():
		var r: Dictionary = rules[i]
		var e := {"text": "%d. %s" % [i + 1, LootRules.short(r)], "icon": ICONS[r.action], "tag": LootRules.tag(r),
			"title": "Rule %d" % (i + 1), "subtitle": "The first rule that fits a drop decides",
			"desc": _rule_text(p, i) + "\n\nSelect to change it, move it or delete it.",
			"action": func():
				_at = i
				menu.push("Rule %d" % (i + 1), func(): return rule_page(menu, player))}
		if not r.on:
			e["color"] = UiStyle.FAINT
		elif r.action == LootRules.Action.RECOLOR:
			e["color"] = SignalPalette.filter_color(r.color)
			e["tag_color"] = e.color
		out.append(e)
	var full := rules.size() >= LootRules.MAX
	for a in ADD.size():
		out.append({"text": ADD[a][0], "icon": ICONS[a], "tag": "FULL" if full else "NEW", "disabled": full,
			"desc": ADD[a][1] if not full else "The list holds %d rules. Delete one first." % LootRules.MAX,
			"action": func():
				_at = LootRules.add(a)
				menu.push("New rule", func(): return rule_page(menu, player))})
	out.append(GameMenus.header_row("Everything else", 0, "bag").merged({"tag": ""}, true))
	out.append_array(_base_rows(menu, p))
	return out


## The two options that were the whole filter before step 588: Select steps each to its next choice, wrapping.
## Step 372: the first row says the rule in one sentence and how many bag items it would take.
static func _base_rows(menu: MenuScreen, p: PlayerProgress) -> Array:
	var on := LootFilter.base_on()
	var rule := "%s %s" % [LootFilter.rule_text(), LootFilter.preview_text(p) if on else ""]
	var step := func(key: String): return {
		"on_step": func(d: int): LootFilter.step(key, d),
		"action": func():
			LootFilter.step(key)
			menu.refresh()}
	var rows := [
		{"text": LootFilter.short_rule(), "icon": "bag", "tag": ("%d IN BAG" % LootFilter.bag_matches(p)) if on else "",
			"tag_color": UiStyle.GOLD,
			"desc": "%s This is for gear none of your rules fit. It goes only when it fits both rows below; a row on Any doesn't limit it. Never relics, Primes, chips, keys, quest items, locked or equipped gear. Weapons pay a normal dismantle; armor a little gold and shards; socketed chips go to your bag." % rule,
			"disabled": true},
		{"text": "Rarity at or below", "icon": "bag", "tag": LootFilter.choice_name("loot_rarity").to_upper(),
			"desc": "%s\nThe highest rarity to dismantle: Common, Rare or below, or Epic or below. Any: every rarity, limited by the grade row. Off by default." % rule},
		{"text": "Grade at or below", "icon": "bag", "tag": LootFilter.choice_name("loot_tier").to_upper(),
			"desc": "%s\nThe highest grade to dismantle (Alpha to Zeta). Any: every grade, limited by the rarity row. Off by default." % rule}]
	rows[1].merge(step.call("loot_rarity"))
	rows[2].merge(step.call("loot_tier"))
	return rows


## Rule `i` in a sentence, and how much of the bag it decides.
static func _rule_text(p: PlayerProgress, i: int) -> String:
	var r: Dictionary = LootRules.all()[i]
	if not r.on:
		return "Off. " + LootRules.sentence(r)
	return "%s\n%s" % [LootRules.sentence(r), LootFilter.preview_text(p, i)]


static func rule_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress if player else null
	var rules := LootRules.all()
	if _at < 0 or _at >= rules.size():   # just deleted, for the moment before the page closes
		return [{"text": "This rule is gone", "icon": "bag", "desc": "", "disabled": true}]
	var r: Dictionary = rules[_at]
	var says := _rule_text(p, _at)
	var dismantles: bool = r.action == LootRules.Action.DISMANTLE
	var recolors: bool = r.action == LootRules.Action.RECOLOR
	var rarities: int = LootRules.DISMANTLE_CAP + 1 if dismantles else Enums.RARITY_NAMES.size()
	var step := func(text: String, tag: String, icon: String, note: String, key: String, count: int) -> Dictionary:
		var change := func(d: int): LootRules.step(_at, key, d, count)
		return {"text": text, "tag": tag.to_upper(), "tag_color": UiStyle.AQUA, "icon": icon, "desc": "%s\n\n%s" % [says, note],
			"on_step": change,
			"action": func():
				change.call(1)
				menu.refresh()}
	var flip := func(text: String, icon: String, note: String, key: String) -> Dictionary:
		var change := func(_d: int): LootRules.edit(_at, key, not LootRules.all()[_at][key])
		return {"text": text, "tag": "ON" if r[key] else "OFF", "tag_color": UiStyle.AQUA, "icon": icon, "desc": "%s\n\n%s" % [says, note],
			"on_step": change,
			"action": func():
				change.call(1)
				menu.refresh()}
	var parts := LootRules.family_parts(r)
	var cap := " A dismantle rule never takes a Legendary or a Mythic." if dismantles else ""
	var out: Array = [
		step.call("What it does", LootRules.ACTION_NAMES[r.action], ICONS[r.action],
			"Dismantle: broken down when you pick it up. Recolour: lies on the ground in your colour, and is kept. Keep: goes to your bag as it is.", "action", LootRules.ACTION_NAMES.size())]
	if recolors:
		var c: Dictionary = step.call("Colour", SignalPalette.FILTER_NAMES[r.color], "flag",
			"The colour of the drop, its beam of light and its name. The marks over it still count its rarity.", "color", SignalPalette.FILTER_NAMES.size())
		c["color"] = SignalPalette.filter_color(r.color)
		c["tag_color"] = c.color
		out.append(c)
		out.append(flip.call("Stand out", "evolve", "A beam as tall as a Legendary's and a bigger name, so you can't miss it.", "loud"))
	out.append_array([
		{"text": "Weapons and armor", "icon": "weapon", "tag": "ANY" if parts.is_empty() else "%d CHOSEN" % r.families.size(), "tag_color": UiStyle.AQUA,
			"desc": "%s\n\nChoose weapon types, single weapon families, Armor Cores and Armor Boards. With nothing chosen the rule fits them all." % says,
			"action": func(): menu.push("Weapons and armor", func(): return family_page(menu))},
		step.call("Lowest rarity", Enums.RARITY_NAMES[r.rarity_min], "bag", "The rule starts at this rarity." + cap, "rarity_min", rarities),
		step.call("Highest rarity", Enums.RARITY_NAMES[LootRules.top_rarity(r)], "bag", "The rule stops after this rarity." + cap, "rarity_max", rarities),
		step.call("Lowest grade", Enums.GRADE_NAMES[r.grade_min], "upgrade", "The rule starts at this grade.", "grade_min", Enums.GRADE_NAMES.size()),
		step.call("Highest grade", Enums.GRADE_NAMES[r.grade_max], "upgrade", "The rule stops after this grade.", "grade_max", Enums.GRADE_NAMES.size()),
		step.call("Chip slots", "Any" if r.slots == 0 else ("%d or more" % r.slots if r.slots < LootRules.SLOTS_MAX else str(r.slots)), "chip", "The fewest chip slots a piece needs to fit.", "slots", LootRules.SLOTS_MAX + 1),
		{"text": "Bonuses", "icon": "stats", "tag": "ANY" if r.bonuses.is_empty() else "%d CHOSEN" % r.bonuses.size(), "tag_color": UiStyle.AQUA,
			"desc": "%s\n\nThe bonuses a piece rolled, like HP or Fire resistance. It fits with any one of those you choose. With nothing chosen the rule doesn't look at them." % says,
			"action": func(): menu.push("Bonuses", func(): return bonus_page(menu))},
		flip.call("Rule is on", "mode", "Off: the rule is skipped, but stays in your list.", "on"),
		_mover(menu, "Move up", -1, says, _at > 0),
		_mover(menu, "Move down", 1, says, _at < rules.size() - 1),
		{"text": "Delete this rule", "icon": "quit", "danger": true, "desc": says,
			"action": func(): menu.ask("Delete this rule?", LootRules.sentence(r), "Yes, delete it", "No, keep it", func():
				LootRules.remove(_at)
				_at = -1
				menu.back())},
	])
	return out


static func _mover(menu: MenuScreen, text: String, dir: int, says: String, can: bool) -> Dictionary:
	return {"text": text, "icon": "evolve" if dir < 0 else "bag", "disabled": not can, "tag": "%d OF %d" % [_at + 1, LootRules.all().size()],
		"desc": "%s\n\nRules are read from the top, and the first one that fits a drop decides. Put the special cases above the broad ones." % says,
		"action": func():
			_at = LootRules.move(_at, dir)
			menu.refresh()}


## Every weapon family under its type, then the cores and the boards; the first row of a group takes the whole group.
static func family_page(menu: MenuScreen) -> Array:
	var out: Array = [_clear_row(menu, "families", "Any weapon or armor")]
	for gr in LootRules.groups():
		var fams: Array = gr.families
		var n := fams.filter(func(f): return _rule().families.has(f)).size()
		out.append(GameMenus.header_row(gr.name, fams.size(), gr.icon))
		out.append(_check_row(menu, "families", "All " + gr.name, fams, gr.icon, "SOME" if n > 0 and n < fams.size() else ""))
		for f in fams:
			out.append(_check_row(menu, "families", f, [f], gr.icon))
	return out


static func bonus_page(menu: MenuScreen) -> Array:
	return [_clear_row(menu, "bonuses", "Any bonuses")] \
		+ LootRules.bonus_names().map(func(b): return _check_row(menu, "bonuses", b, [b], "stats"))


static func _rule() -> Dictionary:
	var rules := LootRules.all()
	return rules[_at] if _at >= 0 and _at < rules.size() else LootRules.fresh(LootRules.Action.KEEP)


static func _clear_row(menu: MenuScreen, key: String, text: String) -> Dictionary:
	var none: bool = _rule()[key].is_empty()
	return {"text": text, "icon": "bag", "tag": "CHOSEN" if none else "CLEAR", "tag_color": UiStyle.AQUA if none else UiStyle.DIM,
		"desc": "%s\n\nTakes every choice below back out, so the rule fits them all." % LootRules.sentence(_rule()),
		"action": func():
			LootRules.edit(_at, key, [])
			menu.refresh()}


## A row that puts `names` in or out of the rule. A box says so, not just the colour.
static func _check_row(menu: MenuScreen, key: String, text: String, names: Array, icon: String, part := "") -> Dictionary:
	var on: bool = names.all(func(n): return _rule()[key].has(n))
	return {"text": ("[X] " if on else "[  ] ") + text, "icon": icon, "tag": "CHOSEN" if on else part, "tag_color": UiStyle.AQUA,
		"color": UiStyle.AQUA if on else UiStyle.TEXT, "title": text,
		"desc": LootRules.sentence(_rule()),
		"action": func():
			LootRules.toggle(_at, key, names)
			menu.refresh()}
