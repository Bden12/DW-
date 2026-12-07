class_name TechProgress
extends RefCounted
## Per-weapon-type tech levels for one player (GDD 04). Cast tech uses WeaponType.CAST.

var values: Dictionary = {}   # Enums.WeaponType -> float


func _init() -> void:
	for t in Enums.WeaponType.values():
		values[t] = 0.0


func get_tech(type: Enums.WeaponType) -> float:
	return values[type]


func display(type: Enums.WeaponType) -> int:
	return floori(values[type])


static func level_factor(player_level: int) -> float:
	for band in Tuning.TECH_LEVEL_BANDS:
		if player_level <= band[0]:
			return band[1]
	return Tuning.TECH_LEVEL_BANDS[-1][1]


static func enemy_level_factor(player_level: int, enemy_level: int) -> float:
	return clampf(1.0 + (enemy_level - player_level) * Tuning.TECH_ENEMY_LV_STEP,
		Tuning.TECH_ENEMY_LV_MIN, Tuning.TECH_ENEMY_LV_MAX)


static func gain_per_hit(is_specialty: bool, player_level: int, enemy_level: int, blocked: bool) -> float:
	var g := Tuning.TECH_PER_HIT
	g *= Tuning.SPECIALTY_MULT if is_specialty else 1.0
	g *= level_factor(player_level)
	g *= enemy_level_factor(player_level, enemy_level)
	if blocked:
		g *= Tuning.BLOCKED_TECH_MULT
	return g


## Registers one hit with a weapon type. Returns the tech gained.
func add_hit(type: Enums.WeaponType, is_specialty: bool, player_level: int, enemy_level: int, blocked: bool = false) -> float:
	var before: float = values[type]
	values[type] = minf(before + gain_per_hit(is_specialty, player_level, enemy_level, blocked), Tuning.TECH_CAP)
	return values[type] - before


func can_equip(type: Enums.WeaponType, grade: Enums.Grade) -> bool:
	return values[type] >= Tuning.GRADE_TECH_REQ[grade]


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
