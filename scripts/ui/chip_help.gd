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
	ChipDef.Family.ELEMENT: "Weapon only: your hits deal this element, good against enemies weak to it, and may leave its status. One per weapon.",
}


static func what(c: ChipDef) -> String:
	var st: int = Tuning.ELEMENT_STATUS.get(c.element, Enums.Status.NONE) if c.family == ChipDef.Family.ELEMENT else Enums.Status.NONE
	if st == Enums.Status.NONE:
		return WHAT[c.family]
	return "%s\nApplies %s." % [WHAT[c.family], Reactions.applies_text(st, Tuning.ELEMENT_STATUS_CHANCE)]   # step 561


## "Gamma Power Chip: +12% weapon damage"
static func effect_line(c: ChipDef) -> String:
	return "%s: %s" % [c.display_name(), c.describe()]


## Step 515: a special socket and what is in it, its boost already counted: "Surge Socket: Power Chip Delta: +24% weapon damage".
static func socket_line(g: GearItem, slot: int) -> String:
	var id: StringName = g.socket_mod(slot)
	var c := g.worn_chip(slot)
	if c == null:
		return "%s, empty: %s" % [SocketMods.display_name(id), SocketMods.describe(id)]
	return "%s: %s%s%s" % [SocketMods.display_name(id), effect_line(c), " (half here)" if g.chip_fit(c) < 1.0 else "", "" if SocketMods.helps(id, c) else " (%s chips only)" % Tuning.SOCKET_MODS[id].on]


## The lines above a chip's card on the socket pages: what this socket does ("" for a plain one), and whether it helps `c`.
static func socket_note(id: StringName, c: ChipDef = null) -> String:
	if not SocketMods.has(id):
		return ""
	var t := "%s: %s." % [SocketMods.display_name(id), SocketMods.describe(id)]
	if c != null:
		t += " Already counted below." if SocketMods.helps(id, c) else " It does nothing for this chip."
	return t + "\n\n"


## Step 723: why a chip is at half in this piece, and where it isn't ("" when it is full here).
static func fit_note(g: GearItem, c: ChipDef) -> String:
	if g.chip_fit(c) == 1.0:
		return ""
	return "HALF STRENGTH HERE, counted below. %s\n\n" % home_line(c.family)


## "Power chips are full in weapons, Cinder Coat, Bloodrust Cage and Siege Board; half in other armor." ("" for a family that is full everywhere).
static func home_line(f: ChipDef.Family) -> String:
	var home: Array = Tuning.ARMOR_CHIP_HOME.get(ChipDef.FAMILY_KEYS[f], [])
	if home.is_empty():
		return ""
	return "%s chips are full in weapons, %s and %s; half in other armor." % [ChipDef.FAMILY_NAMES[f], ", ".join(home.slice(0, -1)), home[-1]]


## The card shown when a chip is highlighted.
static func tooltip(c: ChipDef) -> String:
	var lines: Array[String] = [effect_line(c), what(c)]
	if home_line(c.family) != "":
		lines.append(home_line(c.family))
	lines.append("Grade: %s (%d of %d)" % [Enums.GRADE_NAMES[c.grade], c.grade + 1, Tuning.CHIP_GRADES])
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
