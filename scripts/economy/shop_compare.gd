class_name ShopCompare
extends RefCounted
## Shop helpers (Step 95): what a gear piece changes against what you wear, written with
## arrows and signs (never colour alone, GDD 16), and how many of a stackable good you can buy.

## Most of one disk or chip kind a shop will sell you.
const STACK_MAX := 99


## "▲ +12 ATK" / "▼ −3 DEF"; "" when nothing changes.
static func arrow(label: String, delta: float, suffix: String = "") -> String:
	var r := roundi(delta)
	if r == 0:
		return ""
	return "%s %s%d%s %s" % ["▲" if r > 0 else "▼", "+" if r > 0 else "−", absi(r), suffix, label]


## Every change `g` makes to what `worn` gives (null = nothing worn): [{"label", "delta", "text", "good"}].
## ATK, stats, crit, dodge, chip slots, and the tech / level it needs (lower is better there).
static func changes(g: GearItem, worn: GearItem) -> Array:
	var rows: Array = []
	var add := func(label: String, d: float, suffix: String = "", lower_better: bool = false):
		var t := arrow(label, d, suffix)
		if t != "":
			rows.append({"label": label, "delta": d, "text": t, "good": (d > 0) != lower_better})
	if g.is_weapon():
		add.call("ATK", g.shown_atk() - (worn.shown_atk() if worn else 0.0))
	var a := g.stat_bonus()
	var b := worn.stat_bonus() if worn else StatBlock.new()
	for st in Enums.Stat.values():
		add.call(GearItem.STAT_SHORT[st], a.get_stat(st) - b.get_stat(st))
	var pa := g.stat_pct()
	var pb := worn.stat_pct() if worn else StatBlock.new()
	for st in Enums.Stat.values():   # step 152: affixes and Ward chips are shares now
		add.call(GearItem.STAT_SHORT[st] + " %", snappedf((pa.get_stat(st) - pb.get_stat(st)) * 100.0, 0.1), "%")
	if g.is_weapon():
		var wc: float = worn.weapon.crit_chance + worn.crit_bonus() if worn and worn.is_weapon() else 0.0
		add.call("crit", ((g.weapon.crit_chance + g.crit_bonus()) - wc) * 100.0, "%")
		var wd: float = worn.weapon.dodge_chance() if worn and worn.is_weapon() else 0.0
		add.call("dodge", (g.weapon.dodge_chance() - wd) * 100.0, "%")
		var wt: int = worn.weapon.tech_required() if worn and worn.is_weapon() else 0
		add.call("tech needed", g.weapon.tech_required() - wt, "", true)
	elif g.armor:
		var wl: int = worn.armor.level_required() if worn and not worn.is_weapon() else 0
		add.call("level needed", g.armor.level_required() - wl, "", true)
	add.call("chip slots", g.chip_slots - (worn.chip_slots if worn else 0))
	return rows


## Step 718: everything that changes for you if you put `g` on, from your real totals (level, form, trees, every worn piece, % and all),
## with the perks, powers and spells you gain and lose. Same rows as `changes`. Armor leads with what it does to your damage and toughness.
static func real_changes(p: PlayerProgress, form: CreatureFormDef, g: GearItem, worn: GearItem) -> Array:
	var rows: Array = []
	var add := func(label: String, d: float, suffix: String = "", lower_better: bool = false):
		var t := arrow(label, d, suffix)
		if t != "":
			rows.append({"label": label, "delta": d, "text": t, "good": (d > 0) != lower_better})
	var a := sheet(p, form, p.equipment.with(g))
	var b := sheet(p, form, p.equipment)
	if not g.is_weapon():
		for k in LEADS:
			add.call(LEADS[k], (a[k] / maxf(b[k], 0.001) - 1.0) * 100.0, "%")
	for k in a:
		if not LEADS.has(k) and (g.is_weapon() or k != "POWER"):   # on armor the weapon damage line counts Power chips already
			add.call(NAMES.get(k, k), a[k] - b[k], "%" if SHARES.has(k) else "", k == "GLASS")
	if g.is_weapon():
		add.call("dodge", (g.weapon.dodge_chance() - (worn.weapon.dodge_chance() if worn else 0.0)) * 100.0, "%")
		add.call("tech needed", g.weapon.tech_required() - (worn.weapon.tech_required() if worn else 0), "", true)
	else:
		add.call("level needed", g.armor.level_required() - (worn.armor.level_required() if worn else 0), "", true)
	add.call("chip slots", g.chip_slots - (worn.chip_slots if worn else 0))
	var mine := _powers(worn)
	var new := _powers(g)
	var idle := "" if g.is_weapon() else ArmorPerks.idle_with(g.perk, p.equipment.weapon.weapon if p.equipment.weapon else null)
	for n in new:
		if not mine.has(n):   # a perk your weapon can't use is no gain
			var dead: bool = idle != "" and n == g.perk_name()
			rows.append({"label": n, "delta": 0.0 if dead else 1.0, "text": "✕ %s: no use with your weapon" % n if dead else "▲ gain %s" % n, "good": not dead})
	if ArmorLinks.of(g) and ArmorLinks.of(worn) and g.armor.family == worn.armor.family:   # step 724: the same half, fed by other rolls
		add.call(ArmorLinks.title(g), (ArmorLinks.strength(g) - ArmorLinks.strength(worn)) * 100.0, "%")
	for n in mine:
		if not new.has(n):
			rows.append({"label": n, "delta": -1.0, "text": "▼ lose %s%s" % [n, ": " + mine[n] if mine[n] != "" else ""], "good": false})
	return rows


## The sums that lead on armor: plain weapon hits, and how much you can take before you fall. Perks are not in them.
const LEADS := {"_dmg": "weapon damage, perks aside", "_blows": "toughness against blows", "_specials": "toughness against specials and spells"}
const NAMES := {"CRIT": "crit", "HASTE": "swing and run speed", "CHARGE SPEED": "charge speed", "STATUS TIME": "status time", "AIM": "speed while aiming",
	"POWER": "weapon damage (chips)", "FOCUS": "spell power", "LEECH": "leech", "GLASS": "damage taken (glass)"}
const BUILT_IN := {"CHARGE SPEED": &"charge", "STATUS TIME": &"status_secs", "AIM": &"aim_speed"}   # Tuning.ARMOR_BONUS keys
const SHARES := ["CRIT", "HASTE", "CHARGE SPEED", "STATUS TIME", "AIM", "POWER", "FOCUS", "LEECH", "GLASS"]


## Your numbers in `eq`. Keys starting "_" are the LEADS sums; shares are in %.
static func sheet(p: PlayerProgress, form: CreatureFormDef, eq: Equipment) -> Dictionary:
	var s := eq.total_stats(form.stats_at(p.level) if form != null else StatBlock.new(), PassiveTree.stat_pct(p))
	var w: WeaponDef = eq.weapon.weapon if eq.weapon != null else WeaponDef.new()   # bare hands: a plain blade with no attack
	var atk := eq.weapon.shown_atk() if eq.weapon != null else 0.0
	var out := {"ATK": atk}
	for st in Enums.Stat.values():
		out[GearItem.STAT_SHORT[st]] = s.get_stat(st)
	var crit := w.crit_chance + eq.crit_bonus()
	out["CRIT"] = crit * 100.0
	out["HASTE"] = eq.haste() * 100.0
	for k in BUILT_IN:
		out[k] = 0.0
		for g: GearItem in [eq.core, eq.board]:
			if g != null:
				out[k] += g.armor.bonus_value(BUILT_IN[k]) * 100.0
	for i in range(1, s.resistances.size()):
		out["%s res" % ChipDef.ELEMENT_NAMES[i]] = s.resistances[i]
	if not (w.ranged and not w.uses_wisdom()):
		out["AIM"] = 0.0   # nothing to aim
	out["POWER"] = eq.power() * 100.0
	out["FOCUS"] = eq.focus() * 100.0
	out["LEECH"] = eq.leech() * 100.0
	out["GLASS"] = eq.glass_taken() * 100.0
	out["_dmg"] = (atk + (s.wisdom if w.uses_wisdom() else s.strength)) * (1.0 + eq.power()) \
		* (1.0 + minf(crit, 1.0) * (w.crit_mult - 1.0)) * (1.0 + eq.haste())
	out["_blows"] = s.hp * (100.0 + s.defense) / (1.0 + eq.glass_taken())
	out["_specials"] = s.hp * (100.0 + s.spirit) / (1.0 + eq.glass_taken())
	return out


## What a piece does besides numbers: name -> its words.
static func _powers(g: GearItem) -> Dictionary:
	var out := {}
	if g == null:
		return out
	if ArmorLinks.of(g):   # step 724
		out[ArmorLinks.title(g)] = ArmorLinks.text(g)
	if g.perk != &"":
		out[g.perk_name()] = g.perk_text()
	if g.implicit != &"":
		out["its Ascended power"] = Implicits.describe(g.implicit)
	if g.unique != &"":
		out["its unique power"] = Implicits.describe(g.unique, Tuning.UNIQUE_STRENGTH)
	if g.spell != &"" and not g.is_weapon():
		out["the spell " + SpellGrants.describe(g.spell).get_slice(" - ", 0)] = ""
	return out


## The two pieces alone, number by number (ATK, stats, GearItem.SHARES): is one better with nothing lost (LaterCards.better)?
static func piece_delta(g: GearItem, worn: GearItem) -> Dictionary:
	var out := {}
	for k in (["ATK"] if g.is_weapon() else []) + GearItem.STAT_SHORT + GearItem.SHARES:
		out[k] = g.figure(k) - (worn.figure(k) if worn else 0.0)
	if ArmorLinks.of(worn):   # step 724: losing its half, or some of its rolls, is a loss
		out["LINK"] = (ArmorLinks.strength(g) if ArmorLinks.of(g) and g.armor.family == worn.armor.family else 0.0) * 100.0 - ArmorLinks.strength(worn) * 100.0
	return out


## How many of a stackable good fit: gold, and the room left under STACK_MAX. At least 0.
static func max_qty(gold: int, price: int, owned: int, cap: int = STACK_MAX) -> int:
	if price <= 0:
		return maxi(cap - owned, 0)
	@warning_ignore("integer_division")
	return maxi(mini(gold / price, cap - owned), 0)


## Clamps a wanted quantity into 1..max (1 even when nothing fits, so the picker never shows 0).
static func clamp_qty(q: int, max_q: int) -> int:
	return clampi(q, 1, maxi(max_q, 1))
