extends SceneTree
## Plan row B15 part 2 (GDD 22 Economy targets): what a Distorted run pays, from 40 seeded rolls per mode and the Distorted
## dungeon's own numbers (Distortion.value / reward_mult / core_chance), against a plain clear's measured income.
##   $GODOT --headless --path . --script res://tools/distort_income.gd [-- shards=17800 gold=13400]
## Prints per mode: value (median, min-max), reward x, boss core chance, clears per Aether Core, and shards / gold per clear
## (the plain clear's income x the reward multiplier; the bot does not play a Distorted run, so the curses' extra danger is not in it).
func _initialize() -> void:
	var shards := 17800.0
	var gold := 13400.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shards="):
			shards = float(a.substr(7))
		if a.begins_with("gold="):
			gold = float(a.substr(5))
	for m in [Enums.Mode.HARD, Enums.Mode.VERY_HARD, Enums.Mode.NIGHTMARE]:
		var vals: Array = []
		var rewards: Array = []
		var cores: Array = []
		for seed_i in 40:
			var rng := RandomNumberGenerator.new()
			rng.seed = 1000 + seed_i
			var d := Distortion.roll(rng, &"drowned_spire", m)
			vals.append(d.value())
			rewards.append(d.reward_mult())
			cores.append(d.core_chance())
		vals.sort()
		rewards.sort()
		cores.sort()
		var med_core: float = cores[cores.size() / 2]
		var med_rw: float = rewards[rewards.size() / 2]
		print("MODE %-10s value %d (%d-%d)  reward x%.2f  core chance %.2f (%.2f-%.2f)  clears per core %.1f  shards/clear %d  gold/clear %d" % [
			Enums.Mode.keys()[m], vals[vals.size() / 2], vals[0], vals[-1], med_rw, med_core, cores[0], cores[-1],
			1.0 / med_core, int(shards * med_rw), int(gold * med_rw)])
		print("     a primary element tree (5 cores): about %.0f clears, %.0f shards on the way" % [5.0 / med_core, 5.0 / med_core * shards * med_rw])
	quit()
