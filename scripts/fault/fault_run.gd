class_name FaultRun
extends RefCounted
## The rules of one Aether Fault (GDD 11, step 401), apart from the place it runs in: the clock, what a fall costs,
## the room meter, and what the key gains. FaultDungeon ticks it; the scene writes the result to the save.
## A Fault has no other end than its Warden's fall or walking out: past the clock it still pays, the key stays put.

enum State { WAITING, OPEN, WARDEN, DONE }

var tier := 1
var rooms := 6
## Who waits at its end, for the panel.
var warden := ""
## The weekly Fault it is (step 439), or none.
var week := FaultWeekly.NONE
## Set by `settle`: the week's first timed close, and a new best for the week.
var week_paid := false
var week_best := false
var state: State = State.WAITING
var elapsed := 0.0
## Seconds the falls have cost so far, and how many there were.
var penalty := 0.0
var falls := 0
var cleared := 0
var bonus := 0.0
## Tiers the key gained (0 past the clock), set by `finish`.
var gained := 0
## How far the key really moved (`settle`): a Fault below your key's tier may not reach past it.
var climbed := 0
## What `settle` paid besides the key (step 410): Faultglass and themed caches.
var tries := 0      # step 436: the chip attempts it paid
var glass := 0
var caches := 0
var cuts := 0


func _init(p_tier: int = 1, p_rooms: int = Tuning.FAULT_ROOMS) -> void:
	tier = p_tier
	rooms = p_rooms


func start() -> void:
	if state == State.WAITING:
		state = State.OPEN


func tick(delta: float) -> void:
	if state == State.OPEN or state == State.WARDEN:
		elapsed += delta


func used() -> float:
	return elapsed + penalty


func left() -> float:
	return maxf(Tuning.fault_time() - used(), 0.0)


## The meter, 0 to 1: an equal share per room cleared, plus what its Elites added.
func meter() -> float:
	return minf(float(cleared) / rooms + bonus, 1.0)


## A room is down, with this many Elites and Super Elites in it. True when that fills the meter.
func clear_room(elites: int = 0, supers: int = 0) -> bool:
	if state != State.OPEN:
		return false
	cleared += 1
	bonus += minf(elites * Tuning.FAULT_ELITE_METER + supers * Tuning.FAULT_SUPER_METER, Tuning.FAULT_BONUS_CAP)
	if meter() < 0.9999:
		return false
	state = State.WARDEN
	return true


## What the next fall takes off the clock: each costs more than the last.
func next_fall_cost() -> float:
	return Tuning.FAULT_FALL_COST * (falls + 1)


func fall() -> float:
	if state != State.OPEN and state != State.WARDEN:
		return 0.0
	var cost := next_fall_cost()
	falls += 1
	penalty += cost
	return cost


## The Warden is down. Returns the tiers the key gains.
func finish() -> int:
	if state != State.WARDEN:
		return gained
	state = State.DONE
	gained = tiers_for(left() / Tuning.fault_time())
	return gained


## Tiers for the share of the clock left: 0 with none, else 1 to 3.
static func tiers_for(share: float) -> int:
	if share <= 0.0:
		return 0
	var n := 1
	for at in Tuning.FAULT_TIER_SHARES:
		if share >= at:
			n += 1
	return n


func panel_text() -> String:
	var out := "%s  ·  Tier %d\n" % ["Aether Fault" if week == FaultWeekly.NONE else "Weekly Fault", tier]
	if state == State.DONE:
		out += "Closed in %s" % clock(used())
	elif left() > 0.0:
		out += "%s left" % clock(left())
	else:
		out += "Out of time"
	if state == State.WARDEN:
		out += "\n%s awake" % (warden if warden != "" else "Warden")
	else:
		out += "\nMeter %d%%" % roundi(meter() * 100.0)
		if warden != "" and state != State.DONE:
			out += "\nWarden: %s" % warden
	if state == State.OPEN or state == State.WARDEN:
		out += "\nNext fall: -%d s" % roundi(next_fall_cost())
	return out


static func clock(seconds: float) -> String:
	var s := ceili(seconds)
	@warning_ignore("integer_division")
	return "%02d:%02d" % [s / 60, s % 60]


# --- The key (PlayerProgress.fault_key) ---------------------------------------------------------------

## The highest tier this player's key opens: 0 while Overload is shut, then at least 1.
static func key_of(p: PlayerProgress) -> int:
	return maxi(p.fault_key, 1) if p.overload_open else 0


## A key of tier `n` from elsewhere (an Overload or Distorted clear): kept only if it beats yours. True if it does.
static func give_key(p: PlayerProgress, n: int) -> bool:
	if n <= key_of(p) or not p.overload_open:
		return false
	p.fault_key = n
	return true


## The key tier a Distorted clear is worth (Nightmare only, the mode Faults build on); 0 for none.
static func distorted_key(d: Distortion) -> int:
	if d.mode != OverloadLadder.BASE_MODE:
		return 0
	@warning_ignore("integer_division")
	return maxi(d.value() / Tuning.FAULT_KEY_DISTORT, 1)


## The key tier a colossus of the Lantern Deep is worth: its depth's own Overload level, as an Overload clear pays its own. 0 off Nightmare.
static func colossus_key(depth: int, mode: Enums.Mode) -> int:
	return DeepChart.overload(depth) if mode == OverloadLadder.BASE_MODE else 0


## Writes a finished run: the key climbs from the tier just closed, and the best tier (then the best time on it) is
## kept for runs inside the clock. Returns true on a new best.
func settle(p: PlayerProgress, rng: RandomNumberGenerator = null) -> bool:
	if state != State.DONE or gained <= 0:
		return false
	var from := key_of(p)
	p.fault_key = maxi(from, tier + gained)
	climbed = p.fault_key - from
	_pay_chase(p, rng)
	if tier > p.fault_best or (tier == p.fault_best and used() < p.fault_time):
		p.fault_best = tier
		p.fault_time = used()
		return true
	return false


## Step 410 (docs/PLAN-top-tier.md D3, D7): a timed Fault at the Aetherforge tier pays a Faultglass, every 10th a cache too.
## Step 418 (D4): at the Pure-cut tier maybe a Pure Cut, the first for certain. `rng` null = a fresh one.
func _pay_chase(p: PlayerProgress, rng: RandomNumberGenerator) -> void:
	if tries == 0:   # step 436: every tier pays its chip attempt
		tries = 1
		if week != FaultWeekly.NONE:
			week_best = FaultWeekly.beats(tier, used(), FaultWeekly.best(p, week))
			week_paid = FaultWeekly.record(p, week, tier, used())
			if week_paid:
				tries += Tuning.WEEKLY_TRIES
				p.seed_picks += 1
		ChipLevels.give(p, tier, tries)
	if tier < Tuning.AETHERFORGE_TIER or glass > 0:
		return
	glass = 1
	p.inventory.add_material(Aetherforge.GLASS, glass)
	p.fault_timed += 1
	if p.fault_timed % Tuning.FAULT_CACHE_EVERY == 0:
		caches = 1
		p.items_held[BuildTargets.CACHE_ITEM] = BuildTargets.caches(p) + caches
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	if rng.randf() < PureCut.chance(p, tier):
		cuts = 1
		p.fault_pure = true
		p.inventory.add_material(PureCut.CUT, cuts)


## " You gain 1 Faultglass and a themed cache: ..." ("" when it paid nothing).
func chase_text() -> String:
	var got: Array[String] = []
	if tries > 0:
		got.append("%d tier %d chip attempt%s" % [tries, tier, "" if tries == 1 else "s"])
	if week_paid:
		got.append("a Blightseed of your choice")
	if glass > 0:
		got.append("%d Faultglass" % glass)
	if cuts > 0:
		got.append("a PURE CUT")
	if caches > 0:
		got.append("a themed cache")
	var tail := " Open the cache at the Forge." if caches > 0 else (" The Forge can use it." if cuts > 0 else "")
	if week_paid:
		tail += " Choose the seed at the Blightwell."
	if got.is_empty():
		return ""
	var last: String = got.pop_back()
	return " You gain %s.%s" % [last if got.is_empty() else "%s and %s" % [", ".join(got), last], tail]


## Timed Faults still to go until the next themed cache.
static func to_next_cache(p: PlayerProgress) -> int:
	return Tuning.FAULT_CACHE_EVERY - p.fault_timed % Tuning.FAULT_CACHE_EVERY
