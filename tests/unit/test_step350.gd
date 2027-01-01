extends TestCase
## Step 350: the Evolution Shrine reads like a choice: each form has an archetype and a playstyle, and
## its skill tree opens as a read-only map you can't buy from.


func test_every_form_names_its_archetype_and_playstyle() -> void:
	for id in SliceContent.FORM_IDS:
		var f := SliceContent.form(id)
		check(f.archetype != "", "%s has an archetype" % id)
		check(f.playstyle.length() > 40, "%s says how it plays" % id)


func test_tree_preview_is_read_only_and_complete() -> void:
	for id in [&"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var tree := PassiveTrees.for_form(id)
		var rows := GameMenus.tree_preview_entries(tree)
		eq(rows.size(), tree.nodes.size(), "%s: every node is on the map" % id)
		eq(rows[0].map_id, tree.start_id, "%s: the start comes first" % id)
		for r in rows:
			check(r.disabled and not r.has("action") and not r.has("buy"), "%s: %s can't be bought from the preview" % [id, r.map_id])
			check(String(r.get("lead", "")) + String(r.desc) != "", "%s: %s has text to read" % [id, r.map_id])
			check(r.map_state in [TreeMap.START, TreeMap.PREVIEW], "%s: %s shows no buy state" % [id, r.map_id])


## Step 575: players missed that a form's tree can be read before choosing it, so the shrine's card shows it and a key opens it.
func test_the_shrine_card_shows_the_skill_tree() -> void:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	SliceContent.starter_kit(p)
	var pc := PlayerController.new()
	own(pc)
	pc.setup(p, SliceContent.form(p.form_id))
	pc.recompute_stats(true)
	var rows := GameMenus._evolution_page(null, pc, SliceContent.evolutions()).filter(func(r): return r.get("icon") == "evolve")
	eq(rows.size(), 4, "every branch has a card")
	for i in rows.size():
		var tree := PassiveTrees.for_form(SliceContent.evolutions()[i].to_form)
		var desc: String = rows[i].desc
		check(rows[i].has("on_tree"), "%s: a key opens the tree" % rows[i].text)
		check(desc.contains("SKILL TREE"), "%s: the card names its tree" % rows[i].text)
		check(desc.find("SKILL TREE") < desc.find("REQUIREMENTS"), "%s: above the checklist" % rows[i].text)
		var keys: Array = GameMenus.tree_summary(tree).keys
		eq(keys.size(), 3, "%s: three keystones" % rows[i].text)
		for k in keys:
			check(desc.contains(k.name), "%s: the card names %s" % [rows[i].text, k.name])


func test_a_key_on_the_card_opens_the_whole_tree() -> void:
	var t := InputEventKey.new()
	t.keycode = KEY_T
	t.pressed = true
	var y := InputEventJoypadButton.new()
	y.button_index = JOY_BUTTON_Y
	y.pressed = true
	for press in [t, y]:
		var p := PlayerProgress.new()
		p.form_id = &"cindrel"
		SliceContent.starter_kit(p)
		var pc := PlayerController.new()
		own(pc)
		pc.setup(p, SliceContent.form(p.form_id))
		pc.recompute_stats(true)
		var m := MenuScreen.new()
		own(m)
		TestCase.tree.root.add_child(m)
		m.open("Shrine", func(): return GameMenus._evolution_page(m, pc, SliceContent.evolutions()))
		eq(m._stack.size(), 1)
		m._input(press)
		eq(m._stack.size(), 2, "the tree opens on top of the shrine")
		check(m._view is TreeMap and m._view.preview, "as the read-only map")
		m.close()
	PlayerInput.note_event(t)   # leave the prompts on the keyboard
