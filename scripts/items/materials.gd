class_name Materials
extends RefCounted
## What every material is for and where it comes from, in one line each (step 705; docs/reviews/2027-01-01-materials.md).
## The pickup line, every "needs .." on the Forge, the Blightwell and the bag read it, so they never disagree. A new
## material that drops needs a row here: `tests/unit/test_step705.gd` checks.

## id -> [name, what it does (after "it "), where more comes from]. `{..}` rows by prefix are in `row`.
const ROWS := {
	&"spire_core": ["Spire Core", "raises a Prime weapon at the Forge", "the Spire Leviathan, and one more if you break its crown"],
	&"gloam_core": ["Gloam Core", "", "the Gloam Matriarch"],
	&"zero_core": ["Zero Core", "", "Specimen Zero"],
	&"sun_core": ["Sun Core", "", "the Solarch"],
	&"moon_core": ["Moon Core", "", "the Lunarch"],
	&"star_core": ["Star Core", "", "the Astrarch"],
	&"zenith_core": ["Zenith Core", "", "the Zenith Sovereign"],
	&"lab_scrap": ["Lab Scrap", "crafts lab armor at the Forge, once you find a schematic", "the Aetherworks' robots"],
	&"faultglass": ["Faultglass", "strengthens a Mythic at the Forge", "an Aether Fault closed in time"],
	&"pure_cut": ["Pure Cut", "sets a Mythic's rolls to their top at the Forge", "a high Aether Fault closed in time"],
}


## [name, use, from] of a material id, or [] for a thing that isn't one (a seal, a trophy).
static func row(id: StringName) -> Array:
	if ROWS.has(id):
		return ROWS[id]
	var s := String(id)
	if s.begins_with("sapstone_"):
		return [Sapstones.name_of(int(s.get_slice("_", 1))), "rerolls or stirs gear", "a won Gate Siege, or the Forge stock"]
	if s.begins_with("seed_"):
		return [BlightSeeds.name_of(StringName(s.trim_prefix("seed_"))), "can ascend a piece at the Blightwell", "bosses of level %d and up, from Hard" % Tuning.SEED_MIN_LEVEL]
	if s.begins_with("aether_core_"):
		return ["%s Aether Core" % s.trim_prefix("aether_core_").capitalize(), "buys element tree nodes at the Shardkeeper", "the boss of a Distorted dungeon"]
	if s.begins_with("comp_"):
		for fam in SliceContent.FAMILIES:
			if SliceContent.component_id(fam) == id:
				return [SliceContent.component_name(fam), "raises a %s Prime at the Forge" % fam, "dismantling a %s, or the Forge stock" % fam]
	return []


static func count(p: PlayerProgress, id: StringName) -> int:
	return int(p.inventory.materials.get(id, 0)) + (int(p.items_held.get(id, 0)) if String(id).begins_with("sapstone_") else 0)


## The HUD line when one is picked up: "Got a Spire Core (you have 3). It raises a Prime weapon at the Forge."
static func pickup_text(p: PlayerProgress, id: StringName, shown: String) -> String:
	var r := row(id)
	if r.is_empty():
		return "Got %s." % shown
	return "Got %s (you have %d).%s" % [shown, count(p, id), " It %s." % r[1] if r[1] != "" else ""]


static func from_text(id: StringName) -> String:
	var r := row(id)
	return "" if r.is_empty() else String(r[2])


## One line of a price: "Spire Core 1 / 1: ready", or "Blade Fragments 0 / 2: short 2. From dismantling a Longblade, ..".
static func cost_line(p: PlayerProgress, id: StringName, need: int) -> String:
	return price_line(String(row(id)[0]), count(p, id), need, from_text(id))


static func price_line(what: String, have: int, need: int, from := "") -> String:
	if have >= need:
		return "%s %s / %s: ready" % [what, have, need]
	return "%s %s / %s: short %s.%s" % [what, have, need, need - have, " From %s." % from if from != "" else ""]
