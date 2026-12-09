class_name Tuning
## Every balance number from the design doc (docs/gdd) in one place.
## Change numbers here, not in the systems that use them.

# --- Stats & combat (GDD 03) -------------------------------------------------
const RES_FLOOR := -200.0
const RES_K := 400.0                 # elem_mult = RES_K / (RES_K + res)
const TECH_DIVISOR := 2000.0         # tech_mult = 1 + tech / TECH_DIVISOR
const DEF_K := 100.0                 # dmg × DEF_K / (DEF_K + def)
const VARIANCE_MIN := 0.95
const VARIANCE_MAX := 1.05
const CRIT_CHANCE_BASE := 0.05
const CRIT_MULT_BASE := 1.5
## Weapon stuns (GDD 04): Elites and Super Elites are stunned half as often; after a stun wears
## off, an enemy can't be stunned again for this long (no stun-locks).
const STUN_ELITE_MULT := 0.5
const STUN_GUARD := 3.0
const BLOCK_MIN := 0.05
const BLOCK_MAX := 0.50
const BLOCKED_DAMAGE_MULT := 0.2
## Guard and parry (GDD 03). Holding block raises a shield: guardable hits (blows and shots, not
## the telegraphed specials) are blocked for GUARD_DAMAGE_MULT. Raising it just before a hit lands
## parries any enemy hit: no damage, and the attacker is stunned if it's close, or takes a small
## counter (PARRY_COUNTER × STR, unblockable) if it's far off or a boss.
const GUARD_DAMAGE_MULT := 0.2
const GUARD_MOVE_MULT := 0.0       # planted while guarding (you can still turn)
const GUARD_CUT := 0.12            # a swing's last 0.12 s can be cut short by raising the guard
const PARRY_WINDOW := 0.2          # seconds after the press in which a hit is parried
const PARRY_COOLDOWN := 0.6        # between parry windows, so mashing block doesn't parry
const PARRY_STUN := 1.6
const PARRY_STUN_RANGE := 4.0
const PARRY_COUNTER := 0.6

## Charge attack: hold attack this long, then release.
const CHARGE_TIME := 0.6
const CHARGE_MULT := 2.2
## Damage-over-time statuses: share of the triggering hit dealt per second, and duration.
## Statuses (GDD 03, GDD 17 §A). Every status is a row here; StatusEffects reads it.
##   duration   s it lasts (the matching resistance cuts it: × DamageCalc.elem_mult(res))
##   res        the element whose resistance cuts it (and its DoT damage, through the hit)
##   dot        share of the hit that caused it, dealt per second (per stack if stacking)
##   stacks     how many stacks it holds; own_timers: each stack runs out on its own
##   move       move speed change; attack: attack speed change (recoveries, swings, wind-ups)
##   dmg_out / dmg_in   damage dealt / taken change
##   at_max     what reaching full stacks does: "numb" (adds Numb) or "jolt" (staggers, resets)
##   buff       true for enemy buffs (rimmed blue on you, gold over an enemy)
const STATUS := {
	Enums.Status.BURN: {"duration": 3.0, "res": Enums.Element.FIRE, "dot": 0.25},
	Enums.Status.BLEED: {"duration": 4.0, "dot": 0.15},
	Enums.Status.POISON: {"duration": 6.0, "res": Enums.Element.DARK, "dot": 0.10, "stacks": 3, "own_timers": true},
	Enums.Status.CHILL: {"duration": 4.0, "res": Enums.Element.WATER, "stacks": 3, "move": -0.30, "at_max": "numb"},
	Enums.Status.NUMB: {"duration": 4.0, "res": Enums.Element.WATER, "attack": -0.30},
	Enums.Status.SHOCK: {"duration": 5.0, "res": Enums.Element.THUNDER, "stacks": 3, "at_max": "jolt"},
	Enums.Status.WEAKEN: {"duration": 6.0, "dmg_out": -0.20},
	Enums.Status.EXPOSED: {"duration": 5.0, "dmg_in": 0.20},
	Enums.Status.BIND: {"duration": 1.5, "rooted": true},
	Enums.Status.RALLIED: {"duration": 8.0, "buff": true, "attack": 0.25, "move": 0.15},
	Enums.Status.FORTIFIED: {"duration": 8.0, "buff": true, "dmg_in": -0.25},
	Enums.Status.HASTENED: {"duration": 8.0, "buff": true, "move": 0.30},
}
## The stagger a Shock jolt causes (your swing is cut off; you can still block).
const JOLT_STAGGER := 0.5
## Resistance never cuts a status below this share of its duration, nor stretches it past the cap.
const STATUS_RES_FLOOR := 0.25
const STATUS_RES_CAP := 1.5
## A Purge disk wards you against new debuffs for this long.
const PURGE_WARD := 2.0
## MP regen: % of max MP per second once you haven't been hit for this long.
const MP_REGEN_PER_SEC := 0.02
const MP_REGEN_DELAY := 4.0

# --- Levels (GDD 02) -----------------------------------------------------------
const LEVEL_CAP := 99
const XP_BASE := 50.0
const XP_EXP := 1.6

# --- Weapons & tech (GDD 04) -----------------------------------------------------
const TECH_CAP := 3000.0
const TECH_PER_HIT := 3.0
const SPECIALTY_MULT := 2.0
const BLOCKED_TECH_MULT := 0.5
const GRADE_TECH_REQ := [0, 150, 400, 800, 1300, 1900, 2600]
const GRADE_BASE_ATK := [20, 45, 85, 140, 210, 300, 420]
## [max player level for this band, factor]
const TECH_LEVEL_BANDS := [[20, 1.0], [40, 0.66], [60, 0.40], [999, 0.25]]
const TECH_ENEMY_LV_STEP := 0.05
const TECH_ENEMY_LV_MIN := 0.25
const TECH_ENEMY_LV_MAX := 1.5
## Tech curve: the higher a weapon type's tech, the less each hit adds.
## curve_factor = (1 + tech / TECH_CURVE_K) ^ -TECH_CURVE_EXP
const TECH_CURVE_K := 400.0
const TECH_CURVE_EXP := 1.2

# --- Prime weapons (GDD 04) -------------------------------------------------------
const PRIME_CHANCE := [0.005, 0.015, 0.03]          # by Mode
const PRIME_ATK_BONUS := 0.15
const PRIME_ATK_PER_LEVEL := 0.06
const PRIME_MAX_LEVEL := 10
const PRIME_FODDER_BASE := 100.0
const PRIME_FODDER_EXP := 1.6
const PRIME_MATERIAL_LEVELS := [3, 6, 8, 10]
const PRIME_EFFECT_LEVELS := [3, 6, 10]
const PRIME_MATERIAL := &"spire_core"         # the slice's only boss material
const PRIME_EVERY_N := 4                      # +3 / +10 effects fire on every 4th attack
const PRIME_WAVE_POWER := 0.8                 # Slash wave, × the hit's multiplier
const PRIME_QUAKE_POWER := [0.6, 1.0]         # Blunt shockwave at +3 / +10
const PRIME_QUAKE_RADIUS := [3.5, 5.0]
const PRIME_CRIT_DMG := 0.2                   # +6: +20% crit damage
const PRIME_SPIKE_RANGE := [12.0, 18.0]       # Pierce spike at +3 / +10
const PRIME_SPIKE_POWER := [0.8, 1.2]
const PRIME_AFTERSHOCK_RADIUS := [3.0, 4.5]   # Crush aftershock where the head landed
const PRIME_AFTERSHOCK_DELAY := 0.25
const PRIME_BLAST_GROWTH := 1.6               # Blast: the 4th round bursts 60% wider
const PRIME_PALM_RANGE := [5.0, 7.5]          # Force palm: a cone thrown ahead
const PRIME_PALM_ARC := 70.0
const FODDER_GRADE_VALUE := [10, 20, 40, 80, 160, 320, 640]
const FODDER_RARITY_VALUE := [1.0, 2.0, 4.0, 8.0, 16.0]

# --- Loot (GDD 07) ---------------------------------------------------------------
const RARITY_WEIGHTS := [70.0, 22.0, 6.5, 1.4, 0.1]
const PITY_PER_MISS := 0.007
const GRADE_LEVEL_STEP := 12
const GRADE_MODE_BONUS := [0, 1, 2]
const GRADE_OVERLOAD_BONUS := 2
const GRADE_DOWNSHIFT_CHANCE := 0.15
const CHIP_SLOTS := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]]   # by Rarity
const AFFIX_COUNT := [0, 1, 2, 3, 3]                            # by Rarity
const STAT_ROLL := [[0.90, 1.00], [0.95, 1.05], [1.00, 1.10], [1.05, 1.15], [1.10, 1.20]]
## Per enemy rank: item chance, item rolls, rarity floor, {rarity: weight mult}
const DROP_TABLE := {
	"normal":      {"chance": 0.12, "rolls": 1, "floor": 0, "mults": {}},
	"rare":        {"chance": 0.60, "rolls": 1, "floor": 1, "mults": {}},
	"elite":       {"chance": 1.00, "rolls": 2, "floor": 1, "mults": {2: 3.0}},
	"super_elite": {"chance": 1.00, "rolls": 3, "floor": 2, "mults": {3: 4.0}},
	"mini_boss":   {"chance": 1.00, "rolls": 2, "floor": 1, "mults": {}},
	"boss":        {"chance": 1.00, "rolls": 3, "floor": 1, "mults": {}},
	"chest":       {"chance": 1.00, "rolls": 2, "floor": 1, "mults": {}},
	"hidden_chest": {"chance": 1.00, "rolls": 3, "floor": 1, "mults": {2: 3.0}},
}

# --- Enemy variants (GDD 08) -----------------------------------------------------
## Chance of [Rare, Elite, Super Elite] by Mode.
const VARIANT_ODDS := [[0.05, 0.01, 0.001], [0.06, 0.015, 0.002], [0.07, 0.02, 0.0035]]
const VARIANT_OVERLOAD_ELITE := 0.001
const VARIANT_OVERLOAD_SUPER := 0.0002
const VARIANT_CAP_ELITE := 0.06
const VARIANT_CAP_SUPER := 0.015
## Body size by Variant. Bigger variants also reach further and slam wider.
const VARIANT_SIZE := [1.0, 1.15, 1.45, 1.8]
## By Variant: hp, dmg, defense (DEF/SPI), rewards (XP / shards / gold), elite traits
const VARIANT_MULTS := [
	{"hp": 1.0, "dmg": 1.0, "def": 1.0, "reward": 1.0, "traits": 0},
	{"hp": 2.5, "dmg": 1.3, "def": 1.2, "reward": 3.0, "traits": 0},
	{"hp": 6.0, "dmg": 1.7, "def": 1.4, "reward": 8.0, "traits": 1},
	{"hp": 15.0, "dmg": 2.2, "def": 1.6, "reward": 25.0, "traits": 2},
]

# --- Difficulty (GDD 10) ---------------------------------------------------------
const OVERLOAD_HP_BASE := 1.18
const OVERLOAD_DMG_BASE := 1.10
const OVERLOAD_XP_PER := 0.12
const OVERLOAD_SHARDS_PER := 0.15
const OVERLOAD_TOP_RARITY_PER := 0.04
const COOP_HP_PER_EXTRA_PLAYER := 0.75
## Enemy HP and damage by Mode (Normal, Hard, Very Hard), bosses included; rewards unchanged.
## Balance pass (step 31): a Hard entrant (evolved, Prime +3, Beta armor) took about 0.75x the
## damage of a Normal run and killed the bosses in half the time; GDD 10 asks for about twice
## the disk budget. Very Hard is provisional (closed in the slice).
const MODE_ENEMY_HP := [1.0, 1.6, 2.2]
const MODE_ENEMY_DMG := [1.0, 1.6, 2.2]

# --- Shardkeeper (GDD 06) --------------------------------------------------------
const STAT_BUY_BASE := 20.0
const STAT_BUY_EXP := 1.5
const KO_SHARD_LOSS := 0.10
## Shardkeeper stat purchase size by Enums.Stat (HP and MP move in bigger steps).
const STAT_BUY_AMOUNT := [10.0, 5.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## Chip upgrades: shards and duplicate chips needed to go from grade g to g + 1.
const CHIP_UPGRADE_SHARDS := [500, 3000]
const CHIP_UPGRADE_DUPES := 3

# --- Items & equipment (GDD 06) ----------------------------------------------------
const BAG_SIZE := 40
const QUICK_SLOTS := 4
const DISK_COOLDOWN := 1.0
const SELL_RATIO := 0.25
## Armor stats scale with grade like weapon attack does.
const ARMOR_GRADE_MULT := [1.0, 2.0, 3.5, 5.5, 8.0, 11.0, 15.0]
## Level needed to wear armor of each grade.
const ARMOR_LEVEL_REQ := [1, 8, 18, 30, 45, 60, 75]
## Chip values by grade (Alpha, Beta, Gamma).
const CHIP_VALUES := {
	"power": [8.0, 20.0, 45.0], "ward": [10.0, 25.0, 55.0], "focus": [8.0, 20.0, 45.0],
	"haste": [6.0, 15.0, 32.0], "resist": [40.0, 100.0, 200.0], "keen": [0.03, 0.06, 0.10],
	"leech": [0.01, 0.02, 0.04], "element": [0.0, 0.05, 0.10],
}
## Bonus affix size at Alpha; scaled by ARMOR_GRADE_MULT for higher grades.
const AFFIX_STAT_BASE := {"hp": 30.0, "stat": 5.0, "res": 25.0, "crit": 0.02}
## Gold prices. Weapons and armor by grade; chips by grade; disks by id.
const PRICE_WEAPON := [100, 400, 1200, 3000, 6500, 12000, 20000]
const PRICE_ARMOR := [120, 450, 1300, 3200, 7000, 13000, 22000]
const PRICE_CHIP := [150, 900, 4000]
## What a drop turns into: weights for weapon / armor / chip / disk.
## Disks were 10 until the step 31 balance pass (6-7 a run on top of the 4 you carry).
const DROP_KIND_WEIGHTS := {"weapon": 47.0, "armor": 32.0, "chip": 15.0, "disk": 6.0}
## Pickups: shards and gold fly to you from this far; items need you to walk over them.
const PICKUP_MAGNET := 3.5
const PICKUP_TOUCH := 1.1
const START_GOLD := 200
