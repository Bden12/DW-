class_name TestCase
extends RefCounted
## Minimal test base. Methods named test_* are run by tests/run_tests.gd.

## The test runner's tree, for tests that need nodes in a scene (set by run_tests.gd).
static var tree: SceneTree

var failures: Array[String] = []
var current: String = ""


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])


func eq(actual, expected, msg: String = "") -> void:
	check(actual == expected, "%s expected %s, got %s" % [msg, str(expected), str(actual)])


func near(actual: float, expected: float, tol: float = 0.0001, msg: String = "") -> void:
	check(absf(actual - expected) <= tol, "%s expected %s ±%s, got %s" % [msg, expected, tol, actual])


func rng(seed_value: int = 1234) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return r
