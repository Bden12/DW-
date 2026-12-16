class_name WeaponFavourites
extends RefCounted
## Four favourite weapon slots (C2). The slots hold GearItems from the bag; a weapon that has left
## the bag (sold, dismantled) is dropped from its slot the next time the slots are read. Cycling goes
## to the next filled slot after the one in hand, skipping empty slots.

const SLOTS := 4


## The four slots as a fresh array, null where empty or where the weapon is no longer in the bag.
static func slots(p: PlayerProgress) -> Array:
	var out: Array = []
	for i in SLOTS:
		var g = p.fav_weapons[i] if i < p.fav_weapons.size() else null
		out.append(g if g != null and p.inventory.gear.has(g) else null)
	p.fav_weapons = out.duplicate()
	return out


## Slot index (0-3) of a weapon, or -1.
static func slot_of(p: PlayerProgress, g: GearItem) -> int:
	return slots(p).find(g) if g != null else -1


## Marks the weapon as a favourite in the first empty slot, or clears it if it already is one.
## Returns the slot it now occupies (0-3), -1 when it was cleared, -2 when all four are taken.
static func toggle(p: PlayerProgress, g: GearItem) -> int:
	var s := slots(p)
	p.fav_seeded = true
	var at := s.find(g)
	if at >= 0:
		p.fav_weapons[at] = null
		return -1
	var free := s.find(null)
	if free < 0:
		return -2
	p.fav_weapons[free] = g
	return free


## The weapon to draw next: the next filled slot after the one in hand (wrapping), or from the
## first filled slot when the weapon in hand is not a favourite. Null when there is nothing else.
static func next(p: PlayerProgress, current: GearItem) -> GearItem:
	var s := slots(p)
	var from := s.find(current)
	for step in range(1, SLOTS + 1):
		var g = s[(from + step) % SLOTS]
		if g != null and g != current:
			return g
	return null


## An old save (or a fresh game) with no favourites yet starts with the weapon in hand in slot 1.
static func seed(p: PlayerProgress) -> void:
	if p.fav_seeded:
		return
	p.fav_seeded = true
	if p.equipment.weapon != null and slots(p).all(func(g): return g == null):
		p.fav_weapons[0] = p.equipment.weapon
