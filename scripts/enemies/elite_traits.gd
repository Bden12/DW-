class_name EliteTraits
## Elite traits (GDD 08). Elites roll 1, Super Elites roll 2, all distinct.

enum Trait { SHIELDED, VOLATILE, HASTED, VAMPIRIC, FRENZIED, WARDED }

const NAMES := ["Shielded", "Volatile", "Hasted", "Vampiric", "Frenzied", "Warded"]

## Shielded: takes this share of damage while the shield holds; shield = share of max HP.
const SHIELD_DAMAGE_TAKEN := 0.5
const SHIELD_HP_SHARE := 0.3
const HASTE_MULT := 1.4
const VAMPIRIC_SHARE := 0.3
const FRENZY_HP := 0.3
const FRENZY_DMG := 1.5
const FRENZY_SPEED := 1.3
const WARDED_RES := 300.0
const VOLATILE_RADIUS := 3.0
const VOLATILE_DELAY := 1.0
## Super Elites summon this many normal adds once, at half HP.
const SUPER_SUMMON_COUNT := 3
const SUPER_SUMMON_HP := 0.5


static func count_for(variant: Enums.Variant) -> int:
	return Tuning.VARIANT_MULTS[variant].traits


static func roll(rng: RandomNumberGenerator, variant: Enums.Variant) -> Array:
	var pool: Array = Trait.values()
	var out: Array = []
	for i in count_for(variant):
		var pick: int = pool[rng.randi() % pool.size()]
		pool.erase(pick)
		out.append(pick)
	return out


static func describe(traits: Array) -> String:
	return ", ".join(traits.map(func(t): return NAMES[t]))


## Shielded: returns [damage taken, shield left]. Half damage while the shield holds;
## the absorbed half wears the shield down.
static func shielded_hit(damage: float, shield: float) -> Array:
	if shield <= 0.0:
		return [damage, 0.0]
	var taken := damage * SHIELD_DAMAGE_TAKEN
	var absorbed := damage - taken
	if absorbed >= shield:
		# Shield breaks: the overflow goes through at full strength.
		return [taken + (absorbed - shield), 0.0]
	return [taken, shield - absorbed]
