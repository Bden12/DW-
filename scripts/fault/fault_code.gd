class_name FaultCode
extends RefCounted
## Step 447 (PLAN-faults-2 C7): a weekly run as one short line to share: SF1-2026W52-T8-0912-PYR-LONG-L87-MK: rules
## version, week, tier, time, form, weapon family, level (left out at the cap) and two check characters. The check catches
## typos, not cheats: there is no server.

const CHECK := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"   # no I, O, 0 or 1
const PRIME := 1021   # more than any one wrong character or swap can add up to


## `r`: a record of FaultWeekly (`PlayerProgress.fault_weeks[week]`).
static func of(week: int, r: Dictionary) -> String:
	var clock := FaultRun.clock(float(r.time)).replace(":", "")
	var out := "SF%d-%s-T%d-%s-%s-%s" % [int(r.get("rules", 1)), FaultWeekly.label(week).replace("-", ""), int(r.tier), clock,
		tag(str(r.get("form", "")), 3), tag(str(r.get("family", "")), 4)]
	if int(r.get("level", Tuning.LEVEL_CAP)) < Tuning.LEVEL_CAP:
		out += "-L%d" % int(r.level)
	return "%s-%s" % [out, check(out)]


## The first `n` letters of a name in capitals ("Double-Head Axe" -> "DOUB"); "NONE" for no name.
static func tag(name: String, n: int) -> String:
	var out := ""
	for c in name.to_upper():
		if c >= "A" and c <= "Z" and out.length() < n:
			out += c
	return out if out != "" else "NONE".left(n)


static func check(body: String) -> String:
	var sum := 7
	for i in body.length():
		sum = (sum + (i + 1) * body.unicode_at(i)) % PRIME
	@warning_ignore("integer_division")
	return CHECK[sum / 32] + CHECK[sum % 32]


## Reads a code back: {rules, week, tier, time (whole seconds), form, family, level}, the names as full ones where known,
## or {error} saying what is wrong with it.
static func read(text: String) -> Dictionary:
	var code := text.strip_edges().to_upper()
	if code.length() > 60 or not code.begins_with("SF"):
		return {"error": "That is not a run code. One looks like SF1-2026W52-T8-0912-PYR-LONG-PM."}
	var cut := code.rfind("-")
	if cut < 0 or check(code.left(cut)) != code.substr(cut + 1):
		return {"error": "The code's check letters don't match: a character is wrong or missing."}
	var re := RegEx.create_from_string("^SF(\\d{1,3})-(\\d{4})W(\\d{2})-T(\\d{1,4})-(\\d{2})(\\d{2})-([A-Z]{1,3})-([A-Z]{1,4})(?:-L(\\d{1,2}))?$")
	var m := re.search(code.left(cut))
	if m == null:
		return {"error": "The code is not whole."}
	var week := week_of(int(m.get_string(2)), int(m.get_string(3)))
	if week == FaultWeekly.NONE:
		return {"error": "The code names a week that doesn't exist."}
	return {"rules": int(m.get_string(1)), "week": week, "tier": int(m.get_string(4)),
		"time": int(m.get_string(5)) * 60 + int(m.get_string(6)), "form": _form(m.get_string(7)), "family": _family(m.get_string(8)),
		"level": int(m.get_string(9)) if m.get_string(9) != "" else Tuning.LEVEL_CAP}


## The week the calendar calls `year`-W`number`, or NONE.
static func week_of(year: int, number: int) -> int:
	var fourth := Time.get_unix_time_from_datetime_string("%04d-01-04T00:00:00" % year)   # always in week 1
	var week := FaultWeekly.week_at(fourth) + number - 1
	return week if number > 0 and FaultWeekly.label(week) == "%d-W%02d" % [year, number] else FaultWeekly.NONE


static func _form(short: String) -> String:
	for id in [&"cindrel", &"pyrefang", &"magmaul", &"flarelock", &"ashveil"]:
		if tag(id, 3) == short:
			return SliceContent.form(id).display_name
	return short


static func _family(short: String) -> String:
	for f in SliceContent.known_families():
		if tag(f, 4) == short:
			return f
	return "No weapon" if short == "NONE" else short


## How a friend's run (`theirs`, from `read`) stands against yours that week (`mine`, {} for none).
static func verdict(theirs: Dictionary, mine: Dictionary) -> String:
	if mine.is_empty():
		return "You have no timed close of that week's Fault."
	if int(mine.get("rules", 1)) != int(theirs.rules):
		return "The two runs were made in different versions of the game, so their Faults were not the same."
	var time := ceili(float(mine.time))   # as the code writes it
	var out := "A dead heat."
	if theirs.tier != int(mine.tier):
		out = "%s by %d tier%s." % ["Theirs is ahead" if theirs.tier > int(mine.tier) else "Yours is ahead", absi(theirs.tier - int(mine.tier)),
			"" if absi(theirs.tier - int(mine.tier)) == 1 else "s"]
	elif theirs.time != time:
		out = "The same tier, and %s by %d s." % ["theirs is faster" if theirs.time < time else "yours is faster", absi(theirs.time - time)]
	if int(theirs.level) != int(mine.get("level", Tuning.LEVEL_CAP)):
		out += " Enemies follow your level, so a level %d and a level %d run are not quite the same fight." % [theirs.level, int(mine.level)]
	return out


## True when it reached the system's clipboard (some systems have none).
static func copy(code: String) -> bool:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return false
	DisplayServer.clipboard_set(code)
	return true


static func pasted() -> String:
	return DisplayServer.clipboard_get() if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) else ""
