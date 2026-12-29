class_name BuildStages
extends RefCounted
## Step 369 (GDD 22 "Build progression"): what a player's build looks like as they ENTER each stage of the game, as
## data, in three tiers: `thin` (plays on, never builds), `expected` (uses what a normal clear pays for) and `strong`
## (hunts upgrades). Enemy numbers are tuned against these rows, not against one save. Tools only: the game never
## reads it. `tools/power_table.gd` prints the grid; the region entry fixtures are written from `expected`.
##
## Where the numbers come from: levels are the measured arrivals (GDD 09: steps 9-343); grades are what
## LootRoller.grade_for drops one stage earlier, within the mode's top grade; shard budgets are about 75% of the
## income up to there (measured in step 573, GDD 22 "Shard pass"; 400,000 = the form's whole tree), spent through the real tree prices. `est` marks rows nobody has
## played or measured yet: replace them with real saves. Tech is anchored on the owner's Normal playthrough: about 530 in
## the main weapon at the Sovereign's fall, which the faster gain of steps 373-374 and 487 makes about 810 (Hard's expected row). Very Hard
## and Nightmare carry that on along the tech curve: Delta (800) opens near the end of the Skyreach, Epsilon (1,300) late
## in Very Hard.

const TIERS := [&"thin", &"expected", &"strong"]

## key, region (whose floor and kinds are met), mode, level, form line, est.
const STAGES := [
	{"key": &"spire", "name": "Spire", "region": "saltmere", "mode": 0, "level": 5, "evolved": false, "est": false},
	{"key": &"gloamfen", "name": "Gloamfen", "region": "gloamfen", "mode": 0, "level": 13, "evolved": false, "est": false},
	{"key": &"aetherworks", "name": "Aetherworks", "region": "aetherworks", "mode": 0, "level": 41, "evolved": true, "est": false},
	{"key": &"skyreach", "name": "Skyreach", "region": "skyreach", "mode": 0, "level": 51, "evolved": true, "est": false},
	{"key": &"hard", "name": "Hard start", "region": "saltmere", "mode": 1, "level": 58, "evolved": true, "est": true},
	{"key": &"very_hard", "name": "Very Hard start", "region": "saltmere", "mode": 2, "level": 85, "evolved": true, "est": true},
	{"key": &"nightmare", "name": "Nightmare start", "region": "saltmere", "mode": 3, "level": 99, "evolved": true, "est": true},
]

## One kit per stage and tier: grade (weapon, armor), rarity (sets chip slots, affixes, stat roll), tech in the weapon's
## type, chips (-1 = none, else their grade), shards spent on the form trees, etree = nodes of the primary element tree
## (cores come from Distorted runs, so Hard and later), asc = ascendancy nodes, mw = masterwork, prime (-1 = not Prime),
## perk = the weapon's perk suits the build.
const KITS := {
	&"spire": {
		&"thin": {"grade": 0, "rarity": 0, "tech": 40, "chips": -1, "shards": 0, "etree": 0, "asc": 0, "mw": 0, "prime": -1, "perk": false},
		&"expected": {"grade": 0, "rarity": 1, "tech": 80, "chips": 0, "shards": 1600, "etree": 0, "asc": 0, "mw": 0, "prime": -1, "perk": false},
		&"strong": {"grade": 0, "rarity": 2, "tech": 120, "chips": 0, "shards": 2800, "etree": 0, "asc": 0, "mw": 1, "prime": -1, "perk": true}},
	&"gloamfen": {
		&"thin": {"grade": 0, "rarity": 1, "tech": 150, "chips": -1, "shards": 0, "etree": 0, "asc": 0, "mw": 0, "prime": -1, "perk": false},
		&"expected": {"grade": 1, "rarity": 1, "tech": 160, "chips": 0, "shards": 11000, "etree": 0, "asc": 0, "mw": 1, "prime": -1, "perk": true},
		&"strong": {"grade": 1, "rarity": 2, "tech": 220, "chips": 1, "shards": 14000, "etree": 0, "asc": 0, "mw": 3, "prime": 1, "perk": true}},
	&"aetherworks": {
		&"thin": {"grade": 1, "rarity": 1, "tech": 350, "chips": 0, "shards": 11000, "etree": 0, "asc": 0, "mw": 0, "prime": -1, "perk": false},
		&"expected": {"grade": 2, "rarity": 1, "tech": 420, "chips": 0, "shards": 36000, "etree": 0, "asc": 0, "mw": 2, "prime": -1, "perk": true},
		&"strong": {"grade": 2, "rarity": 2, "tech": 460, "chips": 1, "shards": 55000, "etree": 0, "asc": 1, "mw": 4, "prime": 3, "perk": true}},
	&"skyreach": {
		&"thin": {"grade": 2, "rarity": 1, "tech": 430, "chips": 0, "shards": 36000, "etree": 0, "asc": 0, "mw": 0, "prime": -1, "perk": false},
		&"expected": {"grade": 2, "rarity": 2, "tech": 480, "chips": 1, "shards": 109000, "etree": 0, "asc": 1, "mw": 3, "prime": 1, "perk": true},
		&"strong": {"grade": 2, "rarity": 3, "tech": 530, "chips": 2, "shards": 150000, "etree": 0, "asc": 2, "mw": 5, "prime": 6, "perk": true}},
	&"hard": {
		&"thin": {"grade": 2, "rarity": 1, "tech": 650, "chips": 0, "shards": 109000, "etree": 0, "asc": 0, "mw": 0, "prime": -1, "perk": false},
		&"expected": {"grade": 2, "rarity": 2, "tech": 810, "chips": 1, "shards": 199000, "etree": 0, "asc": 2, "mw": 5, "prime": 3, "perk": true},
		&"strong": {"grade": 2, "rarity": 3, "tech": 840, "chips": 2, "shards": 280000, "etree": 0, "asc": 3, "mw": 8, "prime": 10, "perk": true}},
	&"very_hard": {
		&"thin": {"grade": 2, "rarity": 1, "tech": 930, "chips": 1, "shards": 199000, "etree": 0, "asc": 2, "mw": 0, "prime": -1, "perk": false},
		&"expected": {"grade": 3, "rarity": 2, "tech": 1120, "chips": 2, "shards": 400000, "etree": 5, "asc": 3, "mw": 5, "prime": 6, "perk": true},
		&"strong": {"grade": 3, "rarity": 3, "tech": 1240, "chips": 2, "shards": 400000, "etree": 8, "asc": 3, "mw": 10, "prime": 10, "perk": true}},
	&"nightmare": {
		&"thin": {"grade": 3, "rarity": 1, "tech": 1180, "chips": 2, "shards": 400000, "etree": 0, "asc": 3, "mw": 0, "prime": -1, "perk": false},
		&"expected": {"grade": 3, "rarity": 2, "tech": 1430, "chips": 2, "shards": 400000, "etree": 8, "asc": 3, "mw": 5, "prime": 6, "perk": true},
		&"strong": {"grade": 4, "rarity": 4, "tech": 1630, "chips": 2, "shards": 400000, "etree": 8, "asc": 3, "mw": 10, "prime": 10, "perk": true}},
}

## The weapon each evolved form carries (one of its specialty weapons), and the bonus affixes a piece gets, best first.
const WEAPON := {&"cindrel": "Longblade", &"pyrefang": "Longblade", &"magmaul": "Double-Head Axe", &"flarelock": "Handcannon", &"ashveil": "Staff"}
static var arm_instead := ""   # gun_table.gd: the form tree is bought along this ROUTES arm
static var weapon_instead := ""   # power_table.gd's weapon=<family>: every kit holds this one
static var relic_instead := &""   # its relic=<id> (step 536): worn if it fits the weapon; "none" = an empty slot. Otherwise the first one owned
static var without: PackedStringArray = []   # its without=tree,asc,pillar (step 539): the kit leaves these out, to see what each is worth
static var prime_pick := -1       # its pick=1: a Prime's second options
const AFFIXES := {
	&"weapon": [["pct", Enums.Stat.STR], ["crit", 0], ["pct", Enums.Stat.SPD]],
	&"core": [["pct", Enums.Stat.DEF], ["pct", Enums.Stat.HP], ["pct", Enums.Stat.STR]],
	&"board": [["pct", Enums.Stat.HP], ["pct", Enums.Stat.SPD], ["pct", Enums.Stat.DEF]],
}


static func stage(key: StringName) -> Dictionary:
	for s in STAGES:
		if s.key == key:
			return s
	return {}


## The form that enters a stage: `line` (pyrefang or magmaul) once evolved, Cindrel before.
static func form_at(key: StringName, line: StringName = &"pyrefang") -> StringName:
	return line if stage(key).evolved else &"cindrel"


## The player of one cell: `line` = the form they evolve into, `kind` = a BuildPresets kind (crit, burn, tank, ...).
static func make(key: StringName, tier: StringName, line: StringName = &"pyrefang", kind: StringName = &"crit") -> PlayerProgress:
	var s := stage(key)
	var p := PlayerProgress.new()
	p.level = s.level
	p.mode = s.mode
	equip_kit(p, KITS[key][tier], form_at(key, line), kind, s.key != &"spire")
	return p


## Writes a kit onto `p`: form, tech, trees bought at their real prices, gear, chips, perk, relics.
static func equip_kit(p: PlayerProgress, k: Dictionary, form: StringName, kind: StringName, leviathan: bool) -> void:
	p.form_id = &"cindrel"
	Ordeals.win(p, &"saltmere", false)   # step 571: the kits' keystones are won before they are bought
	var fam: String = weapon_instead if weapon_instead != "" else WEAPON[form]
	var wdef := SliceContent.weapon(fam, k.grade)
	p.tech.values[wdef.type] = float(k.tech)
	if leviathan and Goals.value(p, Goals.find(&"leviathan")) < 1:
		p.add_kill(Goals.find(&"leviathan").key)   # opens relic slot 2
	# Shards go into the Cindrel tree until it evolves (the Gloamfen row's budget), the rest into the form's own.
	var first: int = k.shards if form == &"cindrel" else mini(k.shards, KITS[&"gloamfen"][&"expected"].shards)
	_buy_tree(p, &"cindrel", kind, first)
	p.form_id = form
	if form != &"cindrel" and not "tree" in without:
		_buy_tree(p, form, kind, k.shards - first)
	var d := BuildPresets.data(BuildPresets.id_of(form, kind))
	for id in without:   # or single nodes of that tree
		(p.tree_nodes.get(form, {}) as Dictionary).erase(StringName(id))
	if OS.has_environment("SHOW_TREE"):
		print("tree: ", p.tree_nodes.get(form, {}).keys())
	if "pillar" in without:
		p.spell_picks[1] = &"flare_burst"
	if k.asc > 0 and not d.asc.is_empty() and not "asc" in without:
		p.ascendancy[form] = d.asc.slice(0, k.asc).map(func(n): return StringName(n))
	if k.etree > 0:
		var held := {}
		for n in d.element.slice(0, k.etree):
			held[StringName(n)] = 0
		p.tree_nodes[d.primary] = held
		p.element_primary = d.primary
	var w := _piece(GearItem.of_weapon(wdef, k.rarity), &"weapon", k, d.weapon)
	if k.prime >= 0:
		w.prime = true
		w.prime_level = k.prime
		w.prime_choice = [prime_pick, prime_pick, prime_pick]
	if k.perk:
		w.perk = BuildPresets._perk_for(WeaponPerks.pool(fam), kind, &"")
	var core := _piece(GearItem.of_armor(SliceContent.armor("Bark Plate", armor_grade(k.grade, p.level)), k.rarity), &"core", k, d.core)
	var board := _piece(GearItem.of_armor(SliceContent.armor("Bulwark Board", armor_grade(k.grade, p.level)), k.rarity), &"board", k, d.board)
	for g in [w, core, board]:
		p.inventory.add_gear(g)
		p.equipment.equip(g, p)
	for a in d.armor:
		BuildPresets.wear(p, a[0], a[1])
	var owned := RelicDef.owned_list(SliceContent.relics(), p)
	var fits := RelicDef.usable(owned, wdef.type)
	p.equipment.relic = fits[0] if not fits.is_empty() else null
	if relic_instead != &"":
		for r in RelicDef.usable(SliceContent.relics(), wdef.type):
			if r.id == relic_instead:
				_earn(p, r)
				p.equipment.relic = r
		if relic_instead == &"none":
			p.equipment.relic = null
	if p.equipment.relic:
		w.relic_id = p.equipment.relic.id
	if RelicDef.slot2_open(p):
		for r in owned:
			if r.slot == 2 and (p.equipment.relic2 == null or r.id == d.relic2):
				p.equipment.relic2 = r


## Meets a reward relic's goal, or the player drops the relic as not owned.
static func _earn(p: PlayerProgress, r: RelicDef) -> void:
	var g := Goals.find(r.goal) if r.goal != &"" else {}
	if g.get("kind", "") == "clear_mode":
		p.record_clear(g.key, 9999.0, int(g.need) - 1)
	elif g.get("kind", "") == "count":
		p.add_kill(g.key, int(g.need))
	assert(r.owned_by(p), "%s: its goal's kind isn't handled here" % r.id)


## Armor is gated by level (Tuning.ARMOR_LEVEL_REQ), so it can lag the weapon.
static func armor_grade(want: int, level: int) -> int:
	var g := want
	while g > 0 and Tuning.ARMOR_LEVEL_REQ[g] > level:
		g -= 1
	return g


static func _piece(g: GearItem, slot: StringName, k: Dictionary, chips: Array) -> GearItem:
	var roll: Array = Tuning.STAT_ROLL[k.rarity]
	g.stat_roll = (roll[0] + roll[1]) * 0.5   # the middle of the rarity's range
	g.masterwork = k.mw
	for a in AFFIXES[slot].slice(0, Tuning.AFFIX_COUNT[k.rarity]):
		var share: float = Tuning.AFFIX_PCT_BASE.hp if a[1] <= Enums.Stat.MP else Tuning.AFFIX_PCT_BASE.stat
		g.affixes.append({"kind": a[0], "key": a[1], "value": Tuning.AFFIX_STAT_BASE.crit * (1.0 + g.grade() * 0.25)
			if a[0] == "crit" else snappedf(share * Tuning.AFFIX_PCT_GRADE_MULT[g.grade()], 0.001)})
	g.set_chip_slots(int(Tuning.CHIP_SLOTS[k.rarity][1]))
	if k.chips < 0:
		return g
	var at := 0
	for c in chips:
		var chip := BuildPresets._chip([c[0], mini(int(c[1]), k.chips)] + c.slice(2))
		if at < g.chip_slots and g.can_socket(chip, at):
			g.socket(chip, at)
			at += 1
	return g


## Buys nodes of one tree with `budget` shards the way a player would: the build's own route first, its keystone once
## the ring is paid for, then whatever is open and cheapest.
static func _buy_tree(p: PlayerProgress, form: StringName, kind: StringName, budget: int) -> void:
	var t := PassiveTrees.for_form(form)
	if t == null or budget <= 0:
		return
	p.shards_banked = budget
	var arm: String = BuildPresets.ARMS[form].get(kind, BuildPresets.ARMS[form].get("spell"))
	var route: Array = BuildPresets.ROUTES[form][arm_instead if BuildPresets.ROUTES[form].has(arm_instead) else arm]
	while true:
		var pick := &""
		for id in route:
			if pick == &"" and t.buy_blocker(p, StringName(id)) == "":
				pick = StringName(id)
		if pick == &"":
			for id in t.nodes:
				if t.nodes[id].kind != PassiveTree.KEY and t.buy_blocker(p, id) == "" \
						and (pick == &"" or t.cost(p, id) < t.cost(p, pick)):
					pick = id
		if pick == &"" or not t.buy(p, pick):
			break
	p.shards_banked = 0


## The enemy level a stage's player meets on arrival: the region's dungeon floor, or their level where that is higher.
static func enemy_level(key: StringName, level: int = -1) -> int:
	var s := stage(key)
	var r := RegionDef.by_key(s.region)
	var band := r.field_band_for(s.mode) if s.region == "skyreach" else r.dungeon_band_for(s.mode)
	return Difficulty.enemy_level(band.x, band.y, s.level if level < 0 else level, s.mode)


## What a cell should read (provisional, wide enough that the accepted Spire passes: GDD 22 "Build progression"). Seconds to kill the middle
## regular and plain blows survived, by tier, and how far `strong` may out-damage `thin`. Step 509 restated the seconds (/ 1.6): the table had read a
## Magmaul at 1/1.6 and a Pyrefang at 1/1.9 of its strength, so the same builds against the same enemies now print shorter times.
const TARGETS := {
	"regular": {&"thin": [0.6, 3.8], &"expected": [0.6, 2.5], &"strong": [0.4, 1.9]},
	"blows": {&"thin": [6.0, 35.0], &"expected": [8.0, 35.0], &"strong": [10.0, 40.0]},
	"spread": 3.0,
}


## Why a cell is off target ("" = it is not, or the tier has no target, like a save's own row).
static func judge(tier: StringName, regular_s: float, blows: float, x_thin: float) -> String:
	if not TARGETS.regular.has(tier):
		return ""
	var why: Array[String] = []
	var r: Array = TARGETS.regular[tier]
	if regular_s < r[0]:
		why.append("kills too fast")
	elif regular_s > r[1]:
		why.append("kills too slow")
	var b: Array = TARGETS.blows[tier]
	if blows < b[0]:
		why.append("too fragile")
	elif blows > b[1]:
		why.append("too safe")
	if tier == &"strong" and x_thin > TARGETS.spread:
		why.append("x%.1f over thin" % x_thin)
	return ", ".join(why)

## The finished builds, weakest first. Extends KITS: `asc_on` = ascended (GDD 11), `perfect` = every roll at its
## top (Pure-cut), `aether` = Aetherforged's +25%. Tech is the grade's requirement where nobody has measured it.
const FINISHED := {
	"expected": {"stage": &"expected"},
	"strong": {"stage": &"strong"},
	"zeta": {"grade": 5, "rarity": 4, "tech": 1900},
	"omega": {"grade": 6, "rarity": 4, "tech": 2600},
	"ascended": {"grade": 6, "rarity": 4, "tech": 2600, "asc_on": true},
	"perfect": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true},
	"aether": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true, "aether": true},
	"delta": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true, "aether": true, "chip": 3},
	"plus5": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true, "aether": true, "chip": 3, "chip_level": 5},
	"surge": {"grade": 6, "rarity": 4, "tech": 3000, "asc_on": true, "perfect": true, "aether": true, "chip": 3, "chip_level": 5, "socket": &"surge"},   # step 515
}
const FULL := {"chips": 2, "shards": 400000, "etree": 8, "asc": 3, "mw": 10, "prime": 10, "perk": true}
const FILL := {&"weapon": [&"power", &"keen", &"haste"], &"core": [&"ward", &"ward", &"ward"], &"board": [&"ward", &"ward", &"ward"]}


## A finished endgame build at the level cap (steps 407, 431: `tools/fault_ceiling.gd`, `balance_run.gd --kit`).
static func equip_finished(p: PlayerProgress, kit_id: StringName, line: StringName, kind: StringName) -> void:
	var kit: Dictionary = FINISHED[String(kit_id)]
	equip_kit(p, KITS[&"nightmare"][kit.stage] if kit.has("stage") else FULL.merged(kit), line, kind, true)
	if not kit.has("stage"):
		for slot in [[&"weapon", p.equipment.weapon], [&"core", p.equipment.core], [&"board", p.equipment.board]]:
			_finish(slot[1], slot[0], kit)


static func _finish(g: GearItem, slot: StringName, kit: Dictionary) -> void:
	var want: Array = FILL[slot].duplicate()
	for i in g.chip_slots:   # the preset's kit leaves a Mythic's last slots empty
		while g.chips[i] == null and not want.is_empty():
			var chip := BuildPresets._chip([want.pop_front(), 2])
			if g.can_socket(chip, i):
				g.socket(chip, i)
	if kit.has("chip"):   # step 436: every chip a Delta, and at its level
		for i in g.chips.size():
			if g.chips[i] != null:
				g.chips[i] = g.chips[i].at_grade(kit.chip)
				g.chips[i].level = kit.get("chip_level", 0)
	if kit.has("socket") and g.chip_slots > 0:   # step 515: one special socket a piece, under its first chip
		g.socket_mods[0] = kit.socket
	g.unique = _implicit(slot, 1)
	if kit.get("asc_on", false):
		g.implicit = _implicit(slot, 0)
	if kit.get("perfect", false):
		g.stat_roll = Tuning.STAT_ROLL[g.rarity][1]
		for a in g.affixes:
			a.value = float(a.value) * Tuning.AFFIX_ROLL[1]
	if kit.get("aether", false):
		g.stat_roll *= 1.25


static func _implicit(slot: StringName, n: int) -> StringName:
	return ([&"stormcaller", &"bloodletter"] if slot == &"weapon" else [&"sheltered", &"thorned"])[n]
