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
			check(String(r.desc) != "", "%s: %s has text to read" % [id, r.map_id])
			check(r.map_state in [TreeMap.START, TreeMap.PREVIEW], "%s: %s shows no buy state" % [id, r.map_id])
