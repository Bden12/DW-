class_name ElementTreesPage
extends RefCounted
## Step 167 (Builds B14, GDD 16 Element trees): the Shardkeeper's "Element trees" pages. A list of the five trees
## (each says PRIMARY, SECONDARY or the core count), then one tree: its map (step 701, `TreeMap`, as the passive trees'), or the same nodes
## as a list. `node_entry` feeds both. A row's tag names its price in shards AND cores (a word, never only colour). The rules live in ElementTree.

static func _kind_name(kind: StringName) -> String:
	return {PassiveTree.SMALL: "Small", PassiveTree.NOTABLE: "Notable", PassiveTree.KEY: "Keystone"}[kind]


static func total_cores(p: PlayerProgress) -> int:
	var n := 0
	for el in ElementTrees.ORDER:
		n += ElementTree.cores(p, el)
	return n


static func list_page(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	for el in ElementTrees.ORDER:
		var tree := ElementTrees.tree(el)
		var prim := ElementTree.primary(p)
		var held := tree.owned(p).size()
		var role := ""
		if held > 0:
			role = "PRIMARY" if prim == tree.form_id else "SECONDARY"
		var tag := "%s · %d of %d · %d cores" % [role, held, tree.nodes.size() - 1, ElementTree.cores(p, el)] if role != "" else "%d cores" % ElementTree.cores(p, el)
		out.append({"text": tree.display_name, "icon": TreeLook.icon(tree.form_id), "icon_color": TreeLook.own(tree.form_id), "tag": tag, "tag_color": UiStyle.AQUA,
			"desc": "%d nodes owned, %s shards and %d Aether Cores spent. Nodes cost shards and %s. One tree is your primary and goes all the way; one more is a secondary and stops at its first tier. Cores drop from the Distorted dungeons' bosses." % [
				held, CompendiumEndgame.commas(tree.spent(p)), tree.cores_spent(p), Distortion.core_name(el) + "s"],
			"action": func(): GameMenus.push_tree_map(menu, player, tree)})
	return out


static func tree_page(menu: MenuScreen, player: PlayerController, tree: ElementTree) -> Array:
	var rows: Array = []
	for id in tree.nodes:
		if tree.nodes[id].kind != PassiveTree.START:
			var e := node_entry(menu, player, tree, id)
			e["order"] = e.order * 100 + rows.size()
			rows.append(e)
	rows.sort_custom(func(a, b): return a.order < b.order)
	rows.append(_respec(menu, player, tree))
	return rows


## Step 701: the tree as a map: every node in tree order, the start first, then the two buttons in the map's column.
static func map_entries(menu: MenuScreen, player: PlayerController, tree: ElementTree) -> Array:
	var out: Array = []
	for id in tree.nodes:
		out.append(node_entry(menu, player, tree, id))
	var re := _respec(menu, player, tree)
	re.merge({"title": "Respec this tree", "text": "Respec", "map_kind": TreeMap.BUTTON}, true)
	out.append(re)
	out.append({"text": "List view", "icon": "stats", "map_kind": TreeMap.BUTTON,
		"desc": "The same tree as a list: owned nodes first, then the ones you can buy, then the shut ones.",
		"action": func(): menu.push(tree.display_name + ": list", func(): return tree_page(menu, player, tree))})
	return out


static func _cores(n: int) -> String:
	return "%d core%s" % [n, "" if n == 1 else "s"]


static func _respec(menu: MenuScreen, player: PlayerController, tree: ElementTree) -> Dictionary:
	var p := player.progress
	var stones := PassiveTree.respec_stones(p)
	var why_not := tree.respec_blocker(p)
	return {"text": "Respec this tree", "icon": "upgrade", "tag": "%d stone%s" % [stones, "" if stones == 1 else "s"], "tag_color": UiStyle.AQUA,
		"desc": "Use a respec stone to take back every node here: %s shards and %s, in full.%s" % [
			CompendiumEndgame.commas(tree.spent(p)), _cores(tree.cores_spent(p)), "" if why_not == "" else "\n\nCan't: %s." % why_not],
		"disabled": why_not != "",
		"action": func():
			menu.ask("Respec %s?" % tree.display_name, "Uses one respec stone and refunds %s shards and %s." % [CompendiumEndgame.commas(tree.spent(p)), _cores(tree.cores_spent(p))],
				"Yes, respec", "No, keep it",
				func():
					var cores := tree.cores_spent(p)
					var back := tree.respec(p)
					player.recompute_stats()
					menu.flash("Refunded %s shards and %s." % [CompendiumEndgame.commas(back), _cores(cores)]))}


## One node's row, for the list and the map.
static func node_entry(menu: MenuScreen, player: PlayerController, tree: ElementTree, id: StringName) -> Dictionary:
	var p := player.progress
	var core_name := Distortion.core_name(tree.element)
	var n: Dictionary = tree.nodes[id]
	var on_map := {"map_id": id, "map_name": n.name, "map_pos": n.pos, "map_kind": n.kind, "map_links": n.links, "map_glyph": TreeLook.glyph(n), "map_tier": n.tier, "map_grow": 1.22}
	if n.kind == PassiveTree.START:
		on_map.merge({"order": 0, "text": n.name, "title": n.name, "subtitle": "Start", "icon": TreeLook.icon(tree.form_id), "tag": "START", "disabled": true, "map_state": TreeMap.START,
			"lead": "Where the %s tree begins." % ElementTrees.NAMES[tree.element],
			"desc": "The road climbs through three tiers to the keystone. One element tree is your primary and goes all the way; one more is a second tree and stops at its first tier. Nodes cost shards, and notables and the keystone cost %ss too, which drop from the Distorted dungeons' bosses." % core_name})
		return on_map
	var owned := tree.is_owned(p, id)
	var why := tree.buy_blocker(p, id)
	var buyable := why == ""
	var need := tree.core_cost(id)
	var price := "%s shards" % CompendiumEndgame.commas(tree.cost(p, id)) + ("" if need == 0 else " + %d core%s" % [need, "" if need == 1 else "s"])
	var state := TreeMap.LOCKED
	var tag := "LOCKED"
	var order := 2
	if owned:
		tag = "OWNED"
		order = 0
		state = TreeMap.OWNED
	elif buyable or why == "not enough shards" or why.begins_with("needs "):
		tag = price
		order = 1
		state = TreeMap.BUY if buyable else TreeMap.POOR
	var desc := ""
	if owned:
		var rb := tree.refund_blocker(p, id)
		desc = ("Select to give it up: %s shards (%d%%)%s back." % [CompendiumEndgame.commas(tree.refund_value(p, id)), roundi(Tuning.TREE_REFUND * 100),
			"" if need == 0 else " and its %d %s%s" % [need, core_name, "" if need == 1 else "s"]]) if rb == "" else "Can't give it up: %s." % rb
	elif not buyable and why != "not enough shards":
		desc = "Can't buy yet: %s." % why
		if state == TreeMap.LOCKED:
			desc = "Costs %s.\n\n%s" % [price, desc]
	var buy := {}
	if not owned and (buyable or why == "not enough shards" or why.begins_with("needs ")):
		buy = {"cost": price, "have": "%s shards, %d %ss" % [CompendiumEndgame.commas(Shardkeeper.total(p)), ElementTree.cores(p, tree.element), core_name], "ok": buyable, "what": "Buy"}
	on_map.merge({"order": order, "title": n.name, "subtitle": "%s · tier %d" % [_kind_name(n.kind), n.tier], "lead": PassiveTree.effect_text(n), "map_state": state,
		"map_cost": price.replace(" shards", ""), "text": "%s  (%s)" % [n.name, _kind_name(n.kind).to_lower()],
		"icon": TreeLook.glyph(n),
		"pips": 3 if n.kind == PassiveTree.KEY else (2 if n.kind == PassiveTree.NOTABLE else 1),
		"tag": tag, "tag_color": UiStyle.AQUA if (owned or buyable) else (UiStyle.loss() if why == "not enough shards" or why.begins_with("needs ") else UiStyle.DIM),
		"desc": desc, "buy": buy, "disabled": (not owned and not buyable) or (owned and tree.refund_blocker(p, id) != ""),
		"action": func():
			if owned:
				GameMenus.ask_give_up(menu, n.name, "%s of the %s shards you paid%s" % [CompendiumEndgame.commas(tree.refund_value(p, id)), CompendiumEndgame.commas(int(tree.owned(p)[id])),
						"" if need == 0 else " and its %d core%s" % [need, "" if need == 1 else "s"]], func():
					var back := tree.refund(p, id)
					player.recompute_stats()
					menu.flash("Gave up %s: %s shards%s back." % [n.name, CompendiumEndgame.commas(back), "" if need == 0 else " and %d core%s" % [need, "" if need == 1 else "s"]]))
			elif tree.buy(p, id):
				player.recompute_stats()
				menu.flash("%s bought." % n.name)
			else:
				menu.flash("Can't buy that: %s." % tree.buy_blocker(p, id))})
	return on_map
