class_name LootFilter
## Step 588: the player's own rules (LootRules) are read first, from the top; the first one that fits decides. The pair
## below is what happens to everything else.
##
## The loot filter (playtest 2, M2; one rule since step 372, playtest 4 M4): gear drops at or below a chosen
## rarity and at or below a chosen grade (tier) are dismantled the moment they are picked up, for their
## materials, and never reach the bag. Both are player options (GameSettings "loot_rarity", "loot_tier"; 0 =
## unset). An unset half means "any": rarity alone takes that rarity at every grade, grade alone every rarity
## at that grade, both set must both hold; both unset is Off. Only plain gear drops are filtered: never Primes (the boss's gift), chips, disks, keys or boss
## materials, never equipped or shop-bought gear (those never come through a pickup anyway).

## Choices for "Auto-dismantle rarity": Off, then "at or below" Common / Rare / Epic.
const RARITY_NAMES := ["Off", "Common", "Rare or below", "Epic or below"]
## Choices for "Auto-dismantle grade": Off, then "at or below" Alpha .. Zeta (never Omega).
const TIER_NAMES := ["Off", "Alpha", "Beta or below", "Gamma or below", "Delta or below", "Epsilon or below", "Zeta or below"]


static func rarity_setting() -> int:
	return clampi(int(GameSettings.get_value("loot_rarity")), 0, RARITY_NAMES.size() - 1)


static func tier_setting() -> int:
	return clampi(int(GameSettings.get_value("loot_tier")), 0, TIER_NAMES.size() - 1)


## Whether the rarity and grade pair is set.
static func base_on() -> bool:
	return rarity_setting() > 0 or tier_setting() > 0


## Whether the filter does anything at all.
static func is_on() -> bool:
	return base_on() or LootRules.active() > 0


## Cycles one of the two options by `dir` (wrapping), remembers it, and returns its name.
static func step(key: String, dir: int = 1) -> String:
	var names := RARITY_NAMES if key == "loot_rarity" else TIER_NAMES
	GameSettings.set_value(key, posmod(int(GameSettings.get_value(key)) + dir, names.size()))
	GameSettings.save_to()
	return names[int(GameSettings.get_value(key))]


## The name a choice row shows: "Off" while the whole filter is off, "Any" for the unset half of an active one.
static func choice_name(key: String) -> String:
	var v := rarity_setting() if key == "loot_rarity" else tier_setting()
	if v == 0:
		return "Any" if base_on() else "Off"
	return (RARITY_NAMES if key == "loot_rarity" else TIER_NAMES)[v]


## The whole rule in one plain sentence, e.g. "Auto-dismantle: Common and Rare gear, any grade."
static func rule_text() -> String:
	if not base_on():
		return "Off: every drop goes to your bag."
	var r := rarity_setting()
	var t := tier_setting()
	var what := "any rarity"
	if r > 0:
		var names: Array = Enums.RARITY_NAMES.slice(0, r)
		what = (names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]) + " gear"
	var grade := "any grade"
	if t == 1:
		grade = "grade Alpha only"
	elif t > 1:
		grade = "grade %s or below" % Enums.GRADE_NAMES[t - 1]
	return "Auto-dismantle: %s, %s." % [what, grade]


## The rule short enough for one menu row, e.g. "Common–Rare, any grade" or "Any rarity, Beta or below".
static func short_rule() -> String:
	if not base_on():
		return "Off: every drop goes to your bag"
	var r := rarity_setting()
	var t := tier_setting()
	var what := "Any rarity"
	if r == 1:
		what = "Common only"
	elif r > 1:
		what = "Common–%s" % Enums.RARITY_NAMES[r - 1]
	var grade := "any grade"
	if t == 1:
		grade = "Alpha only"
	elif t > 1:
		grade = "%s or below" % Enums.GRADE_NAMES[t - 1]
	return "%s, %s" % [what, grade]


const BASE := -1   ## decide(): the rarity and grade pair takes it
const NONE := -2   ## decide(): nothing fits, the drop is left as it is


## What decides `g`: the place of the first rule that fits (LootRules.all()), BASE or NONE. A dismantle rule passes over
## what may never be dismantled, so a Prime can still be recoloured by a rule further down.
static func decide(p: PlayerProgress, g: GearItem) -> int:
	if g == null:
		return NONE
	var free := _may_take(p, g)
	var rules := LootRules.all()
	for i in rules.size():
		if (free or rules[i].action != LootRules.Action.DISMANTLE) and LootRules.fits(rules[i], g):
			return i
	return BASE if free and _base_fits(g) else NONE


## How many items in the bag `rule` decides (its place, or BASE), as if they dropped now.
static func bag_matches(p: PlayerProgress, rule: int = BASE) -> int:
	if p == null or not is_on():
		return 0
	return p.inventory.gear.filter(func(g): return decide(p, g) == rule).size()


## "N items in your bag would match." (a preview of the rule against what you carry).
static func preview_text(p: PlayerProgress, rule: int = BASE) -> String:
	var n := bag_matches(p, rule)
	return "%d item%s in your bag would match." % [n, "" if n == 1 else "s"]


## Short summary for a menu tag: "OFF", the pair's parts, e.g. "COMMON · BETA-", or with rules of your own "3 RULES".
static func summary() -> String:
	if not is_on():
		return "OFF"
	if LootRules.active() > 0:
		return "%d RULE%s" % [LootRules.active(), "" if LootRules.active() == 1 else "S"]
	var bits: Array = []
	if rarity_setting() > 0:
		bits.append(Enums.RARITY_NAMES[rarity_setting() - 1].to_upper() + ("-" if rarity_setting() > 1 else ""))
	if tier_setting() > 0:
		bits.append(Enums.GRADE_NAMES[tier_setting() - 1].to_upper() + ("-" if tier_setting() > 1 else ""))
	return " · ".join(bits)


## Whether the filter may dismantle `g` at all: never a Prime, nor bought, locked or worn gear.
static func _may_take(p: PlayerProgress, g: GearItem) -> bool:
	return not (DeepGear.is_deep(g) or g.prime or g.bought or g.locked or (p != null and p.equipment.is_equipped(g)))


static func _base_fits(g: GearItem) -> bool:
	var r := rarity_setting()
	var t := tier_setting()
	return base_on() and (r == 0 or int(g.rarity) <= r - 1) and (t == 0 or int(g.grade()) <= t - 1)


## Whether the filter would dismantle `g` on pickup (with the current options).
static func matches(p: PlayerProgress, g: GearItem) -> bool:
	var by := decide(p, g)
	return by == BASE or (by >= 0 and LootRules.all()[by].action == LootRules.Action.DISMANTLE)


## How a rule wants `g` to look on the ground: {"color", "loud"}, or {} for its rarity's own look.
static func look(g: GearItem) -> Dictionary:
	var by := decide(null, g)
	if by < 0 or LootRules.all()[by].action != LootRules.Action.RECOLOR:
		return {}
	var r: Dictionary = LootRules.all()[by]
	return {"color": SignalPalette.filter_color(r.color), "loud": r.loud}


## Dismantles a picked-up `g` that matches, instead of bagging it. Weapons pay a normal dismantle
## (Weapon Parts, shards, the bonus disk chance); armor has no Parts in it, so it pays a little gold and a
## share of the shards (Tuning.LOOT_FILTER_ARMOR_GOLD, _SHARE). Socketed chips go to the bag. Returns the payout ({} when `g` doesn't match).
static func salvage(p: PlayerProgress, g: GearItem, rng: RandomNumberGenerator = null) -> Dictionary:
	if not matches(p, g):
		return {}
	if g.is_weapon():
		return Dismantle.pay(p, g, rng)
	var share := Tuning.LOOT_FILTER_ARMOR_SHARE
	var out := {"gold": maxi(1, roundi(g.sell_price() * Tuning.LOOT_FILTER_ARMOR_GOLD)), "shards": roundi(Dismantle.shards(g) * share),
		"parts": 0, "disks": []}
	for c in g.chips:
		if c:
			p.inventory.add_chip(c)
	p.gold += out.gold
	p.shards_carried += out.shards
	return out


## The HUD line for a salvage, e.g. "Auto-dismantled Common Alpha Blade: +1 Weapon Parts, +4 shards".
static func hud_line(g: GearItem, out: Dictionary) -> String:
	var bits: Array = []
	if out.get("gold", 0) > 0:
		bits.append("+%d gold" % out.gold)
	if out.parts > 0:
		bits.append("+%s" % Materials.amount(Materials.PARTS, out.parts))
	if out.shards > 0:
		bits.append("+%d shards" % out.shards)
	if out.disks.size() > 0:
		bits.append("+%d disk%s" % [out.disks.size(), "" if out.disks.size() == 1 else "s"])
	return "Auto-dismantled %s: %s" % [g.full_name(), ", ".join(bits)]
