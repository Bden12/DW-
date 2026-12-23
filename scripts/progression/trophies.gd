class_name Trophies
extends RefCounted
## The camp shows where you have been (step 470, GDD 21 G3 and C5): the likeness on the plinth by the stairs is any boss
## you have beaten, your pick, and each region's dungeon hangs its own banner on the north wall once it is cleared.

const FIRST := &"spire_leviathan"
## Boss (its model and its counter in PlayerProgress.kills): name.
const BOSSES := {
	&"spire_leviathan": "Spire Leviathan", &"sluiceguard": "Sluiceguard", &"tolmarrow": "Tolmarrow",
	&"thornwarden": "Thornwarden", &"gloam_matriarch": "Gloam Matriarch", &"bellwether": "Bellwether",
	&"patient_nine": "Patient Nine", &"custodian": "Custodian", &"specimen_zero": "Specimen Zero", &"klaxon": "Klaxon",
	&"solarch": "Solarch", &"lunarch": "Lunarch", &"astrarch": "Astrarch", &"zenith_sovereign": "Zenith Sovereign", &"vesper": "Vesper",
	&"lode_warden": "Lode Warden", &"wickgulper": "Wickgulper",
}
## Banner: [where along the north wall, cloth, emblem in camp_cloth.gdshader].
const BANNERS := {
	&"hollow": [-6.5, Color(0.2, 0.34, 0.16), 3], &"crucible": [6.5, Color(0.42, 0.28, 0.12), 4],
	&"citadel": [-13.0, Color(0.2, 0.16, 0.4), 5], &"deep": [13.0, Color(0.36, 0.3, 0.1), 6],
}


static func beaten(p: PlayerProgress, boss: StringName) -> bool:
	if p == null or not BOSSES.has(boss):
		return false
	return int(p.kills.get(boss, 0)) > 0 or (boss == FIRST and p.dungeon_records.has(DrownedSpire.ID))


static func count(p: PlayerProgress) -> int:
	return BOSSES.keys().filter(func(b): return beaten(p, b)).size()


## The boss on the plinth: your pick, or the Leviathan.
static func shown(p: PlayerProgress) -> StringName:
	return p.trophy if p != null and beaten(p, p.trophy) else FIRST


static func hangs(p: PlayerProgress, banner: StringName) -> bool:
	if p == null:
		return false
	match banner:
		&"hollow":
			return p.dungeon_records.has(BlightrootHollow.ID)
		&"crucible":
			return p.dungeon_records.has(AetherworksField.CRUCIBLE_ID)
		&"citadel":
			return p.dungeon_records.has(SkyreachField.CITADEL_ID)
		&"deep":
			return int(p.kills.get(&"lode_warden", 0)) > 0
	return false
