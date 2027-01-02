class_name ArmorLinks
## Step 724 (docs/PLAN-armor-links.md, row AL3): the fixed half every piece of a linked family has, shop pieces too. A core has a SIGNATURE
## (it makes something); a board has a LINK (what you do with it). A board answers to BuildEvents.SIGNATURE, whichever core fired it, never to
## one named core, so a family joins by getting a row in Tuning.ARMOR_LINK and firing the trigger. Here: numbers, texts and rules;
## what happens in a fight is LinkPlay.

const SOURCE := &"link"
const STAT := ["HP", "MP", "STR", "DEF", "SPI", "WIS", "SPD"]


## What the key stat raises, for the card.
const ROLLS := {"Bark Plate": "the ward and its limit", "Tide Mail": "the extra damage", "Cinder Coat": "the searing", "Storm Harness": "the bolt", "Gloam Shroud": "the venom",
	"Bloodrust Cage": "the harder blow and the Bleed", "Bulwark Board": "the blow", "Siege Board": "the blow",
	"Scout Board": "both crit bonuses", "Sage Board": "the spell", "Catalyst Board": "the blow", "Longsight Board": "the shots"}


static func has(family: String) -> bool:
	return Tuning.ARMOR_LINK.has(family)


static func of(g: GearItem) -> bool:
	return g != null and not g.is_weapon() and has(g.armor.family)


static func num(family: String, key: String) -> float:
	return float(Tuning.ARMOR_LINK.get(family, {}).get(key, 0.0))


static func key_stat(family: String) -> int:
	return int(Tuning.ARMOR_LINK[family].stat)


## What the piece's own rolls in its key stat add (0 .. LINK_ROLL_MAX). An average roll is worth LINK_PER_ROLL at every grade. Its chips and the
## other pieces don't count, so a card can say its own number.
static func roll_bonus(g: GearItem) -> float:
	if not of(g):
		return 0.0
	var key := key_stat(g.armor.family)
	var rolls := 0.0
	for a in g.affixes:
		if a.kind == "pct" and int(a.key) == key:
			rolls += a.value / ((Tuning.AFFIX_PCT_BASE.hp if key <= Enums.Stat.MP else Tuning.AFFIX_PCT_BASE.stat) * Tuning.AFFIX_PCT_GRADE_MULT[g.grade()])
	return minf(rolls * float(Tuning.ARMOR_LINK[g.armor.family].get("roll", Tuning.LINK_PER_ROLL)), Tuning.LINK_ROLL_MAX)


static func strength(g: GearItem) -> float:
	return 1.0 + roll_bonus(g)


## The number `key` of this piece, its rolls counted.
static func value(g: GearItem, key: String) -> float:
	return num(g.armor.family, key) * strength(g)


## Bloodrust's half, the Scout's crits and what the Tide Mail's catch is worth are BuildEvents rules; the rest needs LinkPlay.
static func rules_for(core: GearItem) -> Array:   # or a board
	var B := BuildEvents
	var out: Array = []
	match core.armor.family if of(core) else "":
		"Tide Mail":
			for m in [B.MOD_HIT_DMG, B.MOD_SPELL_DMG]:
				out.append({"mod": m, "v": value(core, "v"), "conds": [{"k": "caught"}]})
		"Scout Board":
			var swift := [{"k": "self_has", "status": Enums.Status.HASTENED}]
			out = [{"mod": B.MOD_CRIT_CHANCE, "v": value(core, "v"), "conds": swift}, {"mod": B.MOD_CRIT_DMG, "v": value(core, "crit_dmg"), "conds": swift}]
		"Bloodrust Cage":
			out = [
				{"mod": B.MOD_CHARGE_COST, "v": num("Bloodrust Cage", "cost")},
				{"mod": B.MOD_HIT_DMG, "v": value(core, "v"), "conds": [{"k": "charged"}]},
				{"trigger": B.CHARGED, "conds": [{"k": "unblocked"}], "effect": {"kind": "apply_status", "status": Enums.Status.BLEED, "add_stack": false,
					"share": value(core, "bleed")}}]
	for r in out:
		r["source"] = SOURCE
	return out


# --- Words --------------------------------------------------------------------------

## The name the comparison uses.
static func title(g: GearItem) -> String:
	return "%s's %s" % [g.armor.family, "signature" if g.armor.slot == ArmorDef.Slot.CORE else "link"]


## What the piece does, with its own numbers.
static func text(g: GearItem) -> String:
	var f := g.armor.family
	var two := Tuning.LINK_PARRY
	match f:
		"Bark Plate":
			return "A blow you guard raises a ward worth %s of your HP (at most once a second), a parry %s, up to %s." % [_pc(value(g, "v")), _pc(value(g, "v") * two), _pc(value(g, "cap"))]
		"Bloodrust Cage":
			return "Your charged blows cost %s of your HP (never your last), hit %s harder and make enemies Bleed (%s of a full Bleed)." % [
				_pc(num(f, "cost")), _pc(value(g, "v")), _pc(value(g, "bleed"))]
		"Tide Mail":
			return "A parry catches the attacker and every enemy within %s m: dragged in by %s m, Chilled, and for %s s you hit them %s harder, spells too. A boss is caught, not dragged." % [
				_n(num(f, "radius")), _n(num(f, "pull")), _n(num(f, "secs")), _pc(value(g, "v"))]
		"Cinder Coat":
			return "Your finishers, charged blows and charged shots sear what they hit: %s of the blow again over %s s, which no reaction uses up, and a Burn (%s of a full one)." % [
				_pc(value(g, "v")), _n(num(f, "secs")), _pc(Tuning.LINK_STATUS)]
		"Storm Harness":
			return "Every %s blow, shot or spell that lands calls a lightning bolt: %s of all the damage those %d dealt, half of it again on one more enemy within %s m. Both are Shocked." % [
				_nth(f), _pc(value(g, "v")), int(num(f, "every")), _n(num(f, "radius"))]
		"Gloam Shroud":
			return "Every %s blow, shot or spell that lands leaves venom: %s of all the damage those %d dealt, over %s s, which no reaction uses up, and a stack of Poison (%s of a full one)." % [
				_nth(f), _pc(value(g, "v")), int(num(f, "every")), _n(num(f, "secs")), _pc(Tuning.LINK_STATUS)]
		"Bulwark Board":
			return "When your core's signature goes off you gain a ward worth %s of your HP (a parry: %s), up to %s. Your finisher or charged blow spends ward, up to %s of your HP: %s harder for each 1%%." % [
				_pc(num(f, "v")), _pc(num(f, "v") * two), _pc(num(f, "cap")), _pc(num(f, "spend")), _pc(value(g, "per") * 0.01)]
		"Scout Board":
			return "When your core's signature goes off you are Hastened for %s s (a parry: %s). While Hastened, by this or anything else, you crit %s more often and crits hit %s harder." % [
				_n(num(f, "secs")), _n(num(f, "secs") * two), _pc(value(g, "v")), _pc(value(g, "crit_dmg"))]
		"Sage Board":
			return "A spell that hits sets off your core's signature, at most every %s s. Whenever the signature goes off, your next damaging spell hits %s harder (a parry: %s)." % [
				_n(num(f, "cd")), _pc(value(g, "v")), _pc(value(g, "v") * two)]
		"Catalyst Board":
			return "After your core's signature goes off, your next reaction makes the blow, shot or spell after it hit %s harder (a parry: your next two reactions)." % _pc(value(g, "v"))
		"Longsight Board":
			return "Your core's signature marks the enemies it touches for %s s. Your shots and wand bolts hit marked enemies %s harder." % [_n(num(f, "secs")), _pc(value(g, "v"))]
		"Siege Board":
			return "When your core's signature goes off, your next charge starts %s full and that blow hits %s harder (a parry, or two in a row: twice both). Guarding and parrying no longer lose a charge you hold." % [
				_pc(num(f, "fill")), _pc(value(g, "v"))]
	return ""


## Which rolls feed it, and how far they have.
static func roll_text(g: GearItem) -> String:
	var b := roll_bonus(g)
	return "%s affixes on this piece make %s stronger: %s, at most +%s." % [STAT[key_stat(g.armor.family)], ROLLS[g.armor.family],
		"none yet" if b <= 0.0 else "now +" + _pc(b), _pc(Tuning.LINK_ROLL_MAX)]


## Why part of it does nothing for you right now ([] = it all works). `core` is the core worn beside a board.
static func idle(g: GearItem, core: GearItem, w: WeaponDef, no_ward := false) -> Array:
	var out: Array = []
	if not of(g):
		return out
	var f := g.armor.family
	if g.armor.slot == ArmorDef.Slot.BOARD and not of(core):
		out.append("You wear no core: nothing sets it off.")
	var gun := w != null and w.ranged and not w.uses_wisdom()
	if gun and f == "Cinder Coat":
		out.append("Your %s has no finisher: only its charged shots sear." % w.family)
	if w != null and w.charges_spells and f == "Cinder Coat":
		out.append("With your %s a held attack lets a spell go: only your finishers sear." % w.family)
	if f == "Longsight Board" and w != null and not w.ranged:
		out.append("Your %s fires no shots: the mark does nothing for it." % w.family)
	if f == "Catalyst Board" and core != null and core.armor.family == "Bark Plate":
		out.append("A Bark Plate puts no status on enemies: reactions have to come from your weapon, chips or spells.")
	if no_ward and f in ["Bark Plate", "Bulwark Board"]:
		out.append("Your tree never lets you hold a ward.")
	if w != null and w.charges_spells and f in ["Bloodrust Cage", "Siege Board"]:
		out.append("With your %s a held attack lets a spell go: that is no charged blow, so it hits no harder." % w.family)
	if gun and f == "Bulwark Board":
		out.append("Your %s has no finisher: only its charged shot spends the ward." % w.family)
	return out


static func _nth(family: String) -> String:
	return "%dth" % int(num(family, "every"))


static func _n(v: float) -> String:
	return str(snappedf(v, 0.1)).trim_suffix(".0")


static func _pc(v: float) -> String:
	return str(snappedf(v * 100.0, 0.1)).trim_suffix(".0") + "%"
