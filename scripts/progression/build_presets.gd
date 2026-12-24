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
	&"cindrel": {"crit": "claw", "guard": "hide", "burn": "ember", "tank": "hide", "spell": "spark",
		"storm": "claw", "plague": "ember", "executioner": "claw"},
	&"pyrefang": {"crit": "fang", "guard": "pelt", "burn": "flame", "tank": "pelt", "spell": "flame",
		"storm": "fang", "plague": "flame", "executioner": "fang"},
	&"magmaul": {"crit": "quake", "guard": "wall", "burn": "slag", "tank": "slag", "spell": "fist",
		"storm": "quake", "plague": "slag", "executioner": "quake"},
	&"flarelock": {"crit": "sight", "guard": "point", "burn": "powder", "tank": "point", "spell": "powder",
		"storm": "sight", "plague": "powder", "executioner": "sight"},
	&"ashveil": {"crit": "brand", "guard": "veil", "burn": "brand", "tank": "veil", "spell": "well",
		"storm": "omen", "plague": "brand", "executioner": "omen"},
}
## Step 251 (tree rework T3): an "arm" is now a route through the web: a hub, the path it sends toward a neighbour
## (3 smalls and a notable) and the keystone that path ends at. Six nodes, the keystone last.
const ROUTES := {
	&"cindrel": {
		"claw": ["claw_a", "claw_ember_0", "claw_ember_1", "claw_ember_2", "claw_ember_3", "key_0"],
		"hide": ["ember_b", "ember_spark_0", "ember_spark_1", "ember_spark_2", "ember_spark_3", "key_2"],
		"ember": ["spark_b", "spark_claw_0", "spark_claw_1", "spark_claw_2", "spark_claw_3", "key_1"],
		"spark": ["spark_a", "spark_ember_0", "spark_ember_1", "spark_ember_2", "spark_ember_3", "key_2"]},
	&"pyrefang": {
		"fang": ["fang_a", "fang_flame_0", "fang_flame_1", "fang_flame_2", "fang_flame_3", "key_2"],
		"pelt": ["haste_b", "haste_fang_0", "haste_fang_1", "haste_fang_2", "haste_fang_3", "key_0"],
		"flame": ["flame_a", "flame_haste_0", "flame_haste_1", "flame_haste_2", "flame_haste_3", "key_1"]},
	&"magmaul": {
		"quake": ["quake_b", "quake_fist_0", "quake_fist_1", "quake_fist_2", "quake_fist_3", "key_2"],
		"wall": ["wall_b", "wall_quake_0", "wall_quake_1", "wall_quake_2", "wall_quake_3", "key_1"],
		"slag": ["fist_b", "fist_wall_0", "fist_wall_1", "fist_wall_2", "fist_wall_3", "key_0"],
		"fist": ["fist_a", "fist_quake_0", "fist_quake_1", "fist_quake_2", "fist_quake_3", "key_2"]},
	&"flarelock": {
		"sight": ["sight_a", "sight_powder_0", "sight_powder_1", "sight_powder_2", "sight_powder_3", "key_0"],
		"powder": ["powder_b", "powder_point_0", "powder_point_1", "powder_point_2", "powder_point_3", "key_1"],
		"point": ["point_a", "point_sight_0", "point_sight_1", "point_sight_2", "point_sight_3", "key_2"]},
	&"ashveil": {
		"brand": ["brand_b", "brand_omen_0", "brand_omen_1", "brand_omen_2", "brand_omen_3", "key_0"],
		"omen": ["omen_b", "omen_well_0", "omen_well_1", "omen_well_2", "omen_well_3", "key_1"],
		"well": ["well_b", "well_brand_0", "well_brand_1", "well_brand_2", "well_brand_3", "key_2"],
		"veil": ["brand_b", "brand_well_0", "brand_well_1", "brand_well_2", "brand_well_3", "key_2"]},
}
## Step 519: storm, plague and executioner are built round the armor of docs/PLAN-armor-builds.md (`armor` below).
const KINDS := [&"crit", &"parry", &"burn", &"tank", &"caster", &"storm", &"plague", &"executioner"]
## Each build's primary element tree and weapon element chip (the themes: crit = Dark, parry = Thunder, burn = Fire, ...).
const ELEMENT := {&"crit": "dark", &"parry": "thunder", &"burn": "fire", &"tank": "ground", &"caster": "water",
	&"storm": "thunder", &"plague": "dark", &"executioner": "ground"}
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


## The first `count` nodes of a route (all 6 = through the keystone).
static func _path(form: StringName, arm: String, count: int) -> Array:
	var out: Array = []
	for id in (ROUTES[form][arm] as Array).slice(0, count):
		out.append(StringName(id))
	return out


## Everything a preset holds, as plain data: {tree: [ids], asc: [ids], element: [ids], primary, weapon: [chips],
## core: [chips], board: [chips], relic, relic2}; the weapon perk and mastery are picked from the worn weapon family's lists by build kind (`_perk_for`). A chip is [family key, grade] or [&"trigger", grade, id]
## or [&"element", grade, "fire"].
## `armor` (step 519) = [[family, perk], [family, perk]], core then board: the worn pieces become these ([] = whatever is worn).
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
	var d := {"tree": _path(f, arm, 6), "asc": [], "element": ["a1", "b1", "n1", "a2", "b2", "na", "nb", "key"],
		"primary": StringName("el_" + el), "weapon": [[&"element", 2, el]], "core": [], "board": [],
		"relic": &"echo_edge", "relic2": &"bloodtithe", "armor": []}
	var asc_by_form := {}
	match kind:
		&"crit":
			d.weapon += [[&"trigger", 2, "rend"], [&"trigger", 2, "mark"], [&"keen", 2]]
			d.core = [[&"ward", 2], [&"trigger", 2, "salvage"]]
			d.board = [[&"ward", 2], [&"leech", 2]]
			d.relic2 = &"hunters_lens"
			asc_by_form = {&"pyrefang": ["pb1", "pb2", "pb3"], &"magmaul": ["mb1", "mb2", "mb3"], &"flarelock": ["fa1", "fa2", "fa3"], &"ashveil": ["oa1", "oa2", "oa3"]}
		&"parry":
			d.tree = _path(f, arm, 5)
			d.weapon += [[&"trigger", 2, "riposte"], [&"power", 2], [&"haste", 2]]
			d.core = [[&"trigger", 2, "bulwark"], [&"ward", 2]]
			d.board = [[&"trigger", 2, "brace"], [&"ward", 2]]
			d.relic2 = &"parry_ember"
			asc_by_form = {&"pyrefang": ["pc1", "pc2", "pc3"], &"magmaul": ["ma1", "ma2", "ma3"], &"flarelock": ["fc1", "fc2", "fc3"], &"ashveil": ["oc1", "oc2", "oc3"]}
		&"burn":
			d.weapon += [[&"trigger", 2, "crit_fire"], [&"power", 2], [&"keen", 2]]
			d.core = [[&"ward", 2], [&"ward", 2]]
			d.board = [[&"ward", 2], [&"resist", 2]]
			asc_by_form = {&"pyrefang": ["pa1", "pa2", "pa3"], &"magmaul": ["mc1", "mc2"], &"flarelock": ["fb1", "fb2", "fb3"], &"ashveil": ["ob1", "ob2", "ob3"]}
		&"tank":
			d.weapon += [[&"power", 2], [&"leech", 2], [&"leech", 2]]
			d.core = [[&"trigger", 2, "aegis"], [&"trigger", 2, "last_stand"]]
			d.board = [[&"ward", 2], [&"trigger", 2, "lifeguard"]]
			d.relic2 = &"warding_knot"
			asc_by_form = {&"pyrefang": ["pc1", "pc2", "pc3"], &"magmaul": ["ma1", "ma2", "ma3"], &"flarelock": ["fc1", "fc2", "fc3"], &"ashveil": ["oc1", "oc2", "oc3"]}
		&"caster":
			d.weapon += [[&"focus", 2], [&"focus", 2], [&"haste", 2]]
			d.core = [[&"focus", 2], [&"trigger", 2, "aether_tap"]]
			d.board = [[&"focus", 2], [&"ward", 2]]
			d.relic2 = &"charge_siphon"
			asc_by_form = {&"ashveil": ["oa1", "oa2", "oa3"]}   # the only form with an arm for spells
		&"storm":   # crits that Shock, and crits on the Shocked that arc on
			d.weapon += [[&"trigger", 2, "crit_thunder"], [&"keen", 2], [&"keen", 2]]
			d.core = [[&"ward", 2], [&"trigger", 2, "salvage"]]
			d.board = [[&"ward", 2], [&"leech", 2]]
			d.relic2 = &"hunters_lens"
			d.armor = [["Storm Harness", &"live_wire"], ["Scout Board", &"hit_and_run"]]
			asc_by_form = {&"pyrefang": ["pb1", "pb2", "pb3"], &"magmaul": ["mb1", "mb2", "mb3"], &"flarelock": ["fa1", "fa2", "fa3"], &"ashveil": ["oa1", "oa2", "oa3"]}
		&"plague":   # Poison that lasts and spreads
			d.weapon += [[&"trigger", 2, "crit_dark"], [&"power", 2], [&"keen", 2]]
			d.core = [[&"ward", 2], [&"trigger", 2, "salvage"]]
			d.board = [[&"ward", 2], [&"leech", 2]]
			d.armor = [["Gloam Shroud", &"contagion"], ["Catalyst Board", &"residue"]]
			asc_by_form = {&"pyrefang": ["pa1", "pa2", "pa3"], &"magmaul": ["mc1", "mc2"], &"flarelock": ["fb1", "fb2", "fb3"], &"ashveil": ["ob1", "ob2", "ob3"]}
		&"executioner":   # charged blows, paid for in blood
			d.weapon += [[&"trigger", 2, "crush"], [&"power", 2], [&"leech", 2]]
			d.core = [[&"ward", 2], [&"trigger", 2, "last_stand"]]
			d.board = [[&"ward", 2], [&"leech", 2]]
			d.armor = [["Bloodrust Cage", &"blood_price"], ["Siege Board", &"breaker"]]
			asc_by_form = {&"pyrefang": ["pb1", "pb2", "pb3"], &"magmaul": ["mb1", "mb2", "mb3"], &"flarelock": ["fa1", "fa2", "fa3"], &"ashveil": ["oa1", "oa2", "oa3"]}
	d.asc = asc_by_form.get(f, [])
	if f == &"ashveil":
		d.relic = &"kindled_rim"
	if early:   # what a player has when they walk into the Normal Spire: one notable of an arm, a few Beta chips, no element tree
		d.tree = _path(f, arm, 3)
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
			&"crit", &"storm":
				hit = trig in ["crit", "finisher"] or st == Enums.Status.BLEED or st == Enums.Status.EXPOSED
			&"parry":
				hit = trig in ["parry", "guard"]
			&"burn":
				hit = st == Enums.Status.BURN
			&"tank":
				hit = eff.get("kind", "") in ["heal", "barrier"] or st == Enums.Status.FORTIFIED
			&"plague":
				hit = st == Enums.Status.POISON
			&"executioner":
				hit = trig == "charged"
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
			d.tree = _path(f, arm, 6)
		&"probe_chips":
			d.weapon = [[&"power", 2], [&"keen", 2], [&"haste", 2], [&"leech", 2]]
			d.core = [[&"ward", 2]]
			d.board = [[&"ward", 2]]
		&"probe_perk":
			d.perk = true
		&"probe_relic2":
			d.relic2 = &"bloodtithe"
	return d


## Swaps the worn core or board for one of `family` with `perk`, at the same grade, rarity, affixes and masterwork.
static func wear(p: PlayerProgress, family: String, perk: StringName) -> void:
	var def := SliceContent.armor(family)
	var old: GearItem = p.equipment.core if def.slot == ArmorDef.Slot.CORE else p.equipment.board
	var g := GearItem.of_armor(SliceContent.armor(family, old.armor.grade if old != null else Enums.Grade.ALPHA),
		old.rarity if old != null else Enums.Rarity.RARE)
	g.perk = perk
	if old != null:
		g.stat_roll = old.stat_roll
		g.masterwork = old.masterwork
		g.affixes = old.affixes.duplicate(true)
		g.set_chip_slots(old.chip_slots)
		g.chips = old.chips.duplicate()
	p.inventory.add_gear(g)
	p.equipment.equip(g, p)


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


## Ashveil fights with a staff: one at the grade and rarity of what was in hand, with the tech to hold it (step 542).
static func _hand_staff(player: PlayerController) -> void:
	var p := player.progress
	var old := p.equipment.weapon
	var g := GearItem.of_weapon(SliceContent.weapon("Staff", old.weapon.grade), old.rarity)
	p.tech.values[Enums.WeaponType.CAST] = maxf(p.tech.get_tech(Enums.WeaponType.CAST), p.tech.get_tech(old.weapon.type))
	p.inventory.add_gear(g)
	player.equip_weapon(g)


## Chips, perk, relics on what the player wears now (call after the weapon or armor changed too).
static func apply_gear(player: PlayerController, id: StringName) -> void:
	var d := data(id)
	if d.is_empty() or player.progress == null:
		return
	var eq := player.progress.equipment
	if form_of(id) == &"ashveil" and eq.weapon != null and eq.weapon.weapon.type != Enums.WeaponType.CAST:
		_hand_staff(player)
	for a in d.get("armor", []):
		wear(player.progress, a[0], a[1])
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
