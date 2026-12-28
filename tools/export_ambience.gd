extends SceneTree
## Writes the ambience beds for listening: every loop and one-shot (variant 0-2) of each area named, or of all of them.
## godot --headless --path . --script res://tools/export_ambience.gd -- <out_dir> [area ...]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/ambience"
	DirAccess.make_dir_recursive_absolute(out)
	for area in AmbienceSynth.BEDS:
		if args.size() > 1 and not args.slice(1).has(String(area)):
			continue
		var t0 := Time.get_ticks_msec()
		var st := AmbienceSynth.area_streams(area)
		print(area, " rendered in ", Time.get_ticks_msec() - t0, " ms")
		for nm in st.loops:
			(st.loops[nm] as AudioStreamWAV).save_to_wav("%s/%s_loop_%s.wav" % [out, area, nm])
		for nm in st.shots:
			for v in (st.shots[nm] as Array).size():
				(st.shots[nm][v] as AudioStreamWAV).save_to_wav("%s/%s_shot_%s_%d.wav" % [out, area, nm, v])
	quit()
