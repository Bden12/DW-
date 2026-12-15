class_name StatHelp
extends RefCounted
## Plain-words text for every number the menus show (playtest M7): the one place the stat
## explanations live, so the compendium (M8) can reuse them. Chips: see ChipHelp.

## Keyed by the short names the menus use (GearItem.STAT_SHORT plus the extras).
const WHAT := {
	"ATK": "Damage of one hit from your weapon, before the enemy's Defense.",
	"HP": "Hit points: you fall when they run out.",
	"MP": "Magic points: spent on spells. They refill slowly when you have not been hit for a few seconds.",
	"STR": "Strength raises the damage of every melee and ranged hit.",
	"DEF": "Defense cuts the damage of blows and shots you take (100 / (100 + DEF)).",
	"SPI": "Spirit cuts the damage of telegraphed specials and spells, which Defense does not.",
	"WIS": "Wisdom raises the damage of your spells and how much Minor Mend heals.",
	"SPD": "Speed makes you run and swing faster, and raises your chance to auto-block.",
	"CRIT": "Chance that a hit lands for extra damage, and how many times more.",
	"LEECH": "Heals you by this share of the damage you deal.",
	"DODGE": "Chance to dodge a hit outright. Light weapons have 15%; the Rapier has 20% plus 4% per grade.",
	"STUN": "Chance a hit staggers the enemy, and for how long.",
	"RES": "Resistance cuts damage from that element and its status effect.",
	"TECH": "Skill with this weapon type. It grows as you hit things, and higher grades of weapon need more.",
}


static func what(key: String) -> String:
	return WHAT.get(key.to_upper(), "")


## Tech summary for weapon type `t`: level, the next weapon grade it unlocks and a 0..1 progress
## toward it. `next_at` is -1 once every grade is open.
static func tech_info(tech: TechProgress, t: Enums.WeaponType) -> Dictionary:
	var lv := tech.display(t)
	var prev := 0
	for g in Tuning.GRADE_TECH_REQ.size():
		var req: int = Tuning.GRADE_TECH_REQ[g]
		if req > lv:
			return {"level": lv, "next_at": req, "next_grade": Enums.GRADE_NAMES[g],
				"frac": clampf(float(lv - prev) / float(req - prev), 0.0, 1.0)}
		prev = req
	return {"level": lv, "next_at": -1, "next_grade": "", "frac": 1.0}


static func tech_bar(frac: float, width: int = 10) -> String:
	var n := clampi(roundi(frac * width), 0, width)
	return "[%s%s]" % ["=".repeat(n), "-".repeat(width - n)]


## "Slash tech 123 [====------] next: Gamma weapons at 400"
static func tech_line(tech: TechProgress, t: Enums.WeaponType) -> String:
	var i := tech_info(tech, t)
	var s := "%s tech %d  %s" % [Enums.WEAPON_TYPE_NAMES[t], i.level, tech_bar(i.frac)]
	if i.next_at < 0:
		return s + "  every grade open"
	return s + "  next: %s weapons at %d" % [i.next_grade, i.next_at]
