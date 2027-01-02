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
	var goals: Array = t.targets.filter(func(x): return x.from != "stands" and x.has("set")).map(func(x): return [x.set, x.measure])
	for x in t.targets.filter(func(x): return x.from == "stands" and x.has("set")):
		check(not [x.set, x.measure] in goals, "%s would hold the game away from a goal for the same number" % x.id)
	for lever in _data("balance_levers.json").levers:
		for id in lever.moves:
			check(ids.has(id), "%s moves a target there is: %s" % [lever.id, id])
		for s in lever.sets:
			check(t.sets.has(s), "%s: set %s" % [lever.id, s])


## Step 712 (owner): how often someone falls is never a target, so it can't hold a fight back. The card only prints it.
func test_no_target_counts_falls() -> void:
	for x in _data("balance_targets.json").targets:
		check(not String(x.get("measure", "")).begins_with("falls"), "%s: falls are information, not a goal or a limit" % x.id)


## The Leviathan's own share of a mode's damage reaches its blows and stops there: its pups don't take it over.
func test_the_leviathans_share_is_not_its_pups() -> void:
	for m in Enums.Mode.values():
		var boss: Enemy = SpireLeviathan.new()
		own(boss)
		boss.setup("Spire Leviathan", 60, Enums.Variant.NORMAL, 1, m)
		near(boss.dmg_mult, Difficulty.mode_dmg_mult(m) * Tuning.LEVIATHAN_MODE_DMG[m], 0.001, "mode %d: its blows" % m)
		near(boss.summon_dmg(), 1.0, 0.001, "mode %d: its pups" % m)


## The modes' multipliers and level leads are the owner's: never a lever.
func test_the_modes_are_not_the_tuners() -> void:
	for lever in _data("balance_levers.json").levers:
		for taboo in ["MODE_ENEMY", "MODE_LEVEL_LEAD", "LEVEL_BONUS"]:
			check(not String(lever.at).contains(taboo), "%s leaves %s alone" % [lever.id, taboo])

## From Very Hard up the Leviathan owes a tornado after every topple; Normal and Hard only after the first.
func test_very_hard_and_up_call_a_tornado_every_topple() -> void:
	for m in Enums.Mode.values():
		var boss: SpireLeviathan = own(SpireLeviathan.new())
		boss.setup("Spire Leviathan", 60, Enums.Variant.NORMAL, 1, m)
		(Engine.get_main_loop() as SceneTree).root.add_child(boss)
		boss._topple()
		check(boss._tornado_due, "mode %d: the first topple owes one" % m)
		boss._tornado_due = false
		boss._topple()
		eq(boss._tornado_due, m >= Enums.Mode.VERY_HARD, "mode %d: the second topple" % m)


## Step 728: the lab played on copies without art/, so every model was a placeholder box. A copy holds every folder the game loads from.
func test_a_private_copy_holds_every_folder_the_game_loads() -> void:
	var lab := FileAccess.get_file_as_string("res://tools/balance_lab.py")
	var tops := ""
	for line in lab.split("\n"):
		if line.begins_with("COPIED = ") or line.begins_with("LINKED = "):
			tops += line
	var re := RegEx.create_from_string("res://([a-z_]+)/")
	var seen := {}
	for file in ["visuals/prop_kit.gd", "visuals/model_library.gd", "core/tuning.gd", "world/test_arena.gd"]:
		for m in re.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
			seen[m.get_string(1)] = true
	check(seen.has("art"), "the models' folder is among them")
	for top in seen:
		check(tops.contains("\"%s\"" % top), "balance_lab.py copies or links %s/" % top)
