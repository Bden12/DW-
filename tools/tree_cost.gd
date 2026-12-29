extends SceneTree
## Full price of a tree if you buy every node (one keystone only), from Tuning: shards with the climb, and
## Aether Cores for element trees. Plan row B15 (GDD 22 "Economy targets"):
##   $GODOT --headless --path . --script res://tools/tree_cost.gd
func _init() -> void:
	# `-- build=cindrel_crit` prices a preset (BuildPresets) instead: shards with the climb, cores, per tree held.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("build="):
			_price_build(StringName(a.substr(6)))
			quit()
			return
	for form in [&"cindrel", &"el_fire"]:
		var t = load("res://scripts/progression/passive_trees.gd").for_form(form)
		var cost: Dictionary = Tuning.ETREE_COST if t is ElementTree else Tuning.TREE_COST
		var counts := {}
		var hubs := {}
		for id in t.nodes:
			var k: StringName = t.nodes[id].kind
			var hub: StringName = t.nodes[id].get("hub", &"")   # a hub is either/or: one of its pair counts
			if hub != &"" and hubs.has(hub):
				continue
			hubs[hub] = true
			counts[k] = int(counts.get(k, 0)) + 1
		var total := 0.0
		var cores := 0
		var i := 0
		for k in [&"small", &"notable", &"key"]:
			var n: int = int(counts.get(k, 0))
			if k == &"key":
				n = mini(n, 1)
			for j in n:
				total += roundf(float(cost[k]) * (1.0 + Tuning.TREE_CLIMB * i) / 5.0) * 5.0
				i += 1
				if t is ElementTree:
					cores += int(Tuning.ETREE_CORES.get(k, 0))
		print("TREE ", form, " nodes ", counts, " full cost ", int(total), " shards, ", cores, " cores")
	quit()


func _price_build(id: StringName) -> void:
	var p := PlayerProgress.new()
	BuildPresets.apply_progress(p, id)
	var shards := 0
	var cores := 0
	for form in p.tree_nodes:
		var t = PassiveTrees.for_form(form)
		var cost: Dictionary = Tuning.ETREE_COST if t is ElementTree else Tuning.TREE_COST
		var i := 0
		for kind in [&"small", &"notable", &"key"]:
			for n in p.tree_nodes[form]:
				if t.nodes[n].kind == kind:
					shards += int(roundf(float(cost[kind]) * (1.0 + Tuning.TREE_CLIMB * i) / 5.0) * 5.0)
					i += 1
					if t is ElementTree:
						cores += int(Tuning.ETREE_CORES.get(kind, 0))
	print("BUILD ", id, " tree shards ", shards, " cores ", cores, " ascendancy points ", (p.ascendancy.get(BuildPresets.form_of(id), []) as Array).size())
