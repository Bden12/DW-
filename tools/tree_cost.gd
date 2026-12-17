extends SceneTree
## Full price of a tree if you buy every node (one keystone only), from Tuning: shards with the climb, and
## Aether Cores for element trees. Plan row B15 (GDD 22 "Economy targets"):
##   $GODOT --headless --path . --script res://tools/tree_cost.gd
func _init() -> void:
	for form in [&"cindrel", &"el_fire"]:
		var t = load("res://scripts/progression/passive_trees.gd").for_form(form)
		var cost: Dictionary = Tuning.ETREE_COST if t is ElementTree else Tuning.TREE_COST
		var counts := {}
		for id in t.nodes:
			var k: StringName = t.nodes[id].kind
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
