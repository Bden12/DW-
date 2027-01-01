class_name BuildTargets
extends RefCounted
## Step 165 (Builds B10, GDD 22 Crafting and targeting, GDD 06): themed gear on purpose. A theme is a status
## (every family that can roll a perk applying it), a weapon type, a weapon family, or an armor family.
## Targeted goal chests let you pick a theme; the Curio Trader (camp) shows a new theme on every visit.
## A theme is {"id": String, "kind": "status"|"type"|"wfam"|"afam", "name": String, "families": Array,
## "status": int}. Gear rolled inside a theme is always Rare or better and carries a perk.

const CHEST_ITEM := &"target_chest"   # PlayerProgress.items_held: unopened targeted chests
const CACHE_ITEM := &"fault_cache"     # the same for themed Fault caches (step 410)


## Statuses some weapon perk (rolled pool) applies or grants, in Enums.Status order.
static func status_ids() -> Array:
	var seen := {}
	for fam in WeaponPerks.families():
		for id in WeaponPerks.pool(fam):
			var s := perk_status(id)
			if s > 0:
				seen[s] = true
	var out := seen.keys()
	out.sort()
	return out


## The status a weapon perk applies or grants (0 = none).
static func perk_status(id: StringName) -> int:
	var eff: Dictionary = WeaponPerks.rule(id).get("effect", {})
	return int(eff.get("status", 0)) if eff.get("kind", "") in ["apply_status", "buff_self"] else 0


static func status_theme(s: int) -> Dictionary:
	var fams: Array = []
	for fam in WeaponPerks.families():
		if WeaponPerks.pool(fam).any(func(id): return perk_status(id) == s):
			fams.append(fam)
	return {"id": "status:%d" % s, "kind": "status", "name": "%s gear" % Enums.STATUS_NAMES[s], "families": fams, "status": s}


static func type_theme(t: int) -> Dictionary:
	var fams: Array = SliceContent.FAMILIES.filter(func(f): return SliceContent.weapon(f).type == t and not WeaponPerks.pool(f).is_empty())
	return {"id": "type:%d" % t, "kind": "type", "name": "%s weapons" % Enums.WEAPON_TYPE_NAMES[t], "families": fams, "status": 0}


static func weapon_family_theme(fam: String) -> Dictionary:
	return {"id": "wfam:" + fam, "kind": "wfam", "name": fam, "families": [fam], "status": 0}


static func armor_theme(fam: String) -> Dictionary:
	return {"id": "afam:" + fam, "kind": "afam", "name": fam, "families": [fam], "status": 0}


static func statuses() -> Array:
	return status_ids().map(func(s): return status_theme(s))


static func weapon_families() -> Array:
	return SliceContent.FAMILIES.map(func(f): return weapon_family_theme(f))


## The armor families `p` can find (ArmorPool; null: the first six).
static func armor_families(p: PlayerProgress = null) -> Array:
	return ArmorPool.open(p).map(func(f): return armor_theme(f))


## Themes a visit of the Curio Trader can pick from: a status, a weapon type or an armor family.
static func vendor_themes() -> Array:
	var out: Array = statuses()
	for t in range(Enums.WEAPON_TYPE_NAMES.size()):
		var th := type_theme(t)
		if not th.families.is_empty():
			out.append(th)
	out.append_array(armor_families())
	return out


static func is_armor(theme: Dictionary) -> bool:
	return theme.kind == "afam"


## The Curio Trader's grade (and the least a chest pays): Alpha, Beta once Hard is open, Gamma once Very Hard is.
static func grade_for(p: PlayerProgress) -> Enums.Grade:
	if p.mode_unlocked(Enums.Mode.VERY_HARD):
		return Enums.Grade.GAMMA
	return Enums.Grade.BETA if p.mode_unlocked(Enums.Mode.HARD) else Enums.Grade.ALPHA


## Step 705: the best grade an open mode drops.
static func chest_top(p: PlayerProgress) -> Enums.Grade:
	var top: int = Tuning.MODE_TOP_GRADE[Enums.Mode.NORMAL]
	for m in Enums.Mode.values():
		if p.mode_unlocked(m):
			top = maxi(top, Tuning.MODE_TOP_GRADE[m])
	return top as Enums.Grade


## Step 705: a targeted chest pays the best grade the player can use in `fam` (tech for a weapon, level for armor), up to
## `chest_top`, and never under `grade_for` (what it paid before: GDD 06 had promised "your highest open grade").
static func chest_grade(p: PlayerProgress, fam: String, armor: bool) -> Enums.Grade:
	var best: int = grade_for(p)
	for g in range(best + 1, chest_top(p) + 1):
		var need: float = Tuning.ARMOR_LEVEL_REQ[g] if armor else Tuning.GRADE_TECH_REQ[g]
		var have: float = p.level if armor else p.tech.get_tech(SliceContent.weapon(fam).type)
		if have >= need:
			best = g
	return best as Enums.Grade


## "It will be Gamma." for a theme of one family, "Beta to Gamma, by your tech." for a mixed one.
static func chest_grade_text(p: PlayerProgress, theme: Dictionary) -> String:
	var gs: Array = theme.families.map(func(f): return int(chest_grade(p, f, is_armor(theme))))
	if gs.is_empty():
		return ""
	if gs.min() == gs.max():
		return "It will be %s." % Enums.GRADE_NAMES[gs.max()]
	return "%s to %s, the best your tech can hold." % [Enums.GRADE_NAMES[gs.min()], Enums.GRADE_NAMES[gs.max()]]


## Rolls one piece of gear inside `theme`: Rare or better (Epic with `epic_chance`), a perk, drop-style affixes.
## A status theme forces a perk with that status. `holder` (a chest): the best grade they can use instead of `grade`.
static func make_gear(rng: RandomNumberGenerator, theme: Dictionary, grade: Enums.Grade, epic_chance: float = 0.0, holder: PlayerProgress = null) -> GearItem:
	var fam: String = theme.families[rng.randi() % theme.families.size()]
	if holder != null:
		grade = chest_grade(holder, fam, is_armor(theme))
	var g := GearItem.of_armor(SliceContent.armor(fam, grade)) if is_armor(theme) else GearItem.of_weapon(SliceContent.weapon(fam, grade))
	var rarity: Enums.Rarity = Enums.Rarity.EPIC if rng.randf() < epic_chance else Tuning.TARGET_CHEST_MIN_RARITY
	return _finish(rng, theme, g, rarity)


static func _finish(rng: RandomNumberGenerator, theme: Dictionary, g: GearItem, rarity: Enums.Rarity) -> GearItem:
	var grade := g.grade()
	var drop := {"rarity": rarity, "grade": grade, "prime": false, "chip_slots": LootRoller.chip_slots(rng, rarity),
		"stat_roll": LootRoller.stat_roll(rng, rarity), "affixes": Tuning.AFFIX_COUNT[rarity]}
	g = LootFactory.finish_gear(rng, g, drop)
	if int(theme.status) > 0:
		var ids := WeaponPerks.pool(g.weapon.family).filter(func(id): return perk_status(id) == int(theme.status))
		if not ids.is_empty():
			g.perk = ids[rng.randi() % ids.size()]
	return g


# --- Targeted chests ---------------------------------------------------------------------

static func chests(p: PlayerProgress) -> int:
	return int(p.items_held.get(CHEST_ITEM, 0))


static func chest_blocker(p: PlayerProgress) -> String:
	if chests(p) < 1:
		return "no chest to open"
	if p.inventory.is_full():
		return "Your bag is full"
	return ""


## Opens one chest on `theme`: gear lands in the bag. Returns the item, or null (nothing spent).
static func open_chest(p: PlayerProgress, theme: Dictionary, rng: RandomNumberGenerator) -> GearItem:
	if chest_blocker(p) != "" or theme.is_empty() or theme.families.is_empty():
		return null
	var g := make_gear(rng, theme, grade_for(p), 0.15, p)
	p.items_held[CHEST_ITEM] = chests(p) - 1
	p.inventory.add_loot(g)
	return g


# --- Themed Fault caches (step 410; docs/PLAN-top-tier.md D7) ---------------------------------

static func caches(p: PlayerProgress) -> int:
	return int(p.items_held.get(CACHE_ITEM, 0))


static func cache_blocker(p: PlayerProgress) -> String:
	if caches(p) < 1:
		return "no cache to open"
	if p.inventory.is_full():
		return "Your bag is full"
	return ""


## Opens one cache on `theme`: a Mythic, always of FAULT_CACHE_GRADE (Omega), in the bag. Null = nothing spent.
static func open_cache(p: PlayerProgress, theme: Dictionary, rng: RandomNumberGenerator) -> GearItem:
	if cache_blocker(p) != "" or theme.is_empty() or theme.families.is_empty():
		return null
	var fam: String = theme.families[rng.randi() % theme.families.size()]
	var grade: Enums.Grade = Tuning.FAULT_CACHE_GRADE
	var g := GearItem.of_armor(SliceContent.armor(fam, grade)) if is_armor(theme) else GearItem.of_weapon(SliceContent.weapon(fam, grade))
	g = _finish(rng, theme, g, Enums.Rarity.MYTHIC)
	p.items_held[CACHE_ITEM] = caches(p) - 1
	p.inventory.add_loot(g)
	return g


# --- The Curio Trader (rotating themed vendor) -----------------------------------------------

## The theme of visit number `visit` (a pure function of it, so a reload shows the same stall).
## Step 510: once more armor families are open an armor visit picks among all of them; how often a visit is about armor,
## a status or a weapon type stays as it was.
static func curio_theme(visit: int, p: PlayerProgress = null) -> Dictionary:
	var all := vendor_themes()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("curio_theme_%d" % visit)
	var theme: Dictionary = all[rng.randi() % all.size()]
	var fams := ArmorPool.open(p)
	if is_armor(theme) and fams.size() > ArmorPool.ORIGINAL.size():
		return armor_theme(fams[rng.randi() % fams.size()])
	return theme


## The stock of visit `visit`: CURIO_STOCK pieces of the theme, at a premium. Same visit, same stock.
static func curio_stock(visit: int, grade: Enums.Grade, p: PlayerProgress = null) -> Array:
	var theme := curio_theme(visit, p)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("curio_stock_%d" % visit)
	var out: Array = []
	for i in Tuning.CURIO_STOCK:
		var g := make_gear(rng, theme, grade, Tuning.CURIO_EPIC_CHANCE)
		out.append({"item": g, "price": curio_price(g)})
	return out


static func curio_price(g: GearItem) -> int:
	return roundi(g.price() * Tuning.CURIO_PREMIUM)
