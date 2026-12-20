extends SceneTree
## Prints each Grounds laser run's pace time, grade times and lead at the console (R3-24). godot --headless -s tools/laser_run_pace.gd
func _init() -> void:
	for i in GroundsRuns.IDS.size():
		var r := GroundsRuns.make_run(i)
		print("%s pace %.2f s  grades %s  lead %.2f m  len %.0f" % [r.title, r.pace_time(), r.grade_times(), r.pace_lead(), r.length])
	quit()
