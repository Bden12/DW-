class_name WagerMods
extends RefCounted
## The Long Wager's modifiers as data (GDD 23): every one is a burden with a way out. `size` sets its
## stake (Tuning.WAGER_STAKE), `family` keeps one break's three offers different. The six here are the
## first playable's; each has a WagerEffect that runs it in the arena.

enum Size { MILD, MEDIUM, NASTY }

const SIZE_NAMES := ["MILD", "MEDIUM", "NASTY"]

const DATA := {
	&"rolling_tide": {"name": "Rolling tide", "size": Size.MILD, "family": "floor",
		"burden": "Every so often a wave rolls out from the middle of the arena.",
		"out": "Jump it as it reaches you.", "rank": "The waves come sooner."},
	&"crown": {"name": "The crown", "size": Size.MILD, "family": "pack",
		"burden": "One enemy wears a crown. Every other enemy near it takes half damage. When it falls, another takes the crown.",
		"out": "Strike the crowned one itself, or draw the others out of its gold ring.", "rank": "The gold ring is wider."},
	&"weakening_kills": {"name": "Weakening kills", "size": Size.MEDIUM, "family": "body",
		"burden": "Each kill cuts the damage you deal, down to half at worst. Disks don't clear it.",
		"out": "Step into the blue well to be clean. It moves after each use.", "rank": "Each kill cuts deeper."},
	&"pickpocket": {"name": "Pickpocket", "size": Size.MEDIUM, "family": "wager",
		"burden": "A thief comes for the pot each wave. If it touches you it runs off with a share.",
		"out": "Kill it before its time runs out and you get everything back.", "rank": "It takes a bigger share."},
	&"storm_chaser": {"name": "Storm chaser", "size": Size.NASTY, "family": "hunter",
		"burden": "Every 3 seconds a tornado forms at the rim and hunts you, three at a time.",
		"out": "You outrun them. Lead two into each other and both collapse.", "rank": "The storms are faster."},
	&"your_shadow": {"name": "Your shadow", "size": Size.NASTY, "family": "hunter",
		"burden": "A shadow of you walks the exact path you took, a few seconds behind. Its touch hurts.",
		"out": "Keep moving and never double back.", "rank": "It follows closer behind."},
}


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(DATA.keys())
	return out


static func size_of(id: StringName) -> int:
	return DATA[id].size


static func family_of(id: StringName) -> String:
	return DATA[id].family


static func stake(id: StringName) -> float:
	return Tuning.WAGER_STAKE[size_of(id)]


## "Rolling tide", or "Rolling tide II" from its second rank.
static func title(id: StringName, rank: int = 1) -> String:
	const NUMERALS := ["", "", " II", " III", " IV", " V"]
	return String(DATA[id].name) + (NUMERALS[rank] if rank < NUMERALS.size() else " %d" % rank)


static func make_effect(id: StringName) -> WagerEffect:
	match id:
		&"rolling_tide":
			return WagerTide.new()
		&"crown":
			return WagerCrown.new()
		&"weakening_kills":
			return WagerWeakening.new()
		&"pickpocket":
			return WagerPickpocket.new()
		&"storm_chaser":
			return WagerStorms.new()
		&"your_shadow":
			return WagerShadow.new()
	return null
