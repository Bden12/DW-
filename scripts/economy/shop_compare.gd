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


## How many of a stackable good fit: gold, and the room left under STACK_MAX. At least 0.
static func max_qty(gold: int, price: int, owned: int, cap: int = STACK_MAX) -> int:
	if price <= 0:
		return maxi(cap - owned, 0)
	@warning_ignore("integer_division")
	return maxi(mini(gold / price, cap - owned), 0)


## Clamps a wanted quantity into 1..max (1 even when nothing fits, so the picker never shows 0).
static func clamp_qty(q: int, max_q: int) -> int:
	return clampi(q, 1, maxi(max_q, 1))
