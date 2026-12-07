class_name Difficulty
## Mode level offsets, zone level scaling and the endless Overload ladder (GDD 10).


## Enemies scale to the player's level, clamped to the zone band, then shifted by mode.
static func enemy_level(zone_min: int, zone_max: int, player_level: int, mode: Enums.Mode) -> int:
	return clampi(player_level, zone_min, zone_max) + Tuning.MODE_LEVEL_OFFSET[mode]


static func overload_hp_mult(n: int) -> float:
	return pow(Tuning.OVERLOAD_HP_BASE, n)


static func overload_dmg_mult(n: int) -> float:
	return pow(Tuning.OVERLOAD_DMG_BASE, n)


static func overload_xp_mult(n: int) -> float:
	return 1.0 + Tuning.OVERLOAD_XP_PER * n


static func overload_shard_mult(n: int) -> float:
	return 1.0 + Tuning.OVERLOAD_SHARDS_PER * n


static func overload_top_rarity_mult(n: int) -> float:
	return 1.0 + Tuning.OVERLOAD_TOP_RARITY_PER * n


static func coop_hp_mult(players: int) -> float:
	return 1.0 + Tuning.COOP_HP_PER_EXTRA_PLAYER * maxi(players - 1, 0)
