class_name SpellCaster
extends RefCounted
## MP, two spell slots and cooldowns for one player (GDD 05).

var mp: float = 0.0
var max_mp: float = 0.0
var slots: Array[SpellDef] = []
var active_slot: int = 0
var since_hit: float = 999.0
var _cooldowns: Dictionary = {}   # spell id -> seconds left


func set_max_mp(value: float, refill: bool) -> void:
	max_mp = value
	mp = value if refill else minf(mp, value)


func active() -> SpellDef:
	return slots[active_slot] if not slots.is_empty() else null


func swap() -> void:
	if slots.size() > 1:
		active_slot = (active_slot + 1) % slots.size()


func can_cast(s: SpellDef) -> bool:
	return s != null and mp >= cost(s) and _cooldowns.get(s.id, 0.0) <= 0.0


## Step 241: what `s` costs now (Mana Coal sets cost_mult).
func cost(s: SpellDef) -> float:
	return s.mp_cost * maxf(cost_mult, 0.0)


## Spends MP and starts the cooldown. Returns false if the spell can't be cast.
func begin_cast(s: SpellDef) -> bool:
	if not can_cast(s):
		return false
	mp -= cost(s)
	_cooldowns[s.id] = s.cooldown * cooldown_mult
	return true


## Step 129: MP regeneration multiplier (Still Water sets it each frame).
var regen_mult := 1.0
## Step 133: spell cooldown multiplier (Quickcast sets it each frame).
var cooldown_mult := 1.0
## Step 241: spell MP cost multiplier (BuildEvents MOD_SPELL_COST; the player sets it each frame).
var cost_mult := 1.0


func on_damaged() -> void:
	since_hit = 0.0


func tick(delta: float) -> void:
	since_hit += delta
	for k in _cooldowns:
		_cooldowns[k] = maxf(_cooldowns[k] - delta, 0.0)
	if since_hit >= Tuning.MP_REGEN_DELAY:
		mp = minf(mp + max_mp * Tuning.MP_REGEN_PER_SEC * regen_mult * delta, max_mp)


## Heal amount for HEAL spells: power + WIS × 1.2, scaled by cast tech.
static func heal_amount(s: SpellDef, wisdom: float, cast_tech: float) -> float:
	return (s.power + wisdom * Tuning.SPELL_MEND_WIS) * DamageCalc.tech_mult(cast_tech)


## Seconds from pressing the cast to its effect: the cast pose's contact frame (CreatureModel.CONTACT),
## with the pose stretched over the spell's cast time. Heal, bolt and burst all fire here.
static func release_delay(s: SpellDef) -> float:
	return CreatureModel.contact_time("cast", s.cast_time)
