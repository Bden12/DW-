class_name SpellCaster
extends RefCounted
## MP, two spell slots and cooldowns for one player (GDD 05).

var mp: float = 0.0
var max_mp: float = 0.0
## Step 512: the form's own MP at this level, before gear and trees: what spell costs and MP from hits are shares of.
var form_mp: float = 0.0
var slots: Array[SpellDef] = []
var since_hit: float = 999.0
var _cooldowns: Dictionary = {}   # spell id -> seconds left


func set_max_mp(value: float, refill: bool, of_form: float = -1.0) -> void:
	max_mp = value
	form_mp = of_form if of_form >= 0.0 else value
	mp = value if refill else minf(mp, value)


## The spell in slot `i` (0 or 1), null when it is empty. Each slot has its own button (step 516).
func spell_in(i: int) -> SpellDef:
	return slots[i] if i >= 0 and i < slots.size() else null


func can_cast(s: SpellDef) -> bool:
	return affords(s) and _cooldowns.get(s.id, 0.0) <= 0.0


## Step 538: something else that can pay the MP a spell is short of: func(spell, missing MP, really pay) -> bool. The player sets it (Blood Ink).
var pay_rest := Callable()

func affords(s: SpellDef) -> bool:
	return s != null and (mp >= cost(s) or (pay_rest.is_valid() and pay_rest.call(s, cost(s) - mp, false)))


## Step 241: what `s` costs now (Mana Coal sets cost_mult).
func cost(s: SpellDef) -> float:
	return roundf(form_mp * s.mp_share) * maxf(cost_mult, 0.0)


## Spends MP and starts the cooldown. Returns false if the spell can't be cast.
func begin_cast(s: SpellDef) -> bool:
	if not can_cast(s):
		return false
	if mp < cost(s):
		pay_rest.call(s, cost(s) - mp, true)
	mp = maxf(mp - cost(s), 0.0)
	_refund_left = cost(s) * Tuning.SPELL_REFUND_CAP
	_cooldowns[s.id] = s.cooldown * cooldown_mult
	return true


func give(amount: float) -> void:
	mp = minf(mp + amount, max_mp)


## Step 512: MP from an effect your spell set off (cast or hit). All of them together never return more than SPELL_REFUND_CAP of the cost.
var _refund_left := 0.0

func refund(amount: float) -> void:
	var paid := minf(amount, _refund_left)
	_refund_left -= paid
	give(paid)


## Step 512: a weapon hit landed: MP for the time since the last one that paid (Tuning.MP_PER_HIT_SEC).
var _since_paid := Tuning.MP_HIT_MAX_SECS

func on_weapon_hit() -> void:
	give(form_mp * Tuning.MP_PER_HIT_SEC * minf(_since_paid, Tuning.MP_HIT_MAX_SECS) * hit_mult)
	_since_paid = 0.0


## Step 129: MP regeneration multiplier (Still Water sets it each frame).
var regen_mult := 1.0
## Step 133: spell cooldown multiplier (Quickcast sets it each frame).
var cooldown_mult := 1.0
## Step 241: spell MP cost multiplier (BuildEvents MOD_SPELL_COST; the player sets it each frame).
var cost_mult := 1.0
## Step 538: multiplier on the MP weapon hits give (BuildEvents MOD_HIT_MP; the player sets it each frame).
var hit_mult := 1.0


func on_damaged() -> void:
	since_hit = 0.0


func tick(delta: float) -> void:
	since_hit += delta
	_since_paid += delta
	for k in _cooldowns:
		_cooldowns[k] = maxf(_cooldowns[k] - delta, 0.0)
	if since_hit >= Tuning.MP_REGEN_DELAY:
		mp = minf(mp + max_mp * Tuning.MP_REGEN_PER_SEC * regen_mult * delta, max_mp)


## How often a weapon's ATK counts in your spells: a staff's twice, a wand's a little more than any other's.
static func atk_share(w: WeaponDef) -> float:
	if not w.uses_wisdom():
		return Tuning.SPELL_ATK_SHARE
	return Tuning.SPELL_ATK_SHARE_CAST if w.charges_spells else Tuning.SPELL_ATK_SHARE_WAND


## Heal amount for HEAL spells: a flat part, WIS and max HP (Tuning.SPELL_MEND_*), scaled by cast tech.
static func heal_amount(s: SpellDef, wisdom: float, cast_tech: float, max_hp: float) -> float:
	return (s.power + wisdom * Tuning.SPELL_MEND_WIS + max_hp * Tuning.SPELL_MEND_HP) * DamageCalc.tech_mult(cast_tech)


## Seconds from pressing the cast to its effect: the cast pose's contact frame (CreatureModel.CONTACT),
## with the pose stretched over the spell's cast time. Heal, bolt and burst all fire here.
static func release_delay(s: SpellDef, secs: float = -1.0, action: String = "cast") -> float:
	return CreatureModel.contact_time(action, secs if secs > 0.0 else s.cast_time)
