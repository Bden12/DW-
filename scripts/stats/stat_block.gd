class_name StatBlock
extends Resource
## The seven core stats plus elemental resistances (GDD 03).

@export var hp: float = 0.0
@export var mp: float = 0.0
@export var strength: float = 0.0
@export var defense: float = 0.0
@export var spirit: float = 0.0
@export var wisdom: float = 0.0
@export var speed: float = 0.0
## Indexed by Enums.Element (index 0 = Neutral, always 0).
@export var resistances: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


static func make(p_hp: float, p_mp: float, p_str: float, p_def: float, p_spi: float, p_wis: float, p_spd: float) -> StatBlock:
	var s := StatBlock.new()
	s.hp = p_hp
	s.mp = p_mp
	s.strength = p_str
	s.defense = p_def
	s.spirit = p_spi
	s.wisdom = p_wis
	s.speed = p_spd
	return s


func get_stat(stat: Enums.Stat) -> float:
	match stat:
		Enums.Stat.HP: return hp
		Enums.Stat.MP: return mp
		Enums.Stat.STR: return strength
		Enums.Stat.DEF: return defense
		Enums.Stat.SPI: return spirit
		Enums.Stat.WIS: return wisdom
		Enums.Stat.SPD: return speed
	return 0.0


func set_stat(stat: Enums.Stat, value: float) -> void:
	match stat:
		Enums.Stat.HP: hp = value
		Enums.Stat.MP: mp = value
		Enums.Stat.STR: strength = value
		Enums.Stat.DEF: defense = value
		Enums.Stat.SPI: spirit = value
		Enums.Stat.WIS: wisdom = value
		Enums.Stat.SPD: speed = value


func get_res(element: Enums.Element) -> float:
	if element == Enums.Element.NEUTRAL:
		return 0.0
	return resistances[element]


## Returns a new block: self + other (stats and resistances).
func plus(other: StatBlock) -> StatBlock:
	var out := StatBlock.new()
	for s in Enums.Stat.values():
		out.set_stat(s, get_stat(s) + other.get_stat(s))
	for i in resistances.size():
		out.resistances[i] = resistances[i] + other.resistances[i]
	return out


## Returns a new block: self × factor (stats only; resistances unchanged).
func scaled(factor: float) -> StatBlock:
	var out := StatBlock.new()
	for s in Enums.Stat.values():
		out.set_stat(s, get_stat(s) * factor)
	out.resistances = resistances.duplicate()
	return out


## base + growth × (level − 1): a form's stats at a level, before gear.
static func at_level(base: StatBlock, growth: StatBlock, level: int) -> StatBlock:
	return base.plus(growth.scaled(level - 1))
