class_name Difficulty
## Mode level offsets, zone level scaling and the endless Overload ladder (GDD 10).


## Each mode moves the zone band up by one band width (a 1–40 band becomes 41–80 on Hard),
## and enemies scale to the player's level clamped to that band.
static func enemy_level(zone_min: int, zone_max: int, player_level: int, mode: Enums.Mode) -> int:
	var shift := mode_shift(zone_min, zone_max, mode)
	return clampi(player_level, zone_min + shift, zone_max + shift)


static func mode_shift(zone_min: int, zone_max: int, mode: Enums.Mode) -> int:
	return (zone_max - zone_min + 1) * int(mode)


## Enemy HP and damage multipliers for a mode (Tuning.MODE_ENEMY_*), bosses included.
static func mode_hp_mult(mode: Enums.Mode) -> float:
	return Tuning.MODE_ENEMY_HP[int(mode)]


static func mode_dmg_mult(mode: Enums.Mode) -> float:
	return Tuning.MODE_ENEMY_DMG[int(mode)]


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
