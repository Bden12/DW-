class_name ChallengeRun
extends RefCounted
## One Challenge Run (step 545, GDD 24): its rules, its finish line and its clock. It hangs on the creature playing it
## (PlayerProgress.challenge, null in the story) and is saved with it, in a save of its own: the story save is never opened.
## The rest of the game asks it small questions ("may this be worn?") at the one place each thing goes through.
## ChallengeDirector runs it in the world, ChallengeRecords keeps the results.

enum State { RUNNING, DONE, OVER }

const SAVE := "user://challenge_run.json"
const EMBER_FULL := 120.0        # s of flame
const EMBER_WAKE := 60.0         # s at least after a knock-out
## Seconds a kill feeds the ember, by Enums.Variant, and what a whole mini-boss or boss is worth (paid by the blow).
const EMBER_KILL := [6.0, 10.0, 18.0, 30.0]
const EMBER_BOSS := {"mini_boss": 120.0, "boss": 300.0}
const EMBER_CALM := 0.5          # how fast it burns with nothing near
const FICKLE_EVERY := 60.0
const GLASS := 2.0

## The run being played right now, or null: for the few places that have no creature to ask (Combatant, VariantRoller).
static var current: ChallengeRun
## Set by the title screen (or a restart) for the next TestArena: play the run's save, and, when `launch` is set, begin that run fresh.
static var entering := false
static var launch: ChallengeRun

var preset: StringName = ChallengeRules.CUSTOM
var rules := {}                   # rule id -> rank, as ChallengeRules.clean
var finish: StringName = &"spire"
var strict := false               # the clock runs in menus and while paused
var state := State.RUNNING
var started := false              # the clock waits for your first move
var time := 0.0                   # the run's own time: what counts
var real := 0.0                   # everything, loading and pauses too
var splits: Array = []            # {"id", "time"} in the order passed
var knockouts := 0
var sittings := 1
var ember := EMBER_FULL
var fickle := FICKLE_EVERY        # s until the weapon turns
var turning: GearItem             # the weapon being put in your hand by the run itself


static func make(p_preset: StringName, p_finish: StringName = &"spire", p_rules: Variant = null) -> ChallengeRun:
	var r := ChallengeRun.new()
	var from := ChallengeRules.preset(p_preset)
	r.preset = from.id
	r.finish = p_finish if ChallengeRules.FINISH.has(p_finish) else &"spire"
	r.rules = ChallengeRules.clean(from.rules if p_rules == null else p_rules)
	r.strict = from.get("strict", false)
	return r


## The same challenge from the start.
func again() -> ChallengeRun:
	var r := ChallengeRun.make(preset, finish, rules)
	r.strict = strict
	return r


func has(id: StringName) -> bool:
	return rules.has(id)


func rank(id: StringName) -> int:
	return int(rules.get(id, 0))


func burden() -> int:
	return ChallengeRules.burden(rules)


func title() -> String:
	return ChallengeRules.preset(preset).name


## Runs with the same key race each other: the finish line, the rules and which clock.
func key() -> String:
	var parts: Array = [String(finish)]
	for id in ChallengeRules.clean(rules):
		parts.append("%s%d" % [id, rules[id]])
	if strict:
		parts.append("strict")
	return "/".join(parts)


## The rules in a few words each.
func lines() -> Array:
	return rules.keys().map(func(id): return ChallengeRules.line(id, rules[id]))


# --- What a run allows ("" = yes) ---------------------------------------------------------------

func weapon_blocker(g: GearItem, worn: GearItem) -> String:
	if has(&"tier") and g.weapon.grade > top_grade():
		return "is above this run's tier (%s)" % ChallengeRules.rank_name(&"tier", rank(&"tier"))
	if has(&"sworn") and int(g.weapon.type) != rank(&"sworn") - 1:
		return "isn't your sworn arm (%s)" % ChallengeRules.rank_name(&"sworn", rank(&"sworn"))
	if has(&"fickle") and worn != null and g != worn and g != turning:
		return "won't stay in your hand in this run"
	return ""


## The best weapon grade the run lets you hold.
func top_grade() -> Enums.Grade:
	return [Enums.Grade.OMEGA, Enums.Grade.GAMMA, Enums.Grade.BETA, Enums.Grade.ALPHA][rank(&"tier")]


func armor_blocker() -> String:
	return "can't be worn in this run (no armor)" if has(&"bare") else ""


func shop_blocker() -> String:
	return "Nothing can be bought in this run" if has(&"found") else ""


func tree_blocker() -> String:
	return "the trees are closed in this run" if has(&"untaught") else ""


func evolve_blocker() -> String:
	return "You stay small in this run." if has(&"small") else ""


# --- For places without a creature to ask ---------------------------------------------------------

static func damage_mult() -> float:
	return GLASS if current != null and current.has(&"glass") else 1.0


static func raised(v: Enums.Variant) -> Enums.Variant:
	return mini(v + 1, Enums.Variant.SUPER_ELITE) as Enums.Variant if current != null and current.has(&"ranks") else v


static func mends() -> bool:
	return current == null or not current.has(&"dry")


# --- The creature ----------------------------------------------------------------------------------

## Ties the run to a creature (a fresh one, or one read back from the run's save).
func bind(p: PlayerProgress) -> void:
	p.challenge = self
	p.tech.shared = has(&"fickle")


## What a fresh creature sets out with, on top of SliceContent.starter_kit.
func outfit(p: PlayerProgress) -> void:
	bind(p)
	var inv := p.inventory
	if has(&"sworn"):
		for g in inv.weapons():
			inv.remove_gear(g)
		for fam in SliceContent.FAMILIES:
			var w := SliceContent.weapon(fam)
			if int(w.type) == rank(&"sworn") - 1:
				inv.add_gear(GearItem.of_weapon(w, Enums.Rarity.COMMON, 1))
		p.equipment.weapon = null
		p.equipment.equip(inv.weapons()[0], p)
	if has(&"fickle"):
		for g in inv.weapons():
			if g != p.equipment.weapon:
				inv.remove_gear(g)
	if has(&"dry"):
		for id in inv.disk_counts.keys():
			if (inv.disk_defs[id] as DiskDef).kind == DiskDef.Kind.HP:
				inv.disk_counts.erase(id)
				inv.quick_slots[inv.quick_slots.find(id)] = &""
	if not has(&"bare"):
		Opening.grant_armor(p)


## The weapon the hand turns into: another family (the sworn type's, if sworn), at the best grade your best tech can lift.
func next_weapon(p: PlayerProgress, rng: RandomNumberGenerator) -> GearItem:
	var worn := p.equipment.weapon
	var pool := SliceContent.FAMILIES.filter(func(f):
		if worn != null and f == worn.weapon.family:
			return false
		return not has(&"sworn") or int(SliceContent.weapon(f).type) == rank(&"sworn") - 1)
	if pool.is_empty():
		return null
	var grade := Enums.Grade.ALPHA
	for g in range(int(top_grade()) + 1):
		if p.tech.best_tech() >= Tuning.GRADE_TECH_REQ[g]:
			grade = g as Enums.Grade
	var rarity := clampi(rng.randi_range(0, 1) + floori(int(grade) / 2.0), 0, Enums.Rarity.LEGENDARY) as Enums.Rarity
	return GearItem.of_weapon(SliceContent.weapon(pool[rng.randi() % pool.size()], grade), rarity, 1)


# --- The ember --------------------------------------------------------------------------------------

func feed(seconds: float) -> void:
	ember = clampf(ember + seconds, 0.0, EMBER_FULL)


# --- The clock -------------------------------------------------------------------------------------

## `loading`: a cover is up while the next place is built. `stopped`: a menu or a pause has the world.
func tick(delta: float, loading: bool, stopped: bool) -> void:
	if state != State.RUNNING or not started:
		return
	real += delta
	if not loading and (strict or not stopped):
		time += delta


## Marks every split passed since the last look. Returns the new ones, with their times.
func mark(p: PlayerProgress) -> Array:
	var out: Array = []
	if state != State.RUNNING:
		return out
	for s in ChallengeRules.splits(finish).slice(splits.size()):
		if not ChallengeRules.passed(s, p):
			break   # in order: a later one waits for the one before it
		out.append({"id": s.id, "time": time})
		splits.append(out[-1])
	return out


func at_finish() -> bool:
	return splits.size() >= ChallengeRules.splits(finish).size()


## The split you are on the way to, {} at the end.
func next_split() -> Dictionary:
	var all := ChallengeRules.splits(finish)
	return all[splits.size()] if splits.size() < all.size() else {}


## "4:07.3", "1:02:07.3": hours only when there are some.
static func clock(seconds: float) -> String:
	if not is_finite(seconds):
		return "--:--.-"
	var tenths := floori(maxf(seconds, 0.0) * 10.0 + 0.0001)
	@warning_ignore("integer_division")
	var s := tenths / 10
	@warning_ignore("integer_division")
	var m := s / 60
	@warning_ignore("integer_division")
	var h := m / 60
	if h > 0:
		return "%d:%02d:%02d.%d" % [h, m % 60, s % 60, tenths % 10]
	return "%d:%02d.%d" % [m, s % 60, tenths % 10]


## "−0:08.2" ahead, "+0:03.0" behind: the sign says it, the colour only helps.
static func delta(seconds: float) -> String:
	return ("−" if seconds < 0.0 else "+") + clock(absf(seconds))


# --- Saving ---------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var worn := {}
	for id in rules:
		worn[String(id)] = rules[id]
	return {"preset": String(preset), "finish": String(finish), "strict": strict, "state": state, "started": started,
		"rules": worn,
		"time": time, "real": real, "knockouts": knockouts, "sittings": sittings, "ember": ember, "fickle": fickle,
		"splits": splits.map(func(s): return {"id": String(s.id), "time": s.time})}


static func from_dict(d: Variant) -> ChallengeRun:
	if not d is Dictionary or d.is_empty():
		return null
	var r := ChallengeRun.make(StringName(str(d.get("preset", ""))), StringName(str(d.get("finish", ""))), d.get("rules", {}))
	r.strict = bool(d.get("strict", false))
	r.state = clampi(int(d.get("state", 0)), 0, 2) as State
	r.started = bool(d.get("started", false))
	r.time = maxf(float(d.get("time", 0.0)), 0.0)
	r.real = maxf(float(d.get("real", 0.0)), r.time)
	r.knockouts = maxi(int(d.get("knockouts", 0)), 0)
	r.sittings = maxi(int(d.get("sittings", 1)), 1)
	r.ember = clampf(float(d.get("ember", EMBER_FULL)), 0.0, EMBER_FULL)
	r.fickle = clampf(float(d.get("fickle", FICKLE_EVERY)), 0.0, FICKLE_EVERY)
	var all := ChallengeRules.splits(r.finish)
	var got: Variant = d.get("splits", [])
	if got is Array:
		for i in mini(got.size(), all.size()):
			if not got[i] is Dictionary or StringName(str(got[i].get("id", ""))) != all[i].id:
				break
			r.splits.append({"id": all[i].id, "time": maxf(float(got[i].get("time", 0.0)), 0.0)})
	return r
