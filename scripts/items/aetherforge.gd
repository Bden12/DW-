class_name Aetherforge
extends RefCounted
## Step 410 (docs/PLAN-top-tier.md D3, row T9; GDD 11 Chase layers): Faultglass from timed Faults, spent at the Forge to
## Aetherforge a Mythic: +25% to the piece's own ATK or armor stats (GearItem.aether_mult), never its affixes or chips.
## Certain, once per piece, worn or bagged. A shatter gives the Faultglass back (Ascension.refund).

const GLASS := &"faultglass"   # Inventory.materials


static func glass(p: PlayerProgress) -> int:
	return int(p.inventory.materials.get(GLASS, 0))


## Why `g` can't be Aetherforged now ("" = it can).
static func blocker(p: PlayerProgress, g: GearItem) -> String:
	if g == null:
		return "no item"
	if g.aetherforged:
		return "already Aetherforged"
	if g.is_ascended():
		return Ascension.CLOSED
	if g.rarity < Enums.Rarity.MYTHIC:
		return "Mythic only"
	if glass(p) < Tuning.AETHERFORGE_COST:
		return "needs %d Faultglass" % Tuning.AETHERFORGE_COST
	return ""


## Pays and marks `g`. False (and nothing spent) if blocked.
static func forge(p: PlayerProgress, g: GearItem) -> bool:
	if blocker(p, g) != "":
		return false
	p.inventory.materials[GLASS] = glass(p) - Tuning.AETHERFORGE_COST
	g.aetherforged = true
	return true
