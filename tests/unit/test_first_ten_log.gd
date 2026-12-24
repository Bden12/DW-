extends TestCase
## Step 488 (PLAN-first-ten T8): the watch test's notes. The whole run is played by tools/opening_bot.gd.

const SCRATCH := "user://test_first_ten.log"


func _log() -> FirstTenLog:
	FirstTenLog.path = SCRATCH
	for f in [SCRATCH, SCRATCH + ".old"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	return FirstTenLog.new()


func _over(n: FirstTenLog) -> void:
	n.free()
	for f in [SCRATCH, SCRATCH + ".old"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	FirstTenLog.path = FirstTenLog.PATH


func test_every_lesson_and_time_reads_plainly() -> void:
	for id in Lessons.TEXT:
		check(FirstTenLog.LESSONS.has(id) or id in ["finish", "menu"], "'%s' has words of its own" % id)
	eq(FirstTenLog.stamp(0.0), "0:00", "from nothing")
	eq(FirstTenLog.stamp(605.9), "10:05", "minutes and seconds")


func test_nothing_done_passes_nothing_and_all_done_passes_all() -> void:
	var n := _log()
	check(n.checks().all(func(c): return not c[1]), "an empty run passes no check")
	n.moved_at = 20.0
	n.fights = 2
	n.results = {"guard": true, "red": true}
	n.wore = true
	n.book = 1
	n.portal_at = 500.0
	check(n.checks().all(func(c): return c[1]), "a good run passes them all")
	n.moved_at = 41.0
	n.portal_at = 601.0
	n.results["red"] = false
	eq(n.checks().map(func(c): return c[1]), [false, false, true, true, false], "late, hit or slow does not")
	_over(n)


func test_lines_stay_and_a_full_file_starts_over() -> void:
	var n := _log()
	n._write("one")
	n._write("two")
	eq(FileAccess.get_file_as_string(SCRATCH), "one\ntwo\n", "each line is in the file at once")
	FirstTenLog._trim()
	check(FileAccess.file_exists(SCRATCH), "a short file is kept")
	n._write("x".repeat(FirstTenLog.FULL))
	FirstTenLog._trim()
	check(not FileAccess.file_exists(SCRATCH) and FileAccess.file_exists(SCRATCH + ".old"), "a full one is put aside")
	_over(n)
