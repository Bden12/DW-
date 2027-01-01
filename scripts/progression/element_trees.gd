class_name ElementTrees
extends RefCounted
## Step 167 (Builds B14, GDD 22 Element trees): the content of the five element trees. All five share one
## shape (ElementTree; `PassiveTrees.for_form` hands out `el_<element>` ids here):
##
##   start ─ a1 ─ a2 ─ NA ─┐        tier 1: a1, b1 and the N1 notable (a secondary tree stops here)
##         ─ b1 ─ b2 ─ NB ─┴─ KEY   tier 2: a2, b2, NA, NB     tier 3: the keystone, the spectacle
##         ─ N1
##
## N1 sets up the element's status, NA and NB are build-defining notables, the KEY is a burst (ElementBurst)
## with its own VFX and sound. Step 701: the positions are a road that climbs, start at the foot, keystone at the head (`TreeMap` fits them). Each element's flavour is in the table below; the numbers are Tuning's.

const S := Enums.Stat
const E := Enums.Element
const ORDER := [E.FIRE, E.WATER, E.THUNDER, E.DARK, E.GROUND]
const NAMES := {E.FIRE: "Fire", E.WATER: "Water", E.THUNDER: "Thunder", E.DARK: "Dark", E.GROUND: "Ground"}
## Each tree's own colour (also shown as the element word, never colour alone).
const COLOR := {E.FIRE: Color(1.0, 0.55, 0.2), E.WATER: Color(0.45, 0.8, 1.0), E.THUNDER: Color(1.0, 0.95, 0.4),
	E.DARK: Color(0.7, 0.45, 0.95), E.GROUND: Color(0.8, 0.65, 0.4)}


static func for_form(id: StringName) -> ElementTree:
	for el in ORDER:
		if ElementTree.form_of(el) == id:
			return tree(el)
	return null


static func tree(el: Enums.Element) -> ElementTree:
	var d: Dictionary = _DEFS[el]
	var P := PassiveTree
	var n1: Dictionary = d.n1
	var na: Dictionary = d.na
	var nb: Dictionary = d.nb
	var key: Dictionary = d.key
	return ElementTree.make_element(el, d.title, [
		P.node(&"start", d.start, P.START, Vector2(0, 0), [&"a1", &"b1", &"n1"], "Where the %s tree begins." % NAMES[el]),
		P.node(&"a1", d.a1[0], P.SMALL, Vector2(-0.32, -0.21), [&"a2"], "", d.a1[1]),
		P.node(&"b1", d.b1[0], P.SMALL, Vector2(0.32, -0.21), [&"b2"], "", d.b1[1]),
		P.node(&"n1", n1.name, P.NOTABLE, Vector2(0, -0.29), [], n1.text, {}, n1.rule),
		P.node(&"a2", d.a2[0], P.SMALL, Vector2(-0.52, -0.53), [&"na"], "", d.a2[1]),
		P.node(&"b2", d.b2[0], P.SMALL, Vector2(0.52, -0.53), [&"nb"], "", d.b2[1]),
		P.node(&"na", na.name, P.NOTABLE, Vector2(-0.40, -0.80), [&"key"], na.text, {}, na.rule),
		P.node(&"nb", nb.name, P.NOTABLE, Vector2(0.40, -0.80), [&"key"], nb.text, {}, nb.rule),
		P.node(&"key", key.name, P.KEY, Vector2(0, -1.0), [], key.text, {}, key.rule),
	]).with_tiers({&"a1": 1, &"b1": 1, &"n1": 1, &"a2": 2, &"b2": 2, &"na": 2, &"nb": 2, &"key": 3})


const _DEFS := {
	E.FIRE: {
		"title": "Fire: the Ember Road", "start": "Banked embers",
		"a1": ["Hot grip", {S.STR: 0.05}], "b1": ["Kindled spirit", {S.SPI: 0.05}],
		"a2": ["Forge hands", {S.STR: 0.06}], "b2": ["Cinder lungs", {S.SPI: 0.06, S.MP: 0.04}],
		"n1": {"name": "Scorch", "text": "Half of your hits set the enemy Burning.",
			"rule": {"trigger": &"hit", "chance": 0.5, "effect": {"kind": "apply_status", "status": Enums.Status.BURN}}},
		"na": {"name": "Fuel on the fire", "text": "Hits on a Burning enemy often make your next blows hit 15% harder for 2.5 s.",
			"rule": {"trigger": &"hit", "chance": 0.3, "conds": [{"k": "enemy_has", "status": Enums.Status.BURN}],
				"effect": {"kind": "damage_buff", "v": 0.15, "secs": 2.5}}},
		"nb": {"name": "Ash feast", "text": "Kills restore 5% of your MP.",
			"rule": {"trigger": &"kill", "effect": {"kind": "mp", "v": 0.05}}},
		"key": {"name": "Pyre Heart", "text": "Hits on a Burning enemy build its heat; at 4 it DETONATES in a pillar of fire, hurting everything near and setting it Burning.",
			"rule": {"trigger": &"hit", "conds": [{"k": "enemy_has", "status": Enums.Status.BURN}],
				"effect": {"kind": "element_burst", "burst": &"pyre"}}},
	},
	E.WATER: {
		"title": "Water: the Tidal Road", "start": "Still pool",
		"a1": ["Deep reserves", {S.MP: 0.06}], "b1": ["Clear mind", {S.WIS: 0.05}],
		"a2": ["Cold current", {S.WIS: 0.06}], "b2": ["Salt hide", {S.DEF: 0.06, S.HP: 0.04}],
		"n1": {"name": "Cold snap", "text": "Half of your hits Chill the enemy.",
			"rule": {"trigger": &"hit", "chance": 0.5, "effect": {"kind": "apply_status", "status": Enums.Status.CHILL}}},
		"na": {"name": "Undertow", "text": "A fifth of the hits you take raise a barrier worth 5% of max HP.",
			"rule": {"trigger": &"taken", "chance": 0.2, "effect": {"kind": "barrier", "v": 0.05}}},
		"nb": {"name": "Ebb and flow", "text": "Casting a spell restores 3% of your MP.",
			"rule": {"trigger": &"spell_cast", "effect": {"kind": "mp", "v": 0.03}}},
		"key": {"name": "Tidal Surge", "text": "Every 6th hit calls a TIDAL WAVE: it washes over everything near, Chills it and heals you.",
			"rule": {"trigger": &"hit", "every": 6, "effect": {"kind": "element_burst", "burst": &"tide"}}},
	},
	E.THUNDER: {
		"title": "Thunder: the Storm Road", "start": "Static knot",
		"a1": ["Quick hands", {S.SPD: 0.05}], "b1": ["Sharp eyes", {S.STR: 0.04, S.SPD: 0.03}],
		"a2": ["Charged limbs", {S.SPD: 0.06}], "b2": ["Arc nerves", {S.SPI: 0.06}],
		"n1": {"name": "Static", "text": "Half of your hits Shock the enemy.",
			"rule": {"trigger": &"hit", "chance": 0.5, "effect": {"kind": "apply_status", "status": Enums.Status.SHOCK}}},
		"na": {"name": "Live wire", "text": "Crits make your next blows hit 20% harder for 2 s.",
			"rule": {"trigger": &"crit", "effect": {"kind": "damage_buff", "v": 0.2, "secs": 2.0}}},
		"nb": {"name": "Quicksilver", "text": "Dodging makes you Hastened for 3 s.",
			"rule": {"trigger": &"dodge", "effect": {"kind": "buff_self", "status": Enums.Status.HASTENED, "secs": 3.0}}},
		"key": {"name": "Stormcall", "text": "A third of your crits call LIGHTNING from the sky onto the enemy, and it forks to three more.",
			"rule": {"trigger": &"crit", "chance": 0.35, "effect": {"kind": "element_burst", "burst": &"storm"}}},
	},
	E.DARK: {
		"title": "Dark: the Gloam Road", "start": "Last light",
		"a1": ["Night blood", {S.HP: 0.05}], "b1": ["Shade step", {S.SPD: 0.04, S.DEF: 0.03}],
		"a2": ["Hollow strength", {S.STR: 0.06}], "b2": ["Dusk mind", {S.WIS: 0.06}],
		"n1": {"name": "Gloom", "text": "Half of your hits Poison the enemy.",
			"rule": {"trigger": &"hit", "chance": 0.5, "effect": {"kind": "apply_status", "status": Enums.Status.POISON}}},
		"na": {"name": "Dusk shell", "text": "Kills raise a barrier worth 4% of your max HP.",
			"rule": {"trigger": &"kill", "effect": {"kind": "barrier", "v": 0.04}}},
		"nb": {"name": "Shroud", "text": "A quarter of the hits you take raise a barrier worth 6% of max HP.",
			"rule": {"trigger": &"taken", "chance": 0.25, "effect": {"kind": "barrier", "v": 0.06}}},
		"key": {"name": "Void Maw", "text": "Half of your kills tear open a VOID MAW that gnaws everything near, Weakens it and feeds you.",
			"rule": {"trigger": &"kill", "chance": 0.5, "effect": {"kind": "element_burst", "burst": &"maw"}}},
	},
	E.GROUND: {
		"title": "Ground: the Stone Road", "start": "Bedrock",
		"a1": ["Thick hide", {S.DEF: 0.06}], "b1": ["Stout heart", {S.HP: 0.06}],
		"a2": ["Anvil arms", {S.STR: 0.05, S.DEF: 0.03}], "b2": ["Deep roots", {S.HP: 0.06, S.DEF: 0.04}],
		"n1": {"name": "Tremor", "text": "Half of your hits Weaken the enemy.",
			"rule": {"trigger": &"hit", "chance": 0.5, "effect": {"kind": "apply_status", "status": Enums.Status.WEAKEN}}},
		"na": {"name": "Bedrock stance", "text": "Guarding raises a barrier worth 6% of max HP.",
			"rule": {"trigger": &"guard", "effect": {"kind": "barrier", "v": 0.06}}},
		"nb": {"name": "Heavy hands", "text": "Charged blows make your next blows hit 25% harder for 4 s.",
			"rule": {"trigger": &"charged", "effect": {"kind": "damage_buff", "v": 0.25, "secs": 4.0}}},
		"key": {"name": "Quake", "text": "Finishers SLAM the ground: a shockwave that hurts and staggers everything near.",
			"rule": {"trigger": &"finisher", "effect": {"kind": "element_burst", "burst": &"quake"}}},
	},
}
