class_name FaultWeekly
extends RefCounted
## Step 439 (PLAN-faults-2 C6): the weekly Fault. One a week, the same for everyone: rooms, waves, Elites, affinities,
## Warden and twist all come from the week's number, whatever you have cleared. Tiers share the dice, not the odds: a higher one
## turns more of the same enemies into Rares and Elites. The week turns over Monday 00:00 UTC.
## `PlayerProgress.fault_weeks` keeps your best timed close of each of the last KEEP weeks (week -> record).

## Raise it when a change to rooms, waves or Wardens gives an old week another Fault: codes only compare within one.
const RULES := 2   # 2: the four Knellborn joined the Wardens (step 452)
const KEEP := 10
const WEEK := 604800
const FIRST_MONDAY := 345600   # Unix time 0 was a Thursday
const NONE := -1

## Tests and tools: the week it is (NONE = the clock's).
static var forced_week := NONE


## Weeks since the first Monday of 1970, UTC.
static func week_at(unix: float) -> int:
	return floori((unix - FIRST_MONDAY) / WEEK)


static func now() -> int:
	return forced_week if forced_week != NONE else week_at(Time.get_unix_time_from_system())


static func seconds_left(unix: float) -> float:
	return FIRST_MONDAY + (week_at(unix) + 1) * WEEK - unix


## "3 days 4 h", "5 h" or "under an hour".
static func left_text(unix: float) -> String:
	var h := floori(seconds_left(unix) / 3600.0)
	@warning_ignore("integer_division")
	var d := h / 24
	if d > 0:
		return "%d day%s %d h" % [d, "" if d == 1 else "s", h % 24]
	return "%d h" % h if h > 0 else "under an hour"


## The calendar's name for it: "2026-W52" (ISO: a week belongs to the year its Thursday is in).
static func label(week: int) -> String:
	var thursday := FIRST_MONDAY + week * WEEK + 3 * 86400
	var year: int = Time.get_datetime_dict_from_unix_time(thursday).year
	var new_year := int(Time.get_unix_time_from_datetime_string("%04d-01-01T00:00:00" % year))
	@warning_ignore("integer_division")
	return "%d-W%02d" % [year, (thursday - new_year) / WEEK + 1]


## What the whole Fault is drawn from; never 0.
static func seed_of(week: int) -> int:
	# The game's old name, on purpose (step 537): another word would redraw every week, and records are kept by week.
	return maxi(("shardfall weekly %d %d" % [RULES, week]).hash(), 1)


static func sources() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(FaultRooms.DATA.keys())
	return out


## The week's plan (FaultMap.make): what the page tells you before you go in.
static func plan(week: int) -> Dictionary:
	return FaultMap.make(seed_of(week), sources(), Tuning.FAULT_ROOMS, FaultWardens.all())


static func best(p: PlayerProgress, week: int) -> Dictionary:
	return p.fault_weeks.get(week, {})


## A higher tier wins, then the shorter time.
static func beats(tier: int, time: float, old: Dictionary) -> bool:
	return old.is_empty() or tier > int(old.tier) or (tier == int(old.tier) and time < float(old.time))


## Writes a weekly run closed inside the clock. True when it is the week's first, which is the one that pays.
static func record(p: PlayerProgress, week: int, tier: int, time: float) -> bool:
	var old := best(p, week)
	if beats(tier, time, old) or int(old.get("rules", 1)) != RULES:   # another Fault then: not one to compare with
		p.fault_weeks[week] = {"rules": RULES, "tier": tier, "time": time, "level": p.level, "form": String(p.form_id),
			"family": p.equipment.weapon.weapon.family if p.equipment.weapon != null else ""}
	var weeks := p.fault_weeks.keys()
	weeks.sort()
	while weeks.size() > KEEP:
		p.fault_weeks.erase(weeks.pop_front())
	return old.is_empty()


## Spends a weekly seed choice on `type`. A Prism can't be chosen.
static func pick_seed(p: PlayerProgress, type: StringName) -> bool:
	if p.seed_picks <= 0 or type == BlightSeeds.PRISM or not type in BlightSeeds.open_types():
		return false
	p.seed_picks -= 1
	BlightSeeds.add(p, type)
	return true
