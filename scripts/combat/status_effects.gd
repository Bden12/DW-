class_name StatusEffects
extends RefCounted
## The statuses on one combatant (GDD 03, GDD 17 §A), driven by Tuning.STATUS:
## - damage over time (Burn, Bleed, Poison) paid out once a second;
## - stacking statuses: Poison (each stack its own timer), Chill (3 stacks add Numb), Shock
##   (3 stacks jolt: `jolted` fires and the stacks reset);
## - stat changes: move speed (Chill, Bind roots you), attack speed (Numb, Rallied), damage dealt
##   (Weaken) and taken (Exposed, Fortified);
## - enemy buffs (Rallied, Fortified, Hastened).
## The matching resistance cuts how long a status lasts (`res` passed to apply).

## A status started, gained or lost a stack, or ran out (stacks 0).
signal changed(kind: Enums.Status, stacks: int)
## Shock reached full stacks: the owner staggers.
signal jolted

## Enums.Status -> {"n": stacks, "t": time left, "dur": full duration, "dps": DoT per stack,
## "acc": time toward the next DoT tick, "parts": [{t, dps, acc}] for own-timer stacks}
var active: Dictionary = {}


static func cfg(kind: Enums.Status) -> Dictionary:
	return Tuning.STATUS.get(kind, {})


static func is_buff(kind: Enums.Status) -> bool:
	return cfg(kind).get("buff", false)


## The element whose resistance cuts this status (NEUTRAL = none).
static func res_element(kind: Enums.Status) -> Enums.Element:
	return cfg(kind).get("res", Enums.Element.NEUTRAL)


## How long a status lasts against `res` resistance (same curve as damage, clamped).
static func duration_for(kind: Enums.Status, res: float = 0.0) -> float:
	var base: float = cfg(kind).get("duration", 0.0)
	return base * clampf(DamageCalc.elem_mult(res), Tuning.STATUS_RES_FLOOR, Tuning.STATUS_RES_CAP)


## Adds `stacks` of a status. `hit_damage` sets a DoT's strength (its share per second);
## `duration` overrides the table's (a field refreshing a short aura). Re-applying refreshes the
## time and keeps the stronger DoT. Returns true if it wasn't on before.
func apply(kind: Enums.Status, stacks: int = 1, hit_damage: float = 0.0, res: float = 0.0,
		duration: float = -1.0) -> bool:
	var c := cfg(kind)
	if c.is_empty() or stacks <= 0:
		return false
	var dur := duration if duration > 0.0 else duration_for(kind, res)
	var dps: float = hit_damage * float(c.get("dot", 0.0))
	var cap: int = c.get("stacks", 1)
	var fresh := not active.has(kind)
	var e: Dictionary = active.get(kind, {"n": 0, "t": 0.0, "dur": dur, "dps": 0.0, "acc": 0.0, "parts": []})
	if c.get("own_timers", false):
		for i in stacks:
			if e.parts.size() >= cap:
				# Full: the stack closest to running out is replaced by the new one.
				var oldest := 0
				for j in e.parts.size():
					if e.parts[j].t < e.parts[oldest].t:
						oldest = j
				e.parts.remove_at(oldest)
			e.parts.append({"t": dur, "dps": dps, "acc": 0.0})
		e.n = e.parts.size()
		e.t = 0.0
		for p in e.parts:
			e.t = maxf(e.t, p.t)
	else:
		e.n = mini(e.n + stacks, cap)
		e.t = maxf(e.t, dur)
		e.dps = maxf(e.dps, dps)
	e.dur = maxf(dur, e.t)
	active[kind] = e
	changed.emit(kind, e.n)
	_at_max(kind, c, e, res)
	return fresh


## Kept for weapons and spells: one stack from a hit.
func apply_from_hit(kind: Enums.Status, hit_damage: float, res: float = 0.0) -> bool:
	return apply(kind, 1, hit_damage, res)


func _at_max(kind: Enums.Status, c: Dictionary, e: Dictionary, res: float) -> void:
	if e.n < int(c.get("stacks", 1)) or c.get("stacks", 1) <= 1:
		return
	match c.get("at_max", ""):
		"numb":
			apply(Enums.Status.NUMB, 1, 0.0, res)
		"jolt":
			active.erase(kind)
			changed.emit(kind, 0)
			jolted.emit()


func has(kind: Enums.Status) -> bool:
	return active.has(kind)


func stacks(kind: Enums.Status) -> int:
	return active[kind].n if active.has(kind) else 0


func time_left(kind: Enums.Status) -> float:
	return active[kind].t if active.has(kind) else 0.0


## How much of the status is left, 1 → 0 (the HUD's timer sweep).
func fraction_left(kind: Enums.Status) -> float:
	if not active.has(kind):
		return 0.0
	return clampf(active[kind].t / maxf(active[kind].dur, 0.01), 0.0, 1.0)


func remove(kind: Enums.Status) -> void:
	if active.erase(kind):
		changed.emit(kind, 0)


func clear() -> void:
	for k in active.keys():
		remove(k)


## Every debuff goes; buffs stay. Returns how many were removed.
func clear_debuffs() -> int:
	var n := 0
	for k in active.keys():
		if not is_buff(k):
			remove(k)
			n += 1
	return n


## One stack off every debuff (Minor Mend). Returns how many stacks were removed.
func remove_one_stack_each() -> int:
	var n := 0
	for k in active.keys():
		if is_buff(k):
			continue
		var e: Dictionary = active[k]
		n += 1
		if e.n <= 1:
			remove(k)
			continue
		if not e.parts.is_empty():
			var oldest := 0
			for j in e.parts.size():
				if e.parts[j].t < e.parts[oldest].t:
					oldest = j
			e.parts.remove_at(oldest)
		e.n -= 1
		changed.emit(k, e.n)
	return n


## The statuses on, in a stable order (HUD).
func kinds() -> Array:
	var out := active.keys()
	out.sort()
	return out


# --- What they do --------------------------------------------------------------------------

func _sum(key: String) -> float:
	var total := 0.0
	for k in active:
		total += float(cfg(k).get(key, 0.0))
	return total


## Multiplies move speed (0 while rooted).
func move_mult() -> float:
	if rooted():
		return 0.0
	return maxf(1.0 + _sum("move"), 0.1)


## Multiplies attack speed: recoveries and swings take 1/this as long (never a tell).
func attack_speed_mult() -> float:
	return maxf(1.0 + _sum("attack"), 0.3)


## Multiplies damage this combatant deals.
func damage_out_mult() -> float:
	return maxf(1.0 + _sum("dmg_out"), 0.0)


## Multiplies damage this combatant takes.
func damage_in_mult() -> float:
	return maxf(1.0 + _sum("dmg_in"), 0.0)


func rooted() -> bool:
	for k in active:
		if cfg(k).get("rooted", false):
			return true
	return false


## Advances time. Returns damage over time to deal this frame (non-zero once a second per DoT).
func tick(delta: float) -> float:
	if active.is_empty():
		return 0.0
	var dmg := 0.0
	for k in active.keys():
		var e: Dictionary = active[k]
		if not e.parts.is_empty():
			for p in e.parts:
				dmg += _run(p, delta)
			e.parts = e.parts.filter(func(p): return p.t > 0.001)
			var n: int = e.parts.size()
			if n == 0:
				remove(k)
				continue
			e.t = 0.0
			for p in e.parts:
				e.t = maxf(e.t, p.t)
			if n != e.n:
				e.n = n
				changed.emit(k, n)
		else:
			dmg += _run(e, delta)
			if e.t <= 0.001:
				remove(k)
	return dmg


## Runs one timer (a status or a stack): time passes and its DoT pays once per full second.
func _run(e: Dictionary, delta: float) -> float:
	var step := minf(delta, e.t)
	e.t -= delta
	if e.dps <= 0.0:
		return 0.0
	e.acc += step
	var dmg := 0.0
	while e.acc >= 0.999:
		e.acc -= 1.0
		dmg += e.dps
	return dmg
