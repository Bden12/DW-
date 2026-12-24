extends SceneTree
func _init() -> void:
	for f in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		var t = PassiveTrees.for_form(f)
		for id in t.nodes:
			var n = t.nodes[id]
			print("TREE %s %s %s links=%s pct=%s rule=%s" % [f, id, n.kind, n.links, n.pct.keys().map(func(k): return Enums.Stat.keys()[k]), n.rule.get("trigger", "")])
		var a = Ascendancy.tree_for(f)
		if a:
			for id in a.nodes:
				print("ASC %s %s %s links=%s" % [f, id, a.nodes[id].kind, a.nodes[id].links])
	for fam in WeaponPerks.families():
		print("PERK ", fam, " pool=", WeaponPerks.pool(fam), " mastery=", WeaponPerks.mastery(fam))
	quit()
