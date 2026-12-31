class_name Difficulty
## Mode level offsets, zone level scaling and the endless Overload ladder (GDD 10).


## Normal keeps the zone's band: the player's level clamped to it. From Hard (step 276) enemies stand
## Tuning.MODE_LEVEL_LEAD levels above the player with no top (past LEVEL_CAP too), never below the
## band's floor moved up one band width per mode.
static func enemy_level(zone_min: int, zone_max: int, player_level: int, mode: Enums.Mode) -> int:
	if mode == Enums.Mode.NORMAL:
		return clampi(player_level, zone_min, zone_max)
	return maxi(player_level + Tuning.MODE_LEVEL_LEAD[int(mode)], zone_min + mode_shift(zone_min, zone_max, mode))


## The level a field or dungeon locks in when it is built: the player's from Hard up; 1 on Normal, where
## packs stand at the band's floor whoever walks in.
static func entry_level(player_level: int, mode: Enums.Mode) -> int:
	return 1 if mode == Enums.Mode.NORMAL else player_level


## A zone's enemy levels in words, for the menus and the Compendium.
static func level_text(zone_min: int, zone_max: int, mode: Enums.Mode) -> String:
	if mode == Enums.Mode.NORMAL:
		return "Lv %d–%d" % [zone_min, zone_max]
	return "your level +%d (Lv %d or more)" % [Tuning.MODE_LEVEL_LEAD[int(mode)], zone_min + mode_shift(zone_min, zone_max, mode)]


static func mode_shift(zone_min: int, zone_max: int, mode: Enums.Mode) -> int:
	return (zone_max - zone_min + 1) * int(mode)


## Enemy HP and damage multipliers for a mode (Tuning.MODE_ENEMY_*), bosses included.
static func mode_hp_mult(mode: Enums.Mode) -> float:
	return Tuning.MODE_ENEMY_HP[int(mode)]


## A region 1-2 end boss's extra HP above Normal (Tuning.EARLY_BOSS_HP); 1.0 for everything else.
static func early_boss_mult(kind: String, mode: Enums.Mode) -> float:
	return 1.0 if mode == Enums.Mode.NORMAL else float(Tuning.EARLY_BOSS_HP.get(kind, 1.0))


static func mode_dmg_mult(mode: Enums.Mode) -> float:
	return Tuning.MODE_ENEMY_DMG[int(mode)]


## Step 390: an Elite's or Super Elite's extra share of the mode's damage (Tuning.ELITE_MODE_DMG); 1.0 for the others.
static func elite_dmg_mult(variant: Enums.Variant, mode: Enums.Mode) -> float:
	return Tuning.ELITE_MODE_DMG[int(mode)] if variant >= Enums.Variant.ELITE else 1.0


## Step 651: a Super Elite's extra share of the mode's HP (Tuning.SUPER_ELITE_MODE_HP); 1.0 for the others.
static func rank_hp_mult(variant: Enums.Variant, mode: Enums.Mode) -> float:
	return Tuning.SUPER_ELITE_MODE_HP[int(mode)] if variant == Enums.Variant.SUPER_ELITE else 1.0


static func overload_hp_mult(n: int) -> float:
	return pow(Tuning.OVERLOAD_HP_BASE, n)


static func overload_dmg_mult(n: int) -> float:
	return pow(Tuning.OVERLOAD_DMG_BASE, n)


## A floor hazard's: the damage multiplier up to Tuning.OVERLOAD_HAZARD_CAP (its hits are shares of max HP).
static func overload_hazard_mult(n: int) -> float:
	return minf(overload_dmg_mult(n), Tuning.OVERLOAD_HAZARD_CAP)


static func overload_omega_chance(n: int) -> float:
	return minf(Tuning.OMEGA_CHANCE + Tuning.OVERLOAD_OMEGA_PER * n, Tuning.OVERLOAD_OMEGA_CAP)


static func overload_xp_mult(n: int) -> float:
	return 1.0 + Tuning.OVERLOAD_XP_PER * n


static func overload_shard_mult(n: int) -> float:
	return 1.0 + Tuning.OVERLOAD_SHARDS_PER * n


static func overload_top_rarity_mult(n: int) -> float:
	return 1.0 + Tuning.OVERLOAD_TOP_RARITY_PER * n


static func coop_hp_mult(players: int) -> float:
	return 1.0 + Tuning.COOP_HP_PER_EXTRA_PLAYER * maxi(players - 1, 0)
