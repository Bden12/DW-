extends TestCase
## Step 167 (Builds B14, GDD 22 Element trees): the five trees are well formed, nodes cost shards AND Aether Cores,
## one primary goes all the way, one secondary stops at tier 1, a third is shut, refunds return cores, saves
## round-trip, the bursts have sounds, and the keystone rules reach BuildEvents.

func _p(shards := 1000000, cores := 40) -> PlayerProgress:
	var p := PlayerProgress.new()
	p.form_id = &"cindrel"
	p.shards_banked = shards
	for el in ElementTrees.ORDER:
		p.inventory.materials[Distortion.core_id(el)] = cores
	return p


func _buy_all(p: PlayerProgress, t: ElementTree, max_tier := 3) -> void:
	for id in [&"a1", &"b1", &"n1", &"a2", &"b2", &"na", &"nb", &"key"]:
		if int(t.nodes[id].tier) <= max_tier:
			t.buy(p, id)


func test_data_is_well_formed() -> void:
	for el in ElementTrees.ORDER:
		var t := ElementTrees.tree(el)
		eq(t.form_id, ElementTree.form_of(el))
		eq(PassiveTrees.for_form(t.form_id).form_id, t.form_id, "for_form reaches the element trees")
		var keys := 0
		for id in t.nodes:
			var n: Dictionary = t.nodes[id]
			check(n.pos.length() <= 1.0001, "%s fits the circle" % id)
			check(n.kind == PassiveTree.START or PassiveTree.effect_text(n) != "", "%s says what it does" % id)
			check(n.kind == PassiveTree.START or Tuning.ETREE_COST.has(n.kind), "%s has a price" % id)
			if n.kind == PassiveTree.KEY:
				keys += 1
				eq(int(n.tier), 3)
				eq(n.rule.effect.kind, "element_burst")
				check(Tuning.ELEMENT_BURSTS.has(n.rule.effect.burst), "%s names a real burst" % el)
				check(SfxSynth.SOUNDS.has("elem_" + String(n.rule.effect.burst)), "the burst has a sound")
				eq(ElementBurst.ELEMENT[n.rule.effect.burst], el, "the burst belongs to its element")
		eq(keys, 1)
		eq(t.nodes.size(), 9)


func test_nodes_cost_shards_and_cores() -> void:
	var p := _p(100000, 3)
	var t := ElementTrees.tree(Enums.Element.FIRE)
	var before := p.shards_banked
	check(t.buy(p, &"a1"), "a small node")
	check(before - p.shards_banked >= 480, "it costs many shards")
	eq(ElementTree.cores(p, Enums.Element.FIRE), 3, "a small node needs no core (step 172)")
	check(t.buy(p, &"n1"), "a notable")
	eq(ElementTree.cores(p, Enums.Element.FIRE), 2, "and a core")
	var q := _p(100000, 0)
	check(t.buy(q, &"a1"), "a small node with no cores")
	eq(t.buy_blocker(q, &"n1"), "needs 1 Fire Aether Core")
	check(not t.buy(q, &"n1"), "no cores, no notable")
	var poor := _p(10, 9)
	eq(t.buy_blocker(poor, &"a1"), "not enough shards")


func test_primary_and_secondary() -> void:
	var p := _p()
	var fire := ElementTrees.tree(Enums.Element.FIRE)
	var water := ElementTrees.tree(Enums.Element.WATER)
	var dark := ElementTrees.tree(Enums.Element.DARK)
	check(fire.buy(p, &"a1"), "the first tree you buy into leads")
	eq(p.element_primary, fire.form_id)
	_buy_all(p, fire)
	eq(fire.owned(p).size(), 8, "the primary goes all the way, keystone too")
	# The secondary: tier 1 only.
	check(water.buy(p, &"n1"), "a secondary's first tier")
	check(water.buy(p, &"a1"), "")
	water.buy(p, &"a2")
	check(not water.is_owned(p, &"a2"), "a secondary stops at its first tier")
	eq(water.buy_blocker(p, &"a2"), "a secondary tree stops at its first tier")
	check(not water.is_owned(p, &"key"), "no keystone in a secondary")
	# A third element is shut.
	eq(dark.buy_blocker(p, &"a1"), "only one primary and one secondary element tree")
	eq(ElementTree.primary(p), fire.form_id)


func test_refund_and_respec_return_cores() -> void:
	var p := _p(500000, 20)
	var t := ElementTrees.tree(Enums.Element.THUNDER)
	_buy_all(p, t)
	var cores_used := t.cores_spent(p)
	eq(cores_used, 1 + 1 + 1 + 2, "three notables and the keystone")
	eq(ElementTree.cores(p, Enums.Element.THUNDER), 20 - cores_used)
	var back := t.refund(p, &"key")
	check(back > 0, "a keystone can be given up")
	eq(ElementTree.cores(p, Enums.Element.THUNDER), 20 - cores_used + 2, "its cores come back in full")
	p.items_held[PassiveTree.RESPEC_ITEM] = 1
	check(t.respec(p) > 0, "a respec stone takes the tree back")
	eq(ElementTree.cores(p, Enums.Element.THUNDER), 20, "every core is back")
	eq(p.element_primary, &"", "nothing is primary once the tree is empty")


func test_giving_up_the_primary_promotes_the_secondary() -> void:
	var p := _p()
	var fire := ElementTrees.tree(Enums.Element.FIRE)
	var water := ElementTrees.tree(Enums.Element.WATER)
	fire.buy(p, &"a1")
	water.buy(p, &"a1")
	eq(ElementTree.primary(p), fire.form_id)
	check(fire.refund(p, &"a1") >= 0, "give the primary up")
	eq(ElementTree.primary(p), water.form_id, "the secondary leads now")


func test_save_round_trip() -> void:
	var p := _p()
	var fire := ElementTrees.tree(Enums.Element.FIRE)
	_buy_all(p, fire)
	ElementTrees.tree(Enums.Element.GROUND).buy(p, &"n1")
	var q := SaveService.from_dict(SaveService.to_dict(p))
	eq(q.element_primary, fire.form_id)
	eq(q.tree_nodes[fire.form_id].keys().size(), 8)
	eq(ElementTree.primary(q), fire.form_id)
	eq(ElementTree.cores(q, Enums.Element.FIRE), ElementTree.cores(p, Enums.Element.FIRE))
	# An old save has no field and no element trees.
	var d := SaveService.to_dict(PlayerProgress.new())
	d.erase("element_primary")
	eq(SaveService.from_dict(d).element_primary, &"")


func test_rules_reach_the_build() -> void:
	var p := _p()
	var fire := ElementTrees.tree(Enums.Element.FIRE)
	_buy_all(p, fire)
	var kinds := PassiveTree.rules(p).map(func(r): return r.get("effect", {}).get("kind", ""))
	check(kinds.has("element_burst"), "the keystone's rule is registered")
	var sb := PassiveTree.stat_pct(p)
	check(sb.get_stat(Enums.Stat.STR) > 0.0, "stat nodes count")


func test_every_burst_sound_renders() -> void:
	for id in ElementBurst.ELEMENT:
		var buf := SfxSynth.render("elem_" + String(id), 0)
		check(buf.size() > 1000, "%s renders" % id)
