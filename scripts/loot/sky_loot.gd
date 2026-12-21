class_name SkyLoot
extends RefCounted
## Step 336 (plan row R4-25, docs/PLAN-region4.md "Builds: hard stat checks"): region 4's loot and economy band.
## Grades and rarities come from the level band as everywhere (`SKYREACH_LEVEL_BONUS` puts Normal at 54+, past every
## mode's top grade, so Skyreach drops are always the mode's best grade). What is region 4's own:
##  - each sanctum's element (Sun = Fire, Moon = Water, Star = Thunder) and its resistance chip, in that sanctum's
##    chests and in the Chip Shop once you can reach the sanctum, so arriving with the right resistance is the tuning;
##  - the Royals' seals and cores (`Tuning.SUN_SEAL` ... `STAR_CORE`);
##  - the star murals (`LabStudy`, kinds in `LabStudy.SKY_KINDS`).

const SANCTUM_ELEMENT := {
	SkyreachField.DAWN_ID: Enums.Element.FIRE,
	SkyreachField.MOONWELL_ID: Enums.Element.WATER,
	SkyreachField.STARFALL_ID: Enums.Element.THUNDER,
}


## The element a sanctum's Royal hits with (NEUTRAL for any other dungeon).
static func sanctum_element(dungeon_id: StringName) -> Enums.Element:
	return SANCTUM_ELEMENT.get(dungeon_id, Enums.Element.NEUTRAL)


## The mode's chip grade for a Skyreach chip (Beta on Normal, better on Hard and up).
static func chip_grade(mode: Enums.Mode) -> int:
	return Tuning.SKY_RESIST_GRADE[mode]


## A chest in a sanctum may hold that sanctum's resistance chip (a drop dictionary, or {} when it does not).
static func chest_chip(rng: RandomNumberGenerator, dungeon_id: StringName, mode: Enums.Mode) -> Dictionary:
	var e := sanctum_element(dungeon_id)
	if e == Enums.Element.NEUTRAL or rng.randf() >= Tuning.SKY_RESIST_CHEST_CHANCE:
		return {}
	var c := ChipDef.make(ChipDef.Family.RESIST, chip_grade(mode), e)
	return {"type": "chip", "item": c, "name": c.display_name(), "color": Color(0.4, 1.0, 0.8)}


## What the Chip Shop adds for Skyreach: Fire once you have met the isles' creatures; Water and Thunder once the Dawn
## seal opens their sanctums. Beta chips (the shop's usual ceiling on Normal).
static func shop_chips(p: PlayerProgress) -> Array[ChipDef]:
	var out: Array[ChipDef] = []
	if not sky_open(p):
		return out
	out.append(ChipDef.make(ChipDef.Family.RESIST, Tuning.SKY_SHOP_GRADE, Enums.Element.FIRE))
	if p.quests_done.has(SkyreachField.SEAL_DAWN):
		out.append(ChipDef.make(ChipDef.Family.RESIST, Tuning.SKY_SHOP_GRADE, Enums.Element.WATER))
		out.append(ChipDef.make(ChipDef.Family.RESIST, Tuning.SKY_SHOP_GRADE, Enums.Element.THUNDER))
	return out


## True once the player has met a Skyreach kind.
static func sky_open(p: PlayerProgress) -> bool:
	for k in p.met_kinds:
		if LabStudy.SKY_KINDS.has(String(k)):
			return true
	return false
