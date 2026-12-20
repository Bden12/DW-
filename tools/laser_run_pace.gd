extends SceneTree
## Prints each Grounds laser run's pace time, grade times, the lead at the console and when the wall reaches the console
## (the slowest finish that is never caught), for every mode (R3-24). godot --headless -s tools/laser_run_pace.gd
func _init() -> void:
	for i in GroundsRuns.IDS.size():
		var r := GroundsRuns.make_run(i)
		var wall_at: float = (r.console_x() - (r.plate_x() - Tuning.LASER_RUN_WALL_GAP)) / Tuning.LASER_RUN_WALL_SPEED
		var g: Array = r.grade_times()
		print("%s pace %.2f s  grades %s  lead %.2f m  wall reaches console at %.2f s  (x pace: bronze %.2f silver %.2f gold %.2f, wall %.2f)" % [
			r.title, r.pace_time(), g, r.pace_lead(), wall_at, g[0] / r.pace_time(), g[1] / r.pace_time(), g[2] / r.pace_time(), wall_at / r.pace_time()])
	quit()
