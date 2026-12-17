class_name PassiveTrees
extends RefCounted
## Step 158 (Builds B6): the trees themselves. Only a small TEST tree for Cindrel is here, enough to
## prove the framework (stat nodes, notables, keystones, paths, the ring); B7 writes the real content for
## Cindrel, Pyrefang and Magmaul. Node prices are Tuning.TREE_COST, provisional until B15.

const P := preload("res://scripts/progression/passive_tree.gd")
const S := Enums.Stat


static func for_form(id: StringName) -> PassiveTree:
	if ElementTree.is_element_form(id):   # step 167 (B14): the five element trees
		return ElementTrees.for_form(id)
	match id:
		&"cindrel": return _cindrel()
	return null


## The forms whose trees you can buy into: the current form and every earlier one (GDD 22).
static func lineage(form_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = [form_id]
	var cur := form_id
	var guard := 0
	while guard < 8:
		guard += 1
		var prev := &""
		for e in SliceContent.evolutions():
			if e.to_form == cur:
				prev = e.from_form
		if prev == &"":
			break
		out.append(prev)
		cur = prev
	out.reverse()
	return out


## The trees to show at camp, oldest form first (forms without content yet are left out).
static func trees_for(p: PlayerProgress) -> Array:
	var out: Array = []
	for f in lineage(p.form_id):
		var t := for_form(f)
		if t != null:
			out.append(t)
	return out


static func _cindrel() -> PassiveTree:
	return P.make(&"cindrel", "Cindrel's embers (test tree)", Tuning.TREE_RING_SPEND, [
		P.node(&"start", "Banked coals", P.START, Vector2(0, 0), [&"hp1", &"str1", &"def1"], "Where the tree begins."),
		# Ember branch (up): health, and a heal on kills.
		P.node(&"hp1", "Warm blood", P.SMALL, Vector2(0, -0.35), [&"hp2"], "", {S.HP: 0.04}),
		P.node(&"hp2", "Deep coals", P.SMALL, Vector2(0, -0.6), [&"fire_heal"], "", {S.HP: 0.05}),
		P.node(&"fire_heal", "Cinder feast", P.NOTABLE, Vector2(0, -0.8), [&"key_heart"],
			"Kills heal 3% of max HP.", {}, {"trigger": BuildEvents.KILL, "effect": {"kind": "heal", "v": 0.03}}),
		P.node(&"key_heart", "Cinder Heart", P.KEY, Vector2(0, -1.0), [],
			"A quarter of the hits you take raise a barrier worth 5% of max HP.", {},
			{"trigger": BuildEvents.TAKEN, "chance": 0.25, "effect": {"kind": "barrier", "v": 0.05}}),
		# Claw branch (right): strength, and Exposed on crits.
		P.node(&"str1", "Hot grip", P.SMALL, Vector2(0.35, 0.1), [&"str2"], "", {S.STR: 0.04}),
		P.node(&"str2", "Forged hand", P.SMALL, Vector2(0.6, 0.15), [&"claw_mark"], "", {S.STR: 0.05}),
		P.node(&"claw_mark", "Searing mark", P.NOTABLE, Vector2(0.8, 0.2), [&"key_fang"],
			"Half of your crits apply Exposed.", {},
			{"trigger": BuildEvents.CRIT, "chance": 0.5, "effect": {"kind": "apply_status", "status": Enums.Status.EXPOSED}}),
		P.node(&"key_fang", "Kindled Fang", P.KEY, Vector2(0.96, 0.24), [],
			"Crits make your next blows hit 20% harder for 4 s.", {},
			{"trigger": BuildEvents.CRIT, "effect": {"kind": "damage_buff", "v": 0.2, "secs": 4.0}}),
		# Hide branch (left): defence.
		P.node(&"def1", "Cooled plates", P.SMALL, Vector2(-0.35, 0.1), [&"def2"], "", {S.DEF: 0.05}),
		P.node(&"def2", "Slag hide", P.SMALL, Vector2(-0.6, 0.15), [], "", {S.DEF: 0.06, S.SPI: 0.04}),
	])
