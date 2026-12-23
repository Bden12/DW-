class_name SiegeOffers
extends RefCounted
## Siege offers (GDD 19, docs/PLAN-siege-offers.md): on some waves the Wardheart offers up to three deals, each a boon with
## its own drawback. Take one or none; a deal holds until the siege ends. `GateSiege` owns one of these, tells it
## when a wave comes out (`on_wave`) and asks it for the numbers. The numbers themselves live in `Tuning`.

## How many deals an offer holds, and how many waves it stays open.
const CHOICES := 3
const OPEN_WAVES := 2
const ORDER: Array[StringName] = [&"overcharge", &"thrifty", &"rich_sap", &"mended", &"long_reach", &"slow_tide", &"second_prize", &"golden_lanes", &"lone_hunter"]
const NAMES := {&"overcharge": "Overcharge", &"thrifty": "Thrifty Roots", &"rich_sap": "Rich Sap", &"mended": "Mended Stone",
	&"long_reach": "Long Reach", &"slow_tide": "Slow Tide", &"second_prize": "Second Prize", &"golden_lanes": "Golden Lanes", &"lone_hunter": "Lone Hunter"}

var siege: GateSiege
## The deals on the table now (empty = no offer), and the wave that takes them away.
var options: Array[StringName] = []
var closes_at := 0
## Deals taken: id -> the first wave whose walkers feel the drawback (never those already out).
var held := {}
## Its own dice, so an offer never changes what the siege itself rolls.
var rng := RandomNumberGenerator.new()
var _sap_part := 0.0   # the share of a sap Rich Sap still owes


func _init(p_siege: GateSiege = null) -> void:
	siege = p_siege


func clear() -> void:
	options.clear()
	held.clear()
	closes_at = 0
	_sap_part = 0.0


func is_open() -> bool:
	return not options.is_empty()


func has(id: StringName) -> bool:
	return held.has(id)


## True when `id`'s drawback reaches the walkers of wave `n`.
func bites(id: StringName, n: int) -> bool:
	return held.has(id) and n >= int(held[id])


## An offer opens with every second wave, while it can stay open its full time before the last one is out.
static func opens_on(n: int, total: int) -> bool:
	return n >= 2 and n % 2 == 0 and n + OPEN_WAVES <= total


## Wave `n` comes out: an old offer closes, and a new one may open. True when one opened.
func on_wave(n: int, total: int) -> bool:
	if n >= closes_at:
		options.clear()
	if not opens_on(n, total):
		return false
	var pool: Array[StringName] = []
	for id in ORDER:
		if useful(id):
			pool.append(id)
	options.clear()
	while not pool.is_empty() and options.size() < CHOICES:
		options.append(pool.pop_at(rng.randi() % pool.size()))
	closes_at = n + OPEN_WAVES
	return is_open()


## Never a deal you hold, nor one that would give nothing now.
func useful(id: StringName) -> bool:
	if held.has(id):
		return false
	match id:
		&"long_reach":
			for i in siege.plinths.size():
				var w := siege.ward_at(i)
				if w != null and WardDef.attacks(w.id):
					return true
			return false
		&"overcharge", &"lone_hunter":   # one lifts ward damage, the other pays with it
			for i in siege.plinths.size():
				var w := siege.ward_at(i)
				if w != null and float(w.stats().get("dmg", 0.0)) > 0.0:
					return true
			return false
		&"thrifty":
			for i in siege.plinths.size():
				var w := siege.ward_at(i)
				if w == null or w.tier < 3:
					return true
			return false
		&"mended":
			return siege.heart_hp < GateSiege.HEART_MAX
	return true


## Takes a deal on the table; the offer is then gone. False if it isn't there.
func take(id: StringName) -> bool:
	if not options.has(id):
		return false
	options.clear()
	held[id] = siege.wave + 1
	if id == &"mended":
		siege.heart_hp = minf(siege.heart_hp + Tuning.OFFER_MEND, GateSiege.HEART_MAX)
	return true


# --- What the deals change ----------------------------------------------------------------------------------

func ward_power() -> float:
	return (Tuning.OFFER_WARD_POWER if has(&"overcharge") else 1.0) * (Tuning.OFFER_HUNTER_WARDS if has(&"lone_hunter") else 1.0)


func ward_range() -> float:
	return Tuning.OFFER_WARD_RANGE if has(&"long_reach") else 1.0


func choke_time(seconds: float) -> float:
	return seconds * (Tuning.OFFER_CHOKE if has(&"long_reach") else 1.0)


## Seconds each wave comes later.
func wave_delay() -> float:
	return Tuning.OFFER_WAVE_DELAY if has(&"slow_tide") else 0.0


func heart_hp() -> float:
	return Tuning.OFFER_HEART_HP if has(&"slow_tide") else 1.0


## True for the one wave that carries Second Prize's own sap-swollen walker.
func prize_wave(n: int) -> bool:
	return has(&"second_prize") and n == int(held[&"second_prize"])


func prize_leak(n: int) -> float:
	return Tuning.OFFER_PRIZE_LEAK if bites(&"second_prize", n) else 1.0


## Your damage to the siege's walkers x (`Enemy.hunted`).
func hunter() -> float:
	return Tuning.OFFER_HUNTER if has(&"lone_hunter") else 1.0


## Wave `n`'s walker speed on top of its kind's own: the mode's, then Overcharge's, never past the cap.
func walker_speed(n: int) -> float:
	var base := GateSiege.walker_speed_mult(siege.mode)
	if not bites(&"overcharge", n):
		return base
	return _overcharged(base)


func _overcharged(base: float) -> float:
	return maxf(base, minf(base * Tuning.OFFER_WALKER_SPEED, Tuning.OFFER_WALKER_SPEED_CAP))


func ward_cost(tier_next: int) -> int:
	var c := WardDef.cost_to(tier_next)
	return roundi(c * Tuning.OFFER_WARD_COST) if has(&"thrifty") else c


func sell_value(tier: int) -> int:
	return 0 if has(&"thrifty") else WardDef.sell_value(tier)


## What `n` sap from a walker is worth; the odd halves are kept and paid with a later one.
func sap(n: int) -> int:
	if not has(&"rich_sap"):
		return n
	var full := n * Tuning.OFFER_SAP + _sap_part
	var whole := floori(full + 0.001)
	_sap_part = maxf(full - whole, 0.0)
	return whole


func extra_walkers(n: int) -> int:
	return Tuning.OFFER_EXTRA_WALKERS if bites(&"rich_sap", n) else 0


func extra_elites(n: int) -> float:
	return Tuning.OFFER_ELITE if bites(&"mended", n) else 0.0


# --- Words --------------------------------------------------------------------------------------------------

static func deal_name(id: StringName) -> String:
	return String(NAMES[id])


## With no siege (the Compendium) they read as on Normal, the Wardheart badly hurt.
func boon_text(id: StringName) -> String:
	match id:
		&"overcharge":
			return "Your wards hit %d%% harder." % roundi((Tuning.OFFER_WARD_POWER - 1.0) * 100.0)
		&"thrifty":
			return "Building and growing wards costs %d%% less sap." % roundi((1.0 - Tuning.OFFER_WARD_COST) * 100.0)
		&"rich_sap":
			return "Walkers drop %d%% more sap." % roundi((Tuning.OFFER_SAP - 1.0) * 100.0)
		&"mended":
			return "The Wardheart regains %d%% now." % roundi(minf(Tuning.OFFER_MEND, GateSiege.HEART_MAX - (siege.heart_hp if siege else 0.0)))
		&"long_reach":
			return "Your wards reach %d%% further." % roundi((Tuning.OFFER_WARD_RANGE - 1.0) * 100.0)
		&"slow_tide":
			return "Each wave comes %d seconds later." % roundi(Tuning.OFFER_WAVE_DELAY)
		&"second_prize":
			return "One more sap-swollen walker comes with the next wave: +%d sap and a richer cache if you slay it." % Tuning.SIEGE_BOUNTY_SAP
		&"golden_lanes":
			return "Win, and every lane's cache is the richer kind, leaks or not."
		&"lone_hunter":
			return "Your own hits do %d%% more to walkers." % roundi((Tuning.OFFER_HUNTER - 1.0) * 100.0)
	return ""


func price_text(id: StringName) -> String:
	match id:
		&"overcharge":
			var base := GateSiege.walker_speed_mult(siege.mode) if siege else 1.0
			return "From the next wave, walkers move %d%% faster." % roundi((_overcharged(base) / base - 1.0) * 100.0)
		&"thrifty":
			return "Letting a ward go gives no sap back."
		&"rich_sap":
			return "From the next wave, the biggest group has %d more walkers." % Tuning.OFFER_EXTRA_WALKERS
		&"mended":
			return "From the next wave, %d%% more of the walkers are Elite." % roundi(Tuning.OFFER_ELITE * 100.0)
		&"long_reach":
			return "A choked ward stays choked %d%% longer." % roundi((Tuning.OFFER_CHOKE - 1.0) * 100.0)
		&"slow_tide":
			return "The final heart has %d%% more health." % roundi((Tuning.OFFER_HEART_HP - 1.0) * 100.0)
		&"second_prize":
			return "From the next wave, a sap-swollen walker that leaks hurts the Wardheart %s." % (
				"twice as much" if Tuning.OFFER_PRIZE_LEAK == 2.0 else "%d%% more" % roundi((Tuning.OFFER_PRIZE_LEAK - 1.0) * 100.0))
		&"golden_lanes":
			return "From the next wave, every walker carries a shield that halves damage until it breaks."
		&"lone_hunter":
			return "Your wards hit %d%% weaker." % roundi((1.0 - Tuning.OFFER_HUNTER_WARDS) * 100.0)
	return ""


## The siege bar's line: the open offer, then the deals you hold. "" when there is nothing to say.
func status_text() -> String:
	var parts: Array[String] = []
	if is_open():
		parts.append("OFFER AT THE WARDHEART UNTIL WAVE %d" % closes_at)
	if not held.is_empty():
		var names: Array[String] = []
		for id in held:
			names.append(deal_name(id).to_upper())
		parts.append(("DEAL: " if names.size() == 1 else "DEALS: ") + ", ".join(names))
	return "  ·  ".join(parts)
