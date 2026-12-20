class_name ElementTreesPage
extends RefCounted
## Step 167 (Builds B14, GDD 16 Element trees): the Shardkeeper's "Element trees" pages. A list of the five trees
## (each says PRIMARY, SECONDARY or the core count), then one tree as a list like the passive trees' page. A row's
## tag names its price in shards AND cores (a word, never only colour). The rules live in ElementTree.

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
		var tag := "%s · %d cores" % [role, ElementTree.cores(p, el)] if role != "" else "%d cores" % ElementTree.cores(p, el)
		out.append({"text": tree.display_name, "icon": "stats", "tag": tag, "tag_color": UiStyle.AQUA,
			"desc": "%d nodes owned, %d shards and %d Aether Cores spent. Nodes cost shards and %s. One tree is your primary and goes all the way; one more is a secondary and stops at its first tier. Cores drop from the Distorted dungeons' bosses." % [
				held, tree.spent(p), tree.cores_spent(p), Distortion.core_name(el) + "s"],
			"action": func(): menu.push(tree.display_name, func(): return tree_page(menu, player, tree))})
	return out


static func tree_page(menu: MenuScreen, player: PlayerController, tree: ElementTree) -> Array:
	var p := player.progress
	var rows: Array = []
	var core_name := Distortion.core_name(tree.element)
	for id in tree.nodes:
		var n: Dictionary = tree.nodes[id]
		if n.kind == PassiveTree.START:
			continue
		var owned := tree.is_owned(p, id)
		var why := tree.buy_blocker(p, id)
		var buyable := why == ""
		var price := "%d shards + %d cores" % [tree.cost(p, id), tree.core_cost(id)]
		var tag := "LOCKED"
		var order := 2
		if owned:
			tag = "OWNED"
			order = 0
		elif buyable or why == "not enough shards" or why.begins_with("needs "):
			tag = price
			order = 1
		var desc := "%s, tier %d. %s" % [_kind_name(n.kind), n.tier, PassiveTree.effect_text(n)]
		desc += "\n\nCosts %s." % price
		if owned:
			var rb := tree.refund_blocker(p, id)
			desc += ("\n\nSelect to give it up: %d shards (%d%%) and all %d %ss back." % [
				tree.refund_value(p, id), roundi(Tuning.TREE_REFUND * 100), tree.core_cost(id), core_name]) if rb == "" \
				else "\n\nCan't give it up: %s." % rb
		elif not buyable:
			desc += "\n\nCan't buy yet: %s." % why
		var buy := {}
		if not owned and (buyable or why == "not enough shards" or why.begins_with("needs ")):
			buy = {"cost": price, "have": "%d shards, %d %ss" % [Shardkeeper.total(p), ElementTree.cores(p, tree.element), core_name], "ok": buyable, "what": "Buy"}
		rows.append({"order": order * 100 + rows.size(), "text": "%s  (%s)" % [n.name, _kind_name(n.kind).to_lower()],
			"icon": "new" if n.kind != PassiveTree.SMALL else "stats",
			"pips": 3 if n.kind == PassiveTree.KEY else (2 if n.kind == PassiveTree.NOTABLE else 1),
			"tag": tag, "tag_color": UiStyle.AQUA if (owned or buyable) else (UiStyle.loss() if why == "not enough shards" or why.begins_with("needs ") else UiStyle.DIM),
			"desc": desc, "buy": buy, "disabled": (not owned and not buyable) or (owned and tree.refund_blocker(p, id) != ""),
			"action": func():
				if owned:
					var back := tree.refund(p, id)
					player.recompute_stats()
					menu.flash("Gave up %s: %d shards and %d cores back." % [n.name, back, tree.core_cost(id)])
				elif tree.buy(p, id):
					player.recompute_stats()
					menu.flash("%s bought." % n.name)
				else:
					menu.flash("Can't buy that: %s." % tree.buy_blocker(p, id))})
	rows.sort_custom(func(a, b): return a.order < b.order)
	var stones := PassiveTree.respec_stones(p)
	var why_not := tree.respec_blocker(p)
	rows.append({"text": "Respec this tree", "icon": "upgrade", "tag": "%d stones" % stones, "tag_color": UiStyle.AQUA,
		"desc": "Use a respec stone to take back every node here: %d shards and %d cores, in full.%s" % [
			tree.spent(p), tree.cores_spent(p), "" if why_not == "" else "\n\nCan't: %s." % why_not],
		"disabled": why_not != "",
		"action": func():
			menu.ask("Respec %s?" % tree.display_name, "Uses one respec stone and refunds %d shards and %d cores." % [tree.spent(p), tree.cores_spent(p)],
				"Yes, respec", "No, keep it",
				func():
					var cores := tree.cores_spent(p)
					var back := tree.respec(p)
					player.recompute_stats()
					menu.flash("Refunded %d shards and %d cores." % [back, cores]))})
	return rows
