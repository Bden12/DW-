extends SceneTree
## Headless test runner:
##   godot --headless --path . --script res://tests/run_tests.gd
## Runs every test_* method in tests/unit/*.gd and exits 1 on any failure.
## TEST_ONLY=<text> runs only the files whose name contains it (while iterating on one test file).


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
	var total := 0
	var failed: Array[String] = []
	for f in files:
		var script: GDScript = load("res://tests/unit/" + f)
		var inst = script.new()
		for m in inst.get_method_list():
			var name: String = m.name
			if not name.begins_with("test_"):
				continue
			total += 1
			inst.current = "%s::%s" % [f.get_basename(), name]
			var before: int = inst.failures.size()
			inst.call(name)
			if inst.failures.size() > before:
				failed.append_array(inst.failures.slice(before))
	for msg in failed:
		printerr("FAIL ", msg)
	print("%d tests, %d failures" % [total, failed.size()])
	quit(1 if failed.size() > 0 else 0)
