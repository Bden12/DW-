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
			"action": func(): push_map(menu, player, f)})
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


## Step 674: the ascendancy as a picture of the form and its three arms (AscendancyMap). The list stays one button away.
static func push_map(menu: MenuScreen, player: PlayerController, form: StringName) -> void:
	menu.push(Ascendancy.tree_for(form).display_name, func(): return map_entries(menu, player, form), "", true,
		func(entries: Array, at: int) -> Control:
			var v := AscendancyMap.new(entries, at, form)
			v.coat = Coats.color(player.progress)
			v.count_points(player.progress)
			return v,
		{"full": AscendancyLook.of(form).accent})


## One node's row, the same for the picture and the list, so buying and the "can't because" text never drift apart.
static func node_entry(menu: MenuScreen, player: PlayerController, form: StringName, id: StringName) -> Dictionary:
	var p := player.progress
	var t := Ascendancy.tree_for(form)
	var n: Dictionary = t.nodes[id]
	var start: bool = n.kind == PassiveTree.START
	var cap: bool = n.kind == PassiveTree.KEY
	var owned := Ascendancy.is_owned(p, form, id)
	var why := Ascendancy.buy_blocker(p, form, id)
	var buyable := why == ""
	var state := TreeMap.LOCKED
	if start:
		state = TreeMap.START
	elif owned:
		state = TreeMap.OWNED
	elif buyable:
		state = TreeMap.BUY
	elif why == "no ascendancy points left" and t.neighbours(id).any(func(k): return Ascendancy.is_owned(p, form, k)):
		state = TreeMap.POOR
	var desc := PassiveTree.effect_text(n)
	if start:
		desc = "%s ascends from here, down three arms to one capstone.\n\nPoints come from Ordeals and feats, never shards. You can earn %d for %d nodes, so choose." % [SliceContent.form(form).display_name, Ascendancy.MAX_POINTS, t.nodes.size() - 1]
	elif owned:
		desc += "\n\nTaken. Only a respec stone gives the point back."
	elif not buyable:
		desc += "\n\nCan't take yet: %s." % why
	var at := t.nodes.keys().find(id) - 1   # the start is first, then three arms of three
	var arms: Array = AscendancyLook.of(form).arms
	return {"text": "%s%s" % [n.name, "  (capstone)" if cap else ""], "title": n.name,
		"subtitle": "Ascendancy" if start else ("Capstone" if cap else "%s  ·  %d of 3" % [arms[clampi(at / 3, 0, 2)], at % 3 + 1]),
		"icon": "new", "pips": 3 if cap else 2,
		"tag": "OWNED" if owned else ("1 point" if buyable else "LOCKED"), "tag_color": UiStyle.GOLD if (owned or buyable) else UiStyle.DIM, "desc": desc,
		"buy": {} if owned or not (buyable or why == "no ascendancy points left") else {"cost": "1 point", "have": "%d points" % Ascendancy.points_left(p, form), "ok": buyable, "what": "Take"},
		"disabled": start or (not owned and not buyable),
		"map_id": id, "map_name": n.name, "map_pos": n.pos, "map_kind": n.kind, "map_state": state, "map_links": n.links,
		"action": func():
			if owned:
				menu.flash("Already yours.")
			elif Ascendancy.buy(p, form, id):
				player.recompute_stats()
				menu.flash("%s taken." % n.name)
			else:
				menu.flash("Can't: %s." % Ascendancy.buy_blocker(p, form, id))}


static func _respec_entry(menu: MenuScreen, player: PlayerController, form: StringName) -> Dictionary:
	var p := player.progress
	var why_not := Ascendancy.respec_blocker(p, form)
	return {"text": "Respec ascendancy", "icon": "upgrade", "tag": "%d respec stone%s" % [PassiveTree.respec_stones(p), "" if PassiveTree.respec_stones(p) == 1 else "s"], "tag_color": UiStyle.AQUA,
		"desc": "Use a respec stone to take back all %d points spent here. No shards change hands.%s" % [Ascendancy.spent(p, form),
			"" if why_not == "" else "\n\nCan't: %s." % why_not],
		"disabled": why_not != "",
		"action": func():
			menu.ask("Respec %s?" % Ascendancy.tree_for(form).display_name, "Uses one respec stone and gives back %d points." % Ascendancy.spent(p, form),
				"Yes, respec", "No, keep it", func():
					var back := Ascendancy.respec(p, form)
					player.recompute_stats()
					menu.flash("%d points back." % back))}


## Every node in the tree's own order (start first), then the two buttons.
static func map_entries(menu: MenuScreen, player: PlayerController, form: StringName) -> Array:
	var out: Array = []
	for id in Ascendancy.tree_for(form).nodes:
		var e := node_entry(menu, player, form, id)
		e["icon"] = AscendancyLook.of(form).glyphs.get(id, "evolve")
		e["color"] = AscendancyLook.of(form).hot
		out.append(e)
	var re := _respec_entry(menu, player, form)
	re.merge({"title": "Respec ascendancy", "text": "Respec", "map_kind": TreeMap.BUTTON}, true)
	out.append(re)
	out.append({"text": "List view", "icon": "stats", "map_kind": TreeMap.BUTTON,
		"desc": "The same ascendancy as a list: owned nodes first, then the ones you can take, then the shut ones.",
		"action": func(): menu.push(Ascendancy.tree_for(form).display_name + ": list", func(): return page(menu, player, form),
			"Points: %d of %d left" % [Ascendancy.points_left(player.progress, form), Ascendancy.earned(player.progress)])})
	return out


## The list: owned, then what you can take, then the shut ones.
static func page(menu: MenuScreen, player: PlayerController, form: StringName) -> Array:
	var rows: Array = []
	for id in Ascendancy.tree_for(form).nodes:
		if id == &"start":
			continue
		var e := node_entry(menu, player, form, id)
		e["order"] = (0 if e.map_state == TreeMap.OWNED else (1 if e.map_state == TreeMap.BUY else 2)) * 100 + rows.size()
		rows.append(e)
	rows.sort_custom(func(a, b): return a.order < b.order)
	rows.append(_respec_entry(menu, player, form))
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
