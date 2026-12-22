class_name Schematics
extends RefCounted
## Step 223 (plan row R3-18, docs/PLAN-region3.md "Knowledge pays", owner D9): a schematic unlocks a region-3 gear
## piece at the Forge for good. The saved set is `PlayerProgress.schematics` (id -> true; older saves have none).
## The Forge crafts the piece from Lab Scrap and shards (prices in `Tuning.SCHEMATIC_*`): its armor family and
## PERK are fixed by the schematic, its stat roll, affixes and spell are random like a drop's. Where each one is
## found (5 in the field and dungeon, 3 behind secrets and events) is for R3-09/R3-13/R3-14 to place: they call
## `Schematics.unlock(progress, id)` from a lab terminal or a secret.

## id -> {name, family (an ArmorDef family), perk (must be in ArmorPerks.POOLS[family]), source, hint}.
## `source`: "field" and "dungeon" ones sit on lab terminals; "secret" and "event" ones behind a hidden room or a field event.
const DATA := {
	&"insulated_plate": {"name": "Insulated Bark Plate", "family": "Bark Plate", "perk": &"insulated",
		"source": "field", "hint": "A plate lined against the lasers."},
	&"insulated_mail": {"name": "Insulated Tide Mail", "family": "Tide Mail", "perk": &"insulated",
		"source": "field", "hint": "A ward-weave with a laser-proof lining."},
	&"insulated_coat": {"name": "Insulated Cinder Coat", "family": "Cinder Coat", "perk": &"insulated",
		"source": "field", "hint": "A striker's coat that shrugs off the first beam."},
	&"lab_leyline": {"name": "Lab Leyline Board", "family": "Sage Board", "perk": &"leyline",
		"source": "field", "hint": "A spell board tuned to the lab's own current."},
	&"lab_endurance": {"name": "Lab Endurance Board", "family": "Bulwark Board", "perk": &"endurance",
		"source": "dungeon", "hint": "A board built to stay healthy while the lab bites."},
	&"thorn_plate": {"name": "Barbed Bark Plate", "family": "Bark Plate", "perk": &"thornbark",
		"source": "secret", "hint": "Scrap welded into spikes: guarded blows bite back."},
	&"overheat_coat": {"name": "Overclocked Cinder Coat", "family": "Cinder Coat", "perk": &"overheat",
		"source": "secret", "hint": "Runs hot against the big machines."},
	&"tidewall_mail": {"name": "Vented Tide Mail", "family": "Tide Mail", "perk": &"tidewall",
		"source": "event", "hint": "Vents a ward after every special you live through."},
}


static func ids() -> Array:
	return DATA.keys()


static func display_name(id: StringName) -> String:
	return str(DATA.get(id, {}).get("name", ""))


static func known(p: PlayerProgress, id: StringName) -> bool:
	return DATA.has(id) and p.schematics.has(id)


## The ids this save knows, in DATA order (the Forge page).
static func known_ids(p: PlayerProgress) -> Array:
	return ids().filter(func(i): return p.schematics.has(i))


## Learns a schematic. True if it was new (an unknown id learns nothing).
static func unlock(p: PlayerProgress, id: StringName) -> bool:
	if not DATA.has(id) or p.schematics.has(id):
		return false
	p.schematics[id] = true
	return true


static func scrap_cost(_id: StringName) -> int:
	return int(Tuning.SCHEMATIC_COST.scrap)


static func shard_cost(_id: StringName) -> int:
	return int(Tuning.SCHEMATIC_COST.shards)


## Why this piece can't be crafted now ("" = it can).
static func blocker(p: PlayerProgress, id: StringName) -> String:
	if not known(p, id):
		return "no schematic"
	if p.inventory.is_full():
		return "your bag is full"
	var have: int = int(p.inventory.materials.get(Tuning.LAB_SCRAP, 0))
	if have < scrap_cost(id):
		return "needs %d Lab Scrap" % scrap_cost(id)
	if Shardkeeper.total(p) < shard_cost(id):
		return "needs %d shards" % shard_cost(id)
	return ""


## The piece a craft makes: the schematic's family at Tuning.SCHEMATIC_GRADE, Rare, two chip slots, a random stat roll,
## random affixes and spell, the perk fixed. Null for an unknown id.
static func make_piece(rng: RandomNumberGenerator, id: StringName) -> GearItem:
	if not DATA.has(id):
		return null
	var d: Dictionary = DATA[id]
	var g := GearItem.of_armor(SliceContent.armor(d.family, Tuning.SCHEMATIC_GRADE))
	var drop := {"rarity": Enums.Rarity.RARE, "grade": Tuning.SCHEMATIC_GRADE, "prime": false, "chip_slots": 2,
		"stat_roll": LootRoller.stat_roll(rng, Enums.Rarity.RARE), "affixes": 1 + rng.randi() % 2}
	LootFactory.finish_gear(rng, g, drop)
	g.perk = d.perk   # fixed, whatever the drop roll gave (a glass perk included)
	return g


## Pays and crafts. Returns the piece, or null (nothing spent) if blocked.
static func craft(p: PlayerProgress, rng: RandomNumberGenerator, id: StringName) -> GearItem:
	if blocker(p, id) != "":
		return null
	var g := make_piece(rng, id)
	if g == null or not p.inventory.add_gear(g):
		return null
	p.inventory.materials[Tuning.LAB_SCRAP] = int(p.inventory.materials.get(Tuning.LAB_SCRAP, 0)) - scrap_cost(id)
	Shardkeeper.spend(p, shard_cost(id))
	return g
