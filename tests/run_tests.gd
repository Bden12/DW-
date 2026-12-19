extends SceneTree
## Headless test runner:
##   godot --headless --path . --script res://tests/run_tests.gd
## Runs every test_* method in tests/unit/*.gd and exits 1 on any failure.
## TEST_ONLY=<text> runs only the files whose name contains it (while iterating on one test file).
## TEST_ORDER=reverse | shuffle:<seed> runs the files in another order, to catch tests that depend
## on what an earlier file left behind (all orders must pass).
##
## Every test runs in the same tree and no frame passes between tests, so a node a test leaves under
## the root (queue_free() never completes here) stays in the scene for every later test: a leftover
## enemy can stop a later test's shot, a leftover field can answer its signals. After each test the
## runner frees whatever new nodes it left under the root and prints a LEAK line naming the test,
## so a test can never break the files sorted after it.


## Runs on the first frame, once the tree is up, so tests can put nodes in a scene.
func _process(_delta: float) -> bool:
	TestCase.tree = self
	_run()
	return true


func _run() -> void:
	var dir := DirAccess.open("res://tests/unit")
	var files: Array = []
	var only := OS.get_environment("TEST_ONLY")
	for f in dir.get_files():
		if f.ends_with(".gd") and (only == "" or f.contains(only)):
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
	var total := 0
	var failed: Array[String] = []
	var leaks: Array[String] = []
	for f in files:
		_reset_shared_state()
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
	for msg in leaks:
		print("LEAK ", msg, " (freed by the runner)")
	for msg in failed:
		printerr("FAIL ", msg)
	print("%d tests, %d failures%s" % [total, failed.size(),
		(", %d tests leaked nodes (freed)" % leaks.size()) if leaks.size() > 0 else ""])
	quit(1 if failed.size() > 0 else 0)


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
