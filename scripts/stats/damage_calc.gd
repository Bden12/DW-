class_name DamageCalc
## Damage, resistance and auto-block formulas (GDD 03). Pure functions; pass an RNG in.


static func elem_mult(res: float) -> float:
	return Tuning.RES_K / (Tuning.RES_K + maxf(res, Tuning.RES_FLOOR))


static func tech_mult(tech: float) -> float:
	return 1.0 + tech / Tuning.TECH_DIVISOR


static func mitigation(target_defense: float) -> float:
	return Tuning.DEF_K / (Tuning.DEF_K + maxf(target_defense, 0.0))


## Expected weapon hit before variance, crit and block.
static func physical(weapon_atk: float, strength: float, tech: float, move_mult: float,
		target_def: float, target_res: float) -> float:
	var raw := (weapon_atk + strength) * tech_mult(tech) * move_mult
	return raw * mitigation(target_def) * elem_mult(target_res)


## A player's spell before variance, crit and Focus (step 512): your WIS and part of your weapon's ATK, times the spell's multiplier.
static func player_spell(mult: float, wisdom: float, weapon_atk: float, atk_share: float, cast_tech: float,
		target_spi: float, target_res: float) -> float:
	return (wisdom + weapon_atk * atk_share) * mult * tech_mult(cast_tech) * mitigation(target_spi) * elem_mult(target_res)


## An enemy's spell or unblockable burst before variance (players' spells use player_spell). Can't be auto-blocked.
static func spell(spell_power: float, wisdom: float, cast_tech: float,
		target_spi: float, target_res: float) -> float:
	var raw := (spell_power + wisdom) * tech_mult(cast_tech)
	return raw * mitigation(target_spi) * elem_mult(target_res)


## Telegraphed / unblockable attacks are reduced by Spirit instead of Defense.
static func unblockable(raw: float, target_spi: float, target_res: float) -> float:
	return raw * mitigation(target_spi) * elem_mult(target_res)


static func block_chance(defender_spd: float, attacker_spd: float) -> float:
	var denom := defender_spd + 2.0 * attacker_spd
	if denom <= 0.0:
		return Tuning.BLOCK_MIN
	return clampf(defender_spd / denom, Tuning.BLOCK_MIN, Tuning.BLOCK_MAX)


## Rolls a full hit. Returns {damage: int, crit: bool, blocked: bool}.
## can_block = false for spells and telegraphed attacks.
static func roll(rng: RandomNumberGenerator, expected: float, can_block: bool,
		defender_spd: float = 0.0, attacker_spd: float = 0.0,
		crit_chance: float = Tuning.CRIT_CHANCE_BASE, crit_mult: float = Tuning.CRIT_MULT_BASE) -> Dictionary:
	var dmg := expected * rng.randf_range(Tuning.VARIANCE_MIN, Tuning.VARIANCE_MAX)
	var blocked := can_block and rng.randf() < block_chance(defender_spd, attacker_spd)
	var crit := false
	if blocked:
		dmg *= Tuning.BLOCKED_DAMAGE_MULT
	elif rng.randf() < crit_chance:
		crit = true
		dmg *= crit_mult
	return {"damage": maxi(1, roundi(dmg)), "crit": crit, "blocked": blocked}
