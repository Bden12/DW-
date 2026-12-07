class_name Leveling
## XP curve (GDD 02).


static func xp_to_next(level: int) -> int:
	if level >= Tuning.LEVEL_CAP:
		return 0
	return roundi(Tuning.XP_BASE * pow(level, Tuning.XP_EXP))


## Adds XP to {level, xp}. Returns the number of levels gained.
static func add_xp(state: Dictionary, amount: int) -> int:
	var gained := 0
	state.xp += amount
	while state.level < Tuning.LEVEL_CAP and state.xp >= xp_to_next(state.level):
		state.xp -= xp_to_next(state.level)
		state.level += 1
		gained += 1
	if state.level >= Tuning.LEVEL_CAP:
		state.xp = 0
	return gained
