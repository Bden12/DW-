class_name LootRoller
extends RefCounted
## Item drops for one player (GDD 07). Holds that player's bad-luck protection.

var pity_bonus: float = 0.0   # added to the Legendary weight; reset on Legendary+
## Step 203: items rolled per "<mode>:<source>", by rarity (read by tools/balance_run.gd; not saved).
var tally: Dictionary = {}


## Rarity weights after mode, Overload, rank multipliers, floor and pity.
func rarity_weights(mode: Enums.Mode, overload: int, floor_rarity: int, mults: Dictionary) -> Array:
	var w: Array = Tuning.RARITY_WEIGHTS.duplicate()
	w[Enums.Rarity.LEGENDARY] += pity_bonus
	if mode == Enums.Mode.NORMAL:
		w[Enums.Rarity.MYTHIC] = 0.0
	var top := Difficulty.overload_top_rarity_mult(overload)
	w[Enums.Rarity.LEGENDARY] *= top
	w[Enums.Rarity.MYTHIC] *= top
	for r in mults:
		w[r] *= mults[r]
	for r in floor_rarity:
		w[r] = 0.0
	return w


func roll_rarity(rng: RandomNumberGenerator, mode: Enums.Mode, overload: int = 0,
		floor_rarity: int = 0, mults: Dictionary = {}) -> Enums.Rarity:
	var w := rarity_weights(mode, overload, floor_rarity, mults)
	var total := 0.0
	for x in w:
		total += x
	var r := rng.randf() * total
	var picked := Enums.Rarity.COMMON
	for i in w.size():
		if w[i] <= 0.0:
			continue
		picked = i as Enums.Rarity
		if r < w[i]:
			break
		r -= w[i]
	if picked >= Enums.Rarity.LEGENDARY:
		pity_bonus = 0.0
	else:
		pity_bonus += Tuning.PITY_PER_MISS
	return picked


static func grade_for(rng: RandomNumberGenerator, enemy_level: int, mode: Enums.Mode, overload: int = 0) -> Enums.Grade:
	var bonus: int = Tuning.GRADE_MODE_BONUS[mode]
	if overload > 0:
		bonus = maxi(bonus, Tuning.GRADE_OVERLOAD_BONUS)
	var worth := floori(enemy_level / float(Tuning.GRADE_LEVEL_STEP)) + bonus
	# Step 276: each mode has a top grade. Overload (endgame, not built yet) keeps its way to Omega.
	var top: int = Enums.Grade.OMEGA if overload > 0 else Tuning.MODE_TOP_GRADE[mode]
	if mode == Enums.Mode.NIGHTMARE and worth >= Enums.Grade.OMEGA and rng.randf() < Tuning.OMEGA_CHANCE:
		return Enums.Grade.OMEGA
	var g := clampi(worth, 0, top)
	if g > 0 and rng.randf() < Tuning.GRADE_DOWNSHIFT_CHANCE:
		g -= 1
	return g as Enums.Grade


static func chip_slots(rng: RandomNumberGenerator, rarity: Enums.Rarity) -> int:
	var r: Array = Tuning.CHIP_SLOTS[rarity]
	return rng.randi_range(r[0], r[1])


static func stat_roll(rng: RandomNumberGenerator, rarity: Enums.Rarity) -> float:
	var r: Array = Tuning.STAT_ROLL[rarity]
	return rng.randf_range(r[0], r[1])


## Raises a rolled drop to at least `min_rarity`, re-rolling what rarity controls
## (chip slots, stat roll, affix count). Used for "first clear: guaranteed Epic".
static func bump(rng: RandomNumberGenerator, drop: Dictionary, min_rarity: Enums.Rarity) -> Dictionary:
	if drop.rarity >= min_rarity:
		return drop
	var d := drop.duplicate()
	d.rarity = min_rarity
	d.chip_slots = chip_slots(rng, min_rarity)
	d.stat_roll = stat_roll(rng, min_rarity)
	d.affixes = Tuning.AFFIX_COUNT[min_rarity]
	return d


## How many items a table rolls once DROP_VOLUME is applied: rolls x volume, rounded at random. A table that
## always drops (chance 1) never gives fewer than one. The chance gate above already carries the volume.
static func drop_rolls(rng: RandomNumberGenerator, entry: Dictionary, mode: Enums.Mode) -> int:
	var v: float = Tuning.DROP_VOLUME[mode]
	if entry.chance < 1.0:
		return entry.rolls   # the chance already took the cut
	var x: float = entry.rolls * v
	var n := floori(x)
	if rng.randf() < x - n:
		n += 1
	return maxi(n, 1)


## Rolls an enemy's item drops. `source` is a Tuning.DROP_TABLE key.
## Returns an Array of {rarity, grade, prime, chip_slots, stat_roll, affixes}.
func roll_drops(rng: RandomNumberGenerator, source: String, enemy_level: int,
		mode: Enums.Mode, overload: int = 0) -> Array:
	var entry: Dictionary = Tuning.DROP_TABLE[source]
	var out: Array = []
	if rng.randf() >= minf(entry.chance, entry.chance * Tuning.DROP_VOLUME[mode] if entry.chance < 1.0 else 1.0):
		return out
	for i in drop_rolls(rng, entry, mode):
		var rarity := roll_rarity(rng, mode, overload, entry.floor, entry.mults)
		var key := "%s:%s" % [Enums.MODE_NAMES[mode], source]
		if not tally.has(key):
			tally[key] = [0, 0, 0, 0, 0]
		tally[key][rarity] += 1
		out.append({
			"rarity": rarity,
			"grade": grade_for(rng, enemy_level, mode, overload),
			"prime": rng.randf() < Tuning.PRIME_CHANCE[mode],
			"chip_slots": chip_slots(rng, rarity),
			"stat_roll": stat_roll(rng, rarity),
			"affixes": Tuning.AFFIX_COUNT[rarity],
		})
	return out
