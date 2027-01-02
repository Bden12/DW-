class_name GearItem
extends RefCounted
## One weapon or armor piece the player owns (GDD 06/07). The def says what it is
## (family + grade); the item carries its rolls: rarity, stat roll, bonus affixes,
## chip slots and the chips socketed in them, and Prime status.

enum Kind { WEAPON, ARMOR }

static var _next_uid: int = 1

var uid: int = 0
var kind: Kind = Kind.WEAPON
var weapon: WeaponDef
var armor: ArmorDef
var rarity: Enums.Rarity = Enums.Rarity.COMMON
var stat_roll: float = 1.0
## Step 205: Forge masterwork level, 0..Tuning.MASTERWORK_MAX (saved; older saves 0).
var masterwork: int = 0
var prime: bool = false
var prime_level: int = 0
var prime_choice: Array = [-1, -1, -1]   # step 160 (B9): option (0 or 1) at +3 / +6 / +10; -1 = not chosen, acts as 0
## A weapon remembers the slot-1 relic it was last used with (step 153); "" = none chosen.
var relic_id: StringName = &""
var chip_slots: int = 0
## Socketed chips; null = empty slot. Always chip_slots long.
var chips: Array = []
## Step 515: each slot's modifier (SocketMods id; "" = a plain socket). Always chip_slots long.
var socket_mods: Array = []
## Set when a shop sold it to the player: it can be sold or destroyed but never dismantled.
var bought: bool = false
## The player locked it: it can't be sold, dismantled or destroyed.
var locked: bool = false
## Step 377: found or awarded and not yet looked at in a menu (saved; shop buys and older saves' gear are not).
var is_new: bool = false
## Bonus affixes: {"kind": "stat"|"res"|"crit", "key": int, "value": float}
var affixes: Array = []
## Step 129: a rolled armor perk (ArmorPerks id; "" = none). Drops roll one; shop armor has none.
var perk: StringName = &""
## Step 165 (B10): how many times the Forge has rerolled a perk or affix on this piece (each costs more).
var rerolls := 0
## Step 169 (B11): the Blightwell's early corruption has been used on this piece (once; it never shatters).
var warped := false
## Step 405 (Implicits ids; "" = none): what full corruption's Ascend gave it, and a Mythic drop's own unique.
var implicit: StringName = &""
var unique: StringName = &""
## Step 410: Aetherforged at the Forge (Aetherforge; once, Mythic only).
var aetherforged := false
## Step 418: Pure-cut at the Forge (PureCut; once, Mythic only): every roll at its top, now and after any reroll.
var pure := false
## Step 154 (Builds B4): a weapon's picked mastery perks, one entry per slot (WeaponPerks ids; "" = no pick,
## the first unlocked one is used). One slot; an Epic or better drop rarely has two. `perk` is the rolled one.
var mastery: Array = [&""]
## Step 155 (Builds B8): a utility spell this armor grants while worn (SpellGrants id; "" = none).
var spell: StringName = &""


func _init() -> void:
	uid = _next_uid
	_next_uid += 1


static func of_weapon(w: WeaponDef, p_rarity: Enums.Rarity = Enums.Rarity.COMMON, slots: int = 0,
		roll: float = 1.0) -> GearItem:
	var g := GearItem.new()
	g.kind = Kind.WEAPON
	g.weapon = w
	g.rarity = p_rarity
	g.stat_roll = roll
	g.set_chip_slots(slots)
	return g


static func of_armor(a: ArmorDef, p_rarity: Enums.Rarity = Enums.Rarity.COMMON, slots: int = 0,
		roll: float = 1.0) -> GearItem:
	var g := GearItem.new()
	g.kind = Kind.ARMOR
	g.armor = a
	g.rarity = p_rarity
	g.stat_roll = roll
	g.set_chip_slots(slots)
	return g


func is_weapon() -> bool:
	return kind == Kind.WEAPON


func grade() -> Enums.Grade:
	return weapon.grade if is_weapon() else armor.grade


func set_chip_slots(n: int) -> void:
	chip_slots = clampi(n, 0, 6 if implicit == &"overfull" else 5)
	chips.resize(chip_slots)
	var had := socket_mods.size()
	socket_mods.resize(chip_slots)
	for i in range(had, chip_slots):
		socket_mods[i] = &""


## The chip in a slot as it really works there, its socket's modifier counted (null = empty). Every sum, rule and text
## about worn chips reads this; `chips` holds the plain ones, which go back to the bag and into saves.
func worn_chip(slot: int) -> ChipDef:
	return as_worn(chips[slot], slot)


## Step 723: how `c` would work in this piece's slot: its socket's modifier, and half strength in armor not made for it.
func as_worn(c: ChipDef, slot: int) -> ChipDef:
	var out := SocketMods.worn(socket_mod(slot), c)
	var fit := chip_fit(c)
	if fit == 1.0:
		return out
	if out == c:
		out = c.at_grade(c.grade)
	out.boost *= fit
	return out


## The share of its strength a chip has in this piece (Tuning.ARMOR_CHIP_HOME): 1.0, or ARMOR_CHIP_AWAY.
func chip_fit(c: ChipDef) -> float:
	if c == null or is_weapon():
		return 1.0
	var home: Array = Tuning.ARMOR_CHIP_HOME.get(ChipDef.FAMILY_KEYS[c.family], [])
	return 1.0 if home.is_empty() or home.has(armor.family) else Tuning.ARMOR_CHIP_AWAY


## A slot's modifier ("" = plain).
func socket_mod(slot: int) -> StringName:
	return socket_mods[slot] if slot < socket_mods.size() else &""


# --- Numbers ----------------------------------------------------------------------

## Weapon attack after the stat roll and Prime bonus.
func atk() -> float:
	if not is_weapon():
		return 0.0
	var a := weapon.atk() * stat_roll * masterwork_mult() * aether_mult()
	if prime:
		a *= PrimeUpgrade.atk_mult(prime_level)
	return a


## The attack the menus show: atk() with the global weapon damage multiplier, i.e. what a hit really uses.
func shown_atk() -> float:
	return atk() * Tuning.WEAPON_DAMAGE_MULT


## Everything this item adds to the wearer's stats: armor stats (rolled), affixes, chips.
func stat_bonus() -> StatBlock:
	var s := StatBlock.new()
	if not is_weapon():
		var own := armor.stats()
		s = own.scaled(stat_roll * masterwork_mult() * aether_mult())
		s.resistances = own.resistances.duplicate()
	for a in affixes:
		match a.kind:
			"stat":   # legacy flat affix (an old save converts these on load; a hand-made one still works)
				s.set_stat(a.key, s.get_stat(a.key) + a.value)
			"res":
				s.resistances[a.key] += a.value
	for i in chip_slots:
		var c := worn_chip(i)
		if c:
			c.add_to(s)
	return s


## Step 152: the % this piece adds to each stat (fractions): "pct" affixes and Ward chips (DEF).
func stat_pct() -> StatBlock:
	var s := StatBlock.new()
	for a in affixes:
		if a.kind == "pct":
			s.set_stat(a.key, s.get_stat(a.key) + a.value)
	s.defense += chip_sum(ChipDef.Family.WARD)
	return s


## Sum of the values of this piece's chips of one family.
func chip_sum(f: ChipDef.Family) -> float:
	var v := 0.0
	for i in chip_slots:
		if chips[i] and chips[i].family == f:
			v += worn_chip(i).value()
	return v


## Step 169: the upside a glass perk adds to `stat` (power|crit|focus|haste); 0 for other perks.
func glass_up(stat: String) -> float:
	if GlassPerks.has(perk) and Tuning.GLASS_PERKS[perk].stat == stat:
		return GlassPerks.up(perk)
	return 0.0


## Step 169: the extra damage taken from this piece's glass chips and glass perk.
func glass_taken() -> float:
	var v := GlassPerks.down(perk)
	for i in chip_slots:
		if chips[i] and chips[i].glass:
			v += worn_chip(i).glass_taken()
	return v


## Crit chance added by affixes and Keen chips (the weapon's own chance is WeaponDef.crit_chance).
func crit_bonus() -> float:
	var v := 0.0
	for a in affixes:
		if a.kind == "crit":
			v += a.value
	return v + chip_sum(ChipDef.Family.KEEN) + glass_up("crit")


func leech() -> float:
	return chip_sum(ChipDef.Family.LEECH)


## Step 718: the card's one big number: {"key", "value", "text"}. ATK on a weapon, its family's own on armor (never "0 HP" on a board).
func headline() -> Dictionary:
	var key: String = "ATK" if is_weapon() else SliceContent.ARMOR_HEADLINE.get(armor.family, "DEF")
	var v := figure(key)
	return {"key": key, "value": v, "text": "+%d%%" % roundi(v) if SHARES.has(key) else str(roundi(v))}


## The headline keys that are shares (shown as "+5%").
const SHARES := ["CRIT", "HASTE", "STATUS TIME", "CHARGE SPEED"]


## What this piece alone gives of `key`: a stat's short name, ATK, or one of SHARES in %.
func figure(key: String) -> float:
	match key:
		"ATK":
			return shown_atk()
		"CRIT":
			return (crit_bonus() + (0.0 if is_weapon() else armor.bonus_value(&"crit"))) * 100.0
		"HASTE":
			return (chip_sum(ChipDef.Family.HASTE) + glass_up("haste") + (0.0 if is_weapon() else armor.haste_bonus())) * 100.0
		"STATUS TIME":
			return 0.0 if is_weapon() else armor.bonus_value(&"status_secs") * 100.0
		"CHARGE SPEED":
			return 0.0 if is_weapon() else armor.bonus_value(&"charge") * 100.0
	return stat_bonus().get_stat(STAT_SHORT.find(key))


## The element this weapon hits with: an Element chip overrides the weapon's own.
## Returns [element, damage bonus].
func hit_element() -> Array:
	for i in chip_slots:
		if chips[i] and chips[i].family == ChipDef.Family.ELEMENT:
			return [chips[i].element, worn_chip(i).value()]
	return [weapon.element if is_weapon() else Enums.Element.NEUTRAL, 0.0]


## Step 561: what this weapon's hits put on an enemy by themselves, before perks: [status, chance, only on crits] each.
## The same two rules PlayerController._sync_build_rules makes: the family's status, then its element's.
func applied() -> Array:
	var out: Array = []
	if not is_weapon():
		return out
	if weapon.status != Enums.Status.NONE and weapon.status_chance > 0.0:
		out.append([weapon.status, weapon.status_chance, weapon.status_on_crit])
	var es: Enums.Status = Tuning.ELEMENT_STATUS.get(hit_element()[0], Enums.Status.NONE)
	if es == Enums.Status.NONE:
		return out
	if es != weapon.status:
		out.append([es, Tuning.ELEMENT_STATUS_CHANCE, false])
	elif weapon.status_chance < Tuning.ELEMENT_STATUS_CHANCE:   # two rolls for the one status
		out = [[es, 1.0 - (1.0 - weapon.status_chance) * (1.0 - Tuning.ELEMENT_STATUS_CHANCE), false]]
	return out


# --- Chips --------------------------------------------------------------------------

func can_socket(c: ChipDef, slot: int) -> bool:
	if slot < 0 or slot >= chip_slots or c == null:
		return false
	if c.weapon_only() and not is_weapon():
		return false
	var slot_kind_ := c.slot_kind()   # trigger chips: offensive ones in weapons, defensive ones in armor
	if (slot_kind_ == "weapon" and not is_weapon()) or (slot_kind_ == "armor" and is_weapon()):
		return false
	# One Element chip per weapon.
	if c.family == ChipDef.Family.ELEMENT:
		for i in chips.size():
			if i != slot and chips[i] and chips[i].family == ChipDef.Family.ELEMENT:
				return false
	return true


## Puts a chip in a slot. Returns the chip it replaced (or null).
func socket(c: ChipDef, slot: int) -> ChipDef:
	if not can_socket(c, slot):
		return null
	var old: ChipDef = chips[slot]
	chips[slot] = c
	return old


func unsocket(slot: int) -> ChipDef:
	if slot < 0 or slot >= chip_slots:
		return null
	var old: ChipDef = chips[slot]
	chips[slot] = null
	return old


## How many chips are socketed.
func chip_count() -> int:
	var n := 0
	for c in chips:
		if c:
			n += 1
	return n


## Takes every chip out (free) and returns them, so the caller can put them in the bag.
func unsocket_all() -> Array:
	var out: Array = []
	for i in chip_slots:
		var c := unsocket(i)
		if c:
			out.append(c)
	return out


# --- Text ---------------------------------------------------------------------------

## Ascended: named, and closed to all Forge work (Ascension).
func is_ascended() -> bool:
	return implicit != &""


## An ascended weapon goes by its family's mythic name ("Oathblade Gamma").
func base_name() -> String:
	if BossMythics.is_on(self):   # step 735: its own name, ascended or not
		return "%s %s" % [BossMythics.piece_name(perk), Enums.GRADE_NAMES[grade()]]
	if is_ascended() and is_weapon():
		return "%s %s" % [Implicits.MYTHIC_NAMES.get(weapon.family, weapon.family), Enums.GRADE_NAMES[weapon.grade]]
	if DeepGear.is_deep(self):   # step 676: found only in the Lantern Deep
		return "%s %s" % [DeepGear.piece_name(perk), Enums.GRADE_NAMES[grade()]]
	return weapon.display_name() if is_weapon() else armor.display_name()


func display_name() -> String:
	return "".join(layers().map(func(l): return l + " ")) + _plain_name()


## The Fault's layers on this piece, in name order (steps 410, 418).
func layers() -> Array:
	return (["Pure-cut"] if pure else []) + (["Aetherforged"] if aetherforged else [])


func _plain_name() -> String:
	var n := base_name()
	if prime:
		n = "Prime " + n + ("" if prime_level == 0 else " +%d" % prime_level)
	if masterwork > 0:
		n += " Mk%d" % masterwork   # step 205: never "+N", which is the Prime level
	if perk != &"":
		n += " · " + perk_name()
	if is_ascended():
		n += ", " + Implicits.epithet(implicit)
	return n


## What list rows and the HUD show: full_name without "Pure-cut" and "Aetherforged" (the card's subtitle says it), and an ascended piece
## leaves its rarity, Prime, Mk and perk to the card too.
func row_name() -> String:
	if not is_ascended():
		return "%s %s" % [Enums.RARITY_NAMES[rarity], _plain_name()]
	return "%s%s, %s" % [base_name(), " +%d" % prime_level if prime and prime_level > 0 else "", Implicits.epithet(implicit)]


## The rolled perk's name (armor perks and weapon perks share the `perk` field).
func perk_name() -> String:
	if GlassPerks.has(perk):
		return GlassPerks.display_name(perk)
	if FixedPower.has(perk):
		return FixedPower.display_name(perk)
	return WeaponPerks.display_name(perk) if is_weapon() else ArmorPerks.display_name(perk)


func perk_text() -> String:
	if GlassPerks.has(perk):
		return GlassPerks.describe(perk)
	if FixedPower.has(perk):
		return FixedPower.describe(perk)
	return WeaponPerks.describe(perk) if is_weapon() else ArmorPerks.describe(perk)


## The mastery perks this weapon has active at `tech` of its type.
func active_mastery(tech: float) -> Array:
	return WeaponPerks.active(weapon.family, mastery, tech) if is_weapon() else []


## Picks `id` for mastery slot `slot` (it must be unlocked; the same perk can't sit in two slots).
func pick_mastery(slot: int, id: StringName, tech: float) -> bool:
	if not is_weapon() or slot < 0 or slot >= mastery.size() or not WeaponPerks.is_unlocked(weapon.family, id, tech):
		return false
	for i in mastery.size():
		if i != slot and mastery[i] == id:
			mastery[i] = &""
	mastery[slot] = id
	return true


func full_name() -> String:
	return "%s %s" % [Enums.RARITY_NAMES[rarity], display_name()]


## The item as plain text: its card's sections, one after the other (tests and shop stock).
func describe() -> String:
	var out: Array[String] = []
	for sec in sections():
		if sec.title != "" and sec.lines.size() == 1:
			out.append("%s: %s" % [sec.title, sec.lines[0]])
			continue
		if sec.title != "":
			out.append(sec.title)
		out.append_array(sec.lines)
	return "\n".join(out)


## The item card, sorted into sections (step 368, GDD 16 "The gear card"): [{"title", "lines"}], numbers first.
## With the player's `tech` in the weapon's type, the family's masteries come last, marked "last" so the card puts
## them under the comparison; their lines are {"name", "state", "on", "text"}.
func sections(tech: float = -1.0) -> Array:
	var out: Array = []
	var core: Array[String] = []
	if is_weapon():
		var feel := "ATK %d · Crit %d%% ×%.1f" % [roundi(shown_atk()), roundi(weapon.crit_chance * 100), weapon.crit_mult]
		if weapon.stun_chance > 0.0:
			feel += " · Stun %d%% (%.1f s)" % [roundi(weapon.stun_chance * 100), weapon.stun_time]
		if weapon.dodge_chance() > 0.0:
			feel += " · Dodge %d%%" % roundi(weapon.dodge_chance() * 100)
		core.append(feel)
		for a in applied():   # step 561: in the first block, so the comparison stays in view
			core.append("Applies " + Reactions.applies_text(a[0], a[1], a[2]))
		core.append("Archetype: %s, +%d%% SPD" % [Tuning.archetype_label(weapon.family), roundi(Tuning.archetype_spd(weapon.family) * 100)])
		core.append("Needs %s tech %d" % [Enums.WEAPON_TYPE_NAMES[weapon.type], weapon.tech_required()])
	else:
		if armor.haste:
			core.append("Haste +%d%% swing and run speed" % roundi(armor.haste_bonus() * 100))
		if armor.bonus != &"":
			core.append(armor.bonus_text())
		core.append("Needs Lv %d" % armor.level_required())
	out.append({"title": "", "lines": core})
	if ArmorLinks.of(self):   # step 724: before the stats: it is what the piece is for
		out.append({"title": "Signature" if armor.slot == ArmorDef.Slot.CORE else "With your core's signature",
			"lines": [ArmorLinks.text(self), ArmorLinks.roll_text(self)], "link": true})
	var stats := _stat_parts()
	if not stats.is_empty():
		out.append({"title": "Stats", "lines": [", ".join(stats)]})
	if is_ascended():
		out.append({"title": "Ascended", "lines": [full_name(), Implicits.describe(implicit)]})
	if pure:
		out.append({"title": "Pure-cut", "lines": ["Every roll is at its top, also after a reroll."]})
	if aetherforged:
		out.append({"title": "Aetherforged", "lines": ["+%d%% to its own %s (counted above)" % [roundi(Tuning.AETHERFORGE_BONUS * 100), "ATK" if is_weapon() else "armor stats"]]})
	if unique != &"":
		out.append({"title": "Unique", "lines": [Implicits.describe(unique, Tuning.UNIQUE_STRENGTH)]})
	if perk != &"":
		out.append({"title": FixedPower.title(perk) if FixedPower.has(perk) else "Perk", "lines": ["%s - %s" % [perk_name(), perk_text()]]})
	if spell != &"" and not is_weapon():
		out.append({"title": "Grants spell", "lines": [SpellGrants.describe(spell)]})
	if prime and is_weapon():
		var effects: Array[String] = []
		for i in Tuning.PRIME_EFFECT_LEVELS.size():
			var at: int = Tuning.PRIME_EFFECT_LEVELS[i]
			var opt := PrimeEffects.chosen(self, i)
			effects.append("%s +%d: %s" % ["Prime" if prime_level >= at else "(locked)", at, PrimeEffects.text(weapon.type, i, opt, weapon.family)])
		out.append({"title": "Prime effects", "lines": effects})
	if chip_slots > 0:
		var fitted: Array[String] = []
		var used := chip_count()
		var bare := 0
		for i in chip_slots:
			if socket_mod(i) != &"":
				fitted.append(ChipHelp.socket_line(self, i))
			elif chips[i]:
				fitted.append(ChipHelp.effect_line(worn_chip(i)) + (" (half here)" if chip_fit(chips[i]) < 1.0 else ""))
			else:
				bare += 1
		if bare > 0:
			fitted.append("%d empty slot%s" % [bare, "" if bare == 1 else "s"])
		out.append({"title": "Chips %d / %d" % [used, chip_slots], "lines": fitted})
	out.append({"title": "", "lines": ["%s · sells for %d gold" % [roll_line(), sell_price()]]})
	if is_weapon() and tech >= 0.0:
		var act := active_mastery(tech)
		var rows: Array = []
		var ids := WeaponPerks.mastery(weapon.family)
		for i in ids.size():
			var on: bool = act.has(ids[i])
			var state := "ACTIVE" if on else ("unlocked" if tech >= WeaponPerks.unlock_tech(i) else "needs %d tech" % WeaponPerks.unlock_tech(i))
			rows.append({"name": WeaponPerks.display_name(ids[i]), "state": state, "on": on, "text": WeaponPerks.describe(ids[i])})
		if not rows.is_empty():
			out.append({"title": "Masteries", "lines": rows, "last": true})
	return out


## The piece's own stats as short texts ("+12 STR", "+3% HP"), affixes and chips included.
func _stat_parts() -> Array[String]:
	var s := stat_bonus()
	var parts: Array[String] = []
	for st in Enums.Stat.values():
		var v := s.get_stat(st)
		if absf(v) >= 0.5:
			parts.append("%+d %s" % [roundi(v), STAT_SHORT[st]])
	for e in range(1, s.resistances.size()):
		if absf(s.resistances[e]) >= 0.5:
			parts.append("%+d %s res" % [roundi(s.resistances[e]), ChipDef.ELEMENT_NAMES[e]])
	var sp := stat_pct()
	for st in Enums.Stat.values():
		if sp.get_stat(st) >= 0.0005:
			parts.append("+%s%% %s" % [snappedf(sp.get_stat(st) * 100.0, 0.1), STAT_SHORT[st]])
	var cb := crit_bonus()
	if cb > 0.0:
		parts.append("+%d%% crit" % roundi(cb * 100))
	return parts


const STAT_SHORT := ["HP", "MP", "STR", "DEF", "SPI", "WIS", "SPD"]


## Step 205: the masterwork share on the piece's own stats (1.0 at level 0).
func masterwork_mult() -> float:
	return 1.0 + Tuning.MASTERWORK_PER_LEVEL * masterwork


## Step 410: the Aetherforged share on the piece's own stats (1.0 without it).
func aether_mult() -> float:
	return 1.0 + Tuning.AETHERFORGE_BONUS if aetherforged else 1.0


## Step 204: where the stat roll sits in its rarity's range, 0 (worst) to 1 (best); outside it (old saves, the
## slice's fixed pieces) it is clamped.
func roll_quality() -> float:
	var r: Array = Tuning.STAT_ROLL[rarity]
	return clampf((stat_roll - r[0]) / maxf(0.001, r[1] - r[0]), 0.0, 1.0)


## "Roll 112% (92-118%, top roll)".
func roll_line() -> String:
	var r: Array = Tuning.STAT_ROLL[rarity]
	return "Roll %d%% (%d–%d%%%s)" % [roundi(stat_roll * 100), roundi(r[0] * 100), roundi(r[1] * 100),
		", top roll" if roll_quality() >= Tuning.TOP_ROLL else ""]


func price() -> int:
	var p: int = Tuning.PRICE_WEAPON[grade()] if is_weapon() else Tuning.PRICE_ARMOR[grade()]
	return roundi(p * Tuning.RARITY_VALUE[rarity] * (3.0 if prime else 1.0))


## Step 198: the grade's base price x the sell rarity curve x Prime, times the grade's sell share.
func sell_price() -> int:
	var p: int = Tuning.PRICE_WEAPON[grade()] if is_weapon() else Tuning.PRICE_ARMOR[grade()]
	return maxi(1, roundi(p * Tuning.SELL_RARITY_VALUE[rarity] * (3.0 if prime else 1.0) * Tuning.sell_ratio(grade())))
