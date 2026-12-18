class_name RobotRules
extends RefCounted
## Step 219 (plan row R3-04, docs/PLAN-region3.md "Danger and builds" 1-2): the rules of region 3's two
## enemy families, keyed on `EnemyProfiles.family`. Numbers live in `Tuning.ROBOT`. Plates are kept in
## meta on the enemy (read with a default), so nothing is saved and a kind only needs the family flag.
##   Robots:      plates (-40% damage until broken; Blunt/Crush chip them x2; Exposed ignores them; Sunder
##                strips them; Overload breaks one), Poison/Bleed half as long, Shock at full stacks
##                short-circuits (a stun, not a jolt), a wreck on death that an Overseer may reboot.
##   Experiments: Burn lasts 1.5x.

const _PLATES := &"robot_plates"


static func is_robot(e: Combatant) -> bool:
	return e is Enemy and (e as Enemy).family() == &"robot"


static func is_experiment(e: Combatant) -> bool:
	return e is Enemy and (e as Enemy).family() == &"experiment"


## {"hp": plate HP left, "per": HP of one plate, "count": plates at the start}; made on first use.
static func plates(e: Enemy) -> Dictionary:
	if not e.has_meta(_PLATES):
		var n := maxi(1, int(e.profile.get("plates", Tuning.ROBOT.plates)))
		var total: float = e.max_hp * float(Tuning.ROBOT.plate_share)
		e.set_meta(_PLATES, {"hp": total, "per": total / n, "count": n})
	return e.get_meta(_PLATES)


static func plates_left(e: Combatant) -> int:
	if not is_robot(e):
		return 0
	var p := plates(e as Enemy)
	return ceili(float(p.hp) / float(p.per) - 0.0001) if float(p.hp) > 0.0 else 0


static func plated(e: Combatant) -> bool:
	return plates_left(e) > 0


## Incoming direct damage on a robot: the plates cut it and take the chip. Called from Enemy.modify_incoming.
static func incoming(e: Enemy, damage: float, result: Dictionary) -> float:
	if not is_robot(e) or not plated(e) or result.get("dot", false) or result.get("heal", false) \
			or result.get("hazard", false) or e.statuses.has(Enums.Status.EXPOSED) \
			or e.is_open() or not e.plates_cover(e._hit_from):   # step 221: open front, or hit from behind a Sentry
		return damage
	var chip := damage
	var wt: int = int(result.get("wtype", -1))
	if wt == Enums.WeaponType.BLUNT or wt == Enums.WeaponType.CRUSH:
		chip *= float(Tuning.ROBOT.plate_weak)
	chip *= 1.0 + float(result.get("plate_bonus", 0.0))   # step 223: Plate Breaker chips
	_chip(e, chip)
	return damage * float(Tuning.ROBOT.plate_taken)


static func _chip(e: Enemy, hp: float) -> void:
	var p := plates(e)
	var before := plates_left(e)
	p.hp = maxf(float(p.hp) - hp, 0.0)
	var after := plates_left(e)
	if after < before:
		_plate_feedback(e, after)


static func _plate_feedback(e: Enemy, left: int) -> void:
	e.popup_text("Plates broken!" if left == 0 else "Plate off", Color(1.0, 0.7, 0.3))
	if e.is_inside_tree():
		Sfx.play("react_sunder", e.global_position + Vector3(0, 1.0, 0), -8.0, 1.3, true)


## Sunder: every plate goes.
static func strip(e: Combatant) -> void:
	if not plated(e):
		return
	plates(e as Enemy).hp = 0.0
	_plate_feedback(e as Enemy, 0)


## Overload: `n` plates come off.
static func break_plates(e: Combatant, n: int) -> void:
	if not plated(e):
		return
	var p := plates(e as Enemy)
	var left := plates_left(e)
	p.hp = maxf(float(p.per) * (left - n), 0.0)
	_plate_feedback(e as Enemy, plates_left(e))


## Seconds for a status on this enemy (a base `seconds` of <= 0 means Tuning's), family rules applied.
## Returns -1 for "no change".
static func status_seconds(e: Combatant, kind: Enums.Status, seconds: float) -> float:
	var base := seconds if seconds > 0.0 else float(StatusEffects.cfg(kind).get("duration", 0.0))
	if base <= 0.0:
		return seconds
	if is_robot(e) and (kind == Enums.Status.POISON or kind == Enums.Status.BLEED):
		return base * float(Tuning.ROBOT.dot_duration)
	if is_experiment(e) and kind == Enums.Status.BURN:
		return base * Tuning.EXPERIMENT_BURN_MULT
	return seconds


## Shock reached full stacks on a robot: it short-circuits. A boss answers with `on_short_circuit` (its
## break gauge) if it has one. `mult` doubles it (Overload). True if it did.
static func short_circuit(e: Enemy, mult: float = 1.0) -> bool:
	if not is_robot(e) or e.is_dead():
		return false
	var secs := float(Tuning.ROBOT.short_circuit) * mult
	if e.boss_rank != "":
		if e.has_method("on_short_circuit"):
			e.call("on_short_circuit", secs)
			return true
		return false
	if not e.can_be_stunned():
		return false
	e.stun(secs, "Short-circuit!")
	return true
