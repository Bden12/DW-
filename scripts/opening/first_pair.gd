class_name FirstPair
extends RefCounted
## Step 561: the first two statuses that meet. None of the starting weapons' statuses reacts with Cindrel's Burn, so the
## first pack beaten in Saltmere leaves a pair of Twinblades that Poison: together they make a Blight Flare. The card that
## says so is LaterCards' "pair", the goal is Goals' "first_reaction". Never in a Challenge Run, whose loot is its own.

const FAMILY := "Twinblades"
const PERK := "Sting"   # hits may add a stack of Poison, on top of the family's own chance


static func make() -> GearItem:
	var g := GearItem.of_weapon(SliceContent.weapon(FAMILY), Enums.Rarity.COMMON, 1)
	for id in WeaponPerks.pool(FAMILY):
		if WeaponPerks.display_name(id) == PERK:
			g.perk = id
	return g


## The first pack ever beaten, out in Saltmere.
static func owed(p: PlayerProgress, in_saltmere: bool) -> bool:
	return in_saltmere and p.challenge == null and not p.quests_done.has(Goals.FIRST_PACK)


static func drop(parent: Node, at: Vector3, say: Callable) -> Pickup:
	var g := make()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return Pickup.spawn(parent, at, Pickup.Kind.ITEM, 1,
		{"type": "gear", "item": g, "name": g.full_name(), "color": UiStyle.rarity_color(g.rarity)}, collect.bind(g, say), rng)


## Straight into the bag: the loot filter never takes these. A full bag leaves them lying.
static func collect(p: PlayerController, g: GearItem, say: Callable) -> bool:
	if not p.progress.inventory.add_loot(g):
		say.call("Bag full! Sell something at camp.")
		return false
	say.call("Picked up %s. They Poison what they hit." % g.full_name())
	return true
