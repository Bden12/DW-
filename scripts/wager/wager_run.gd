class_name WagerRun
extends RefCounted
## One run of The Long Wager (GDD 23): the rules without any nodes. Clear a wave and its pay joins the
## pot; at the break take one of three modifiers and push on with the whole pot at risk, or cash out.
## Falling mid-wave loses it all. Falling or quitting during a break counts as cashing out.

enum State { READY, FIGHT, BREAK, OVER }

var mode: int = Enums.Mode.NORMAL
var state: State = State.READY
var wave := 0              # the wave being fought, or just cleared
var pot := 0
var stakes := 0.0          # the sum of every rank's stake
var ranks := {}            # modifier id -> rank (in the order taken)
var offers: Array[StringName] = []
var last_pay := 0
var cleared := 0           # waves cleared in this run
var rng := RandomNumberGenerator.new()


func _init(p_mode: int = Enums.Mode.NORMAL, seed_value: int = 0) -> void:
	mode = p_mode
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()


## The first wave: nothing in the pot and no modifier.
func start() -> void:
	if state == State.READY:
		wave = 1
		state = State.FIGHT


## What clearing wave `n` pays with `p_stakes` carried.
static func pay(n: int, p_stakes: float, p_mode: int) -> int:
	return roundi(Tuning.WAGER_PAY * n * (1.0 + p_stakes) * float(Tuning.WAGER_MODE_PAY[p_mode]))


## What the wave after this break pays if you take `id`.
func next_pay(id: StringName) -> int:
	return pay(wave + 1, stakes + WagerMods.stake(id), mode)


func clear_wave() -> int:
	if state != State.FIGHT:
		return 0
	last_pay = pay(wave, stakes, mode)
	pot += last_pay
	cleared += 1
	state = State.BREAK
	roll_offers()
	return last_pay


## One mild, one medium and one nasty, from different families where they can be. New modifiers until
## WAGER_SLOTS are carried; a size with none left (and every size once full) ranks up one you have.
func roll_offers() -> void:
	offers.clear()
	var families := {}
	for size in WagerMods.SIZE_NAMES.size():
		var pick := _pick(size, families)
		if pick != &"":
			offers.append(pick)
			families[WagerMods.family_of(pick)] = true


func _pick(size: int, families: Dictionary) -> StringName:
	var fresh: Array[StringName] = []
	var owned: Array[StringName] = []
	for id in WagerMods.ids():
		if WagerMods.size_of(id) != size:
			continue
		if ranks.has(id):
			owned.append(id)
		elif ranks.size() < Tuning.WAGER_SLOTS and not (WagerMods.family_of(id) == "hunter" and hunters() >= Tuning.WAGER_MAX_HUNTERS):
			fresh.append(id)
	for pool: Array[StringName] in [fresh, owned]:
		var apart := pool.filter(func(id): return not families.has(WagerMods.family_of(id)))
		if not apart.is_empty():
			return apart[rng.randi_range(0, apart.size() - 1)]
	var any := fresh + owned
	return any[rng.randi_range(0, any.size() - 1)] if not any.is_empty() else &""


func hunters() -> int:
	return ranks.keys().filter(func(id): return WagerMods.family_of(id) == "hunter").size()


func rank(id: StringName) -> int:
	return int(ranks.get(id, 0))


## Take an offer and push on: the next wave begins with the whole pot at risk.
func push(id: StringName) -> bool:
	if state != State.BREAK or not id in offers:
		return false
	ranks[id] = rank(id) + 1
	stakes += WagerMods.stake(id)
	offers.clear()
	wave += 1
	state = State.FIGHT
	return true


## Ends the run at a break. Returns what it pays (0 when there is no break to leave at).
func cash_out() -> int:
	if state != State.BREAK:
		return 0
	state = State.OVER
	return pot


## You fell. Mid-wave the pot is gone; at a break (a last bolt still in the air) it is paid.
func fall() -> int:
	if state == State.BREAK:
		return cash_out()
	state = State.OVER
	return 0


## A thief takes a share of the pot; give_back returns it.
func steal(share: float) -> int:
	var amount := mini(ceili(pot * share), pot)
	pot -= amount
	return amount


func give_back(amount: int) -> void:
	pot += maxi(amount, 0)


## What the save holds: the pot while it is safe (a break), nothing while it is at risk.
func pending() -> Dictionary:
	return {"pot": pot, "wave": wave, "mode": mode} if state == State.BREAK and pot > 0 else {}


## 12345 -> "12,345".
static func marks(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return ("-" if n < 0 else "") + s + out


# --- How hard wave n is -----------------------------------------------------------------------

static func hp_mult(n: int) -> float:
	return pow(Tuning.OVERLOAD_HP_BASE, n / Tuning.WAGER_WAVES_PER_LEVEL)


static func dmg_mult(n: int) -> float:
	return pow(Tuning.OVERLOAD_DMG_BASE, n / Tuning.WAGER_WAVES_PER_LEVEL)


## Enemy level: yours plus the mode's lead.
static func enemy_level(player_level: int, p_mode: int) -> int:
	return maxi(player_level, 1) + int(Tuning.MODE_LEVEL_LEAD[p_mode])
