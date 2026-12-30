class_name WeaponDef
extends Resource
## A weapon: type → family → grade (GDD 04). Rarity and rolls live on the item instance.

@export var family: String = "Longblade"
@export var mythic_name: String = "Oathblade"
@export var type: Enums.WeaponType = Enums.WeaponType.SLASH
@export var grade: Enums.Grade = Enums.Grade.ALPHA
@export var element: Enums.Element = Enums.Element.NEUTRAL
## Family modifier on the grade's base attack.
@export var atk_mod: float = 1.0
@export var reach: float = 2.4
@export var arc_degrees: float = 140.0
## Family-wide scale on every hit this weapon lands (1.0 = none; the Burner is 0.765, Step 89 W1).
@export var damage_scale: float = 1.0
## Damage multiplier per combo hit; its length is the combo length.
@export var combo: Array[float] = [1.0, 1.0, 1.1, 1.6]
## Seconds between combo hits; combo resets after `combo_reset` idle seconds.
@export var swing_time: float = 0.30
@export var combo_reset: float = 0.8
## Hit-stop seconds on hit (heavier = longer).
@export var hitstop: float = 0.05
@export var color: Color = Color(0.85, 0.9, 1.0)
## The family's own crit chance and crit damage multiplier (GDD 04, Crits and stuns). Gear
## affixes and Keen chips add to the chance; Prime +6 adds to the multiplier.
@export var crit_chance: float = 0.05
@export var crit_mult: float = 1.5
## Chance per unblocked hit to stun the enemy for `stun_time` seconds (impact weapons only).
## Scaled by the hit's multiplier (finishers and charged blows stun more), halved on Elites,
## never on bosses, and an enemy can't be stunned again for a while after one wears off.
@export var stun_chance: float = 0.0
@export var stun_time: float = 0.0
## Status applied on hit, and its chance.
@export var status: Enums.Status = Enums.Status.NONE
@export var status_chance: float = 0.0
## The status only rides critical hits (Rapier, Rifle: GDD 22 family statuses).
@export var status_on_crit: bool = false
## Pierce: blows hit a straight line this wide (m) out to `reach`, instead of an arc.
@export var line_width: float = 0.0
## Crush: the head lands `reach` × 0.8 ahead and also hits everything within this radius of it.
@export var impact_radius: float = 0.0

## Step 528: a full hold casts your spell charged instead of a charged blow (the staff).
@export var charges_spells: bool = false

@export_group("Ranged")
@export var ranged: bool = false
@export var projectile_speed: float = 32.0
@export var pellets: int = 1
@export var spread_degrees: float = 0.0
@export var pierce: bool = false
## Metres a hit pushes a normal enemy back (Handcannon, step 163; Enemy.knock). 0 = none.
@export var knockback: float = 0.0
## Blast: the round bursts on contact (or at the end of its range), hitting all within this radius.
@export var blast_radius: float = 0.0
## Blast: the shell arcs over everything and lands on the aimed point (or at full range).
@export var lob: bool = false


## Passive dodge chance: the share of enemy hits that miss the wielder (0 for most families).
@export var dodge_base: float = 0.0


func dodge_chance() -> float:
	var own := 0.0
	if dodge_base > 0.0:
		own = dodge_base + Tuning.RAPIER_DODGE_PER_GRADE * int(grade)
	# Light weapons dodge at least LIGHT_DODGE; the Rapier's own chance is higher and wins.
	return maxf(own, Tuning.LIGHT_DODGE if Tuning.is_light(family) else 0.0)


## Step 613: how heavily its blows land: 0 light (claws, daggers, the Rapier), 1 medium (Longblade, Spear, Flail), 2 heavy (axes, Mace and up).
## Read off the hit pause, so there is one number to set per family.
func weight() -> int:
	return 0 if hitstop < 0.045 else (1 if hitstop < 0.065 else 2)


## Step 517: a casting weapon's blows hit with WIS against the target's SPI, where every other weapon uses STR against DEF.
func uses_wisdom() -> bool:
	return type == Enums.WeaponType.CAST


func atk() -> float:
	return Tuning.GRADE_BASE_ATK[grade] * atk_mod * (1.0 if ranged else Tuning.MELEE_ATK_BONUS)


func tech_required() -> int:
	return Tuning.GRADE_TECH_REQ[grade]


func display_name() -> String:
	return "%s %s" % [family, Enums.GRADE_NAMES[grade]]
