class_name AscendancyPage
extends RefCounted
## Step 170 (Builds B7, GDD 16 / 22): the ascendancy page beside each form's tree, the feat list that earns its points,
## the form traits row, and the minor-trait pick at the Evolution Shrine. Every row's tag says its state in words.


## Rows appended to the Shardkeeper's "Passive trees" page.
static func tree_rows(menu: MenuScreen, player: PlayerController) -> Array:
	var p := player.progress
	var out: Array = []
	for form in Ascendancy.forms(p):
		var f: StringName = form
		var t := Ascendancy.tree_for(f)
		out.append({"text": "Ascendancy: %s" % t.display_name, "icon": "new",
			"tag": "%d / %d points" % [Ascendancy.points_left(p, f), Ascendancy.earned(p)], "tag_color": UiStyle.GOLD,
			"desc": "An elite sub-tree for %s. Points come from Ordeals and feats, never shards, and you can earn %d of %d nodes' worth, so some always stay untaken." % [
				SliceContent.form(f).display_name, Ascendancy.MAX_POINTS, t.nodes.size() - 1],
			"action": func(): menu.push(t.display_name, func(): return page(menu, player, f), "Points: %d of %d left" % [Ascendancy.points_left(p, f), Ascendancy.earned(p)])})
	if not Ascendancy.forms(p).is_empty():
		out.append({"text": "Ordeals and feats", "icon": "stats", "tag": "%d / %d points" % [Ascendancy.earned(p), Ascendancy.MAX_POINTS],
			"tag_color": UiStyle.AQUA, "desc": "The Ordeals and feats that earn ascendancy points (at most %d count)." % Ascendancy.MAX_POINTS,
			"action": func(): menu.push("Ordeals and feats", func(): return feats_page(p))})
	out.append({"text": "Form traits", "icon": "stats", "tag": "%d forms" % PassiveTrees.lineage(p.form_id).size(), "tag_color": UiStyle.AQUA,
		"desc": traits_text(p), "disabled": true})
	return out


static func feats_page(p: PlayerProgress) -> Array:
	var out: Array = []
	for o in Ordeals.LIST:   # step 571: the Ordeals lead, then the feats
		for hard in [false, true]:
			var won := Ordeals.won(p, o.id, hard)
			out.append({"text": "Ordeal: %s%s" % [o.name, ", Hard" if hard else ""], "icon": "new" if won else "map", "tag": "WON" if won else "NOT YET",
				"tag_color": UiStyle.GOLD if won else UiStyle.AQUA, "disabled": true,
				"desc": "%s. Tests %s. %s%s" % [o.region, o.tests, "On Hard mode and up. " + o.hard_how if hard else o.how,
					"" if won else "\n\nIt stands %s." % o.where]})
	if p.old_feat_points > 0:
		out.append({"text": "Bosses beaten before the Ordeals", "icon": "new", "tag": "%d KEPT" % p.old_feat_points, "tag_color": UiStyle.GOLD, "disabled": true,
			"desc": "Beating a boss no longer earns a point. Yours stay."})
	for f in Ascendancy.FEATS:
		var done := Ascendancy.feat_done(p, f)
		out.append({"text": f.title, "icon": "new" if done else "lock", "tag": "DONE" if done else "NOT YET",
			"tag_color": UiStyle.GOLD if done else UiStyle.DIM, "desc": f.desc, "disabled": true})
	return out


static func page(menu: MenuScreen, player: PlayerController, form: StringName) -> Array:
	var p := player.progress
	var t := Ascendancy.tree_for(form)
	var rows: Array = []
	for id in t.nodes:
		var n: Dictionary = t.nodes[id]
		if n.kind == PassiveTree.START:
			continue
		var owned := Ascendancy.is_owned(p, form, id)
		var why := Ascendancy.buy_blocker(p, form, id)
		var buyable := why == ""
		var tag := "OWNED" if owned else ("1 point" if buyable else "LOCKED")
		var desc := PassiveTree.effect_text(n)
		if not owned and not buyable:
			desc += "\n\nCan't take yet: %s." % why
		elif owned:
			desc += "\n\nTaken. Only a respec stone gives the point back."
		rows.append({"order": (0 if owned else (1 if buyable else 2)) * 100 + rows.size(),
			"text": "%s%s" % [n.name, "  (capstone)" if n.kind == PassiveTree.KEY else ""], "icon": "new", "pips": 3 if n.kind == PassiveTree.KEY else 2,
			"tag": tag, "tag_color": UiStyle.GOLD if (owned or buyable) else UiStyle.DIM, "desc": desc,
			"buy": {} if owned or not (buyable or why == "no ascendancy points left") else {"cost": "1 point", "have": "%d points" % Ascendancy.points_left(p, form), "ok": buyable, "what": "Take"},
			"disabled": not owned and not buyable,
			"action": func():
				if owned:
					menu.flash("Already yours.")
				elif Ascendancy.buy(p, form, id):
					player.recompute_stats()
					menu.flash("%s taken." % n.name)
				else:
					menu.flash("Can't: %s." % Ascendancy.buy_blocker(p, form, id))})
	rows.sort_custom(func(a, b): return a.order < b.order)
	var why_not := Ascendancy.respec_blocker(p, form)
	rows.append({"text": "Respec ascendancy", "icon": "upgrade", "tag": "%d respec stone%s" % [PassiveTree.respec_stones(p), "" if PassiveTree.respec_stones(p) == 1 else "s"], "tag_color": UiStyle.AQUA,
		"desc": "Use a respec stone to take back all %d points spent here. No shards change hands.%s" % [Ascendancy.spent(p, form),
			"" if why_not == "" else "\n\nCan't: %s." % why_not],
		"disabled": why_not != "",
		"action": func():
			menu.ask("Respec %s?" % t.display_name, "Uses one respec stone and gives back %d points." % Ascendancy.spent(p, form),
				"Yes, respec", "No, keep it", func():
					var back := Ascendancy.respec(p, form)
					player.recompute_stats()
					menu.flash("%d points back." % back))})
	return rows


static func traits_text(p: PlayerProgress) -> String:
	var lines: Array[String] = []
	for f in PassiveTrees.lineage(p.form_id):
		var sig := FormTraits.signature(f)
		if not sig.is_empty():
			lines.append("%s: %s. %s" % [SliceContent.form(f).display_name, sig.name, sig.text])
		var m := FormTraits.minor(f, FormTraits.picked(p, f))
		if not m.is_empty():
			lines.append("  Minor: %s. %s" % [m.name, m.text])
	return "\n".join(lines)


## The shrine row for a minor trait you haven't picked yet, or an empty array.
static func shrine_rows(menu: MenuScreen, player: PlayerController) -> Array:
	var out: Array = []
	for form in FormTraits.pending(player.progress):
		var f: StringName = form
		out.append({"text": "Choose a minor trait: %s" % SliceContent.form(f).display_name, "icon": "new", "tag": "CHOOSE", "tag_color": UiStyle.GOLD,
			"color": UiStyle.GOLD, "desc": "Pick 1 of 3. It is permanent, like your branch.",
			"action": func(): menu.push("Minor trait", func(): return pick_page(menu, player, f), "Permanent, like the branch.")})
	return out


static func pick_page(menu: MenuScreen, player: PlayerController, form: StringName) -> Array:
	var out: Array = []
	for m in FormTraits.minors(form):
		var mid: StringName = m.id
		out.append({"text": m.name, "icon": "new", "tag": "PICK", "tag_color": UiStyle.GOLD, "desc": m.text,
			"action": func():
				menu.ask("Take %s?" % m.name, "%s This cannot be changed." % m.text, "Yes, take it", "Look again", func():
					if FormTraits.pick(player.progress, form, mid):
						player.recompute_stats()
						menu.flash("%s is yours." % m.name)
						menu.back())})
	return out
