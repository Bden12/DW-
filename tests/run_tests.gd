extends SceneTree
## Headless test runner:
##   godot --headless --path . --script res://tests/run_tests.gd
## Runs every test_* method in tests/unit/*.gd and exits 1 on any failure.
## TEST_ONLY=<text>[,<text>] runs only the files whose name contains one of them (check.sh --only).
## TEST_SHARD=<i>/<n> runs the i-th (from 0) of n shares, split evenly by SLOW: check.sh runs the shares
## side by side. The split is fixed, so a failing share can be repeated on its own.
## TEST_ORDER=reverse | shuffle:<seed> runs the files in another order, to catch tests that depend
## on what an earlier file left behind (all orders must pass).
##
## Every test runs in the same tree and no frame passes between tests, so a node a test leaves under
## the root (queue_free() never completes here) stays in the scene for every later test: a leftover
## enemy can stop a later test's shot, a leftover field can answer its signals. After each test the
## runner frees whatever new nodes it left under the root and prints a LEAK line naming the test,
## so a test can never break the files sorted after it.

## Files that take a second or more, in tenths of a second; the rest count as USUAL. Only the balance of
## the shares depends on it. Refresh from the TIME lines in .logs/unit.log when a new file is slow.
const USUAL := 2
const SLOW := {
	"test_step72": 240,
	"test_step43": 209,
	"test_grounds_r309": 176,
	"test_step19": 171,
	"test_scaled_modes": 108,
	"test_aetherworks_field": 94,
	"test_lockdown_siege": 89,
	"test_field_events": 83,
	"test_gloamfen": 77,
	"test_blight_siege": 77,
	"test_step28": 69,
	"test_score": 58,
	"test_compendium_late_game": 53,
	"test_siege_heart": 51,
	"test_crucible": 42,
	"test_orrery_citadel": 41,
	"test_step15": 37,
	"test_step17": 34,
	"test_ambience": 33,
	"test_dungeon_events": 32,
	"test_blightroot": 31,
	"test_siege_rewards": 29,
	"test_field_kit": 28,
	"test_siege": 28,
	"test_ambient_life": 25,
	"test_relic_effects": 24,
	"test_build_events": 18,
	"test_gloam_matriarch": 16,
	"test_wards": 16,
	"test_dawn_sanctum": 15,
	"test_siege_pacing": 15,
	"test_starfall_sanctum": 14,
	"test_relic2_effects": 14,
	"test_step36": 14,
	"test_distortion_b13b": 14,
	"test_compendium": 13,
	"test_armor_perks": 12,
	"test_step32": 11,
	"test_aetherworks_region": 11,
	"test_step35": 11,
}


## Runs on the first frame, once the tree is up, so tests can put nodes in a scene.
func _process(_delta: float) -> bool:
	TestCase.tree = self
	_run()
	return true


func _run() -> void:
	var dir := DirAccess.open("res://tests/unit")
	var files: Array = []
	var only := OS.get_environment("TEST_ONLY").split(",", false)
	for f in dir.get_files():
		if f.ends_with(".gd") and (only.is_empty() or Array(only).any(func(o): return f.contains(o))):
			files.append(f)
	files.sort()
	var order := OS.get_environment("TEST_ORDER")
	if order == "reverse":
		files.reverse()
	elif order.begins_with("shuffle"):
		var r := RandomNumberGenerator.new()
		r.seed = int(order.get_slice(":", 1)) if order.contains(":") else 1
		for i in range(files.size() - 1, 0, -1):   # Fisher-Yates with a seeded rng: repeatable
			var j := r.randi_range(0, i)
			var t = files[i]
			files[i] = files[j]
			files[j] = t
	if OS.get_environment("TEST_SHARD") != "":
		files = _share(files, OS.get_environment("TEST_SHARD"))
	var total := 0
	var failed: Array[String] = []
	var leaks: Array[String] = []
	for f in files:
		_reset_shared_state()
		var started := Time.get_ticks_msec()
		var script: GDScript = load("res://tests/unit/" + f)
		var inst = script.new()
		for m in inst.get_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			total += 1
			inst.current = "%s::%s" % [f.get_basename(), name]
			var before: int = inst.failures.size()
			var kept := {}
			for n in root.get_children():
				kept[n] = true
			inst.call(name)
			if inst.failures.size() > before:
				failed.append_array(inst.failures.slice(before))
			var left := _sweep(kept)
			if not left.is_empty():
				leaks.append("%s left %s" % [inst.current, ", ".join(left)])
		print("TIME %d ms %s" % [Time.get_ticks_msec() - started, f])
	for msg in leaks:
		print("LEAK ", msg, " (freed by the runner)")
	for msg in failed:
		printerr("FAIL ", msg)
	print("FILES %d" % files.size())   # check.sh adds the shares up: every file must have run
	print("%d tests, %d failures%s" % [total, failed.size(),
		(", %d tests leaked nodes (freed)" % leaks.size()) if leaks.size() > 0 else ""])
	quit(1 if failed.size() > 0 else 0)


## The files of share "i/n": the slowest file first, each to the share with the least to do so far.
func _share(files: Array, spec: String) -> Array:
	var cost := func(f: String) -> int: return SLOW.get(f.get_basename(), USUAL)
	var by_cost := files.duplicate()
	by_cost.sort_custom(func(a, b): return a < b if cost.call(a) == cost.call(b) else cost.call(a) > cost.call(b))
	var load_of: Array = []
	load_of.resize(int(spec.get_slice("/", 1)))
	load_of.fill(0)
	var mine: Array = []
	for f in by_cost:
		var least := load_of.find(load_of.min())
		load_of[least] += cost.call(f)
		if least == int(spec.get_slice("/", 0)):
			mine.append(f)
	return files.filter(func(f): return mine.has(f))


## Game state kept in static vars outlives a test file. Put back the pieces a test can change and a
## later file reads without setting, so no file depends on which file ran before it.
func _reset_shared_state() -> void:
	PlayerInput.reset_device()   # test_pad_glyphs leaves the last pad as PlayStation: later prompts read "Square"


## Frees every node under the root that was not there before the test. Returns the ones the test
## did not already ask to delete (queue_free never completes while the runner holds the frame).
func _sweep(kept: Dictionary) -> Array[String]:
	var left: Array[String] = []
	for n in root.get_children():
		if kept.has(n):
			continue
		if not n.is_queued_for_deletion():
			left.append("%s (%s)" % [n.name, n.get_class()])
		root.remove_child(n)
		n.free()
	return left
