extends TestCase
## Step 241 (passive tree rework, plan row T2): either/or hubs, the paid hub swap, earlier trees locking on
## evolving, nodes with several rules, and the full refund when the tree layout version moves on.

const T := preload("res://scripts/progression/passive_tree.gd")


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.shards_banked = 100000
	p.gold = 5000
	return p


## start - hub pair (ha | hb, both joined to start and to the path) - path p1 - p2.
func _tree() -> PassiveTree:
	var ha := T.node(&"ha", "Searing Mark", T.NOTABLE, Vector2(0.2, 0), [&"start", &"p1"], "a")
	ha["hub"] = &"claw"
	var hb := T.node(&"hb", "Opening Strike", T.NOTABLE, Vector2(0.2, 0.1), [&"start", &"p1"], "b")
	hb["hub"] = &"claw"
	return T.make(&"cindrel", "Test", 0, [
		T.node(&"start", "Start", T.START, Vector2.ZERO, [], ""), ha, hb,
		T.node(&"p1", "Path", T.SMALL, Vector2(0.5, 0), [&"p2"], "", {Enums.Stat.STR: 0.04}),
		T.node(&"p2", "Path 2", T.SMALL, Vector2(0.7, 0), [], "", {Enums.Stat.STR: 0.04})])


func test_hub_is_either_or() -> void:
	var p := _p()
	var t := _tree()
	check(t.buy(p, &"ha"), "the first of the pair")
	check(t.buy_blocker(p, &"hb").begins_with("either/or"), "its partner is shut: %s" % t.buy_blocker(p, &"hb"))
	eq(t.hub_partners(&"ha"), [&"hb"])
	eq(t.hub_owned(p, &"claw"), &"ha")


func test_swap_costs_gold_keeps_price_and_paths() -> void:
	var p := _p()
	var t := _tree()
	t.buy(p, &"ha")
	t.buy(p, &"p1")
	t.buy(p, &"p2")
	var paid := int(t.owned(p)[&"ha"])
	var gold0 := p.gold
	check(t.swap_hub(p, &"ha", &"hb"), "swap: %s" % t.swap_blocker(p, &"ha", &"hb"))
	eq(p.gold, gold0 - Tuning.TREE_HUB_SWAP_FEE, "for gold")
	check(not t.owned(p).has(&"ha") and int(t.owned(p)[&"hb"]) == paid, "the shards paid move with it")
	check(t.owned(p).has(&"p2"), "the path beyond stays")
	p.gold = 0
	check(t.swap_blocker(p, &"hb", &"ha").begins_with("needs"), "no gold, no swap")
	check(not t.swap_hub(p, &"hb", &"p1"), "only for its partner")


func test_earlier_trees_lock_on_evolving() -> void:
	var p := _p()
	var t := _tree()
	t.buy(p, &"ha")
	p.form_id = &"pyrefang"
	check(t.is_locked(p), "Cindrel's tree locks once you are Pyrefang")
	check(t.buy_blocker(p, &"p1").begins_with("locked"), "nothing more is bought there")
	check(t.swap_blocker(p, &"ha", &"hb").begins_with("locked"), "or swapped")
	check(t.refund_blocker(p, &"ha") == "", "a refund still works")
	check(not PassiveTrees.for_form(&"pyrefang").is_locked(p), "the current form's tree is open")
	check(not ElementTrees.for_form(&"el_fire").is_locked(p), "element trees never lock")


func test_node_with_several_rules() -> void:
	var n := T.node(&"k", "Feral", T.KEY, Vector2.ZERO, [], "x", {}, [
		{"mod": BuildEvents.MOD_DODGE, "v": 0.15}, {"mod": BuildEvents.LOCK_NO_HOLD_GUARD, "v": 1.0}])
	var rs := T.node_rules(n)
	eq(rs.size(), 2, "both rules")
	check(rs.all(func(r): return r.source == T.SOURCE), "tagged as the tree's")
	eq(T.node_rules(T.node(&"s", "s", T.SMALL, Vector2.ZERO, [], "")).size(), 0, "a stat node has none")
	var b := BuildEvents.new()
	for r in rs:
		b.add_rule(r)
	near(b.mod(BuildEvents.MOD_DODGE), 0.15, 0.0001, "the mod reaches the bus")
	check(b.locked(BuildEvents.LOCK_NO_HOLD_GUARD), "and the lock")


func test_old_layout_refunded_in_full() -> void:
	var p := _p()
	var real := PassiveTrees.for_form(&"cindrel")
	var first: StringName = real.neighbours(real.start_id)[0]
	real.buy(p, first)
	var paid := real.spent(p)
	var d := SaveService.to_dict(p)
	eq(int(d.tree_version), Tuning.TREE_VERSION, "saves carry the layout version")
	var q := SaveService.from_dict(JSON.parse_string(JSON.stringify(d)))
	eq(q.tree_nodes.get(&"cindrel", {}).size(), 1, "same version: the node is kept")
	d["tree_version"] = Tuning.TREE_VERSION - 1
	var banked: int = int(d.get("shards_banked", 0))
	var r := SaveService.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(r.tree_nodes.get(&"cindrel", {}).is_empty(), "an older layout keeps nothing")
	eq(r.shards_banked, banked + paid, "and every shard comes back")
