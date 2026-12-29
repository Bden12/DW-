extends TestCase
## Step 573 (revision 1 E1; GDD 22 "Shard pass"): what a form tree costs, and that shards already spent stay what they were.


func _p() -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	return p


## The next `n` cheapest nodes, bought one by one. Returns what they cost.
func _fill(p: PlayerProgress, form: StringName, n: int) -> int:
	var t := PassiveTrees.for_form(form)
	var before := Shardkeeper.total(p)
	for i in n:
		var pick := &""
		for id in t.nodes:
			if t.nodes[id].kind != PassiveTree.KEY and t.buy_blocker(p, id) == "" and (pick == &"" or t.cost(p, id) < t.cost(p, pick)):
				pick = id
		check(pick != &"" and t.buy(p, pick), "node %d of %s" % [i + 1, form])
	return before - Shardkeeper.total(p)


## Region 1 pays about 12,000 shards once through, a whole Normal playthrough about 260,000 (tools/shard_income.py).
func test_a_tree_is_worked_for() -> void:
	var p := _p()
	p.shards_banked = 1000000   # 27 nodes and a keystone are all a tree lets you own: a hub is either/or
	var five := _fill(p, &"cindrel", 5)
	check(five > 6000 and five <= 12000, "five nodes take most of region 1's shards: %d" % five)
	var whole := five + _fill(p, &"cindrel", 22)
	check(whole > 260000 and whole < 500000, "a whole tree takes more than Normal pays: %d" % whole)
	check(_fill(p, &"pyrefang", 1) <= int(Tuning.TREE_COST.notable), "the next form's tree starts at the bottom again")


## A tree bought at the old prices: every node stays, a refund and a stone pay back what was really paid.
func test_old_shards_stay() -> void:
	var p := _p()
	var t := PassiveTrees.for_form(&"cindrel")
	p.shards_banked = 11477
	p.tree_nodes[&"cindrel"] = {&"ember_a": 600, &"ember_claw_0": 310}
	var q: PlayerProgress = SaveService.from_dict(JSON.parse_string(JSON.stringify(SaveService.to_dict(p))))
	eq(q.shards_banked, 11477, "banked shards stay")
	eq(t.spent(q), 910, "and so does what was spent")
	eq(t.refund_value(q, &"ember_claw_0"), floori(310 * Tuning.TREE_REFUND), "a refund goes by the price paid")
	q.items_held[PassiveTree.RESPEC_ITEM] = 1
	eq(t.respec(q), 910, "a respec stone gives all of it back")
