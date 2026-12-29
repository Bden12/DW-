class_name LootRules
## The loot filter's own rules (step 588, GDD 06): a list read from the top, where the first rule that fits a gear
## drop decides what happens to it: Dismantle on pickup, Recolour it on the ground, or Keep it as it is. A rule fits
## when every condition does: the families (weapon types, cores, boards), rarity, grade, chip slots and bonus stats.
## What no rule fits falls to LootFilter's rarity and grade pair ("Everything else").
## Rules are plain dictionaries in GameSettings "loot_rules": read them freely, change them only through `edit` and
## the other calls below, which copy, clean, save and recolour what already lies on the ground.

enum Action { DISMANTLE, RECOLOR, KEEP }
const ACTION_NAMES := ["Dismantle", "Recolour", "Keep"]
const MAX := 16
## A dismantle rule never takes a Legendary or a Mythic, whatever its range says.
const DISMANTLE_CAP := Enums.Rarity.EPIC
const SLOTS_MAX := 5
const TOP_RARITY := Enums.Rarity.MYTHIC
const TOP_GRADE := Enums.Grade.OMEGA


static func all() -> Array:
	return GameSettings.get_value("loot_rules")


## How many rules are switched on.
static func active() -> int:
	return all().filter(func(r): return r.on).size()


## A new rule of this kind, narrow enough to be harmless: Commons to dismantle, or Epic and better to recolour or keep.
static func fresh(action: int) -> Dictionary:
	var low := action == Action.DISMANTLE
	return {"on": true, "action": action, "color": 0, "loud": false, "families": [], "bonuses": [],
		"rarity_min": Enums.Rarity.COMMON if low else Enums.Rarity.EPIC,
		"rarity_max": Enums.Rarity.COMMON if low else TOP_RARITY,
		"grade_min": Enums.Grade.ALPHA, "grade_max": TOP_GRADE, "slots": 0}


## Whatever a settings file holds, made into rules that can be used. A rule that can't be read is dropped, not guessed
## at. A family this build doesn't know stays: without it the rule would fit every family.
static func clean(v: Variant) -> Array:
	var out: Array = []
	if not v is Array:
		return out
	for r in v:
		if out.size() >= MAX:
			break
		if not r is Dictionary or not r.get("families", []) is Array or not r.get("bonuses", []) is Array:
			continue
		if not ["action", "rarity_min", "rarity_max", "grade_min", "grade_max"].all(func(k): return r.get(k) is int):
			continue
		var c := {"on": r.get("on", true) == true, "action": clampi(r.action, 0, ACTION_NAMES.size() - 1),
			"color": clampi(_int(r.get("color")), 0, SignalPalette.FILTER_NAMES.size() - 1), "loud": r.get("loud", false) == true,
			"families": _names(r.get("families", [])), "bonuses": _names(r.get("bonuses", [])),
			"rarity_min": clampi(r.rarity_min, 0, TOP_RARITY), "grade_min": clampi(r.grade_min, 0, TOP_GRADE),
			"slots": clampi(_int(r.get("slots")), 0, SLOTS_MAX)}
		c["rarity_max"] = clampi(r.rarity_max, c.rarity_min, TOP_RARITY)
		c["grade_max"] = clampi(r.grade_max, c.grade_min, TOP_GRADE)
		out.append(c)
	return out


static func _int(v: Variant) -> int:
	return v if v is int else 0


static func _names(v: Array) -> Array:
	var out: Array = []
	for n in v:
		if (n is String or n is StringName) and not out.has(String(n)):
			out.append(String(n))
	return out


# --- Changing them ----------------------------------------------------------------------

static func _store(rules: Array) -> void:
	GameSettings.set_value("loot_rules", rules)
	GameSettings.save_to()


## Adds a new rule and returns its place. Recolour and Keep go to the top and Dismantle to the bottom, so a new
## dismantle rule never takes what an older rule keeps. -1 when the list is full.
static func add(action: int) -> int:
	var rules := all().duplicate(true)
	if rules.size() >= MAX:
		return -1
	var at := rules.size() if action == Action.DISMANTLE else 0
	rules.insert(at, fresh(action))
	_store(rules)
	return at


static func edit(i: int, key: String, v: Variant) -> void:
	var rules := all().duplicate(true)
	if i < 0 or i >= rules.size():
		return
	rules[i][key] = v
	# The two ends of a range push each other along instead of crossing.
	for k in ["rarity", "grade"]:
		if key == k + "_min":
			rules[i][k + "_max"] = maxi(rules[i][k + "_max"], v)
		elif key == k + "_max":
			rules[i][k + "_min"] = mini(rules[i][k + "_min"], v)
	_store(rules)


## Steps a numbered field by `dir` through `count` values, wrapping.
static func step(i: int, key: String, dir: int, count: int) -> void:
	if i >= 0 and i < all().size():
		edit(i, key, posmod(mini(all()[i][key], count - 1) + dir, count))


## Puts `names` into a rule's list ("families" or "bonuses"), or takes them out when all of them are in it already.
static func toggle(i: int, key: String, names: Array) -> void:
	if i < 0 or i >= all().size():
		return
	var have: Array = all()[i][key].duplicate()
	var full := names.all(func(n): return have.has(n))
	for n in names:
		if full:
			have.erase(n)
		elif not have.has(n):
			have.append(n)
	edit(i, key, have)


## Moves a rule up (-1) or down (1) and returns its new place.
static func move(i: int, dir: int) -> int:
	var to := i + dir
	var rules := all().duplicate(true)
	if i < 0 or i >= rules.size() or to < 0 or to >= rules.size():
		return i
	rules.insert(to, rules.pop_at(i))
	_store(rules)
	return to


static func remove(i: int) -> void:
	var rules := all().duplicate(true)
	if i >= 0 and i < rules.size():
		rules.remove_at(i)
		_store(rules)


# --- What a rule fits -------------------------------------------------------------------

static func fits(r: Dictionary, g: GearItem) -> bool:
	if g == null or not r.on:
		return false
	if g.rarity < r.rarity_min or g.rarity > top_rarity(r) or g.grade() < r.grade_min or g.grade() > r.grade_max:
		return false
	if g.chip_slots < r.slots:
		return false
	if not r.families.is_empty() and not r.families.has(g.weapon.family if g.is_weapon() else g.armor.family):
		return false
	return r.bonuses.is_empty() or g.affixes.any(func(a): return r.bonuses.has(bonus_name(a)))


## The best rarity a rule reaches: a dismantle rule stops at Epic.
static func top_rarity(r: Dictionary) -> int:
	return mini(r.rarity_max, DISMANTLE_CAP) if r.action == Action.DISMANTLE else r.rarity_max


## Every bonus a drop can roll, by the names the rules use.
static func bonus_names() -> Array:
	return GearItem.STAT_SHORT + ["Crit"] + ChipDef.ELEMENT_NAMES.slice(1).map(func(e): return e + " resistance")


static func bonus_name(a: Dictionary) -> String:
	match a.kind:
		"crit": return "Crit"
		"res": return ChipDef.ELEMENT_NAMES[a.key] + " resistance"
	return GearItem.STAT_SHORT[a.key]


## The families by group, in list order: one group per weapon type, then the cores and the boards.
static func groups() -> Array:
	var out: Array = []
	for t in Enums.WEAPON_TYPE_NAMES.size():
		var fams := SliceContent.FAMILIES.filter(func(f): return SliceContent.weapon(f).type == t)
		if not fams.is_empty():
			out.append({"name": Enums.WEAPON_TYPE_NAMES[t] + " weapons", "icon": GameMenus.gear_icon(GearItem.of_weapon(SliceContent.weapon(fams[0]))), "families": fams})
	for slot in [ArmorDef.Slot.CORE, ArmorDef.Slot.BOARD]:
		out.append({"name": "Armor Cores" if slot == ArmorDef.Slot.CORE else "Armor Boards",
			"icon": "core" if slot == ArmorDef.Slot.CORE else "board",
			"families": SliceContent.ARMOR_FAMILIES.filter(func(f): return SliceContent.armor(f).slot == slot)})
	return out


# --- In words ---------------------------------------------------------------------------

## The families as few names as say it: whole groups by their group's name, then single families.
static func family_parts(r: Dictionary) -> Array:
	var left: Array = r.families.duplicate()
	var out: Array = []
	for gr in groups():
		if gr.families.all(func(f): return left.has(f)):
			out.append(gr.name)
			left = left.filter(func(f): return not gr.families.has(f))
	return out + left


static func _range(names: Array, lo: int, hi: int, any: String) -> String:
	if lo == 0 and hi == names.size() - 1:
		return any
	if lo == hi:
		return names[lo]
	return names[lo] + " or better" if hi == names.size() - 1 else "%s to %s" % [names[lo], names[hi]]


static func rarity_text(r: Dictionary) -> String:
	return _range(Enums.RARITY_NAMES, r.rarity_min, top_rarity(r), "any rarity")


static func grade_text(r: Dictionary) -> String:
	return _range(Enums.GRADE_NAMES, r.grade_min, r.grade_max, "any grade")


## Short enough for a menu row: "Spear +2, Common–Epic" or "Slash, Epic or better".
static func short(r: Dictionary) -> String:
	var parts := family_parts(r)
	var who: String = "Any gear" if parts.is_empty() else parts[0].trim_suffix(" weapons") + (" +%d" % (parts.size() - 1) if parts.size() > 1 else "")
	return "%s, %s" % [who, rarity_text(r).replace(" to ", "–")]


## What it does, for a row's tag: "DISMANTLE", "KEEP", the colour's name, or "OFF".
static func tag(r: Dictionary) -> String:
	if not r.on:
		return "OFF"
	return (SignalPalette.FILTER_NAMES[r.color] if r.action == Action.RECOLOR else ACTION_NAMES[r.action]).to_upper()


## The whole rule in one sentence: "Recolour Gold: Slash weapons and Spear; Epic or better; any grade; ..."
static func sentence(r: Dictionary) -> String:
	if r.action == Action.DISMANTLE and r.rarity_min > DISMANTLE_CAP:
		return "Takes nothing: a dismantle rule stops at Epic. Lower its rarity."
	var parts := family_parts(r)
	var bits: Array = ["any weapon or armor" if parts.is_empty() else ", ".join(parts), rarity_text(r), grade_text(r)]
	if r.slots > 0:
		bits.append("%d or more chip slots" % r.slots)
	if not r.bonuses.is_empty():
		bits.append("a bonus to " + " or ".join(r.bonuses))
	return "%s%s: %s." % [ACTION_NAMES[r.action], " " + SignalPalette.FILTER_NAMES[r.color] if r.action == Action.RECOLOR else "", "; ".join(bits)]
