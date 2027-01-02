class_name WagerPrize
extends RefCounted
## Step 736 (GDD 23 Rewards): the Long Wager's prize. One piece of the gear you named before you went in. It joins the pot as a
## Rare and the same piece grows as you go deeper (Tuning.WAGER_PRIZE_WAVES, by mode): Epic, a perk you choose, Legendary. It is
## lost with the pot. Its grade is the best you can use, never over what the run's mode drops. No nodes in here.

enum Step { RARE, EPIC, PERK, LEGENDARY }

const WORDS := ["Rare", "Epic", "you choose its perk", "Legendary"]
const RARITY := {Step.RARE: Enums.Rarity.RARE, Step.EPIC: Enums.Rarity.EPIC, Step.LEGENDARY: Enums.Rarity.LEGENDARY}

var theme := {}            # a BuildTargets theme of one family
var mode: int = Enums.Mode.NORMAL
var grade: Enums.Grade = Enums.Grade.ALPHA
var item: GearItem         # null until the first step
var steps := 0             # how many steps it has taken
var rng := Sim.dice()


func _init(p_theme: Dictionary, p_mode: int, holder: PlayerProgress, seed_value: int = 0) -> void:
	theme = p_theme
	mode = p_mode
	grade = grade_of(holder, theme, mode)
	if seed_value != 0:
		rng.seed = seed_value
	else:
		Sim.reseed(rng)


## The best grade `holder` can use in this family, up to the best a drop of `p_mode` reaches: marks won on Normal never buy
## Nightmare's gear.
static func grade_of(holder: PlayerProgress, p_theme: Dictionary, p_mode: int) -> Enums.Grade:
	var best := BuildTargets.chest_grade(holder, p_theme.families[0], BuildTargets.is_armor(p_theme))
	return mini(best, Tuning.MODE_TOP_GRADE[p_mode]) as Enums.Grade


static func waves(p_mode: int) -> Array:
	return Tuning.WAGER_PRIZE_WAVES[p_mode]


## `cleared` waves are behind you. Returns what that changed, in words ("" = nothing).
func advance(cleared: int) -> String:
	var said := ""
	while steps < Step.size() and cleared >= int(waves(mode)[steps]):
		match steps:
			Step.RARE:
				_make()
				said = "%s joins the pot." % title()
			Step.PERK:
				said = "You may choose the perk of your %s at the table." % item.base_name()
			_:
				_raise(RARITY[steps])
				said = "Your prize is now %s." % title()
		steps += 1
	return said


func _make() -> void:
	var fam: String = theme.families[0]
	item = GearItem.of_armor(SliceContent.armor(fam, grade)) if BuildTargets.is_armor(theme) else GearItem.of_weapon(SliceContent.weapon(fam, grade))
	LootFactory.finish_gear(rng, item, {"rarity": Enums.Rarity.RARE, "grade": grade, "prime": false,
		"chip_slots": LootRoller.chip_slots(rng, Enums.Rarity.RARE), "stat_roll": LootRoller.stat_roll(rng, Enums.Rarity.RARE),
		"affixes": Tuning.AFFIX_COUNT[Enums.Rarity.RARE]})


## The same piece, one rarity up: what it has stays, and nothing about it gets worse.
func _raise(rarity: Enums.Rarity) -> void:
	item.rarity = rarity
	item.stat_roll = maxf(item.stat_roll, LootRoller.stat_roll(rng, rarity))
	item.set_chip_slots(maxi(item.chip_slots, LootRoller.chip_slots(rng, rarity)))
	while item.affixes.size() < Tuning.AFFIX_COUNT[rarity]:
		item.affixes.append(LootFactory.affix_for(rng, item))
	if rarity == Enums.Rarity.EPIC and item.is_weapon() and rng.randf() < Tuning.MASTERY_SECOND_CHANCE:   # as a dropped Epic's
		item.mastery.append(&"")


# --- Its perk ---------------------------------------------------------------------------------

func can_choose() -> bool:
	return item != null and steps > Step.PERK


func perks() -> Array:
	if item == null:
		return []
	return WeaponPerks.pool(item.weapon.family) if item.is_weapon() else ArmorPerks.pool(item.armor.family)


func choose(id: StringName) -> bool:
	if not can_choose() or not perks().has(id):
		return false
	item.perk = id
	return true


# --- Words ------------------------------------------------------------------------------------

## "Rapier", or the piece as it is now ("Epic Rapier Beta").
func title() -> String:
	return String(theme.name) if item == null else plain(item)


## A piece's rarity, kind and grade, without its perk: what fits a panel, a row and a sentence.
static func plain(g: GearItem) -> String:
	return "%s %s" % [Enums.RARITY_NAMES[g.rarity], g.base_name()]


## The next step ("Epic at wave 15"), "" when it has taken them all.
func next_text() -> String:
	return "" if steps >= Step.size() else "%s at wave %d" % [WORDS[steps], waves(mode)[steps]]


## The whole ladder on a mode, for the page before you go in: "Rare at wave 10, Epic at 15, ...".
static func ladder_text(p_mode: int) -> String:
	var w := waves(p_mode)
	return "%s at wave %d, %s at %d, %s at %d, %s at %d" % [WORDS[0], w[0], WORDS[1], w[1], WORDS[2], w[2], WORDS[3], w[3]]
