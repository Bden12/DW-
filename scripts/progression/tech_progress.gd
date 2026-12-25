class_name TechProgress
extends RefCounted
## Per-weapon-type tech levels for one player (GDD 04). Cast tech uses WeaponType.CAST.

var values: Dictionary = {}   # Enums.WeaponType -> float
## Step 545 (a Fickle Arms run): every type counts as your best one, and every hit raises that one.
var shared := false


func _init() -> void:
	for t in Enums.WeaponType.values():
		values[t] = 0.0


func get_tech(type: Enums.WeaponType) -> float:
	return best_tech() if shared else values[type]


func display(type: Enums.WeaponType) -> int:
	return floori(get_tech(type))


static func level_factor(player_level: int) -> float:
	for band in Tuning.TECH_LEVEL_BANDS:
		if player_level <= band[0]:
			return band[1]
	return Tuning.TECH_LEVEL_BANDS[-1][1]


static func enemy_level_factor(player_level: int, enemy_level: int) -> float:
	return clampf(1.0 + (enemy_level - player_level) * Tuning.TECH_ENEMY_LV_STEP,
		Tuning.TECH_ENEMY_LV_MIN, Tuning.TECH_ENEMY_LV_MAX)


## Slows tech gain as tech rises: 1.0 at 0 tech, ~0.44 at 400, ~0.18 at 1300, ~0.09 at 2600.
static func curve_factor(current_tech: float) -> float:
	return pow(1.0 + maxf(current_tech, 0.0) / Tuning.TECH_CURVE_K, -Tuning.TECH_CURVE_EXP)


static func gain_per_hit(is_specialty: bool, player_level: int, enemy_level: int, blocked: bool,
		current_tech: float = 0.0) -> float:
	var g := Tuning.TECH_PER_HIT * curve_factor(current_tech)
	g *= Tuning.SPECIALTY_MULT if is_specialty else 1.0
	g *= level_factor(player_level)
	g *= enemy_level_factor(player_level, enemy_level)
	if blocked:
		g *= Tuning.BLOCKED_TECH_MULT
	return g


## Seconds per hit on one target over a full combo: the finisher's longer pause, the weight's speed bonus,
## and every pellet of a shot as a hit. Base speed only, so attack speed from gear and chips still pays.
static func seconds_per_hit(w: WeaponDef) -> float:
	var swings := float(w.combo.size())
	if not w.ranged or w.uses_wisdom():   # a wand has a combo too (step 535)
		swings += 0.6   # PlayerController.swing: the finisher takes x1.6
	var hits := w.combo.size() * maxi(w.pellets, 1)
	return w.swing_time * swings / hits / (1.0 + Tuning.archetype_spd(w.family))


## Step 501: what a hit with this weapon is worth in tech, next to a Longblade's (1.0).
static func speed_factor(w: WeaponDef) -> float:
	return clampf(seconds_per_hit(w) / seconds_per_hit(SliceContent.weapon("Longblade")),
		Tuning.TECH_SPEED_MIN, Tuning.TECH_SPEED_MAX)


## Highest tech among the weapon types (Cast excluded).
func best_tech() -> float:
	return values[dominant_type()]


## Catch-up (GDD 04): x CATCHUP_TECH_MULT while this type is below CATCHUP_FRACTION of your best
## type's tech. The best type itself gets 1.0, and so do spells: Cast only gets it for a casting weapon's blows (`blow`, step 517).
func catchup_mult(type: Enums.WeaponType, blow: bool = false) -> float:
	if type == Enums.WeaponType.CAST and not blow:
		return 1.0
	return Tuning.CATCHUP_TECH_MULT if values[type] < best_tech() * Tuning.CATCHUP_FRACTION else 1.0


## Steps 373, 487: hits on enemies over a TECH_LATE_BANDS level give more while this weapon type is under TECH_LATE_BELOW.
## Spells don't (see catchup_mult).
func late_mult(type: Enums.WeaponType, enemy_level: int, blow: bool = false) -> float:
	var mult := 1.0
	if (type == Enums.WeaponType.CAST and not blow) or values[type] >= Tuning.TECH_LATE_BELOW:
		return mult
	for band in Tuning.TECH_LATE_BANDS:
		if enemy_level > band[0]:
			mult = band[1]
	return mult


## Harder modes raise tech faster (Tuning.MODE_TECH_MULT).
static func mode_mult(mode: Enums.Mode) -> float:
	return Tuning.MODE_TECH_MULT[mode]


## Registers one hit with a weapon type. Returns the tech gained. `late_cap` holds the TECH_LATE_BANDS bonus down (Bell Shards).
## `speed` is the weapon's speed_factor; spells and Bell Shards leave it at 1.0. `blow`: a weapon's hit, not a spell (it only matters for Cast).
func add_hit(type: Enums.WeaponType, is_specialty: bool, player_level: int, enemy_level: int, blocked: bool = false,
		mode: Enums.Mode = Enums.Mode.NORMAL, late_cap: float = INF, speed: float = 1.0, blow: bool = false) -> float:
	if shared:
		type = dominant_type()
	var before: float = values[type]
	var gain := gain_per_hit(is_specialty, player_level, enemy_level, blocked, before) * catchup_mult(type, blow) * minf(late_mult(type, enemy_level, blow), late_cap) * mode_mult(mode) * speed
	values[type] = minf(before + gain, Tuning.TECH_CAP)
	return values[type] - before


## Hits needed to go from `from_tech` to `to_tech` at a fixed per-hit base gain
## (before the curve). Used by the HUD and for balance checks.
static func hits_between(from_tech: float, to_tech: float, base_gain: float) -> int:
	var t := from_tech
	var hits := 0
	while t < to_tech and hits < 1000000:
		t += base_gain * curve_factor(t)
		hits += 1
	return hits


func can_equip(type: Enums.WeaponType, grade: Enums.Grade) -> bool:
	return get_tech(type) >= Tuning.GRADE_TECH_REQ[grade]


## The highest weapon type (excluding Cast). Ties go to the lower enum value.
func dominant_type() -> Enums.WeaponType:
	var best := Enums.WeaponType.SLASH
	for t in Enums.WeaponType.values():
		if t != Enums.WeaponType.CAST and values[t] > values[best]:
			best = t
	return best


func to_dict() -> Dictionary:
	var d := {}
	for t in values:
		d[str(t)] = values[t]
	return d


func from_dict(d: Dictionary) -> void:
	for k in d:
		values[int(k)] = float(d[k])
