extends SceneTree
## Step 573: what a field's enemies are worth on average, without playing it: builds each region's field many times and adds up the shards
## its standing packs, ambushes and trip zones would pay. A played run moves by a third with how many Elites it rolled; this doesn't.
##   $GODOT --headless --fixed-fps 60 --path . --script res://tools/shard_census.gd -- seeds=30 [region=gloamfen] [mode=1]
## Prints one JSON line a region and mode: bodies and shards a field, and shards a body (mean over the seeds, with the lowest and highest seed).
const LEVELS := {0: {"saltmere": 5, "gloamfen": 13, "aetherworks": 41, "skyreach": 51}, 1: {"saltmere": 58, "gloamfen": 62, "aetherworks": 66, "skyreach": 72}}
var _seeds := 30
var _only := ""
var _mode := -1


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			_seeds = int(a.substr(6))
		elif a.begins_with("region="):
			_only = a.substr(7)
		elif a.begins_with("mode="):
			_mode = int(a.substr(5))
	_run.call_deferred()


func _run() -> void:
	for mode in LEVELS:
		if _mode >= 0 and mode != _mode:
			continue
		for key in LEVELS[mode]:
			if _only != "" and key != _only:
				continue
			_census(mode, key)
			await process_frame
	quit()


func _census(mode: int, key: String) -> void:
	var def := RegionDef.by_key(key)
	var sums: Array = []
	var bodies := 0
	for s in _seeds:
		var f: FieldArea = def.field_script.new()
		f.mode = mode as Enums.Mode
		f.def = def
		f.zone_min = def.field_band_for(mode).x
		f.zone_max = def.field_band_for(mode).y
		f.entry_level = Difficulty.entry_level(LEVELS[mode][key], mode)
		f.rng.seed = 7000 + s
		f.forced_hunt = 0
		root.add_child(f)
		var sum := 0.0
		for e in f.pack_enemies:
			sum += e.level * e.reward_mult
			bodies += 1 if e.reward_mult > 0.0 else 0
		sums.append(sum * Tuning.ENEMY_SHARDS_PER_LEVEL)
		f.free()
	sums.sort()
	var total: float = sums.reduce(func(a, b): return a + b, 0.0)
	print("CENSUS ", JSON.stringify({"mode": mode, "region": key, "seeds": _seeds, "bodies": snappedf(float(bodies) / _seeds, 0.1),
		"shards": roundi(total / _seeds), "low": roundi(sums[0]), "high": roundi(sums[-1]), "a_body": snappedf(total / bodies, 0.1)}))
