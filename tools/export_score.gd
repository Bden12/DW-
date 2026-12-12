extends SceneTree
## Writes an area score for listening: the full mix looped twice, plus each stem alone.
## godot --headless --path . --script res://tools/export_score.gd -- <out_dir> [camp]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/score"
	DirAccess.make_dir_recursive_absolute(out)
	var stems := AreaScore.camp()
	var full := AreaScore.mix(stems, {})
	var twice := PackedFloat32Array(full)
	twice.append_array(full)
	AreaScore.to_stream(twice).save_to_wav(out + "/camp_score_mix_x2.wav")
	for k in stems:
		AreaScore.to_stream(stems[k]).save_to_wav("%s/camp_stem_%s.wav" % [out, k])
	print("seconds per loop: ", full.size() / float(AreaScore.RATE))
	quit()
