extends TestCase
## Step 183 (plan row B15 part 2, GDD 22 Economy targets): every named build preset is well formed (its tree and
## ascendancy nodes exist and join the start, its chips fit, its relics exist) and applies to a player.


func _node_ids(t: PassiveTree) -> Array:
	return t.nodes.keys()


func test_every_preset_names_real_nodes() -> void:
	eq(BuildPresets.all_ids().size(), 15, "five builds for each of three forms")
	for id in BuildPresets.all_ids():
		var d := BuildPresets.data(id)
		var f := BuildPresets.form_of(id)
		var t := PassiveTrees.for_form(f)
		check(t != null, "%s has a tree" % id)
		for n in d.tree:
			check(t.nodes.has(n), "%s: tree node %s exists" % [id, n])
		var asc := Ascendancy.tree_for(f)
		for n in d.asc:
			check(asc != null and asc.nodes.has(StringName(n)), "%s: ascendancy node %s exists" % [id, n])
		if d.primary != &"":
			var et := PassiveTrees.for_form(d.primary)
			for n in d.element:
				check(et.nodes.has(StringName(n)), "%s: element node %s exists" % [id, n])
		var relics := SliceContent.relics().map(func(r): return r.id)
		check(relics.has(d.relic) and relics.has(d.relic2), "%s: relics exist" % id)
		for slot in [&"weapon", &"core", &"board"]:
			for c in d[slot]:
				var chip := BuildPresets._chip(c)
				check(chip != null and chip.value() >= 0.0, "%s: chip %s builds" % [id, c])
				if c[0] == &"trigger":
					check(Tuning.TRIGGER_CHIPS.has(StringName(c[2])), "%s: trigger chip %s exists" % [id, c[2]])


func test_trees_are_connected() -> void:
	for id in BuildPresets.all_ids():
		var d := BuildPresets.data(id)
		var t := PassiveTrees.for_form(BuildPresets.form_of(id))
		var p := PlayerProgress.new()
		BuildPresets.apply_progress(p, id)
		var held := PassiveTree.held(p, BuildPresets.form_of(id))
		# every owned node touches the start or another owned node
		for n in held:
			var near := false
			for m in t.neighbours(n):
				near = near or m == t.start_id or held.has(m)
			check(near, "%s: %s joins the rest" % [id, n])
		check(t.keystone_owned(p) == &"" or d.tree.size() == 6, "%s: one keystone at most" % id)


func test_none_and_unknown() -> void:
	check(BuildPresets.exists(BuildPresets.NONE), "none is a preset")
	check(not BuildPresets.exists(&"cindrel_nothing"), "unknown is not")
	var p := PlayerProgress.new()
	BuildPresets.apply_progress(p, BuildPresets.NONE)
	check(p.tree_nodes.is_empty(), "no build leaves the progress alone")


func test_early_and_probe_ids() -> void:
	for id in [&"cindrel_crit_early", &"pyrefang_tank_early", &"cindrel_probe_etree", &"cindrel_probe_relic2"]:
		check(BuildPresets.exists(id), "%s exists" % id)
		check(not BuildPresets.data(id).is_empty(), "%s has data" % id)
	var early := BuildPresets.data(&"cindrel_burn_early")
	check(early.primary == &"" and early.tree.size() == 3, "an entry kit has no element tree and three arm nodes")
