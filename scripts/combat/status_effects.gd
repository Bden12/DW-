class_name StatusEffects
extends RefCounted
## Statuses on one combatant (GDD 03, GDD 17 A): damage over time, stacking debuffs that change
## stats (Chill, Numb, Shock, Weaken, Exposed, Bind, Poison stacks) and enemy buffs (Rallied,
## Fortified, Hastened). The numbers live in Tuning.STATUSES. Timers run every frame; damage over
## time lands once a second.

## Enums.Status -> {"timers": Array of seconds left (one per stack), "dps": Array (one per stack),
## "full": the duration it was last given, for the HUD's sweep}
var active: Dictionary = {}
var _tick: float = 0.0
## Lingering weakness (a Distorted curse, GDD 22): a trace of Weaken that no cure, rest or expiry
## clears. While it holds and no real Weaken is on, damage dealt is scaled by this (1.0 = off).
var weaken_residue := 1.0
## Step 397 (The Long Wager's Weakening kills): a cut to damage dealt that stacks with everything and that only the
## arena's well lifts (1.0 = off).
var run_weaken := 1.0
## Step 264 (GDD 09 Hidden-room events): lasting injuries, the same path as the residue above. One
## entry per effect (an id of Tuning.LASTING_INJURIES); no cure, disk or shrine clears them, only
## leaving the dungeon (PlayerController.in_dungeon). Each is a HUD trait.
var lasting: Dictionary = {}
## Step 241 (Hamstring): extra move multipliers per status, set by the player who applied it (status -> mult).
var slowed_by: Dictionary = {}


static func cfg(kind: Enums.Status) -> Dictionary:
	return Tuning.STATUSES.get(kind, {})


## Sets a status another rule owns (the Hush, step 404) to `n` stacks; it lapses by itself soon after the last call.
func hold(kind: Enums.Status, n: int) -> void:
	if n <= 0:
		active.erase(kind)
		return
	var secs: float = cfg(kind).duration
	var timers := []
	var dps := []
	timers.resize(n)
	timers.fill(secs)
	dps.resize(n)
	dps.fill(0.0)
	active[kind] = {"timers": timers, "dps": dps, "full": secs}


static func is_buff(kind: Enums.Status) -> bool:
	return cfg(kind).get("buff", false)


## How much a resistance (as StatBlock stores it) stretches or cuts a status's duration.
static func duration_mult(res: float) -> float:
	return clampf(DamageCalc.elem_mult(res), Tuning.STATUS_RES_MIN, Tuning.STATUS_RES_MAX)


## Applies a status. `hit_damage` sets a damage over time (its share per second); `res` is the
## matching resistance. `add_stack` = false only refreshes (a hazard you stand in every frame).
## `seconds` > 0 replaces Tuning's base duration (resistance still stretches or cuts it).
## Returns what happened: "" (nothing), "applied", "stacked", or the threshold it crossed:
## "numb" (Chill at full stacks became Numb) or "jolt" (Shock at full stacks: stagger, reset).
func apply(kind: Enums.Status, hit_damage: float = 0.0, res: float = 0.0, add_stack: bool = true,
		seconds: float = -1.0) -> String:
	var c := cfg(kind)
	if c.is_empty():
		return ""
	var dur: float = (seconds if seconds > 0.0 else float(c.duration)) * duration_mult(res)
	var dps: float = hit_damage * float(c.get("share", 0.0))
	var max_stacks: int = int(c.get("stacks", 1))
	var fresh := not active.has(kind)
	var e: Dictionary = active.get(kind, {"timers": [], "dps": [], "full": dur})
	e.full = dur
	var timers: Array = e.timers
	var dpss: Array = e.dps
	if timers.is_empty() or max_stacks <= 1 or not add_stack:
		# Refresh: every stack gets the full time again; damage keeps the stronger.
		if timers.is_empty():
			timers.append(dur)
			dpss.append(dps)
		for i in timers.size():
			timers[i] = maxf(timers[i], dur)
			dpss[i] = maxf(dpss[i], dps)
	elif c.get("own_timers", false):
		# A new stack with its own timer; past the cap the one closest to running out goes.
		timers.append(dur)
		dpss.append(dps)
		if timers.size() > max_stacks:
			var oldest := 0
			for i in timers.size():
				if timers[i] < timers[oldest]:
					oldest = i
			timers.remove_at(oldest)
			dpss.remove_at(oldest)
	else:
		# Shared timer: one more stack (up to the cap), all refreshed.
		if timers.size() < max_stacks:
			timers.append(dur)
			dpss.append(dps)
		for i in timers.size():
			timers[i] = dur
	active[kind] = e
	if timers.size() >= max_stacks and max_stacks > 1 and add_stack:
		if c.has("becomes"):
			active.erase(kind)
			apply(c.becomes, 0.0, res)
			return "numb" if c.becomes == Enums.Status.NUMB else "becomes"
		if c.has("jolt"):
			active.erase(kind)
			return "jolt"
	return "applied" if fresh else "stacked"


## Step 170 (B7): adds `secs` to every running stack of `kind` (a trait that extends Burn). Nothing if it isn't on.
func extend(kind: Enums.Status, secs: float) -> bool:
	if not active.has(kind):
		return false
	var e: Dictionary = active[kind]
	var timers: Array = e.timers
	for i in timers.size():
		timers[i] += secs
	e.full = float(e.full) + secs
	return true


## The old entry point (DoT from a hit, no resistance): refreshes, never stacks.
func apply_from_hit(kind: Enums.Status, hit_damage: float) -> void:
	apply(kind, hit_damage, 0.0, false)


func has(kind: Enums.Status) -> bool:
	return active.has(kind)


func stacks(kind: Enums.Status) -> int:
	return (active[kind].timers as Array).size() if active.has(kind) else 0


## Seconds left on the longest-lasting stack.
func time_left(kind: Enums.Status) -> float:
	if not active.has(kind):
		return 0.0
	var best := 0.0
	for t in active[kind].timers:
		best = maxf(best, t)
	return best


## For the HUD: each status as {"kind", "stacks", "frac" (time left of its full duration), "buff"},
## debuffs first.
func entries() -> Array:
	var out: Array = []
	for k in active:
		out.append({"kind": k, "stacks": stacks(k), "buff": is_buff(k),
			"frac": clampf(time_left(k) / maxf(float(active[k].full), 0.01), 0.0, 1.0)})
	if weaken_residue < 1.0 and not active.has(Enums.Status.WEAKEN):
		out.append({"kind": Enums.Status.WEAKEN, "stacks": 1, "buff": false, "frac": 1.0, "lasting": true})
	elif run_weaken < 1.0 and not active.has(Enums.Status.WEAKEN):
		out.append({"kind": Enums.Status.WEAKEN, "stacks": 1, "buff": false, "frac": 1.0, "lasting": true})
	out.sort_custom(func(a, b): return (not a.buff and b.buff) or (a.buff == b.buff and a.kind < b.kind))
	# Injuries last (their kind is the injury's id, a StringName, and their icon "st_injury").
	for id in lasting:
		out.append({"kind": id, "stacks": 1, "buff": false, "frac": 1.0, "lasting": true, "icon": "st_injury",
			"name": String(Tuning.LASTING_INJURIES.get(id, {}).get("name", id))})
	return out


## Gives a lasting injury (one entry per id: a second of the same changes nothing).
func add_lasting(id: StringName) -> void:
	if Tuning.LASTING_INJURIES.has(id):
		lasting[id] = true


## Leaving the dungeon: every lasting injury goes.
func clear_lasting() -> void:
	lasting.clear()


func _lasting_mult(key: String) -> float:
	var m := 1.0
	for id in lasting:
		m *= float(Tuning.LASTING_INJURIES[id].get(key, 1.0))
	return m


# --- What the statuses do ---------------------------------------------------------------------

func _product(key: String) -> float:
	var m := 1.0
	for k in active:
		m *= float(cfg(k).get(key, 1.0))
	return m


## Movement speed multiplier (Chill slows, Rallied and Hastened speed up).
func move_mult() -> float:
	if rooted():
		return 0.0
	var m := _product("move") * _lasting_mult("move")
	for k in slowed_by:
		if active.has(k):
			m *= float(slowed_by[k])
	return m


## Step 241 (Flash Point): the damage over time `kind` still has to deal (each stack's dps x its time left, `most` seconds of it at most).
func remaining_dot(kind: int, most := INF) -> float:
	if not active.has(kind):
		return 0.0
	var e: Dictionary = active[kind]
	var total := 0.0
	for i in (e.timers as Array).size():
		total += float(e.dps[i]) * minf(float(e.timers[i]), most)
	return total


## The strongest stack's damage a second (step 507: Contagion passes it on).
func top_dps(kind: int) -> float:
	var best := 0.0
	if active.has(kind):
		for d in active[kind].dps:
			best = maxf(best, float(d))
	return best


## Every status that is hurting this body: status -> its strongest stack's damage a second.
func dots() -> Dictionary:
	var out := {}
	for k in active:
		var d := top_dps(k)
		if d > 0.0:
			out[k] = d
	return out


## Attack speed multiplier: swings, wind-ups and recoveries take 1 / this as long. Numb slows;
## Rallied speeds an enemy's recoveries up (never its tells: see Enemy).
func attack_speed_mult() -> float:
	return _product("attack_speed") * _lasting_mult("attack_speed")


## Damage this combatant deals (Weaken) and takes (Exposed, Fortified).
func dealt_mult() -> float:
	var m := _product("dealt") * _lasting_mult("dealt") * run_weaken
	return m if active.has(Enums.Status.WEAKEN) else m * weaken_residue


func taken_mult() -> float:
	return _product("taken")


## Bind: rooted to the spot (can still attack and block).
func rooted() -> bool:
	for k in active:
		if cfg(k).get("root", false):
			return true
	return false


# --- Ending them ------------------------------------------------------------------------------

## A Purge disk, Minor Mend: one stack of every debuff goes (the one closest to running out).
## Buffs stay. Returns how many stacks went.
func cleanse_one() -> int:
	var n := 0
	for k in active.keys():
		if is_buff(k):
			continue
		var e: Dictionary = active[k]
		var timers: Array = e.timers
		var lowest := 0
		for i in timers.size():
			if timers[i] < timers[lowest]:
				lowest = i
		timers.remove_at(lowest)
		(e.dps as Array).remove_at(lowest)
		n += 1
		if timers.is_empty():
			active.erase(k)
	return n


## Every debuff goes (a Cure disk, resting at a shrine, a knock-out); buffs too if `all`.
func clear_debuffs(all: bool = false) -> void:
	for k in active.keys():
		if all or not is_buff(k):
			active.erase(k)


## Advances time. Returns damage over time to deal this frame (non-zero once a second).
func tick(delta: float) -> float:
	if active.is_empty():
		_tick = 0.0
		return 0.0
	var dmg := 0.0
	_tick += delta
	if _tick >= 1.0:
		_tick -= 1.0
		for k in active:
			for d in active[k].dps:
				dmg += d
	for k in active.keys():
		var e: Dictionary = active[k]
		var timers: Array = e.timers
		for i in range(timers.size() - 1, -1, -1):
			timers[i] -= delta
			if timers[i] <= 0.001:
				timers.remove_at(i)
				(e.dps as Array).remove_at(i)
		if timers.is_empty():
			active.erase(k)
	return dmg
