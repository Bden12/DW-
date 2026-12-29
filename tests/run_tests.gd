extends SceneTree
## Headless test runner:
##   godot --headless --fixed-fps 60 --path . --script res://tests/run_tests.gd
## (--fixed-fps: outside a physics frame move_and_slide() steps by the frame's real time, so without it a slow
## test would change what the next one does.)
## Runs every test_* method in tests/unit/*.gd and exits 1 on any failure.
## TEST_ONLY=<text>[,<text>] runs only the files whose name contains one of them (check.sh --only).
## TEST_SHARD=<i>/<n> runs the i-th (from 0) of n shares, split evenly by SLOW: check.sh runs the shares
## side by side. The split is fixed, so a failing share can be repeated on its own.
## TEST_ORDER=reverse | shuffle:<seed> runs the files in another order, to catch tests that depend
## on what an earlier file left behind (all orders must pass).
##
## Every test runs in the same tree, one a frame. A node a test leaves under the root stays in the scene
## for every later test: a leftover enemy can stop a later test's shot, a leftover field can answer its
## signals. So after each test the runner frees whatever new nodes it left under the root and prints a
## LEAK line naming the test. The frame that then passes lets Godot finish the test's queue_free()s; nodes
## it built outside the tree and never freed are still there after it, and print an ORPHAN line
## (check.sh fails on one: free() them, or build them with TestCase.own()).

## Files that take a second or more, in tenths of a second; the rest count as USUAL. Only the balance of
## the shares depends on it. Refresh with `python3 tools/sh/test_times.py --write` when a new file is slow.
const USUAL := 2
## A test that takes this many ms or more prints a SLOW line: `grep -a ^SLOW .logs/unit.log | sort -k2 -rn`.
const SLOW_TEST := 1000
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


var _files: Array = []
var _next := -1                    # the next file to open; -1 = not listed yet
var _inst: RefCounted              # the open file's TestCase
var _tests: Array[String] = []     # its tests still to run
var _spent := 0                    # ms its tests took so far
var _loose := 0                    # nodes outside the tree before the test that ran last
var _total := 0
var _opened := 0                   # files that compiled and were opened
var _settle := 180                 # frames to idle after the last test: swings still await their timers
var _failed: Array[String] = []
var _leaks: Array[String] = []
var _orphans: Array[String] = []


## One test a frame, once the tree is up, so tests can put nodes in a scene.
func _process(_delta: float) -> bool:
	if _next < 0:
		TestCase.tree = self
		physics_interpolation = false   # tests place nodes by hand in _process
		_files = _pick_files()
		_next = 0
	elif _inst != null:
		_count_orphans()
	while _tests.is_empty():
		_close_file()
		if _next >= _files.size():
			_settle -= 1
			if _settle > 0:
				return false
			_report()
			return true
		_open_file(_files[_next])
		_next += 1
	_loose = _loose_nodes()
	_run_test(_tests.pop_front())
	return false


## Nodes that exist outside any tree.
func _loose_nodes() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _count_orphans() -> void:
	var left := _loose_nodes() - _loose
	if left > 0:
		_orphans.append("%s left %d nodes outside the tree" % [_inst.current, left])


func _pick_files() -> Array:
	var files: Array = []
	var only := OS.get_environment("TEST_ONLY").split(",", false)
	for f in DirAccess.open("res://tests/unit").get_files():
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
	return files


func _open_file(f: String) -> void:
	_reset_shared_state()
	var started := Time.get_ticks_msec()
	_inst = null
	var script := load("res://tests/unit/" + f) as GDScript
	if script == null or not script.can_instantiate():
		# It, or a game script it names, doesn't compile: none of its tests can run (step 403).
		_failed.append("%s: does not compile, none of its tests ran (see the SCRIPT ERROR lines above)" % f)
		return
	_inst = script.new()
	_opened += 1
	for m in _inst.get_method_list():
		if (m.name as String).begins_with("test_"):
			_tests.append(m.name)
	if _tests.is_empty():
		_failed.append("%s: has no test_* methods" % f)
	_spent = Time.get_ticks_msec() - started


func _close_file() -> void:
	if _inst != null:
		print("TIME %d ms %s" % [_spent, _files[_next - 1]])
	_inst = null


func _run_test(name: String) -> void:
	var started := Time.get_ticks_msec()
	_total += 1
	_inst.current = "%s::%s" % [(_files[_next - 1] as String).get_basename(), name]
	var before: int = _inst.failures.size()
	var kept := {}
	for n in root.get_children():
		kept[n] = true
	_inst.call(name)
	_inst.free_owned()
	if _inst.failures.size() > before:
		_failed.append_array(_inst.failures.slice(before))
	var left := _sweep(kept)
	if not left.is_empty():
		_leaks.append("%s left %s" % [_inst.current, ", ".join(left)])
	var took := Time.get_ticks_msec() - started
	_spent += took
	if took >= SLOW_TEST:
		print("SLOW %d ms %s" % [took, _inst.current])


func _report() -> void:
	for msg in _leaks:
		print("LEAK ", msg, " (freed by the runner)")
	for msg in _orphans:
		print("ORPHAN ", msg, " (free() what the test builds)")
	for msg in _failed:
		printerr("FAIL ", msg)
	print("FILES %d" % _opened)   # check.sh adds the shares up: every file must have run
	print("%d tests, %d failures%s" % [_total, _failed.size(),
		(", %d tests leaked nodes (freed)" % _leaks.size()) if _leaks.size() > 0 else ""])
	quit(1 if _failed.size() > 0 else 0)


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
