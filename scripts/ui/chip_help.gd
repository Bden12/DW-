class_name ChipHelp
extends RefCounted
## Plain-words chip text (playtest M6): the one place chip and stat explanations live, so the
## compendium (M8) can reuse them. Numbers always come from ChipDef / Tuning.CHIP_VALUES.

## One line per family on what the stat does.
const WHAT := {
	ChipDef.Family.POWER: "Raises the damage of every melee and ranged weapon hit by a share, so it grows with your weapon.",
	ChipDef.Family.WARD: "Raises your DEF by a share, which cuts the damage of blows and shots you take.",
	ChipDef.Family.FOCUS: "Raises spell damage and healing by a share.",
	ChipDef.Family.HASTE: "You run and swing faster by a share (all Haste together stops at %d%%)." % roundi(Tuning.CHIP_HASTE_CAP * 100),
	ChipDef.Family.RESIST: "Resistance cuts damage from that element (and its status).",
	ChipDef.Family.KEEN: "Crit chance is how often a hit lands for extra damage.",
	ChipDef.Family.LEECH: "Leech heals you by part of the damage your weapon deals.",
	ChipDef.Family.TRIGGER: "A trigger chip: it does something when the moment it names happens. Weapons take the offensive ones, armor the defensive ones.",
	ChipDef.Family.ELEMENT: "Weapon only: your hits deal this element, good against enemies weak to it. One per weapon.",
}


static func what(c: ChipDef) -> String:
	return WHAT[c.family]


## "Gamma Power Chip: +12% weapon damage"
static func effect_line(c: ChipDef) -> String:
	return "%s: %s" % [c.display_name(), c.describe()]


## The card shown when a chip is highlighted.
static func tooltip(c: ChipDef) -> String:
	var lines: Array[String] = [effect_line(c), what(c), "Grade: %s (%d of %d)" % [Enums.GRADE_NAMES[c.grade], c.grade + 1, Tuning.CHIP_GRADES]]
	if c.grade < Tuning.CHIP_GRADES - 1:
		var nxt := c.at_grade(c.grade + 1)
		lines.append("Next grade, %s: %s" % [Enums.GRADE_NAMES[nxt.grade], nxt._describe_base()])
	else:
		if c.level < Tuning.CHIP_LEVEL_TOP:
			var up := c.at_grade(c.grade)
			up.level += 1
			lines.append("Level +%d of +%d. Next level: %s" % [c.level, Tuning.CHIP_LEVEL_TOP, up._describe_base()])
			lines.append("Top grade. The Shardkeeper raises its level with chip attempts, one from each Aether Fault closed inside the clock.")
		else:
			lines.append("Top grade, top level.")
	return "\n".join(lines)


## What "Remove all chips" will do, for the warning line and the confirm.
static func remove_all_warning(g: GearItem) -> String:
	var n := g.chip_count()
	if n == 0:
		return "No chips to remove."
	return "Takes out all %d chip%s. They go back to your bag. It costs nothing." % [n, "" if n == 1 else "s"]
