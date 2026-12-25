class_name ChallengeRecords
## The record book of Challenge Runs (step 545, GDD 24): one file beside the saves, so a run that ended, a new story or an
## erased save never takes a time with it. One row per ChallengeRun.key():
##   {"tries", "done", "best": {time, real, splits: {id: time}, knockouts, sittings, level, form, weapon, day}, "gold": {segment: s},
##    "furthest": splits passed on the best try, "burden", and what the key says: "finish", "strict", "rules"}

const PATH := "user://challenge_records.json"
const VERSION := 1

## (Not called `path`, nor `forget` `reload`: a script has its own of both, and those win from outside.)
static var file := PATH
static var _book := {}
static var _read_from := ""


static func book() -> Dictionary:
	if _read_from != file:
		_read_from = file
		_book = _load()
	return _book


## Forgets what is in memory (tests; and after `file` is pointed elsewhere and back).
static func forget() -> void:
	_read_from = ""


static func row(key: String) -> Dictionary:
	return book().get(key, {})


static func best(key: String) -> Dictionary:
	return row(key).get("best", {})


static func best_time(key: String) -> float:
	return float(best(key).get("time", INF))


## Runs finished in all, counting those whose burden is at least `at_least`.
static func finished(at_least := 0) -> int:
	var n := 0
	for k in book():
		if int(_book[k].get("burden", 0)) >= at_least:
			n += int(_book[k].get("done", 0))
	return n


## A segment is named by both its ends, so a gold is only ever compared with the same stretch.
static func segments(splits: Array) -> Dictionary:
	var out := {}
	var from := "start"
	var t := 0.0
	for s in splits:
		out["%s>%s" % [from, s.id]] = float(s.time) - t
		from = String(s.id)
		t = float(s.time)
	return out


## The best run there could have been: every best segment in a row (INF until each has been run).
static func sum_of_best(run: ChallengeRun) -> float:
	var gold: Dictionary = row(run.key()).get("gold", {})
	var sum := 0.0
	for k in segments(ChallengeRules.splits(run.finish).map(func(s): return {"id": s.id, "time": 0.0})):
		if not gold.has(k):
			return INF
		sum += float(gold[k])
	return sum


static func _open(run: ChallengeRun) -> Dictionary:
	var k := run.key()
	if not book().has(k):
		_book[k] = {"tries": 0, "done": 0, "best": {}, "gold": {}, "furthest": 0, "burden": run.burden(),
			"finish": String(run.finish), "strict": run.strict, "rules": ChallengeRules.clean(run.rules)}
	return _book[k]


static func begin(run: ChallengeRun) -> void:
	_open(run).tries += 1
	save()


## A split passed. True if this stretch was never run faster (LiveSplit's gold); the first time ever isn't a record.
static func gold(run: ChallengeRun) -> bool:
	var r := _open(run)
	var segs := segments(run.splits)
	if segs.is_empty():
		return false
	var k: String = segs.keys()[-1]
	var had: float = r.gold.get(k, INF)
	if segs[k] <= 0.0 or segs[k] >= had:
		return false
	r.gold[k] = segs[k]
	save()
	return is_finite(had)


## The run is won. Returns {"new_best", "previous": the old best row ({} for a first finish)}.
static func finish(run: ChallengeRun, p: PlayerProgress) -> Dictionary:
	var r := _open(run)
	var old: Dictionary = r.best
	r.done += 1
	r.furthest = run.splits.size()
	var won := old.is_empty() or run.time < float(old.time)
	if won:
		var times := {}
		for s in run.splits:
			times[String(s.id)] = s.time
		r.best = {"time": run.time, "real": run.real, "splits": times, "knockouts": run.knockouts, "sittings": run.sittings,
			"level": p.level, "form": String(p.form_id), "weapon": p.equipment.weapon.weapon.family if p.equipment.weapon else "",
			"day": Time.get_date_string_from_system()}
	save()
	return {"new_best": won, "previous": old}


## The run is lost or given up.
static func fall(run: ChallengeRun) -> void:
	var r := _open(run)
	r.furthest = maxi(int(r.furthest), run.splits.size())
	save()


# --- The file ----------------------------------------------------------------------------------------

static func save() -> bool:
	var text := JSON.stringify({"version": VERSION, "runs": book()}, "\t")
	if not SaveService._write_checked(file + SaveService.TMP, text):
		SaveService._remove(file + SaveService.TMP)
		return false
	return SaveService._move(file + SaveService.TMP, file)


static func _load() -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var d: Variant = SaveService._read(file)
	if not d is Dictionary or not d.get("runs") is Dictionary:
		SaveService.set_aside(file)   # kept beside it as .broken, never written over
		return {}
	var out := {}
	for k in d.runs:
		var r: Variant = d.runs[k]
		if not r is Dictionary or not ChallengeRules.FINISH.has(StringName(str(r.get("finish", "")))):
			continue
		var b: Variant = r.get("best", {})
		var g: Variant = r.get("gold", {})
		out[k] = {"tries": int(r.get("tries", 0)), "done": int(r.get("done", 0)), "burden": int(r.get("burden", 0)), "furthest": int(r.get("furthest", 0)),
			"finish": str(r.finish), "strict": bool(r.get("strict", false)), "rules": ChallengeRules.clean(r.get("rules", {})),
			"best": b if b is Dictionary and float(b.get("time", -1.0)) >= 0.0 and b.get("splits") is Dictionary else {}, "gold": g if g is Dictionary else {}}
	return out
