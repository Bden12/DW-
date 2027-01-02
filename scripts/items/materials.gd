class_name Materials
extends RefCounted
## What every material is for and where it comes from, in one line each (step 705; docs/reviews/2027-01-01-materials.md).
## The pickup line, every "needs .." on the Forge, the Blightwell and the bag read it, so they never disagree. A new
## material that drops needs a row here: `tests/unit/test_step705.gd` checks. Step 706: one material, one job.

const PARTS := Tuning.WEAPON_PARTS
const HEART := Tuning.PRIME_MATERIAL

## id -> [name, what it does (after "it "), where more comes from]. Rows by prefix are in `row`.
const ROWS := {
	PARTS: ["Weapon Parts", "raises a Prime weapon at the Forge", "dismantling weapons; better ones give more"],
	HEART: ["Prime Heart", "raises a Prime weapon to +3, +6, +8 and +10 at the Forge", "a main boss, once a kill: the first time you beat it, then whenever you break its part"],
	Sapstones.ID: ["Sapstone", "rerolls a perk or affix at the Forge, or stirs a piece at the Blightwell", "a won Gate Siege, or the Forge stock"],
	&"lab_scrap": ["Lab Scrap", "crafts lab armor at the Forge, once you find a schematic", "the Aetherworks' robots"],
	&"faultglass": ["Faultglass", "strengthens a Mythic at the Forge", "an Aether Fault closed in time"],
	&"pure_cut": ["Pure Cut", "sets a Mythic's rolls to their top at the Forge", "a high Aether Fault closed in time"],
}

# --- Saves from before step 706 ---------------------------------------------------------------------------------------
## Weapon Parts one family component becomes (about what the weapon it came from gives now), and each old main boss's core.
const PARTS_PER_COMPONENT := 4
const OLD_CORES: Array[StringName] = [&"spire_core", &"gloam_core", &"zero_core", &"sun_core", &"moon_core", &"star_core", &"zenith_core"]
## Sapstones a Rough, a Clear and a Radiant one become.
const OLD_STONES := [1, 3, 9]
## A tenth: what a fodder point carried on a Prime weapon is worth in Weapon Parts.
const PARTS_PER_POINT := 0.1


## Turns what an older save holds into today's materials: the 23 components, the seven boss cores, the three Sapstones and
## the fodder points carried on Prime weapons (`points`, their sum); the spores nothing ever used go. Every old id is taken
## out as it is counted and nothing writes one again, so a second load changes nothing.
static func convert_old(p: PlayerProgress, points: float = 0.0) -> void:
	var m := p.inventory.materials
	var parts := ceili(maxf(points, 0.0) * PARTS_PER_POINT)
	for id in m.keys():
		if String(id).begins_with("comp_"):
			parts += maxi(int(m[id]), 0) * PARTS_PER_COMPONENT
			m.erase(id)
		elif StringName(id) in OLD_CORES:
			var n := maxi(int(m[id]), 0)
			m.erase(id)
			p.inventory.add_material(HEART, n)
	m.erase(&"bog_spore")
	for g in OLD_STONES.size():
		var old := StringName("sapstone_%d" % g)
		if p.items_held.has(old):
			Sapstones.add(p, maxi(int(p.items_held[old]), 0) * int(OLD_STONES[g]))
			p.items_held.erase(old)
	if parts > 0:
		p.inventory.add_material(PARTS, parts)


# --- Words ------------------------------------------------------------------------------------------------------------

## [name, use, from] of a material id, or [] for a thing that isn't one (a seal, a trophy).
static func row(id: StringName) -> Array:
	if ROWS.has(id):
		return ROWS[id]
	var s := String(id)
	if s.begins_with("seed_"):
		return [BlightSeeds.name_of(StringName(s.trim_prefix("seed_"))), "can ascend a piece at the Blightwell", "bosses of level %d and up, from Hard" % Tuning.SEED_MIN_LEVEL]
	if s.begins_with("aether_core_"):
		return ["%s Aether Core" % s.trim_prefix("aether_core_").capitalize(), "buys element tree nodes at the Shardkeeper", "the boss of a Distorted dungeon"]
	return []


## The icon of a material (`UiIcon`): a shape of its own, so the bag, the Forge and its footer never rest on colour or a word.
const ICONS := {PARTS: "parts", HEART: "prime_heart", Sapstones.ID: "sapstone", &"lab_scrap": "scrap", &"faultglass": "faultglass", &"pure_cut": "pure_cut",
	&"target_chest": "chest", &"fault_cache": "chest", &"blightseeds": "blightseed", &"aether_cores": "aether_core", &"glowmoss": "moss", &"deepglass": "lamp",
	&"chip_attempt": "chip", &"respec_stone": "respec"}


static func icon(id: StringName) -> String:
	var s := String(id)
	return ICONS.get(id, "blightseed" if s.begins_with("seed_") else ("aether_core" if s.begins_with("aether_core_") else "material"))


static func display_name(id: StringName) -> String:
	var r := row(id)
	return "" if r.is_empty() else String(r[0])


static func count(p: PlayerProgress, id: StringName) -> int:
	return int(p.inventory.materials.get(id, 0))


## "3 Prime Hearts", "1 Prime Heart", "12 Weapon Parts".
static func amount(id: StringName, n: int) -> String:
	var what := display_name(id)
	return "%d %s%s" % [n, what, "" if n == 1 or what.ends_with("s") or what == "Faultglass" or what == "Lab Scrap" else "s"]


## The seven main bosses by their kill counter, and what to break on each (step 727).
const HEART_PARTS := {&"spire_leviathan": "its crown", &"gloam_matriarch": "her sac", &"specimen_zero": "its array", &"solarch": "its mane",
	&"lunarch": "its moon-disk", &"astrarch": "its crown", &"zenith_sovereign": "all three crown gems"}


## Step 727 (PLAN-primes PR1, the owner's rule): at most one Heart a kill. A boss's first kill on this save always pays it, every later
## one only with its part broken. Ask once the kill is counted.
static func heart_due(p: PlayerProgress, boss: StringName, part_broken: bool) -> bool:
	return part_broken or int(p.kills.get(boss, 0)) <= 1


## What the kill's message adds when it paid none.
static func no_heart_text(boss: StringName) -> String:
	return " No Prime Heart this time: break %s for one." % HEART_PARTS.get(boss, "its part")


## What a boss drops (`TestArena.pay_heart`): the same Heart from all seven.
static func heart_drop() -> Dictionary:
	return {"type": "material", "item": HEART, "name": "Prime Heart", "color": Color(0.4, 0.9, 1.0)}


## The HUD line when one is picked up: "Got Prime Heart (you have 3). It raises a Prime weapon to +3, .. at the Forge."
static func pickup_text(p: PlayerProgress, id: StringName, shown: String) -> String:
	var r := row(id)
	if r.is_empty():
		return "Got %s." % shown
	return "Got %s (you have %d). It %s." % [shown, count(p, id), r[1]]


static func from_text(id: StringName) -> String:
	var r := row(id)
	return "" if r.is_empty() else String(r[2])


## One line of a price: "Prime Heart 1 / 1: ready", or "Weapon Parts 38 / 58: short 20. From dismantling weapons; ..".
static func cost_line(p: PlayerProgress, id: StringName, need: int) -> String:
	return price_line(display_name(id), count(p, id), need, from_text(id))


static func price_line(what: String, have: int, need: int, from := "") -> String:
	if have >= need:
		return "%s %s / %s: ready" % [what, have, need]
	return "%s %s / %s: short %s.%s" % [what, have, need, need - have, " From %s." % from if from != "" else ""]


# --- The bag's Materials page and the Compendium's table (step 706) -----------------------------------------------------

## Every material in the order the page shows it: {"id", "name", "n", "group" (where it is spent), "use", "from", "met": worth a
## row for this player yet, "next": what the gear you hold wants of it next}. "kinds" opens into one row a kind.
static func all(p: PlayerProgress) -> Array:
	var hard := p.mode_unlocked(Enums.Mode.HARD)
	var out := [
		_entry(p, PARTS, "The Forge", true, _next_prime(p, PARTS)),
		_entry(p, HEART, "The Forge", true, _next_prime(p, HEART)),
		_entry(p, Sapstones.ID, "The Forge", true, _next_change(p)),
		_entry(p, Tuning.LAB_SCRAP, "The Forge", not Schematics.known_ids(p).is_empty()),
		_entry(p, Aetherforge.GLASS, "The Forge", p.overload_open),
		_entry(p, PureCut.CUT, "The Forge", p.overload_open),
		{"id": BuildTargets.CHEST_ITEM, "name": "Targeted chest", "n": BuildTargets.chests(p), "group": "The Forge", "met": false,
			"use": "opens at the Forge into gear of a theme you pick", "from": "some goals in the Ledger, and every %dth job" % Jobs.CHEST_EVERY},
		{"id": BuildTargets.CACHE_ITEM, "name": "Themed Fault cache", "n": BuildTargets.caches(p), "group": "The Forge", "met": false,
			"use": "opens at the Forge into a Mythic %s of a theme you pick" % Enums.GRADE_NAMES[Tuning.FAULT_CACHE_GRADE],
			"from": "every %dth timed Aether Fault of tier %d and up" % [Tuning.FAULT_CACHE_EVERY, Tuning.AETHERFORGE_TIER]},
		_kinds(p, "Blightseeds", "The Blightwell", BlightSeeds.TYPES.map(func(t): return BlightSeeds.material_id(t)), hard, "can ascend a piece, or shatter it: each kind fits some gear"),
		_kinds(p, "Aether Cores", "The Shardkeeper", ElementTrees.ORDER.map(func(e): return Distortion.core_id(e)), hard, "buy the strongest nodes of their element's tree"),
		{"id": &"chip_attempt", "name": "Chip attempt", "n": ChipLevels.total(p), "group": "The Shardkeeper", "met": p.overload_open,
			"use": "is one try at raising a Delta chip's level", "from": "any Aether Fault closed in time; it remembers the tier"},
		{"id": &"respec_stone", "name": "Respec stone", "n": PassiveTree.respec_stones(p), "group": "The Shardkeeper", "met": false,
			"use": "takes back every node of one skill tree, and its shards", "from": "some goals in the Ledger"},
		{"id": &"deepglass", "name": "Deepglass", "n": p.deepglass, "group": "The Lantern Deep", "met": p.deep_open,
			"use": "buys from Marrow, down the shaft in camp", "from": "seams and lampsteads in the Lantern Deep"},
		{"id": &"glowmoss", "name": "Glowmoss", "n": p.deep_moss, "group": "The Lantern Deep", "met": p.deep_open,
			"use": "feeds the lantern beetle: the price of a trip down", "from": "elites, blooms and chests in Saltmere Flats, and Marrow"},
	]
	for e in out:
		e["met"] = bool(e.met) or int(e.n) > 0
	return out


static func _entry(p: PlayerProgress, id: StringName, group: String, met: bool, next := "") -> Dictionary:
	var r := row(id)
	return {"id": id, "name": r[0], "n": count(p, id), "group": group, "use": r[1], "from": r[2], "met": met, "next": next}


static func _kinds(p: PlayerProgress, what: String, group: String, ids: Array, met: bool, use: String) -> Dictionary:
	var kinds := ids.map(func(id): return _entry(p, id, group, true))
	return {"id": StringName(what.to_lower().replace(" ", "_")), "name": what, "n": kinds.reduce(func(a, k): return a + k.n, 0), "group": group,
		"met": met, "use": use, "from": kinds[0].from, "kinds": kinds}


## The Prime weapon the next Parts and Hearts are likely for: the one in hand, else the highest in the bag.
static func lead_prime(p: PlayerProgress) -> GearItem:
	var best: GearItem = null
	for g: GearItem in p.all_gear():
		if not g.is_weapon() or not g.prime or g.is_ascended() or g.prime_level >= Tuning.PRIME_MAX_LEVEL:
			continue
		if g == p.equipment.weapon:
			return g
		if best == null or g.prime_level > best.prime_level:
			best = g
	return best


## The Prime you have that is raised the furthest, whatever its state; null without one.
static func best_prime(p: PlayerProgress) -> GearItem:
	var best: GearItem = null
	for g: GearItem in p.all_gear():
		if g.prime and (best == null or g.prime_level > best.prime_level):
			best = g
	return best


static func _next_prime(p: PlayerProgress, id: StringName) -> String:
	var g := lead_prime(p)
	if g == null:
		return ""
	var next := g.prime_level + 1
	if id == PARTS:
		return "%s to +%d: %d" % [g.base_name(), next, PrimeUpgrade.parts_needed(next)]
	while not PrimeUpgrade.needs_material(next):
		next += 1
	return "%s to +%d: 1" % [g.base_name(), next]


static func _next_change(p: PlayerProgress) -> String:
	var g := p.equipment.weapon
	return "" if g == null or Reroll.targets(g).is_empty() else "a change to your %s: %d" % [g.base_name(), Sapstones.cost(g)]
