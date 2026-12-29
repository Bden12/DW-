extends SceneTree
## Writes the area scores for listening: per area an explore mix, a combat mix, a boss mix (each
## looped twice, ~50 s, so the loop point is heard), and every stem alone.
## timeout 120 godot --headless --path . --script res://tools/export_score.gd -- <out_dir> [area ...] > log   (no area: all; name one per run to render several side by side)
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/score"
	DirAccess.make_dir_recursive_absolute(out)
	for area in AreaScore.AREAS:
		if args.size() > 1 and not String(area) in args.slice(1):
			continue
		var t0 := Time.get_ticks_msec()
		var st := AreaScore.stems(area)
		print(area, " rendered in ", Time.get_ticks_msec() - t0, " ms")
		for state in AreaScore.STATES:
			var m := AreaScore.mix(st, AreaScore.STATES[state])
			var twice := PackedFloat32Array(m)
			twice.append_array(m)
			AreaScore.to_stream(twice).save_to_wav("%s/%s_%s_x2.wav" % [out, area, state])
		for k in st:
			AreaScore.to_stream(st[k]).save_to_wav("%s/stem_%s_%s.wav" % [out, area, k])
		print(area, " loop seconds: ", snappedf(AreaScore.loop_seconds(area), 0.01))
	quit()
