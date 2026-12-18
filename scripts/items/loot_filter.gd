class_name LootFilter
## The loot filter (playtest 2, M2): gear drops at or below a chosen rarity, or at or below a chosen
## grade (tier), are dismantled the moment they are picked up, for their materials, and never reach the bag.
## Both are player options (GameSettings "loot_rarity", "loot_tier"; 0 = Off) and either one matching is
## enough. Only plain gear drops are filtered: never Primes (the boss's Prime Longblade), chips, disks, keys or boss
## materials, never equipped or shop-bought gear (those never come through a pickup anyway).

## Choices for "Auto-dismantle rarity": Off, then "at or below" Common / Rare / Epic.
const RARITY_NAMES := ["Off", "Common", "Rare or below", "Epic or below"]
## Choices for "Auto-dismantle grade": Off, then "at or below" Alpha .. Zeta (never Omega).
const TIER_NAMES := ["Off", "Alpha", "Beta or below", "Gamma or below", "Delta or below", "Epsilon or below", "Zeta or below"]


static func rarity_setting() -> int:
	return clampi(int(GameSettings.get_value("loot_rarity")), 0, RARITY_NAMES.size() - 1)


static func tier_setting() -> int:
	return clampi(int(GameSettings.get_value("loot_tier")), 0, TIER_NAMES.size() - 1)


static func is_on() -> bool:
	return rarity_setting() > 0 or tier_setting() > 0


## Cycles one of the two options by `dir` (wrapping), remembers it, and returns its name.
static func step(key: String, dir: int = 1) -> String:
	var names := RARITY_NAMES if key == "loot_rarity" else TIER_NAMES
	GameSettings.set_value(key, posmod(int(GameSettings.get_value(key)) + dir, names.size()))
	GameSettings.save_to()
	return names[int(GameSettings.get_value(key))]


## Short summary for a menu tag: "OFF", or the active parts, e.g. "COMMON · BETA-".
static func summary() -> String:
	if not is_on():
		return "OFF"
	var bits: Array = []
	if rarity_setting() > 0:
		bits.append(Enums.RARITY_NAMES[rarity_setting() - 1].to_upper() + ("-" if rarity_setting() > 1 else ""))
	if tier_setting() > 0:
		bits.append(Enums.GRADE_NAMES[tier_setting() - 1].to_upper() + ("-" if tier_setting() > 1 else ""))
	return " · ".join(bits)


## Whether the filter would dismantle `g` on pickup (with the current options).
static func matches(p: PlayerProgress, g: GearItem) -> bool:
	if g == null or g.prime or g.bought or g.locked:
		return false
	if p and p.equipment.is_equipped(g):
		return false
	var r := rarity_setting()
	var t := tier_setting()
	return (r > 0 and int(g.rarity) <= r - 1) or (t > 0 and int(g.grade()) <= t - 1)


## Dismantles a picked-up `g` that matches, instead of bagging it. Weapons pay a normal dismantle
## (gold, shards, components, the bonus disk chance); armor has no family component, so it pays a small
## share of that gold and shards (Tuning.LOOT_FILTER_ARMOR_SHARE). Socketed chips go to the bag. Returns the payout ({} when `g` doesn't match).
static func salvage(p: PlayerProgress, g: GearItem, rng: RandomNumberGenerator = null) -> Dictionary:
	if not matches(p, g):
		return {}
	if g.is_weapon():
		return Dismantle.pay(p, g, rng)
	var share := Tuning.LOOT_FILTER_ARMOR_SHARE
	var out := {"gold": maxi(1, roundi(Dismantle.gold(g) * share)), "shards": roundi(Dismantle.shards(g) * share),
		"components": 0, "id": &"", "disks": []}
	for c in g.chips:
		if c:
			p.inventory.add_chip(c)
	p.gold += out.gold
	p.shards_carried += out.shards
	return out


## The HUD line for a salvage, e.g. "Auto-dismantled Common Alpha Blade: +12 gold, +4 shards, +1 Blade part".
static func hud_line(g: GearItem, out: Dictionary) -> String:
	var bits: Array = ["+%d gold" % out.gold]
	if out.shards > 0:
		bits.append("+%d shards" % out.shards)
	if out.components > 0:
		bits.append("+%d %s" % [out.components, Dismantle.component_name(g)])
	if out.disks.size() > 0:
		bits.append("+%d disk%s" % [out.disks.size(), "" if out.disks.size() == 1 else "s"])
	return "Auto-dismantled %s: %s" % [g.full_name(), ", ".join(bits)]
