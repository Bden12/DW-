class_name BagSort
extends RefCounted
## How the bag and the sell page order their gear (GDD 16). Display only: the inventory's own
## order, which the save keeps, never changes. The choice is GameSettings "bag_sort".

enum Mode { RANK, TYPE, NEWEST }
const NAMES := ["Rank", "Type", "Newest"]


static func mode() -> int:
	return clampi(int(GameSettings.get_value("bag_sort")), 0, NAMES.size() - 1)


static func mode_name() -> String:
	return NAMES[mode()]


## Cycles to the next sort, remembers it, and returns its name.
static func cycle() -> String:
	GameSettings.set_value("bag_sort", (mode() + 1) % NAMES.size())
	GameSettings.save_to()
	return mode_name()


## A sorted copy of `items` (the inventory array itself is left alone).
static func sorted(items: Array, m: int = -1) -> Array:
	var out := items.duplicate()
	var mm := mode() if m < 0 else m
	match mm:
		Mode.TYPE:
			out.sort_custom(type_less)
		Mode.NEWEST:
			out.sort_custom(newest_less)
		_:
			out.sort_custom(rank_less)
	return out


## Rarity high to low, then grade, then Prime level, then oldest first so ties stay stable.
static func rank_less(a: GearItem, b: GearItem) -> bool:
	if a.rarity != b.rarity:
		return a.rarity > b.rarity
	if a.grade() != b.grade():
		return a.grade() > b.grade()
	if a.prime_level != b.prime_level:
		return a.prime_level > b.prime_level
	return a.uid < b.uid


## Weapons first (by family, in the family list's order), then armor by slot (and family),
## each group ordered by rank.
static func type_less(a: GearItem, b: GearItem) -> bool:
	var ka := _type_key(a)
	var kb := _type_key(b)
	if ka != kb:
		return ka < kb
	return rank_less(a, b)


## Most recently gained first (uids only grow).
static func newest_less(a: GearItem, b: GearItem) -> bool:
	return a.uid > b.uid


static func _type_key(g: GearItem) -> int:
	if g.is_weapon():
		var i := SliceContent.FAMILIES.find(g.weapon.family)
		return (i if i >= 0 else SliceContent.FAMILIES.size())
	var j := SliceContent.ARMOR_FAMILIES.find(g.armor.family)
	return 100 + int(g.armor.slot) * 20 + (j if j >= 0 else 19)
