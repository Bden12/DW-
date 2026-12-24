class_name BagSort
extends RefCounted
## How the bag and the sell page order their gear (GDD 16). Display only: the inventory's own
## order, which the save keeps, never changes. The choice is GameSettings "bag_sort".
## Step 361 (playtest 4 M2): every mode also splits the list into named groups (`groups`), which the
## menus show under header rows (GameMenus.header_row).

enum Mode { RANK, TYPE, NEWEST }
const NAMES := ["Rarity", "Type", "Newest"]
const NEWEST_COUNT := 10   ## Newest mode: this many under "Newest", the rest under "Older"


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
			out.sort_custom(rarity_less)
	return out


## The sorted items split into the mode's groups, in list order: [{"name", "items", "rarity"}].
## Rarity mode: one per rarity (`rarity` is set, else -1). Type: one per weapon family, then per armor slot
## and family. Newest: the last NEWEST_COUNT gained, then the older ones.
static func groups(items: Array, m: int = -1) -> Array:
	var mm := mode() if m < 0 else m
	var list := sorted(items, mm)
	var out: Array = []
	for i in list.size():
		var g: GearItem = list[i]
		var name: String
		match mm:
			Mode.TYPE:
				name = type_name(g)
			Mode.NEWEST:
				name = "Newest" if i < NEWEST_COUNT else "Older"
			_:
				name = UiStyle.RARITY_NAMES[g.rarity]
		_add_to(out, name, g, int(g.rarity) if mm == Mode.RANK else -1)
	return out


## The Type header a piece sits under: "Lance", "Armor Core: Bark Plate".
static func type_name(g: GearItem) -> String:
	return g.weapon.family if g.is_weapon() else "%s: %s" % [g.armor.slot_name(), g.armor.family]


static func _add_to(out: Array, name: String, item: Variant, rarity: int = -1) -> void:
	if out.is_empty() or out[-1].name != name:
		out.append({"name": name, "items": [], "rarity": rarity})
	out[-1].items.append(item)


# --- Chips --------------------------------------------------------------------------------
# Chips have a kind and a grade but no rarity, and stacks don't remember when they were gained, so
# their lists have two orders: by grade (the Rarity choice) and by type (any other choice).

static func chips_by_grade() -> bool:
	return mode() == Mode.RANK


static func chip_mode_name() -> String:
	return "Grade" if chips_by_grade() else "Type"


static func cycle_chips() -> String:
	GameSettings.set_value("bag_sort", Mode.TYPE if chips_by_grade() else Mode.RANK)
	GameSettings.save_to()
	return chip_mode_name()


## ChipDefs in groups: per kind (best grade first), or per grade (then by kind).
static func chip_groups(chips: Array, by_grade: bool) -> Array:
	var list := chips.duplicate()
	list.sort_custom(func(a: ChipDef, b: ChipDef) -> bool:
		if by_grade and a.grade != b.grade:
			return a.grade > b.grade
		if a.family != b.family:
			return a.family < b.family
		if a.grade != b.grade:
			return a.grade > b.grade
		if a.level != b.level:
			return a.level > b.level
		return String(a.id()) < String(b.id()))
	var out: Array = []
	for c in list:
		_add_to(out, "%s chips" % (Enums.GRADE_NAMES[c.grade] if by_grade else ChipDef.FAMILY_NAMES[c.family]), c)
	return out


# --- Order --------------------------------------------------------------------------------

## Rarity high to low, then by type, then the best of each.
static func rarity_less(a: GearItem, b: GearItem) -> bool:
	if a.rarity != b.rarity:
		return a.rarity > b.rarity
	return type_less(a, b)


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
		var i := SliceContent.known_families().find(g.weapon.family)
		return (i if i >= 0 else SliceContent.known_families().size())
	var j := SliceContent.ARMOR_FAMILIES.find(g.armor.family)
	return 100 + int(g.armor.slot) * 20 + (j if j >= 0 else 19)
