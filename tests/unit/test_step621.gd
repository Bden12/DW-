extends TestCase
## Step 621: the scorecard's targets and the tuner's levers are data; they must keep fitting the game they describe.

const FROM := ["owner", "model", "stands"]


func _data(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://tools/" + file))


## Each lever's pattern finds its number in exactly one place, and that number is inside the lever's limits.
func test_every_lever_fits_the_code() -> void:
	for lever in _data("balance_levers.json").levers:
		var text := FileAccess.get_file_as_string("res://" + lever.file).replace("\r\n", "\n")
		for at: String in [lever.at] + lever.get("with", []):
			var re := RegEx.create_from_string("(?m)" + at.replace("{n}", "(?P<n>-?\\d+(?:\\.\\d+)?)"))
			var found := re.search_all(text)
			eq(found.size(), 1, "%s: its number is in one place" % lever.id)
			if at == lever.at and found.size() == 1:
				var v := float(found[0].get_string("n"))
				check(v >= lever.within[0] and v <= lever.within[1], "%s: %s is inside %s (a new value on purpose? move `within`)" % [lever.id, v, lever.within])


## The levers and the targets name each other and the sets rightly, or the tuner would skip them without a word.
func test_levers_targets_and_sets_know_each_other() -> void:
	var t := _data("balance_targets.json")
	var ids := {}
	for x in t.targets:
		check(not ids.has(x.id), "%s is there once" % x.id)
		ids[x.id] = true
		check(x.from in FROM and x.get("note", "") != "", "%s says who set it, and where" % x.id)
		check(x.has("table") or (t.sets.has(x.set) and (not x.has("over") or t.sets.has(x.over))), "%s: its set is known" % x.id)
		check(x.want[0] == null or x.want[1] == null or x.want[0] <= x.want[1], "%s: low, then high" % x.id)
	for lever in _data("balance_levers.json").levers:
		for id in lever.moves:
			check(ids.has(id), "%s moves a target there is: %s" % [lever.id, id])
		for s in lever.sets:
			check(t.sets.has(s), "%s: set %s" % [lever.id, s])


## The modes' multipliers and level leads are the owner's: never a lever.
func test_the_modes_are_not_the_tuners() -> void:
	for lever in _data("balance_levers.json").levers:
		for taboo in ["MODE_ENEMY", "MODE_LEVEL_LEAD", "LEVEL_BONUS"]:
			check(not String(lever.at).contains(taboo), "%s leaves %s alone" % [lever.id, taboo])
