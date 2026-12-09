class_name Enums
## Shared enums. Order matters: several tuning tables are indexed by these values.

enum Element { NEUTRAL, FIRE, WATER, THUNDER, DARK, GROUND }
enum WeaponType { SLASH, PIERCE, BLUNT, CRUSH, SHOT, BLAST, FORCE, CAST }
enum Rarity { COMMON, RARE, EPIC, LEGENDARY, MYTHIC }
enum Variant { NORMAL, RARE, ELITE, SUPER_ELITE }
enum Mode { NORMAL, HARD, VERY_HARD }
enum Grade { ALPHA, BETA, GAMMA, DELTA, EPSILON, ZETA, OMEGA }
enum Stat { HP, MP, STR, DEF, SPI, WIS, SPD }
enum Stage { BASE, ADVANCED, APEX, MYTHIC }
## Debuffs, then enemy buffs (GDD 17 §A); appended in order so saved values never shift.
enum Status { NONE, BURN, BLEED, CHILL, SHOCK, POISON, BIND, BLIND, NUMB, WEAKEN, EXPOSED, RALLIED, FORTIFIED, HASTENED }

const GRADE_NAMES := ["Alpha", "Beta", "Gamma", "Delta", "Epsilon", "Zeta", "Omega"]
const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary", "Mythic"]
const VARIANT_NAMES := ["Normal", "Rare", "Elite", "Super Elite"]
const MODE_NAMES := ["Normal", "Hard", "Very Hard"]
const WEAPON_TYPE_NAMES := ["Slash", "Pierce", "Blunt", "Crush", "Shot", "Blast", "Force", "Cast"]
const STATUS_NAMES := ["None", "Burn", "Bleed", "Chill", "Shock", "Poison", "Bind", "Blind", "Numb", "Weaken",
	"Exposed", "Rallied", "Fortified", "Hastened"]
