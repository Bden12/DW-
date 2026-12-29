class_name TestCase
extends RefCounted
## Minimal test base. Methods named test_* are run by tests/run_tests.gd.

## The test runner's tree, for tests that need nodes in a scene (set by run_tests.gd).
static var tree: SceneTree

var failures: Array[String] = []
var current: String = ""
var _owned: Array[Node] = []


## Hands a node the test builds to the runner, which frees it when the test ends (unless the test already did).
## Returns it, so a builder can end with `return own(pc)`.
func own(n: Node) -> Node:
	_owned.append(n)
	return n


func free_owned() -> void:
	for i in _owned.size():
		if is_instance_valid(_owned[i]):
			_owned[i].free()
	_owned.clear()


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func eq(actual, expected, msg: String = "") -> void:
	check(actual == expected, "%s expected %s, got %s" % [msg, str(expected), str(actual)])


func near(actual: float, expected: float, tol: float = 0.0001, msg: String = "") -> void:
	check(absf(actual - expected) <= tol, "%s expected %s ±%s, got %s" % [msg, expected, tol, actual])


## How many seeds a test goes through: `few` in an ordinary run, `all` with TEST_SWEEP=1, which `tools/sh/wide.py` sets before
## a build (skill test-scope). The few are the first of the same seeds, so an ordinary run is always a part of the sweep.
func seeds(few: int, all: int) -> int:
	return all if sweeping() else few


static func sweeping() -> bool:
	return OS.get_environment("TEST_SWEEP") == "1"


func rng(seed_value: int = 1234) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r
