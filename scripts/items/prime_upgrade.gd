class_name PrimeUpgrade
## Prime weapon upgrades at the Forge (GDD 04). Upgrades never fail.


static func fodder_value(grade: Enums.Grade, rarity: Enums.Rarity) -> float:
	return Tuning.FODDER_GRADE_VALUE[grade] * Tuning.FODDER_RARITY_VALUE[rarity]


static func fodder_needed(next_level: int) -> int:
	return roundi(Tuning.PRIME_FODDER_BASE * pow(next_level, Tuning.PRIME_FODDER_EXP))


static func needs_material(next_level: int) -> bool:
	return next_level in Tuning.PRIME_MATERIAL_LEVELS


## Attack multiplier of a Prime weapon at an upgrade level (includes the +15% Prime bonus).
static func atk_mult(level: int) -> float:
	return (1.0 + Tuning.PRIME_ATK_BONUS) * (1.0 + Tuning.PRIME_ATK_PER_LEVEL * level)


static func effects_unlocked(level: int) -> int:
	var n := 0
	for l in Tuning.PRIME_EFFECT_LEVELS:
		if level >= l:
			n += 1
	return n


## Checks whether an upgrade can happen. fodder is an Array of {grade, rarity}.
static func can_upgrade(current_level: int, fodder: Array, has_material: bool) -> bool:
	var next := current_level + 1
	if next > Tuning.PRIME_MAX_LEVEL:
		return false
	if needs_material(next) and not has_material:
		return false
	var total := 0.0
	for f in fodder:
		total += fodder_value(f.grade, f.rarity)
	return total >= fodder_needed(next)
