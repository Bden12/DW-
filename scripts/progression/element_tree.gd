class_name ElementTree
extends PassiveTree
## Step 167 (Builds B14, GDD 22 Element trees): a passive tree (same node data, climbing shard price, refund and
## save as PassiveTree: owned nodes live in `PlayerProgress.tree_nodes` under the id `el_<element>`) whose nodes
## also cost Aether Cores of the element. Differences:
##  - a node has a `tier` (1 inner, 2 middle, 3 the keystone) and a core price by kind (Tuning.ETREE_CORES);
##  - one PRIMARY element tree (`PlayerProgress.element_primary`) goes all the way; one SECONDARY stops at
##    tier Tuning.ETREE_SECONDARY_TIER; a third element's tree stays shut;
##  - a refund gives back the cores in full (they are rare) and the shards at TREE_REFUND; a respec stone
##    refunds everything.

const FORM_PREFIX := "el_"

var element: Enums.Element = Enums.Element.FIRE


static func make_element(p_element: Enums.Element, p_name: String, list: Array) -> ElementTree:
	var t := ElementTree.new()
	t.element = p_element
	t.form_id = form_of(p_element)
	t.display_name = p_name
	t.ring_spend = Tuning.ETREE_RING_SPEND
	for n in list:
		n["id"] = StringName(n.id)
		n["links"] = (n.get("links", []) as Array).map(func(l): return StringName(l))
		n["pct"] = n.get("pct", {})
		n["rule"] = n.get("rule", {})
		n["tier"] = int(n.get("tier", 1))
		t.nodes[n.id] = n
		if n.kind == START:
			t.start_id = n.id
	for id in t.nodes:
		t._adj[id] = []
	for id in t.nodes:
		for l in t.nodes[id].links:
			if t.nodes.has(l):
				t._adj[id].append(l)
				t._adj[l].append(id)
	return t


## Sets each node's tier from a table (id -> 1..3).
func with_tiers(tiers: Dictionary) -> ElementTree:
	for id in tiers:
		nodes[id]["tier"] = int(tiers[id])
	return self


static func form_of(el: Enums.Element) -> StringName:
	return StringName(FORM_PREFIX + String(Enums.Element.keys()[el]).to_lower())


static func is_element_form(id: StringName) -> bool:
	return String(id).begins_with(FORM_PREFIX)


# --- Cores ------------------------------------------------------------------------------------

func core_id() -> StringName:
	return Distortion.core_id(element)


func core_cost(id: StringName) -> int:
	return int(Tuning.ETREE_CORES.get(nodes[id].kind, 0))


static func cores(p: PlayerProgress, el: Enums.Element) -> int:
	return int(p.inventory.materials.get(Distortion.core_id(el), 0))


func cores_spent(p: PlayerProgress) -> int:
	var c := 0
	for id in owned(p):
		if nodes.has(id):
			c += core_cost(id)
	return c


## The shard price: the element table's base, climbing like the passive trees.
func cost(p: PlayerProgress, id: StringName) -> int:
	var base: float = Tuning.ETREE_COST[nodes[id].kind]
	return maxi(5, roundi(base * (1.0 + Tuning.TREE_CLIMB * owned(p).size()) / 5.0) * 5)


# --- Primary and secondary ------------------------------------------------------------------

## The element trees that hold nodes, as form ids.
static func held_forms(p: PlayerProgress) -> Array:
	var out: Array = []
	for form in p.tree_nodes:
		if is_element_form(form) and not p.tree_nodes[form].is_empty():
			out.append(form)
	return out


## The primary tree's form id, or &"" when there isn't one.
static func primary(p: PlayerProgress) -> StringName:
	var forms := held_forms(p)
	if p.element_primary != &"" and forms.has(p.element_primary):
		return p.element_primary
	return forms[0] if forms.size() == 1 else &""


## "primary" / "secondary" / "" for what this tree would be if you bought into it now.
func role(p: PlayerProgress) -> String:
	var prim := primary(p)
	return "secondary" if prim != &"" and prim != form_id else "primary"


func needs_ordeal() -> bool:
	return false

func buy_blocker(p: PlayerProgress, id: StringName) -> String:
	if not nodes.has(id):
		return "no such node"
	var why := super.buy_blocker(p, id)
	if why != "" and why != "not enough shards":
		return why
	if role(p) == "secondary":
		var prim := primary(p)
		var third := held_forms(p).filter(func(f): return f != form_id and f != prim)
		if not third.is_empty():
			return "only one primary and one secondary element tree"
		if int(nodes[id].tier) > Tuning.ETREE_SECONDARY_TIER:
			return "a secondary tree stops at its first tier"
	if why != "":
		return why
	if cores(p, element) < core_cost(id):
		return "needs %d %s" % [core_cost(id), Distortion.core_name(element)]
	return ""


func buy(p: PlayerProgress, id: StringName) -> bool:
	if buy_blocker(p, id) != "":
		return false
	var lead := primary(p) == &""   # nothing held yet: the first tree you buy into leads
	if not super.buy(p, id):
		return false
	p.inventory.materials[core_id()] = cores(p, element) - core_cost(id)
	if lead:
		p.element_primary = form_id
	return true


func refund(p: PlayerProgress, id: StringName) -> int:
	if refund_blocker(p, id) != "":
		return -1
	var back := super.refund(p, id)
	if back >= 0:
		p.inventory.materials[core_id()] = cores(p, element) + core_cost(id)
		_after_empty(p)
	return back


func respec(p: PlayerProgress) -> int:
	if respec_blocker(p) != "":
		return -1
	var back_cores := cores_spent(p)
	var back := super.respec(p)
	if back >= 0:
		p.inventory.materials[core_id()] = cores(p, element) + back_cores
		_after_empty(p)
	return back


func _after_empty(p: PlayerProgress) -> void:
	if owned(p).is_empty() and p.element_primary == form_id:
		p.element_primary = &""
		var rest := held_forms(p)
		if rest.size() == 1:
			p.element_primary = rest[0]   # the other tree is all you have left: it leads
