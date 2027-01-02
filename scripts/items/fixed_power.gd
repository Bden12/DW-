class_name FixedPower
extends RefCounted
## Step 735: the one question every menu, save and forge rule asks about a piece whose perk is its own and can't change: Deep gear
## (DeepGear, step 676) and boss Mythics (BossMythics). A third kind of such gear joins here and nowhere else.


static func has(id: StringName) -> bool:
	return DeepGear.has(id) or BossMythics.has(id)


static func is_on(g: GearItem) -> bool:
	return g != null and has(g.perk)


static func valid(is_weapon: bool, family: String, id: StringName) -> bool:
	return DeepGear.valid(is_weapon, family, id) or BossMythics.valid(is_weapon, family, id)


static func piece_name(id: StringName) -> String:
	return BossMythics.piece_name(id) if BossMythics.has(id) else DeepGear.piece_name(id)


static func display_name(id: StringName) -> String:
	return BossMythics.display_name(id) if BossMythics.has(id) else DeepGear.display_name(id)


static func describe(id: StringName) -> String:
	return BossMythics.describe(id) if BossMythics.has(id) else DeepGear.describe(id)


## The heading over it on an item card.
static func title(id: StringName) -> String:
	return "Boss power" if BossMythics.has(id) else "Deep perk"


## Why the Forge won't touch it.
static func blocker(id: StringName) -> String:
	return "a boss power is fixed" if BossMythics.has(id) else "a Deep perk is fixed"


## Deep perks are BuildEvents rules; a boss power is code (MythicPlay) and has none.
static func rules(id: StringName, source: StringName) -> Array:
	return DeepGear.rules(id, source) if DeepGear.has(id) else []
