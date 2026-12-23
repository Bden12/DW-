class_name Bestiary
extends RefCounted
## The bestiary (GDD 21 §7, G2; docs/PLAN-bestiary.md): how many of each kind you have defeated, and the lore
## those kills open on the Compendium's enemy pages. Everything is read from `PlayerProgress.kills`, so it
## needs no save field and old saves arrive with their kills. The lines themselves are `BestiaryText.LORE`.

## Kills that open lines 1, 2 and 3.
const STEPS := [1, 10, 30]
## The same for bosses and mini-bosses: each kill is a whole dungeon.
const BOSS_STEPS := [1, 3, 10]


static func steps(kind: String) -> Array:
	return BOSS_STEPS if SliceContent.BOSSES.has(kind) else STEPS


static func super_key(kind: String) -> StringName:
	return StringName("super:" + kind)


static func defeated(p: PlayerProgress, kind: String) -> int:
	return int(p.kills.get(Goals.kill_key(kind), 0)) if p != null else 0


## Super Elites of this kind (counted per kind since step 457; earlier ones are only in the overall total).
static func supers(p: PlayerProgress, kind: String) -> int:
	return int(p.kills.get(super_key(kind), 0)) if p != null else 0


static func has_lore(kind: String) -> bool:
	return BestiaryText.LORE.has(kind)


## Lines of `kind` that `kills` opens.
static func lines_open(kind: String, kills: int) -> int:
	if not has_lore(kind):
		return 0
	return steps(kind).filter(func(n): return kills >= n).size()


## Counts one kill of `kind`. Returns the number (1-3) of the line it opened, or 0.
static func count_kill(p: PlayerProgress, kind: String, variant: Enums.Variant) -> int:
	var before := lines_open(kind, defeated(p, kind))
	p.add_kill(Goals.kill_key(kind))
	if variant >= Enums.Variant.ELITE:
		p.add_kill(&"elite" if variant == Enums.Variant.ELITE else &"super_elite")
	if variant == Enums.Variant.SUPER_ELITE:
		p.add_kill(super_key(kind))
	var now := lines_open(kind, defeated(p, kind))
	return now if now > before else 0


static func toast(kind: String, line: int) -> String:
	return "Bestiary: %s, lore %d of %d. Read it in the Compendium." % [kind, line, steps(kind).size()]


## [lines open, lines there are] over every kind whose lore is written.
static func lore_total(p: PlayerProgress) -> Array:
	var open := 0
	var all := 0
	for kind in BestiaryText.LORE:
		open += lines_open(kind, defeated(p, kind))
		all += steps(kind).size()
	return [open, all]
