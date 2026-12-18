class_name BuildPresets
extends RefCounted
## Step 183 (plan row B15 part 2, GDD 22 "Economy targets"): named builds for the balance bot and tools.
## A preset is data: passive-tree nodes (a keystone arm), ascendancy nodes, a primary element tree, chips on the
## weapon / core / board, a weapon perk, relics in both slots. It is written straight onto the player (no shards,
## no cores, no feats), so a run measures the build, not the road to it. `none` is the old baseline.
##   godot ... tests/smoke_arena.gd -- --spire --build cindrel_crit     (also balance_run.gd, hits_table.gd)
## The bot plays the same way with every preset (melee Longblade, never guards or parries, one Ember Bolt every
## 4 s), so parry / guard / dodge rules are inert for it: a "parry" run reads as the tree's stats and chips only.

const NONE := &"none"
const ARMS := {
	&"cindrel": {"crit": "claw", "guard": "hide", "burn": "ember", "tank": "hide", "spell": "spark"},
	&"pyrefang": {"crit": "fang", "guard": "pelt", "burn": "flame", "tank": "pelt", "spell": "flame"},
	&"magmaul": {"crit": "quake", "guard": "wall", "burn": "slag", "tank": "slag", "spell": "fist"},
}
const KINDS := [&"crit", &"parry", &"burn", &"tank", &"caster"]
## Each build's primary element tree and weapon element chip (the themes: crit = Dark, parry = Thunder, burn = Fire, ...).
const ELEMENT := {&"crit": "dark", &"parry": "thunder", &"burn": "fire", &"tank": "ground", &"caster": "water"}
## One-piece builds for ablation (`cindrel_probe_etree`...): what each part is worth alone in the bot's hands.
const PROBES := [&"probe_etree", &"probe_echip", &"probe_arm", &"probe_chips", &"probe_perk", &"probe_relic2"]

## The preset the current run uses (set from `--build <id>`); &"" or `none` = no build.
static var active: StringName = &""


static func id_of(form: StringName, kind: StringName) -> StringName:
	return StringName("%s_%s" % [form, kind])


static func all_ids() -> Array:
	var out: Array = []
	for f in ARMS:
		for k in KINDS:
			out.append(id_of(f, k))
	return out


static func exists(id: StringName) -> bool:
	if id == NONE or all_ids().has(id):
		return true
	var f := form_of(id)
	var k := StringName(String(kind_of(id)).trim_suffix("_early"))
	return f != &"" and (PROBES.has(k) or KINDS.has(k))


## The form a preset is made for (the arms are that form's).
static func form_of(id: StringName) -> StringName:
	for f in ARMS:
		if String(id).begins_with(String(f) + "_"):
			return f
	return &""


static func kind_of(id: StringName) -> StringName:
	return StringName(String(id).trim_prefix(String(form_of(id)) + "_"))


static func _path(arm: String, upto: int) -> Array:
	var out: Array = []
	for i in upto + 1:
		out.append(StringName("%s%d" % [arm, i]))
	return out


## Everything a preset holds, as plain data: {tree: [ids], asc: [ids], element: [ids], primary, weapon: [chips],
## core: [chips], board: [chips], relic, relic2}; the weapon perk and mastery are picked from the worn weapon family's lists by build kind (`_perk_for`). A chip is [family key, grade] or [&"trigger", grade, id]
## or [&"element", grade, "fire"].
static func data(id: StringName) -> Dictionary:
	var f := form_of(id)
	if f == &"":
		return {}
	var kind := kind_of(id)
	var early := kind.ends_with("_early")
	kind = StringName(String(kind).trim_suffix("_early"))
	if PROBES.has(kind):
		return _probe(f, kind, ARMS[f].crit)
	var arm: String = ARMS[f][kind if ARMS[f].has(kind) else (&"spell" if kind == &"caster" else &"guard")]
	var el: String = ELEMENT[kind]
	# The same size of kit for every build (GDD 22): a full arm, a full primary element tree, 4 weapon chips,
	# 2 + 2 armor chips, all Gamma, one relic in each slot.
	var d := {"tree": _path(arm, 6), "asc": [], "element": ["a1", "b1", "n1", "a2", "b2", "na", "nb", "key"],
		"primary": StringName("el_" + el), "weapon": [[&"element", 2, el]], "core": [], "board": [],
		"relic": &"echo_edge", "relic2": &"bloodtithe"}
	var asc_by_form := {}
	match kind:
		&"crit":
			d.weapon += [[&"trigger", 2, "rend"], [&"trigger", 2, "mark"], [&"keen", 2]]
			d.core = [[&"ward", 2], [&"trigger", 2, "salvage"]]
			d.board = [[&"ward", 2], [&"leech", 2]]
			d.relic2 = &"hunters_lens"
			asc_by_form = {&"pyrefang": ["pb1", "pb2", "pb3"], &"magmaul": ["mb1", "mb2", "mb3"]}
		&"parry":
			d.tree = _path(arm, 5)
			d.weapon += [[&"trigger", 2, "riposte"], [&"power", 2], [&"haste", 2]]
			d.core = [[&"trigger", 2, "bulwark"], [&"ward", 2]]
			d.board = [[&"trigger", 2, "brace"], [&"ward", 2]]
			d.relic2 = &"parry_ember"
			asc_by_form = {&"pyrefang": ["pc1", "pc2", "pc3"], &"magmaul": ["ma1", "ma2", "ma3"]}
		&"burn":
			d.weapon += [[&"trigger", 2, "crit_fire"], [&"power", 2], [&"keen", 2]]
			d.core = [[&"ward", 2], [&"ward", 2]]
			d.board = [[&"ward", 2], [&"resist", 2]]
			asc_by_form = {&"pyrefang": ["pa1", "pa2", "pa3"], &"magmaul": ["mc1", "mc2"]}
		&"tank":
			d.weapon += [[&"power", 2], [&"leech", 2], [&"leech", 2]]
			d.core = [[&"trigger", 2, "aegis"], [&"trigger", 2, "last_stand"]]
			d.board = [[&"ward", 2], [&"trigger", 2, "lifeguard"]]
			d.relic2 = &"warding_knot"
			asc_by_form = {&"pyrefang": ["pc1", "pc2", "pc3"], &"magmaul": ["ma1", "ma2", "ma3"]}
		&"caster":
			d.weapon += [[&"focus", 2], [&"focus", 2], [&"haste", 2]]
			d.core = [[&"focus", 2], [&"trigger", 2, "aether_tap"]]
			d.board = [[&"focus", 2], [&"ward", 2]]
			d.relic2 = &"charge_siphon"
	d.asc = asc_by_form.get(f, [])
	if early:   # what a player has when they walk into the Normal Spire: one notable of an arm, a few Beta chips, no element tree
		d.tree = _path(arm, 2)
		d.asc = []
		d.primary = &""
		d.element = []
		d.relic2 = &""
		d.weapon = d.weapon.slice(1, 3).map(func(c): return [c[0], mini(int(c[1]), 1)] + c.slice(2))
		d.core = d.core.slice(0, 1).map(func(c): return [c[0], mini(int(c[1]), 1)] + c.slice(2))
		d.board = []
	return d


static func _perk_kind(id: StringName) -> StringName:
	var k := StringName(String(kind_of(id)).trim_suffix("_early"))
	return &"crit" if PROBES.has(k) else k


## The perk of a family's list that suits a kind of build (by what its rule does); `keep` when none does.
static func _perk_for(list: Array, kind: StringName, keep: StringName) -> StringName:
	for id in list:
		var r := WeaponPerks.rule(id)
		var trig := str(r.get("trigger", ""))
		var eff: Dictionary = r.get("effect", {})
		var st := int(eff.get("status", 0))
		var hit := false
		match kind:
			&"crit":
				hit = trig in ["crit", "finisher"] or st == Enums.Status.BLEED or st == Enums.Status.EXPOSED
			&"parry":
				hit = trig in ["parry", "guard"]
			&"burn":
				hit = st == Enums.Status.BURN
			&"tank":
				hit = eff.get("kind", "") in ["heal", "barrier"] or st == Enums.Status.FORTIFIED
			&"caster":
				hit = trig in ["spell_hit", "spell_cast"]
		if hit:
			return id
	return keep




static func _probe(f: StringName, kind: StringName, arm: String) -> Dictionary:
	var d := {"tree": [], "asc": [], "element": [], "primary": &"", "weapon": [], "core": [], "board": [],
		"relic": &"echo_edge", "relic2": &"", "perk": false}
	match kind:
		&"probe_etree":
			d.primary = &"el_fire"
			d.element = ["a1", "b1", "n1", "a2", "b2", "na", "nb", "key"]
		&"probe_echip":
			d.weapon = [[&"element", 2, "fire"]]
		&"probe_arm":
			d.tree = _path(arm, 6)
		&"probe_chips":
			d.weapon = [[&"power", 2], [&"keen", 2], [&"haste", 2], [&"leech", 2]]
			d.core = [[&"ward", 2]]
			d.board = [[&"ward", 2]]
		&"probe_perk":
			d.perk = true
		&"probe_relic2":
			d.relic2 = &"bloodtithe"
	return d


static func _chip(c: Array) -> ChipDef:
	match c[0]:
		&"trigger":
			return ChipDef.make(ChipDef.Family.TRIGGER, int(c[1]), Enums.Element.NEUTRAL, StringName(c[2]))
		&"element":
			return ChipDef.make(ChipDef.Family.ELEMENT, int(c[1]), Enums.Element.values()[ChipDef.ELEMENT_KEYS.find(c[2])])
		&"resist":
			return ChipDef.make(ChipDef.Family.RESIST, int(c[1]), Enums.Element.FIRE)
		_:
			return ChipDef.make(ChipDef.FAMILY_KEYS.find(String(c[0])) as ChipDef.Family, int(c[1]))


## Trees, ascendancy and element tree: written onto the progress (no price, no cores, no feats).
static func apply_progress(p: PlayerProgress, id: StringName) -> void:
	var d := data(id)
	if d.is_empty():
		return
	var f := form_of(id)
	var held := {}
	for n in d.tree:
		held[n] = 0
	p.tree_nodes[f] = held
	if not d.asc.is_empty():
		p.ascendancy[f] = (d.asc as Array).map(func(n): return StringName(n))
	if d.primary != &"":
		var el := {}
		for n in d.element:
			el[StringName(n)] = 0
		p.tree_nodes[d.primary] = el
		p.element_primary = d.primary


## Chips, perk, relics on what the player wears now (call after the weapon or armor changed too).
static func apply_gear(player: PlayerController, id: StringName) -> void:
	var d := data(id)
	if d.is_empty() or player.progress == null:
		return
	var eq := player.progress.equipment
	for slot in [[&"weapon", eq.weapon], [&"core", eq.core], [&"board", eq.board]]:
		var g: GearItem = slot[1]
		if g == null:
			continue
		var list: Array = d[slot[0]]
		g.set_chip_slots(maxi(list.size(), g.chip_slots))
		for i in g.chips.size():
			g.chips[i] = null
		var at := 0
		for c in list:
			var chip := _chip(c)
			while at < g.chip_slots and not g.can_socket(chip, at):
				at += 1
			if at < g.chip_slots:
				g.socket(chip, at)
				at += 1
	if eq.weapon != null and d.get("perk", true):
		var fam: String = eq.weapon.weapon.family
		eq.weapon.perk = _perk_for(WeaponPerks.pool(fam), _perk_kind(id), eq.weapon.perk)
		eq.weapon.mastery = [_perk_for(WeaponPerks.mastery(fam), _perk_kind(id), &"")]
	for r in SliceContent.relics():
		if r.id == d.relic and r.active_for(player.weapon):
			player.set_relic(r)
		if r.id == d.relic2:
			player.set_relic2(r)
	if d.relic2 == &"":
		player.set_relic2(null)
	player.recompute_stats()
